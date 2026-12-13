#include <defs.h>
#include <clock.h>
#include <assert.h>
#include <proc.h>
#include <stdio.h>
#include <sync.h>
struct priority_test_job {
    int id;
    uint32_t priority;
    size_t burst;
    size_t start;
    size_t finish;
};

static int priority_test_worker(void *arg)
{
    struct priority_test_job *job = arg;
    size_t now = ticks;

    job->start = now;

    /* 忙等期间由时钟中断推进 ticks，无符号差值可处理计数器回绕。 */
    while (now - job->start < job->burst) {
        now = ticks;
    }

    job->finish = now;
    return 0;
}
void static_priority_run_demo(void)
{
    struct priority_test_job jobs[] = {
        { .id = 0, .priority = 3, .burst = 8 },
        { .id = 1, .priority = 1, .burst = 2 },
        { .id = 2, .priority = 3, .burst = 5 },
    };
    int pids[sizeof(jobs) / sizeof(jobs[0])];
    const size_t job_count = sizeof(jobs) / sizeof(jobs[0]);
    size_t total_wait = 0;
    size_t total_turnaround = 0;
    size_t ready;
    bool intr_flag;

    /* 关闭本地中断，确保三个线程在首次调度前均已入队并设置优先级。 */
    local_intr_save(intr_flag);
    for (size_t i = 0; i < job_count; i++) {
        pids[i] = kernel_thread(priority_test_worker, &jobs[i], 0);
        assert(pids[i] > 0);

        struct proc_struct *child = find_proc(pids[i]);
        assert(child != NULL);
        child->lab6_priority = jobs[i].priority;
    }
    ready = ticks;
    local_intr_restore(intr_flag);

    for (size_t i = 0; i < job_count; i++) {
        int ret = do_wait(pids[i], NULL);
        assert(ret == 0);
    }

    /* 用相对节拍验证 0 完成后 2 才开始，2 完成后 1 才开始。 */
    assert(jobs[0].finish - ready <= jobs[2].start - ready);
    assert(jobs[2].finish - ready <= jobs[1].start - ready);

    for (size_t i = 0; i < job_count; i++) {
        size_t wait = jobs[i].start - ready;
        size_t turnaround = jobs[i].finish - ready;

        assert(turnaround >= wait && turnaround - wait >= jobs[i].burst);
        total_wait += wait;
        total_turnaround += turnaround;

        cprintf("job %d: priority=%u, wait=%lu ticks, turnaround=%lu ticks\n",
                jobs[i].id, (unsigned int)jobs[i].priority,
                (unsigned long)wait, (unsigned long)turnaround);
    }

    /* 用分数显示平均值，保留精度并避免浮点运算。 */
    cprintf("average wait=%lu/%lu ticks, average turnaround=%lu/%lu ticks\n",
            (unsigned long)total_wait, (unsigned long)job_count,
            (unsigned long)total_turnaround, (unsigned long)job_count);
}