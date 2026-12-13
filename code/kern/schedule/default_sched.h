#ifndef __KERN_SCHEDULE_SCHED_RR_H__
#define __KERN_SCHEDULE_SCHED_RR_H__

#include <sched.h>

extern struct sched_class default_sched_class;
extern struct sched_class stride_sched_class;
extern struct sched_class fifo_sched_class;
extern struct sched_class lcfs_sched_class;
#if defined(LAB6_FIFO) || defined(LAB6_LCFS)
void fifo_lcfs_run_demo(void);
#endif
extern struct sched_class static_priority_sched_class; /* 非抢占式静态优先级调度类 */
#ifdef LAB6_STATIC_PRIORITY
/* 声明静态优先级调度的测试入口。 */
void static_priority_run_demo(void);
#endif
#ifdef LAB6_SJF
extern struct sched_class sjf_sched_class;
void sjf_run_demo(void);
#endif

#endif /* !__KERN_SCHEDULE_SCHED_RR_H__ */

