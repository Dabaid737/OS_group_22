#!/usr/bin/env python3
"""Reproducible module-1 acceptance; never inject dependencies in the real tree.

Exit 0: production integration passed; 1: an acceptance check failed;
     2: module checks passed but production process dependencies are missing.
"""
import argparse
import datetime
import hashlib
import os
from pathlib import Path
import re
import shutil
import socket
import subprocess
import tempfile
import time
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
INCLUDES = ["libs", "kern/debug", "kern/driver", "kern/trap", "kern/mm",
            "kern/sync", "kern/process", "kern/schedule", "kern/syscall"]
SOURCES = ["kern/trap/trap.c", "kern/trap/trapentry.S", "kern/syscall/syscall.c",
           "user/libs/syscall.c", "user/libs/syscall.h", "tools/test_lab5.c",
           "user/syscalltest.c", "user/exectest.c", "tools/test_module1.c", "tools/module1_fixture.c",
           "tools/check_module1.py"]


def run(argv, cwd, logfile, timeout=60):
    try:
        result = subprocess.run(argv, cwd=cwd, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True, timeout=timeout)
        rc, output = result.returncode, result.stdout
    except subprocess.TimeoutExpired as exc:
        rc = 124
        output = exc.stdout or b""
        if isinstance(output, bytes):
            output = output.decode(errors="replace")
        output += "\nTIMEOUT\n"
    logfile.write_text("$ " + " ".join(map(str, argv)) + "\n" + output +
                       f"\nexit status: {rc}\n")
    return rc, output


def qemu_args(qemu):
    return [qemu, "-machine", "virt", "-nographic", "-bios", "default",
            "-device", "loader,file=bin/ucore.img,addr=0x80200000",
            "-monitor", "none", "-no-reboot"]


def symbol(disassembly, name):
    found = re.search(r"^[0-9a-f]+ <" + re.escape(name) + r">:\n(.*?)(?=\n[0-9a-f]+ <|\Z)",
                      disassembly, re.M | re.S)
    if not found:
        raise RuntimeError("missing disassembly for " + name)
    return found.group(1)


def instruction(body, mnemonic):
    found = re.search(r"^\s*([0-9a-f]+):[^\n]*\b" + mnemonic + r"\b", body, re.M)
    if not found:
        raise RuntimeError("missing instruction " + mnemonic)
    return int(found.group(1), 16)


def gdb_check(expression):
    return f"if !({expression})\necho ASSERT FAILED: {expression}\\n\nquit 1\nend\n"


