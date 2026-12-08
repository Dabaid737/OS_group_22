set pagination off
set confirm off
set remotetimeout 8
set architecture riscv:rv64
file bin/kernel
target remote 127.0.0.1:47475
break *exception_handler if cow_hardware && ((struct trapframe *)$a0)->cause == 15
continue
set $frame = (struct trapframe *)$a0
set $fault_pc = $frame->epc
set $old_pte = *cow_test_ptep
set $old_free = free_area.nr_free
printf "BEFORE store fault: cause=%lu tval=%#lx epc=%#lx pte=%#lx ref=%d free=%u\n", $frame->cause,$frame->tval,$frame->epc,*cow_test_ptep,cow_source_page->ref,free_area.nr_free
if !($frame->epc == 0x800000 && $frame->tval == 0x200040 && ($frame->status & 0x100) == 0)
echo ASSERT FAILED: $frame->epc == 0x800000 && $frame->tval == 0x200040 && ($frame->status & 0x100) == 0\n
quit 1
end
if !(($old_pte & 0x117) == 0x113 && cow_source_page->ref == 2)
echo ASSERT FAILED: ($old_pte & 0x117) == 0x113 && cow_source_page->ref == 2\n
quit 1
end
tbreak cow_resolve
continue
finish
finish
printf "AFTER store fault: epc=%#lx pte=%#lx old_ref=%d free=%u\n", $frame->epc,*cow_test_ptep,cow_source_page->ref,free_area.nr_free
if !($frame->epc == $fault_pc && (*cow_test_ptep & 0x1d7) == 0xd7)
echo ASSERT FAILED: $frame->epc == $fault_pc && (*cow_test_ptep & 0x1d7) == 0xd7\n
quit 1
end
if !((*cow_test_ptep >> 10) != ($old_pte >> 10) && cow_source_page->ref == 1)
echo ASSERT FAILED: (*cow_test_ptep >> 10) != ($old_pte >> 10) && cow_source_page->ref == 1\n
quit 1
end
if !(free_area.nr_free + 1 == $old_free)
echo ASSERT FAILED: free_area.nr_free + 1 == $old_free\n
quit 1
end
echo PASS hardware fault GDB: original epc, private PPN, flags, refs, free count\n
detach
quit
