#if defined(LAB6_FIFO) || defined(LAB6_LCFS)
#include <assert.h>
#include <clock.h>
#include <default_sched.h>
#include <proc.h>
#include <stdio.h>
#include <sync.h>

enum { JOB_COUNT = 3 };

struct demo_job {
    int id;
    unsigned int burst;
    size_t start, finish;
};

/* 两组实验串行运行，只有实际开始运行的 worker 在这里登记。 */
static int start_order[JOB_COUNT];
static int started;

static void check_queue(const struct sched_class *policy)
{
    struct run_queue rq;
    struct proc_struct proc = { .time_slice = 1 };
    list_init(&proc.run_link);
    policy->init(&rq);
    assert(policy->pick_next(&rq) == NULL);
    policy->enqueue(&rq, &proc);
    assert(policy->pick_next(&rq) == &proc);
    assert(proc.rq == &rq && rq.proc_num == 1);
    policy->dequeue(&rq, &proc);
    assert(proc.rq == NULL && list_empty(&proc.run_link));
    assert(rq.proc_num == 0 && policy->pick_next(&rq) == NULL);

    for (int i = 0; i < 3; i++) {
        policy->proc_tick(&rq, &proc);
        assert(proc.time_slice == 1 && proc.need_resched == 0);
    }
    proc.need_resched = 1;
    policy->proc_tick(&rq, &proc);
    assert(proc.time_slice == 1 && proc.need_resched == 1);
    cprintf("[%s] queue and tick checks passed\n", policy->name);
}

static int run_job(void *arg)
{
    struct demo_job *job = arg;
    job->start = ticks;
    assert(started < JOB_COUNT);
    start_order[started++] = job->id;
    do {
        job->finish = ticks;
    } while (job->finish - job->start < job->burst);
    return 0;
}

static void run_workload(const struct sched_class *policy,
                         const unsigned int bursts[JOB_COUNT])
{
    struct demo_job jobs[JOB_COUNT];
    int pids[JOB_COUNT];
    bool intr_flag;

    started = 0;
    local_intr_save(intr_flag);
    for (int i = 0; i < JOB_COUNT; i++) {
        jobs[i].id = i + 1;
        jobs[i].burst = bursts[i];
        pids[i] = kernel_thread(run_job, &jobs[i], 0);
        assert(pids[i] > 0);
    }
    size_t ready = ticks;
    local_intr_restore(intr_flag);

    for (int i = 0; i < JOB_COUNT; i++) {
        assert(do_wait(pids[i], NULL) == 0);
    }
    assert(started == JOB_COUNT);
    cprintf("[%s] bursts=(%u,%u,%u) start order: J%d -> J%d -> J%d\n",
            policy->name, bursts[0], bursts[1], bursts[2],
            start_order[0], start_order[1], start_order[2]);

    size_t total_wait = 0, total_turnaround = 0, previous_finish = 0;
    for (int i = 0; i < JOB_COUNT; i++) {
        int expected = policy == &fifo_sched_class ? i + 1 : JOB_COUNT - i;
        assert(start_order[i] == expected);
        struct demo_job *job = &jobs[start_order[i] - 1];
        size_t wait = job->start - ready;
        size_t turnaround = job->finish - ready;
        assert(previous_finish <= wait && wait <= turnaround);
        assert(turnaround - wait >= job->burst);
        previous_finish = turnaround;
        total_wait += wait;
        total_turnaround += turnaround;
        cprintf("  J%d wait=%lu turnaround=%lu ticks\n", job->id,
                (unsigned long)wait, (unsigned long)turnaround);
    }
    cprintf("  average wait=%lu/%d turnaround=%lu/%d ticks\n",
            (unsigned long)total_wait, JOB_COUNT,
            (unsigned long)total_turnaround, JOB_COUNT);
}

void fifo_lcfs_run_demo(void)
{
#ifdef LAB6_FIFO
    const struct sched_class *policy = &fifo_sched_class;
#else
    const struct sched_class *policy = &lcfs_sched_class;
#endif
    const unsigned int workloads[][JOB_COUNT] = {{8, 2, 5}, {2, 5, 8}};
    check_queue(policy);
    for (size_t i = 0; i < sizeof(workloads) / sizeof(workloads[0]); i++) {
        run_workload(policy, workloads[i]);
    }
}
#endif
