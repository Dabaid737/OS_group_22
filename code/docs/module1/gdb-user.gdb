set pagination off
set confirm off
set breakpoint always-inserted on
set architecture riscv:rv64
file bin/kernel
target remote 127.0.0.1:44669
add-symbol-file obj/__user_syscalltest.out 0x800020
tbreak forkrets if (((struct trapframe *)$a0)->status & 0x100) == 0
continue
set $pid = current->pid
tbreak *0x800150
continue
set $usp = $sp
printf "USER ecall: pc=%#lx a0=%#lx a1=%#lx a2=%#lx a3=%#lx a4=%#lx a5=%#lx sp=%#lx\n", $pc,$a0,$a1,$a2,$a3,$a4,$a5,$sp
if !($a0 == 18 && $a1 == 0 && $a2 == 0 && $a3 == 0 && $a4 == 0 && $a5 == 0)
echo ASSERT FAILED: $a0 == 18 && $a1 == 0 && $a2 == 0 && $a3 == 0 && $a4 == 0 && $a5 == 0\n
quit 1
end
tbreak *0x800154
continue
printf "USER returned: pc=%#lx a0=%#lx sp=%#lx\n", $pc,$a0,$sp
if !($a0 == $pid && $pc == 0x800154 && $sp == $usp)
echo ASSERT FAILED: $a0 == $pid && $pc == 0x800154 && $sp == $usp\n
quit 1
end
tbreak *0x8000fa
continue
set $usp = $sp
printf "USER wait(-1,NULL): a0=%#lx a1=%#lx a2=%#lx a3=%#lx a4=%#lx a5=%#lx sp=%#lx\n", $a0,$a1,$a2,$a3,$a4,$a5,$sp
if !($a0 == 3 && (long)$a1 == -1 && $a2 == 0 && $a3 == 0 && $a4 == 0 && $a5 == 0)
echo ASSERT FAILED: $a0 == 3 && (long)$a1 == -1 && $a2 == 0 && $a3 == 0 && $a4 == 0 && $a5 == 0\n
quit 1
end
tbreak *0x8000fe
continue
printf "USER wait(-1,NULL) result: a0=%#lx sp=%#lx\n", $a0,$sp
if !((long)$a0 == -2 && $sp == $usp)
echo ASSERT FAILED: (long)$a0 == -2 && $sp == $usp\n
quit 1
end
tbreak *0x8000fa
continue
set $usp = $sp
printf "USER wait(0,bad_pointer): a0=%#lx a1=%#lx a2=%#lx a3=%#lx a4=%#lx a5=%#lx sp=%#lx\n", $a0,$a1,$a2,$a3,$a4,$a5,$sp
if !($a0 == 3 && $a1 == 0 && $a2 == 0xc0000000 && $a3 == 0 && $a4 == 0 && $a5 == 0)
echo ASSERT FAILED: $a0 == 3 && $a1 == 0 && $a2 == 0xc0000000 && $a3 == 0 && $a4 == 0 && $a5 == 0\n
quit 1
end
tbreak *0x8000fe
continue
printf "USER wait(0,bad_pointer) result: a0=%#lx sp=%#lx\n", $a0,$sp
if !((long)$a0 == -3 && $sp == $usp)
echo ASSERT FAILED: (long)$a0 == -3 && $sp == $usp\n
quit 1
end
tbreak *0x800114 if (long)$a3 == -8
continue
set $usp = $sp
printf "USER exec(high_pointer): a0=%#lx a1=%#lx a2=%#lx a3=%#lx a4=%#lx a5=%#lx sp=%#lx\n", $a0,$a1,$a2,$a3,$a4,$a5,$sp
if !($a0 == 4 && $a1 >= 0x200000 && $a1 < 0x80000000 && $a2 == 8 && (long)$a3 == -8 && $a4 == 16 && $a5 == 0)
echo ASSERT FAILED: $a0 == 4 && $a1 >= 0x200000 && $a1 < 0x80000000 && $a2 == 8 && (long)$a3 == -8 && $a4 == 16 && $a5 == 0\n
quit 1
end
tbreak *0x800118
continue
printf "USER exec(high_pointer) result: a0=%#lx sp=%#lx\n", $a0,$sp
if !((long)$a0 == -3 && $sp == $usp)
echo ASSERT FAILED: (long)$a0 == -3 && $sp == $usp\n
quit 1
end
echo PASS user GDB\n
detach
quit
