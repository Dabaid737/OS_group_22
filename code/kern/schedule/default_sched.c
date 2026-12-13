#include <defs.h>
#include <list.h>
#include <proc.h>
#include <assert.h>
#include <default_sched.h>

//lab6 function2 2512621
static void RR_init(struct run_queue *rq)
{
    /* 初始化双向循环链表，表头的前后指针均指向自身。 */
    list_init(&rq->run_list);
    rq->proc_num = 0;
    rq->max_time_slice = MAX_TIME_SLICE;

    /* RR 通过 run_list 管理进程，将 Stride 使用的堆根指针置空。 */
    rq->lab6_run_pool = NULL;
}
static void RR_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == NULL);
    assert(list_empty(&proc->run_link));

    /* 剩余时间片已耗尽或超过上限时，重置为最大时间片。 */
    if (proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice) {
        proc->time_slice = rq->max_time_slice;
    }

    /* 在循环链表的表头之前插入，将进程加入队尾。 */
    list_add_before(&rq->run_list, &proc->run_link);
    proc->rq = rq;
    rq->proc_num++;
}
static void RR_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == rq);
    assert(rq->proc_num > 0);

    /* 摘下该进程的链表节点，并令前后指针重新指向自身，以便再次入队。 */
    list_del_init(&proc->run_link);
    proc->rq = NULL;
    rq->proc_num--;
}
static struct proc_struct *RR_pick_next(struct run_queue *rq)
{
    if (list_empty(&rq->run_list)) {
        return NULL;
    }

    /* 将队首节点转换为进程指针，留待调度框架调用 RR_dequeue 摘下节点。 */
    list_entry_t *first = list_next(&rq->run_list);
    return le2proc(first, run_link);
}
static void RR_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    (void)rq;

    /* 每个时钟节拍消耗一个单位的剩余时间片。 */
    if (proc->time_slice > 0) {
        proc->time_slice--;
    }

    /* 时间片用尽时，设置重新调度标志。 */
    if (proc->time_slice == 0) {
        proc->need_resched = 1;
    }
}
/* 注册时间片轮转调度器的回调，供调度框架调用。 */
struct sched_class default_sched_class = {
    .name = "RR_scheduler",
    .init = RR_init,
    .enqueue = RR_enqueue,
    .dequeue = RR_dequeue,
    .pick_next = RR_pick_next,
    .proc_tick = RR_proc_tick,
};
static struct proc_struct *priority_pick_next(struct run_queue *rq)
{
    list_entry_t *head = &rq->run_list;
    struct proc_struct *best = NULL;

    /* 从队首向队尾遍历，回到表头时结束。 */
    for (list_entry_t *entry = list_next(head); entry != head;
         entry = list_next(entry)) {
        struct proc_struct *proc = le2proc(entry, run_link);

        /* 仅在优先级严格更高时替换候选，同级时保留先入队者。 */
        if (best == NULL || proc->lab6_priority > best->lab6_priority) {
            best = proc;
        }
    }

    return best;
}
static void priority_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    /* 非抢占式策略在时钟节拍到来时保留时间片和重调度标志。 */
    (void)rq;
    (void)proc;
}
struct sched_class static_priority_sched_class = {
    .name = "static_priority_scheduler",
    /* 复用 RR 的运行队列初始化和入队、出队操作。 */
    .init = RR_init,
    .enqueue = RR_enqueue,
    .dequeue = RR_dequeue,
    /* 按静态优先级选取进程，时钟节拍回调保持非抢占式行为。 */
    .pick_next = priority_pick_next,
    .proc_tick = priority_proc_tick,
};

static struct proc_struct *lcfs_pick_next(struct run_queue *rq)
{
    if (list_empty(&rq->run_list)) {
        return NULL;
    }
    return le2proc(list_prev(&rq->run_list), run_link);
}

struct sched_class fifo_sched_class = {
    .name = "FIFO_scheduler",
    .init = RR_init,
    .enqueue = RR_enqueue,
    .dequeue = RR_dequeue,
    .pick_next = RR_pick_next,
    .proc_tick = priority_proc_tick,
};

struct sched_class lcfs_sched_class = {
    .name = "LCFS_scheduler",
    .init = RR_init,
    .enqueue = RR_enqueue,
    .dequeue = RR_dequeue,
    .pick_next = lcfs_pick_next,
    .proc_tick = priority_proc_tick,
};
