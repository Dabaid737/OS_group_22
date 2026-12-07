/* ISOLATED ACCEPTANCE ONLY. check_module1.py copies this file to kern/test
 * in a temporary tree. It must never supply production process management.
 * These four dependencies are absent in the supplied module-1 workspace. */
#include <proc.h>
#include <error.h>
#include <sched.h>
#include <sbi.h>
#include <stdio.h>
#include <assert.h>

int
do_exit(int code)
{
    cprintf("[module1 fixture] do_exit(%d), shutdown without reaping\n", code);
    sbi_shutdown();
    panic("fixture shutdown returned");
}

int
do_wait(int pid, int *store)
{
    if (pid < 0 || current != initproc) {
        return -E_BAD_PROC;
    }
    /* Let the real user_main/loader run. This fixture never collects a child
     * or copies an exit status; those are module-4 acceptance dependencies. */
    current->state = PROC_SLEEPING;
    current->wait_state = WT_CHILD;
    schedule();
    panic("fixture init waiter resumed unexpectedly");
}

int
do_yield(void)
{
    current->need_resched = 1;
    return 0;
}

int
do_kill(int pid)
{
    return pid <= 0 ? -E_INVAL : -E_BAD_PROC;
}
