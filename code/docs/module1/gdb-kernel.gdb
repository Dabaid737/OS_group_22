set pagination off
set confirm off
set breakpoint always-inserted on
set architecture riscv:rv64
file bin/kernel
target remote 127.0.0.1:46775
tbreak forkrets
continue
set $frame = (struct trapframe *)$a0
printf "KERNEL first frame: tf=%#lx saved_status=%#lx saved_sp=%#lx epc=%#lx\n", $frame,$frame->status,$frame->gpr.sp,$frame->epc
if !(($frame->status & 0x100) != 0)
echo ASSERT FAILED: ($frame->status & 0x100) != 0\n
quit 1
end
tbreak *0xffffffffc0200f34
continue
printf "KERNEL sret: sp=%#lx sstatus=%#lx sepc=%#lx sscratch=%#lx\n", $sp,$sstatus,$sepc,$sscratch
if !($sscratch == 0 && ($sstatus & 0x100) != 0 && ($sstatus & 2) == 0 && $sp == $frame->gpr.sp)
echo ASSERT FAILED: $sscratch == 0 && ($sstatus & 0x100) != 0 && ($sstatus & 2) == 0 && $sp == $frame->gpr.sp\n
quit 1
end
tbreak forkrets if (((struct trapframe *)$a0)->status & 0x100) == 0
continue
set $frame = (struct trapframe *)$a0
printf "USER first frame: tf=%#lx saved_status=%#lx saved_sp=%#lx entry=%#lx\n", $frame,$frame->status,$frame->gpr.sp,$frame->epc
if !((unsigned long)$frame + 288 == current->kstack + 8192 && $frame->gpr.sp == 0x80000000)
echo ASSERT FAILED: (unsigned long)$frame + 288 == current->kstack + 8192 && $frame->gpr.sp == 0x80000000\n
quit 1
end
tbreak *0xffffffffc0200f34
continue
printf "USER first sret: sp=%#lx sstatus=%#lx sepc=%#lx sscratch=%#lx\n", $sp,$sstatus,$sepc,$sscratch
if !($sscratch == current->kstack + 8192 && ($sstatus & 0x102) == 0 && $sp == 0x80000000 && $sepc == $frame->epc)
echo ASSERT FAILED: $sscratch == current->kstack + 8192 && ($sstatus & 0x102) == 0 && $sp == 0x80000000 && $sepc == $frame->epc\n
quit 1
end
set $entry = $frame->epc
tbreak exception_handler
stepi
if !($pc == $entry && $sp == 0x80000000)
echo ASSERT FAILED: $pc == $entry && $sp == 0x80000000\n
quit 1
end
continue
set $frame = current->tf
set $old_epc = $frame->epc
printf "KERNEL ecall: tf=%#lx cause=%#lx epc=%#lx saved_a0=%#lx a1=%#lx a2=%#lx a3=%#lx a4=%#lx a5=%#lx saved_sp=%#lx sp=%#lx sstatus=%#lx sscratch=%#lx\n", $frame,$frame->cause,$frame->epc,$frame->gpr.a0,$frame->gpr.a1,$frame->gpr.a2,$frame->gpr.a3,$frame->gpr.a4,$frame->gpr.a5,$frame->gpr.sp,$sp,$sstatus,$sscratch
if !($frame->cause == 8 && $frame->gpr.a0 == 18 && $old_epc == 0x800150 && $sscratch == 0 && ($sstatus & 2) == 0)
echo ASSERT FAILED: $frame->cause == 8 && $frame->gpr.a0 == 18 && $old_epc == 0x800150 && $sscratch == 0 && ($sstatus & 2) == 0\n
quit 1
end
tbreak syscall
continue
printf "KERNEL dispatch: epc=%#lx saved_a0=%#lx\n", $frame->epc,$frame->gpr.a0
if !($frame->epc == $old_epc + 4)
echo ASSERT FAILED: $frame->epc == $old_epc + 4\n
quit 1
end
finish
printf "KERNEL result: saved_a0=%#lx epc=%#lx\n", $frame->gpr.a0,$frame->epc
if !($frame->gpr.a0 == current->pid && $frame->epc == $old_epc + 4)
echo ASSERT FAILED: $frame->gpr.a0 == current->pid && $frame->epc == $old_epc + 4\n
quit 1
end
tbreak *0xffffffffc0200f34
continue
printf "KERNEL syscall sret: a0=%#lx sepc=%#lx sstatus=%#lx sscratch=%#lx sp=%#lx\n", $a0,$sepc,$sstatus,$sscratch,$sp
if !($a0 == current->pid && $sepc == $old_epc + 4 && ($sstatus & 0x102) == 0 && $sscratch == current->kstack + 8192 && $sp == $frame->gpr.sp)
echo ASSERT FAILED: $a0 == current->pid && $sepc == $old_epc + 4 && ($sstatus & 0x102) == 0 && $sscratch == current->kstack + 8192 && $sp == $frame->gpr.sp\n
quit 1
end
set $saved_usp = $frame->gpr.sp
thbreak syscall if current->tf->gpr.a0 == 0x100000012
stepi
if !($pc == $old_epc + 4 && $sp == $saved_usp)
echo ASSERT FAILED: $pc == $old_epc + 4 && $sp == $saved_usp\n
quit 1
end
continue
set $frame = current->tf
set $high_epc = $frame->epc
printf "KERNEL high ID: saved_a0=%#lx epc=%#lx cause=%#lx\n", $frame->gpr.a0,$frame->epc,$frame->cause
if !($frame->gpr.a0 == 0x100000012 && $frame->cause == 8)
echo ASSERT FAILED: $frame->gpr.a0 == 0x100000012 && $frame->cause == 8\n
quit 1
end
finish
if !((long)$frame->gpr.a0 == -3 && $frame->epc == $high_epc)
echo ASSERT FAILED: (long)$frame->gpr.a0 == -3 && $frame->epc == $high_epc\n
quit 1
end
tbreak *0xffffffffc0200f34
continue
printf "KERNEL high ID sret: a0=%#lx sepc=%#lx sstatus=%#lx sscratch=%#lx sp=%#lx\n", $a0,$sepc,$sstatus,$sscratch,$sp
if !((long)$a0 == -3 && $sepc == $high_epc && ($sstatus & 0x102) == 0 && $sscratch == current->kstack + 8192 && $sp == $frame->gpr.sp)
echo ASSERT FAILED: (long)$a0 == -3 && $sepc == $high_epc && ($sstatus & 0x102) == 0 && $sscratch == current->kstack + 8192 && $sp == $frame->gpr.sp\n
quit 1
end
echo PASS kernel GDB\n
detach
quit
