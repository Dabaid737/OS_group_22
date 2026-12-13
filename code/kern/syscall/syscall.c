#include <unistd.h>
#include <proc.h>
#include <syscall.h>
#include <trap.h>
#include <stdio.h>
#include <pmm.h>
#include <assert.h>
#include <vmm.h>
#include <error.h>
#include <clock.h>
//lab5 function1 YOUR CODE
/* VMA permissions alone do not guarantee a resident user mapping. No syscall
 * in this module faults in pages on behalf of an untrusted buffer. */
static bool
syscall_user_buffer(uintptr_t start, size_t len, bool write)
{
    struct mm_struct *mm = current->mm;
    if (len == 0 || len > (uintptr_t)-1 - start ||
        mm == NULL || mm->pgdir == NULL ||
        !user_mem_check(mm, start, len, write)) {
        return 0;
    }

    uintptr_t end = start + len;
    pte_t required = PTE_V | PTE_U | PTE_R;
    for (uintptr_t va = ROUNDDOWN(start, PGSIZE); va < end; va += PGSIZE) {
        pte_t *ptep = get_pte(mm->pgdir, va, 0);
        if (ptep == NULL || (*ptep & required) != required) {
            return 0;
        }
        /* The actual writer prepares COW pages through copy_to_user. Merely
         * checking a wait buffer must neither split pages nor reject COW. */
        if (write && (*ptep & (PTE_W | PTE_COW)) != PTE_W &&
            (*ptep & (PTE_W | PTE_COW)) != PTE_COW) {
            return 0;
        }
    }
    return 1;
}

static int
sys_exit(uint64_t arg[])
{
    return do_exit((int)arg[0]);
}

static int
sys_fork(uint64_t arg[])
{
    struct trapframe *tf = current->tf;
    return do_fork(0, tf->gpr.sp, tf);
}

static int
sys_wait(uint64_t arg[])
{
    int *store = (int *)(uintptr_t)arg[1];
    if (store != NULL &&
        !syscall_user_buffer((uintptr_t)store, sizeof(*store), 1)) {
        return -E_INVAL;
    }
    /* do_wait owns sleeping/reaping and must use copy_to_user for code_store.
     * Keep its user-pointer contract (also used by the process module). */
    return do_wait((int)arg[0], store);
}

static int
sys_exec(uint64_t arg[])
{
    if (!syscall_user_buffer((uintptr_t)arg[0], (size_t)arg[1], 0) ||
        !syscall_user_buffer((uintptr_t)arg[2], (size_t)arg[3], 0)) {
        return -E_INVAL;
    }
    return do_execve((const char *)(uintptr_t)arg[0], (size_t)arg[1],
                     (unsigned char *)(uintptr_t)arg[2], (size_t)arg[3]);
}

static int
sys_yield(uint64_t arg[])
{
    return do_yield();
}

static int
sys_kill(uint64_t arg[])
{
    return do_kill((int)arg[0]);
}

static int
sys_getpid(uint64_t arg[])
{
    return current->pid;
}

static int
sys_putc(uint64_t arg[])
{
    cputchar((int)arg[0]);
    return 0;
}

static int
sys_pgdir(uint64_t arg[])
{
    struct mm_struct *mm = current->mm;
    if (mm == NULL || mm->pgdir == NULL) {
        return -E_INVAL;
    }

    cprintf("user page table (pid %d):\n", current->pid);
    /* Walk actual mappings rather than reporting VMA flags as PTE flags.
     * get_pte is the existing Sv39, 4 KiB user-page walker. */
    for (uintptr_t va = USERBASE; va < USERTOP; ) {
        pte_t *ptep = get_pte(mm->pgdir, va, 0);
        if (ptep == NULL) {
            va = ROUNDUP(va + 1, PTSIZE);
            continue;
        }
        pte_t pte = *ptep;
        if ((pte & (PTE_V | PTE_U)) == (PTE_V | PTE_U) &&
            (pte & (PTE_R | PTE_X)) != 0 &&
            (!(pte & PTE_W) || (pte & PTE_R))) {
            cprintf("  [0x%016llx, 0x%016llx) -> 0x%016llx %c%c%c%c\n",
                    (unsigned long long)va,
                    (unsigned long long)(va + PGSIZE),
                    (unsigned long long)PTE_ADDR(pte),
                    pte & PTE_R ? 'r' : '-', pte & PTE_W ? 'w' : '-',
                    pte & PTE_X ? 'x' : '-', 'u');
        }
        va += PGSIZE;
    }
    return 0;
}

static int sys_gettime(uint64_t arg[])
{
    return (int)(ticks * 10);
}

static int sys_lab6_set_priority(uint64_t arg[])
{
    lab6_set_priority((uint32_t)arg[0]);
    return 0;
}

static int (*const syscalls[])(uint64_t arg[]) = {
    [SYS_exit]              sys_exit,
    [SYS_fork]              sys_fork,
    [SYS_wait]              sys_wait,
    [SYS_exec]              sys_exec,
    [SYS_yield]             sys_yield,
    [SYS_kill]              sys_kill,
    [SYS_getpid]            sys_getpid,
    [SYS_putc]              sys_putc,
    [SYS_pgdir]             sys_pgdir,
    [SYS_gettime] = sys_gettime,
    [SYS_lab6_set_priority] = sys_lab6_set_priority,
};

#define NUM_SYSCALLS        ((sizeof(syscalls)) / (sizeof(syscalls[0])))

void
syscall(void)
{
    assert(current != NULL && current->tf != NULL);
    static_assert(sizeof(struct trapframe) == 36 * sizeof(uintptr_t));
    static_assert(offsetof(struct trapframe, status) == 32 * sizeof(uintptr_t));
    static_assert(offsetof(struct trapframe, epc) == 33 * sizeof(uintptr_t));

    struct trapframe *tf = current->tf;
    uint64_t num = tf->gpr.a0;
    uint64_t arg[5] = {
        tf->gpr.a1, tf->gpr.a2, tf->gpr.a3, tf->gpr.a4, tf->gpr.a5,
    };
    int ret = -E_INVAL;
    if (num < NUM_SYSCALLS && syscalls[num] != NULL) {
        ret = syscalls[num](arg);
    }
    /* Sign-extend errors to XLEN; exec may have replaced this same frame. */
    tf->gpr.a0 = (uintptr_t)(intptr_t)ret;
}

