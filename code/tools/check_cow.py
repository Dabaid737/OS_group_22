#!/usr/bin/env python3
"""Member-A acceptance on real RISC-V PTEs/PMM, in an isolated kernel.

No process implementation or fork code is supplied to the production tree.
Exit 0 means these A checks passed, not full fork/wait lifecycle acceptance.
"""
import argparse
import datetime
import hashlib
import os
from pathlib import Path
import shutil
import socket
import subprocess
import tempfile
import time
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ["kern/trap/trap.c", "kern/mm/vmm.c", "kern/mm/vmm.h",
           "kern/mm/pmm.c", "kern/mm/pmm.h", "kern/mm/mmu.h",
           "kern/syscall/syscall.c", "tools/test_cow.c", "tools/check_cow.py"]


def check(expression):
    return f"if !({expression})\necho ASSERT FAILED: {expression}\\n\nquit 1\nend\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--logs", type=Path, default=ROOT / "docs/cow")
    parser.add_argument("--keep", action="store_true")
    args = parser.parse_args()
    logs = args.logs.resolve()
    logs.mkdir(parents=True, exist_ok=True)
    temporary = Path(tempfile.mkdtemp(prefix="lab5-cow-"))
    tree = temporary / "tree"
    prefix = os.environ.get("GCCPREFIX", "riscv64-unknown-elf-")
    qemu = os.environ.get("QEMU", "qemu-system-riscv64")
    status = []
    vm = None
    try:
        environment = ["Acceptance time: " + datetime.datetime.now(ZoneInfo("Asia/Shanghai")).isoformat(),
                       "Source: " + str(ROOT)]
        for command in ([prefix + "gcc", "--version"], [prefix + "gdb", "--version"],
                        [qemu, "--version"]):
            environment.append(subprocess.check_output(command, text=True).splitlines()[0])
        (logs / "environment.txt").write_text("\n".join(environment) + "\n")
        (logs / "sources.sha256").write_text("".join(
            hashlib.sha256((ROOT / p).read_bytes()).hexdigest() + "  " + p + "\n" for p in SOURCES))
        shutil.copytree(ROOT, tree, ignore=shutil.ignore_patterns(
            "bin", "obj", "docs", ".git", "__pycache__"))
        (tree / "kern/test").mkdir(exist_ok=True)
        shutil.copyfile(ROOT / "tools/test_cow.c", tree / "kern/test/test_cow.c")
        makefile = tree / "Makefile"
        contents = makefile.read_text()
        marker = "$(call add_files_cc,$(call listf_cc,$(KSRCDIR)),kernel,$(KCFLAGS))"
        if marker not in contents:
            raise RuntimeError("kernel Makefile injection point missing")
        makefile.write_text(contents.replace(marker, "KSRCDIR += kern/test\n" + marker, 1))
        init = tree / "kern/init/init.c"
        contents = init.read_text()
        marker = "    vmm_init();"
        if marker not in contents:
            raise RuntimeError("kernel init injection point missing")
        init.write_text(contents.replace(marker, "    extern void cow_check(void);\n" + marker, 1)
                        .replace("    proc_init();", "    cow_check();\n    proc_init();", 1))
        build = subprocess.run(["make", "-j2", "LDFLAGS+=--wrap=page_insert --wrap=schedule"],
                               cwd=tree, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               text=True, timeout=60)
        (logs / "build.log").write_text(build.stdout + f"\nexit status: {build.returncode}\n")
        if build.returncode:
            raise RuntimeError("isolated COW kernel build failed (see build.log)")
        with socket.socket() as sock:
            sock.bind(("127.0.0.1", 0))
            port = sock.getsockname()[1]
        script = (
            "set pagination off\nset confirm off\nset remotetimeout 8\n"
            "set architecture riscv:rv64\nfile bin/kernel\n"
            f"target remote 127.0.0.1:{port}\n"
            "break *exception_handler if cow_hardware && ((struct trapframe *)$a0)->cause == 15\ncontinue\n"
            "set $frame = (struct trapframe *)$a0\nset $fault_pc = $frame->epc\nset $old_pte = *cow_test_ptep\n"
            "set $old_free = free_area.nr_free\n"
            'printf "BEFORE store fault: cause=%lu tval=%#lx epc=%#lx pte=%#lx ref=%d free=%u\\n", '
            '$frame->cause,$frame->tval,$frame->epc,*cow_test_ptep,cow_source_page->ref,free_area.nr_free\n'
            + check("$frame->epc == 0x800000 && $frame->tval == 0x200040 && ($frame->status & 0x100) == 0")
            + check("($old_pte & 0x117) == 0x113 && cow_source_page->ref == 2")
            # GCC can label the handler entry as an inlined trap_in_kernel
            # frame. Stop inside the out-of-line resolver before finishing.
            + "tbreak cow_resolve\ncontinue\nfinish\nfinish\n"
            + 'printf "AFTER store fault: epc=%#lx pte=%#lx old_ref=%d free=%u\\n", '
              '$frame->epc,*cow_test_ptep,cow_source_page->ref,free_area.nr_free\n'
            + check("$frame->epc == $fault_pc && (*cow_test_ptep & 0x1d7) == 0xd7")
            + check("(*cow_test_ptep >> 10) != ($old_pte >> 10) && cow_source_page->ref == 1")
            + check("free_area.nr_free + 1 == $old_free")
            + 'echo PASS hardware fault GDB: original epc, private PPN, flags, refs, free count\\n\n'
            + "detach\nquit\n"
        )
        (logs / "gdb.gdb").write_text(script)
        with (logs / "qemu.log").open("w") as output:
            vm = subprocess.Popen([qemu, "-machine", "virt", "-nographic", "-bios", "default",
                                   "-device", "loader,file=bin/ucore.img,addr=0x80200000",
                                   "-monitor", "none", "-no-reboot", "-S",
                                   "-gdb", f"tcp:127.0.0.1:{port}"],
                                  cwd=tree, stdout=output, stderr=subprocess.STDOUT)
            time.sleep(0.2)
            debugger = subprocess.run([prefix + "gdb", "-q", "-nx", "-batch", "-x", str(logs / "gdb.gdb")],
                                      cwd=tree, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                      text=True, timeout=30)
            (logs / "gdb.log").write_text(debugger.stdout + f"\nexit status: {debugger.returncode}\n")
            if debugger.returncode or "PASS hardware fault GDB" not in debugger.stdout:
                raise RuntimeError("hardware fault GDB check failed (see gdb.log/qemu.log)")
            if vm.wait(timeout=10) != 0:
                raise RuntimeError("QEMU exited unsuccessfully")
        output = (logs / "qemu.log").read_text()
        status += [line for line in output.splitlines() if line.startswith("[COW]")]
        if "PASS all A checks" not in output or "panic at" in output:
            raise RuntimeError("COW checks did not complete (see qemu.log)")
        status.append("PASS GDB: real user store faults at 0x800000 and retries that instruction")
        status.append("NOT VERIFIED: member-C fork/CLONE_VM and real exit/wait/reaping remain production dependencies")
        code = 0
    except (OSError, subprocess.SubprocessError, RuntimeError) as exc:
        status.append("FAIL " + str(exc))
        code = 1
    finally:
        if vm is not None and vm.poll() is None:
            vm.kill()
            vm.wait(timeout=5)
        if args.keep:
            status.append("Temporary integration tree: " + str(tree))
        else:
            shutil.rmtree(temporary)
        (logs / "summary.txt").write_text("\n".join(status) + "\n")
    print("\n".join(status))
    return code


if __name__ == "__main__":
    raise SystemExit(main())
