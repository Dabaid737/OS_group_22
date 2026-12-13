#include <assert.h>
#include <clock.h>
#include <default_sched.h>
#include <proc.h>
#include <stdio.h>
#include <sync.h>

static void sjf_init(struct run_queue *rq)
{
    list_init(&rq->run_list);
    rq->proc_num = 0;
    rq->lab6_run_pool = NULL;
    rq->max_time_slice = MAX_TIME_SLICE;
}

static void sjf_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == NULL);
    list_add_before(&rq->run_list, &proc->run_link);
    proc->rq = rq;
    rq->proc_num++;
}

static void sjf_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == rq && rq->proc_num > 0);
    list_del_init(&proc->run_link);
    proc->rq = NULL;
    rq->proc_num--;
}

static struct proc_struct *sjf_pick_next(struct run_queue *rq)
{
    list_entry_t *head = &rq->run_list;
    struct proc_struct *best = NULL;

    for (list_entry_t *entry = list_next(head);
         entry != head;
         entry = list_next(entry)) {
        struct proc_struct *proc = le2proc(entry, run_link);
        if (best == NULL || proc->sjf_burst_ticks < best->sjf_burst_ticks) {
            best = proc;
        }
    }
    return best;
}

static void sjf_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    /* 进程阻塞、退出或主动让出 CPU 后，才重新选择。 */
}

struct sched_class sjf_sched_class = {
    .name = "SJF_scheduler",
    .init = sjf_init,
    .enqueue = sjf_enqueue,
    .dequeue = sjf_dequeue,
    .pick_next = sjf_pick_next,
    .proc_tick = sjf_proc_tick,
};

#ifdef LAB6_SJF
struct sjf_job {
    unsigned int burst;
    size_t start;
    size_t finish;
};

static int sjf_demo_worker(void *arg)
{
    struct sjf_job *job = arg;
    job->start = ticks;

    while (ticks - job->start < job->burst) {
    }

    job->finish = ticks;
    cprintf("[SJF] finished burst=%u\n", job->burst);
    return 0;
}

void sjf_run_demo(void)
{
    struct sjf_job jobs[] = {{.burst = 8}, {.burst = 2}, {.burst = 5}};
    int pids[sizeof(jobs) / sizeof(jobs[0])];
    bool intr_flag;

    local_intr_save(intr_flag);
    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
        pids[i] = kernel_thread(sjf_demo_worker, &jobs[i], 0);
        assert(pids[i] > 0);
        struct proc_struct *proc = find_proc(pids[i]);
        assert(proc != NULL);
        proc->sjf_burst_ticks = jobs[i].burst;
    }
    size_t ready = ticks;
    local_intr_restore(intr_flag);

    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
        assert(do_wait(pids[i], NULL) == 0);
    }

    assert(jobs[1].finish <= jobs[2].start);
    assert(jobs[2].finish <= jobs[0].start);

    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
        cprintf("[SJF] burst=%u wait=%lu turnaround=%lu ticks\n",
                jobs[i].burst, (unsigned long)(jobs[i].start - ready),
                (unsigned long)(jobs[i].finish - ready));
    }
}
#endif