def gdb_tests(work, logs, prefix, qemu):
    # Two independent debugger sessions with the same image: one observes user
    # instructions, the other the kernel. QEMU 4.1 accepts one GDB client per VM.
    kernel = subprocess.check_output([prefix + "objdump", "-d", "bin/kernel"], cwd=work, text=True)
    user = subprocess.check_output([prefix + "objdump", "-d", "obj/__user_syscalltest.out"],
                                   cwd=work, text=True)
    ecall = instruction(symbol(user, "sys_getpid"), "ecall")
    wait_ecall = instruction(symbol(user, "sys_wait"), "ecall")
    exec_ecall = instruction(symbol(user, "sys_exec"), "ecall")
    sret = instruction(symbol(kernel, "__trapret"), "sret")
    # Keep kernel breakpoints installed while stepping through sret: older
    # QEMU cannot translate their addresses when GDB reinserts them in U mode.
    common = ("set pagination off\nset confirm off\nset breakpoint always-inserted on\n"
              "set architecture riscv:rv64\nfile bin/kernel\n")

    def user_call(address, label, args_check, result, condition=""):
        return (
            f"tbreak *{address:#x}{condition}\ncontinue\nset $usp = $sp\n"
            f'printf "USER {label}: a0=%#lx a1=%#lx a2=%#lx a3=%#lx a4=%#lx a5=%#lx sp=%#lx\\n", $a0,$a1,$a2,$a3,$a4,$a5,$sp\n'
            + gdb_check(args_check)
            + f"tbreak *{address + 4:#x}\ncontinue\n"
            + f'printf "USER {label} result: a0=%#lx sp=%#lx\\n", $a0,$sp\n'
            + gdb_check(f"(long)$a0 == {result} && $sp == $usp")
        )

    user_script = (
        "add-symbol-file obj/__user_syscalltest.out 0x800020\n"
        "tbreak forkrets if (((struct trapframe *)$a0)->status & 0x100) == 0\ncontinue\n"
        "set $pid = current->pid\n"
        f"tbreak *{ecall:#x}\ncontinue\n"
        "set $usp = $sp\n"
        'printf "USER ecall: pc=%#lx a0=%#lx a1=%#lx a2=%#lx a3=%#lx a4=%#lx a5=%#lx sp=%#lx\\n", $pc,$a0,$a1,$a2,$a3,$a4,$a5,$sp\n'
        + gdb_check("$a0 == 18 && $a1 == 0 && $a2 == 0 && $a3 == 0 && $a4 == 0 && $a5 == 0")
        + f"tbreak *{ecall + 4:#x}\ncontinue\n"
        'printf "USER returned: pc=%#lx a0=%#lx sp=%#lx\\n", $pc,$a0,$sp\n'
        + gdb_check(f"$a0 == $pid && $pc == {ecall + 4:#x} && $sp == $usp")
        + user_call(wait_ecall, "wait(-1,NULL)",
                    "$a0 == 3 && (long)$a1 == -1 && $a2 == 0 && $a3 == 0 && $a4 == 0 && $a5 == 0", -2)
        + user_call(wait_ecall, "wait(0,bad_pointer)",
                    "$a0 == 3 && $a1 == 0 && $a2 == 0xc0000000 && $a3 == 0 && $a4 == 0 && $a5 == 0", -3)
        + user_call(exec_ecall, "exec(high_pointer)",
                    "$a0 == 4 && $a1 >= 0x200000 && $a1 < 0x80000000 && $a2 == 8 && (long)$a3 == -8 && $a4 == 16 && $a5 == 0",
                    -3, " if (long)$a3 == -8")
        + 'echo PASS user GDB\\n\ndetach\nquit\n'
    )
    kernel_script = (
        "tbreak forkrets\ncontinue\nset $frame = (struct trapframe *)$a0\n"
        'printf "KERNEL first frame: tf=%#lx saved_status=%#lx saved_sp=%#lx epc=%#lx\\n", $frame,$frame->status,$frame->gpr.sp,$frame->epc\n'
        + gdb_check("($frame->status & 0x100) != 0")
        + f"tbreak *{sret:#x}\ncontinue\n"
        'printf "KERNEL sret: sp=%#lx sstatus=%#lx sepc=%#lx sscratch=%#lx\\n", $sp,$sstatus,$sepc,$sscratch\n'
        + gdb_check("$sscratch == 0 && ($sstatus & 0x100) != 0 && ($sstatus & 2) == 0 && $sp == $frame->gpr.sp")
        + "tbreak forkrets if (((struct trapframe *)$a0)->status & 0x100) == 0\ncontinue\nset $frame = (struct trapframe *)$a0\n"
        'printf "USER first frame: tf=%#lx saved_status=%#lx saved_sp=%#lx entry=%#lx\\n", $frame,$frame->status,$frame->gpr.sp,$frame->epc\n'
        + gdb_check("(unsigned long)$frame + 288 == current->kstack + 8192 && $frame->gpr.sp == 0x80000000")
        + f"tbreak *{sret:#x}\ncontinue\n"
        'printf "USER first sret: sp=%#lx sstatus=%#lx sepc=%#lx sscratch=%#lx\\n", $sp,$sstatus,$sepc,$sscratch\n'
        + gdb_check("$sscratch == current->kstack + 8192 && ($sstatus & 0x102) == 0 && $sp == 0x80000000 && $sepc == $frame->epc")
        + "set $entry = $frame->epc\ntbreak exception_handler\nstepi\n"
        + gdb_check("$pc == $entry && $sp == 0x80000000")
        + "continue\nset $frame = current->tf\nset $old_epc = $frame->epc\n"
        'printf "KERNEL ecall: tf=%#lx cause=%#lx epc=%#lx saved_a0=%#lx a1=%#lx a2=%#lx a3=%#lx a4=%#lx a5=%#lx saved_sp=%#lx sp=%#lx sstatus=%#lx sscratch=%#lx\\n", $frame,$frame->cause,$frame->epc,$frame->gpr.a0,$frame->gpr.a1,$frame->gpr.a2,$frame->gpr.a3,$frame->gpr.a4,$frame->gpr.a5,$frame->gpr.sp,$sp,$sstatus,$sscratch\n'
        + gdb_check(f"$frame->cause == 8 && $frame->gpr.a0 == 18 && $old_epc == {ecall:#x} && $sscratch == 0 && ($sstatus & 2) == 0")
        + "tbreak syscall\ncontinue\n"
        'printf "KERNEL dispatch: epc=%#lx saved_a0=%#lx\\n", $frame->epc,$frame->gpr.a0\n'
        + gdb_check("$frame->epc == $old_epc + 4")
        + "finish\n"
        'printf "KERNEL result: saved_a0=%#lx epc=%#lx\\n", $frame->gpr.a0,$frame->epc\n'
        + gdb_check("$frame->gpr.a0 == current->pid && $frame->epc == $old_epc + 4")
        + f"tbreak *{sret:#x}\ncontinue\n"
        'printf "KERNEL syscall sret: a0=%#lx sepc=%#lx sstatus=%#lx sscratch=%#lx sp=%#lx\\n", $a0,$sepc,$sstatus,$sscratch,$sp\n'
        + gdb_check("$a0 == current->pid && $sepc == $old_epc + 4 && ($sstatus & 0x102) == 0 && $sscratch == current->kstack + 8192 && $sp == $frame->gpr.sp")
        + "set $saved_usp = $frame->gpr.sp\nthbreak syscall if current->tf->gpr.a0 == 0x100000012\nstepi\n"
        + gdb_check("$pc == $old_epc + 4 && $sp == $saved_usp")
        + "continue\nset $frame = current->tf\nset $high_epc = $frame->epc\n"
        + 'printf "KERNEL high ID: saved_a0=%#lx epc=%#lx cause=%#lx\\n", $frame->gpr.a0,$frame->epc,$frame->cause\n'
        + gdb_check("$frame->gpr.a0 == 0x100000012 && $frame->cause == 8")
        + "finish\n"
        + gdb_check("(long)$frame->gpr.a0 == -3 && $frame->epc == $high_epc")
        + f"tbreak *{sret:#x}\ncontinue\n"
        + 'printf "KERNEL high ID sret: a0=%#lx sepc=%#lx sstatus=%#lx sscratch=%#lx sp=%#lx\\n", $a0,$sepc,$sstatus,$sscratch,$sp\n'
        + gdb_check("(long)$a0 == -3 && $sepc == $high_epc && ($sstatus & 0x102) == 0 && $sscratch == current->kstack + 8192 && $sp == $frame->gpr.sp")
        + 'echo PASS kernel GDB\\n\ndetach\nquit\n'
    )
    passed = True
    for name, body in (("user", user_script), ("kernel", kernel_script)):
        with socket.socket() as sock:
            sock.bind(("127.0.0.1", 0))
            port = sock.getsockname()[1]
        script = common + f"target remote 127.0.0.1:{port}\n" + body
        script_path = logs / f"gdb-{name}.gdb"
        script_path.write_text(script)
        with (logs / f"gdb-{name}-qemu.log").open("w") as vmout:
            vm = subprocess.Popen(qemu_args(qemu) + ["-S", "-gdb", f"tcp:127.0.0.1:{port}"],
                                  cwd=work, stdout=vmout, stderr=subprocess.STDOUT)
            try:
                time.sleep(0.3)
                rc, output = run([prefix + "gdb", "-q", "-nx", "-batch", "-x", str(script_path)],
                                 work, logs / f"gdb-{name}.log", timeout=25)
                ok = rc == 0 and f"PASS {name} GDB" in output
                passed = passed and ok
                print(f"{'PASS' if ok else 'FAIL'} {name} GDB", flush=True)
            finally:
                if vm.poll() is None:
                    vm.terminate()
                try:
                    vm.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    vm.kill()
                    vm.wait()
    return passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--logs", type=Path, default=ROOT / "docs/module1")
    parser.add_argument("--keep", action="store_true", help="keep the temporary integration tree")
    parser.add_argument("--skip-gdb", action="store_true")
    args = parser.parse_args()
    logs = args.logs.resolve()
    logs.mkdir(parents=True, exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix="lab5-module1-"))
    prefix = os.environ.get("GCCPREFIX", "riscv64-unknown-elf-")
    qemu = os.environ.get("QEMU", "qemu-system-riscv64")
    status = []
    failed = False
    blocked = False
    try:
        env = ["Acceptance time: " + datetime.datetime.now(ZoneInfo("Asia/Shanghai")).isoformat(),
               "Source: " + str(ROOT)]
        for cmd in ([prefix + "gcc", "--version"], [prefix + "gdb", "--version"], [qemu, "--version"]):
            env.append(subprocess.check_output(cmd, text=True).splitlines()[0])
        for path in SOURCES:
            env.append(hashlib.sha256((ROOT / path).read_bytes()).hexdigest() + "  " + path)
        (logs / "environment.txt").write_text("\n".join(env) + "\n")
        native = work / "native-test"
        # vmm now uses the RISC-V mm/interrupt critical section for COW. The
        # native dispatcher test is single-threaded; it never exercises COW.
        native_include = work / "native-include"
        native_include.mkdir()
        (native_include / "sync.h").write_text(
            '#ifndef __KERN_SYNC_SYNC_H__\n#define __KERN_SYNC_SYNC_H__\n'
            '#include <defs.h>\n#include <assert.h>\n#include <riscv.h>\n'
            'typedef bool lock_t;\n'
            'static inline void lock_init(lock_t *l) { *l = 0; }\n'
            'static inline void lock(lock_t *l) { assert(!*l); *l = 1; }\n'
            'static inline void unlock(lock_t *l) { assert(*l); *l = 0; }\n'
            '#define local_intr_save(f) do { (f) = 0; } while (0)\n'
            '#define local_intr_restore(f) ((void)(f))\n#endif\n'
        )
        cc = [os.environ.get("HOSTCC", "cc"), "-D__riscv=1", "-D__riscv_xlen=64",
              "-O2", "-g", "-Wall", "-Werror", "-fno-builtin", "-ffunction-sections", "-fdata-sections"]
        cc += ["-I" + str(native_include)]
        cc += ["-I" + str(ROOT / d) for d in INCLUDES]
        cc += [str(ROOT / p) for p in ("tools/test_module1.c", "kern/syscall/syscall.c", "kern/mm/vmm.c")]
        cc += ["-Wl,--gc-sections", "-o", str(native)]
        rc, _ = run(cc, ROOT, logs / "native-build.log")
        if rc:
            raise RuntimeError("native test did not compile")
        rc, _ = run([str(native)], ROOT, logs / "native.log")
        if rc:
            raise RuntimeError("native test failed")
        status.append("PASS native dispatcher/VMA checks (recorded process dependencies)")
        print(status[-1], flush=True)

        tree = work / "tree"
        shutil.copytree(ROOT, tree, ignore=shutil.ignore_patterns("obj", "bin", ".git", "__pycache__", "docs"))
        rc, output = run(["make", "-j2"], tree, logs / "build.log")
        if rc:
            missing = set(re.findall(r"undefined reference to [`']([^'`]+)'", output))
            expected = {"do_exit", "do_wait", "do_yield", "do_kill"}
            if not missing or missing - expected or re.search(r"\berror:", output):
                raise RuntimeError("production build failed for an unexpected reason")
            blocked = True
            status.append("BLOCKED production link: " + ", ".join(sorted(missing)))
        else:
            status.append("PASS production build")
        print(status[-1], flush=True)
        rc, _ = run(["python3", "tools/inject.py", str(tree)], tree, logs / "inject.log")
        if rc:
            raise RuntimeError("existing lab5 test injection failed")
        if blocked:
            shutil.copyfile(ROOT / "tools/module1_fixture.c", tree / "kern/test/module1_fixture.c")
        label = "isolated fixture" if blocked else "production integration"
        for prog in ("hello", "exit", "badarg", "pgdir", "exectest", "syscalltest"):
            rc, _ = run(["make", "-j2", "build-" + prog], tree, logs / f"build-{prog}.log")
            if rc:
                raise RuntimeError("acceptance image did not build: " + prog)
            rc, output = run(qemu_args(qemu), tree, logs / f"qemu-{prog}.log", timeout=15)
            injected = all(f"[Test {name}] PASS" in output for name in
                           ("Process Create", "Syscall", "Process Control"))
            if blocked and prog in ("exit", "badarg"):
                ok = (rc == 0 and injected and "user panic at" in output and
                      "pid > 0" in output and "do_exit(-10)" in output)
                if ok:
                    status.append(f"BLOCKED {prog}: real copy_mm returns -E_UNIMP for user fork ({label})")
                else:
                    failed = True
                    status.append(f"FAIL {prog}: unexpected result ({label})")
            else:
                marker = "exec replacement pass." if prog == "exectest" else f"{prog} pass."
                # The production init thread idles after printing completion;
                # a timeout is expected only if that completion is present.
                stopped = rc == 0 if blocked else rc in (0, 124)
                ok = stopped and injected and marker in output and "user panic at" not in output
                if blocked:
                    ok = ok and "do_exit(0)" in output
                else:
                    ok = ok and "init check memory pass." in output
                if prog == "pgdir":
                    ok = ok and "r-xu" in output and "rw-u" in output
                failed = failed or not ok
                status.append(f"{'PASS' if ok else 'FAIL'} {prog} ({label})")
            print(status[-1], flush=True)
        if not args.skip_gdb:
            ok = gdb_tests(tree, logs, prefix, qemu)
            status.append(f"{'PASS' if ok else 'FAIL'} two GDB sessions ({label})")
            failed = failed or not ok
        if blocked:
            status.append("NOT VERIFIED: real wait status copy/reaping, successful user fork, kill and scheduler lifecycle")
        if args.keep:
            status.append("Temporary integration tree: " + str(tree))
    except (OSError, subprocess.SubprocessError, RuntimeError) as exc:
        status.append("FAIL " + str(exc))
        print(status[-1], flush=True)
        failed = True
    finally:
        code = 1 if failed else (2 if blocked else 0)
        status.append(f"Acceptance exit status: {code}")
        (logs / "summary.txt").write_text("\n".join(status) + "\n")
        if not args.keep:
            shutil.rmtree(work)
    return code


if __name__ == "__main__":
    raise SystemExit(main())
