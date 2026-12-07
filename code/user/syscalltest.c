#include <defs.h>
#include <error.h>
#include <stdio.h>
#include <syscall.h>
#include <ulib.h>
#include <unistd.h>

/* Test raw register-width IDs that the public int-returning wrappers do not
 * expose. Also inspect the full error register before converting it to int. */
static intptr_t
raw_syscall(uintptr_t number)
{
    register uintptr_t a0 asm("a0") = number;
    register uintptr_t a1 asm("a1") = 0;
    register uintptr_t a2 asm("a2") = 0;
    register uintptr_t a3 asm("a3") = 0;
    register uintptr_t a4 asm("a4") = 0;
    register uintptr_t a5 asm("a5") = 0;
    asm volatile ("ecall"
                  : "+r"(a0), "+r"(a1), "+r"(a2), "+r"(a3),
                    "+r"(a4), "+r"(a5) : : "memory");
    return (intptr_t)a0;
}

int
main(void)
{
    int pid = sys_getpid();
    assert(pid > 0);
    assert(raw_syscall(0) == -E_INVAL);
    assert(raw_syscall(SYS_clone) == -E_INVAL);
    assert(raw_syscall(SYS_pgdir + 1) == -E_INVAL);
    assert(raw_syscall((uintptr_t)-1) == -E_INVAL);
    assert(raw_syscall(((uintptr_t)1 << 32) | SYS_getpid) == -E_INVAL);

    assert(sys_wait(-1, NULL) == -E_BAD_PROC);
    assert(sys_wait(0, (int *)0xC0000000) == -E_INVAL);
    assert(sys_wait(0, (int *)((uintptr_t)-2)) == -E_INVAL);
    assert(sys_wait(0, (int *)0x00800000) == -E_INVAL); /* read-only text */
    assert(sys_wait(0, (int *)0x7ff00000) == -E_INVAL); /* stack guard */
    assert(sys_wait(0, (int *)(0x80000000UL - 2)) == -E_INVAL);

    static const char name[] = "invalid";
    assert(sys_exec(NULL, 1, (unsigned char *)name, sizeof(name)) == -E_INVAL);
    assert(sys_exec(name, 0, (unsigned char *)name, sizeof(name)) == -E_INVAL);
    assert(sys_exec(name, sizeof(name), (unsigned char *)((uintptr_t)-8), 16)
           == -E_INVAL);
    assert(sys_exec(name, sizeof(name), (unsigned char *)name,
                    ((size_t)1 << 32) + 16) == -E_INVAL);
    assert(sys_exec(name, sizeof(name), (unsigned char *)name, sizeof(name))
           == -E_INVAL_ELF);
    assert(sys_getpid() == pid); /* failed exec retained the old address space */
    assert(sys_yield() == 0);
    assert(sys_kill(-1) == -E_INVAL);
    assert(sys_putc('#') == 0);
    cprintf("\nsyscalltest pass.\n");
    return 0;
}
