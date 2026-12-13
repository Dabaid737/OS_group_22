#include <proc.h>
#include <kmalloc.h>
#include <string.h>
#include <sync.h>
#include <pmm.h>
#include <error.h>
#include <sched.h>
#include <elf.h>
#include <vmm.h>
#include <trap.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <unistd.h>
#include <default_sched.h>
#include <sbi.h>
/* ------------- process/thread mechanism design&implementation -------------
(an simplified Linux process/thread mechanism )
introduction:
  ucore implements a simple process/thread mechanism. process contains the independent memory sapce, at least one threads
for execution, the kernel data(for management), processor state (for context switch), files(in lab6), etc. ucore needs to
manage all these details efficiently. In ucore, a thread is just a special kind of process(share process's memory).
------------------------------
process state       :     meaning               -- reason
    PROC_UNINIT     :   uninitialized           -- alloc_proc
    PROC_SLEEPING   :   sleeping                -- try_free_pages, do_wait, do_sleep
    PROC_RUNNABLE   :   runnable(maybe running) -- proc_init, wakeup_proc,
    PROC_ZOMBIE     :   almost dead             -- do_exit

-----------------------------
process state changing:

  alloc_proc                                 RUNNING
      +                                   +--<----<--+
      +                                   + proc_run +
      V                                   +-->---->--+
PROC_UNINIT -- proc_init/wakeup_proc --> PROC_RUNNABLE -- try_free_pages/do_wait/do_sleep --> PROC_SLEEPING --
                                           A      +                                                           +
                                           |      +--- do_exit --> PROC_ZOMBIE                                +
                                           +                                                                  +
                                           -----------------------wakeup_proc----------------------------------
-----------------------------
process relations
parent:           proc->parent  (proc is children)
children:         proc->cptr    (proc is parent)
older sibling:    proc->optr    (proc is younger sibling)
younger sibling:  proc->yptr    (proc is older sibling)
-----------------------------
related syscall for process:
SYS_exit        : process exit,                           -->do_exit
SYS_fork        : create child process, dup mm            -->do_fork-->wakeup_proc
SYS_wait        : wait process                            -->do_wait
SYS_exec        : after fork, process execute a program   -->load a program and refresh the mm
SYS_clone       : create child thread                     -->do_fork-->wakeup_proc
SYS_yield       : process flag itself need resecheduling, -- proc->need_sched=1, then scheduler will rescheule this process
SYS_sleep       : process sleep                           -->do_sleep
SYS_kill        : kill process                            -->do_kill-->proc->flags |= PF_EXITING
                                                                 -->wakeup_proc-->do_wait-->do_exit
SYS_getpid      : get the process's pid

*/

// the process set's list
list_entry_t proc_list;

#define HASH_SHIFT 10
#define HASH_LIST_SIZE (1 << HASH_SHIFT)
#define pid_hashfn(x) (hash32(x, HASH_SHIFT))

// has list for process set based on pid
static list_entry_t hash_list[HASH_LIST_SIZE];

// idle proc
struct proc_struct *idleproc = NULL;
// init proc
struct proc_struct *initproc = NULL;
// current proc
struct proc_struct *current = NULL;

static int nr_process = 0;

void kernel_thread_entry(void);
void forkrets(struct trapframe *tf);
void switch_to(struct context *from, struct context *to);

//lab4 idle loop and address-space/context switch
void
cpu_idle(void)
{
    while (1) {
        if (current->need_resched) {
            schedule();
        }
    }
}

void
proc_run(struct proc_struct *proc)
{
    if (proc == current) {
        return;
    }

    bool intr_flag;
    local_intr_save(intr_flag);
    {
        struct proc_struct *old = current;
        current = proc;

        // SATP format: [MODE:4][ASID:16][PPN:44] on RV64/Sv39.
        // ASID is zero here, and pgdir is a physical page-table address.
        uint64_t satp_value = ((uint64_t)SATP_MODE_SV39 << 60)
                            | ((proc->pgdir >> RISCV_PGSHIFT) & SATP64_PPN);
        write_csr(satp, satp_value);
        flush_tlb();

        // Kernel threads sharing a page table still have distinct contexts.
        switch_to(&old->context, &proc->context);
    }
    // This runs when the old thread is switched back in.
    local_intr_restore(intr_flag);
}

//lab5 function2 2512752 update alloc_proc
//lab6 function1-1 2512752 update alloc_proc
static struct proc_struct *alloc_proc(void)
{
    struct proc_struct *proc = kmalloc(sizeof(*proc));

    if (proc == NULL) {
        return NULL;
    }

    memset(proc, 0, sizeof(*proc));

    proc->state = PROC_UNINIT;
    proc->pid = -1;
    proc->pgdir = boot_pgdir_pa;

    list_init(&proc->list_link);
    list_init(&proc->hash_link);

    proc->rq = NULL;
    list_init(&proc->run_link);
    proc->time_slice = 0;
    skew_heap_init(&proc->lab6_run_pool);
    proc->lab6_stride = 0;
    proc->lab6_priority = 1;
    proc->sjf_burst_ticks = (unsigned int)-1;

    return proc;
}

// set_proc_name - set the name of proc
char *
set_proc_name(struct proc_struct *proc, const char *name)
{
    memset(proc->name, 0, sizeof(proc->name));
    return memcpy(proc->name, name, PROC_NAME_LEN);
}

// get_proc_name - get the name of proc
char *
get_proc_name(struct proc_struct *proc)
{
    static char name[PROC_NAME_LEN + 1];
    memset(name, 0, sizeof(name));
    return memcpy(name, proc->name, PROC_NAME_LEN);
}

// set_links - set the relation links of process
static void
set_links(struct proc_struct *proc)
{
    list_add(&proc_list, &(proc->list_link));
    proc->yptr = NULL;
    if ((proc->optr = proc->parent->cptr) != NULL)
    {
        proc->optr->yptr = proc;
    }
    proc->parent->cptr = proc;
    nr_process++;
}

// remove_links - clean the relation links of process
static void
remove_links(struct proc_struct *proc)
{
    list_del(&(proc->list_link));
    if (proc->optr != NULL)
    {
        proc->optr->yptr = proc->yptr;
    }
    if (proc->yptr != NULL)
    {
        proc->yptr->optr = proc->optr;
    }
    else
    {
        proc->parent->cptr = proc->optr;
    }
    nr_process--;
}

// get_pid - alloc a unique pid for process
static int
get_pid(void)
{
    static_assert(MAX_PID > MAX_PROCESS);
    struct proc_struct *proc;
    list_entry_t *list = &proc_list, *le;
    static int next_safe = MAX_PID, last_pid = MAX_PID;
    if (++last_pid >= MAX_PID)
    {
        last_pid = 1;
        goto inside;
    }
    if (last_pid >= next_safe)
    {
    inside:
        next_safe = MAX_PID;
    repeat:
        le = list;
        while ((le = list_next(le)) != list)
        {
            proc = le2proc(le, list_link);
            if (proc->pid == last_pid)
            {
                if (++last_pid >= next_safe)
                {
                    if (last_pid >= MAX_PID)
                    {
                        last_pid = 1;
                    }
                    next_safe = MAX_PID;
                    goto repeat;
                }
            }
            else if (proc->pid > last_pid && next_safe > proc->pid)
            {
                next_safe = proc->pid;
            }
        }
    }
    return last_pid;
}






// forkret -- the first kernel entry point of a new thread/process
// NOTE: the addr of forkret is setted in copy_thread function
//       after switch_to, the current proc will execute here.
static void
forkret(void)
{
    forkrets(current->tf);
}

//lab4 prepare a new thread's first trap return
static void copy_thread(struct proc_struct *proc, uintptr_t esp,
                        struct trapframe *tf)
{
    uintptr_t stack_top = proc->kstack + KSTACKSIZE;

    proc->tf = (struct trapframe *)(stack_top - sizeof(*proc->tf));
    *proc->tf = *tf;
    proc->tf->gpr.a0 = 0;
    proc->tf->gpr.sp = trap_in_kernel(tf) && esp == 0 ? (uintptr_t)proc->tf : esp;

    proc->context.ra = (uintptr_t)forkret;
    proc->context.sp = (uintptr_t)proc->tf;
}

// hash_proc - add proc into proc hash_list
static void
hash_proc(struct proc_struct *proc)
{
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
}

// unhash_proc - delete proc from proc hash_list
static void
unhash_proc(struct proc_struct *proc)
{
    list_del(&(proc->hash_link));
}

// find_proc - find proc frome proc hash_list according to pid
struct proc_struct *
find_proc(int pid)
{
    if (0 < pid && pid < MAX_PID)
    {
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
        while ((le = list_next(le)) != list)
        {
            struct proc_struct *proc = le2proc(le, hash_link);
            if (proc->pid == pid)
            {
                return proc;
            }
        }
    }
    return NULL;
}

//lab5 function2 2512752 update kernel_thread
int kernel_thread(int (*fn)(void *), void *arg,uint32_t clone_flags)
{
    struct trapframe tf;

    memset(&tf, 0, sizeof(tf));

    tf.gpr.s0 = (uintptr_t)fn;
    tf.gpr.s1 = (uintptr_t)arg;
    tf.epc = (uintptr_t)kernel_thread_entry;

    tf.status = (read_csr(sstatus) |
                 SSTATUS_SPP | SSTATUS_SPIE)
                 & ~(uintptr_t)SSTATUS_SIE;

    return do_fork(clone_flags | CLONE_VM, 0, &tf);
}

// setup_kstack - alloc pages with size KSTACKPAGE as process kernel stack
static int
setup_kstack(struct proc_struct *proc)
{
    struct Page *page = alloc_pages(KSTACKPAGE);
    if (page != NULL)
    {
        proc->kstack = (uintptr_t)page2kva(page);
        return 0;
    }
    return -E_NO_MEM;
}

// put_kstack - free the memory space of process kernel stack
static void
put_kstack(struct proc_struct *proc)
{
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
}

// setup_pgdir - alloc one page as PDT
static int
setup_pgdir(struct mm_struct *mm)
{
    struct Page *page;
    if ((page = alloc_page()) == NULL)
    {
        return -E_NO_MEM;
    }
    pde_t *pgdir = page2kva(page);
    memcpy(pgdir, boot_pgdir_va, PGSIZE);

    mm->pgdir = pgdir;
    return 0;
}

// put_pgdir - free the memory space of PDT
static void
put_pgdir(struct mm_struct *mm)
{
    free_page(kva2page(mm->pgdir));
}

//lab5 function3 2512621 update copy_mm
// Lab4 kernel-thread path. Lab5 adds user address-space sharing and copying.

static int copy_mm(uint32_t clone_flags, struct proc_struct *proc)
{
    struct mm_struct *oldmm = current->mm;
    if (oldmm == NULL) {
        proc->mm = NULL;
        proc->pgdir = boot_pgdir_pa;
        return 0;
    }

    struct mm_struct *mm = oldmm;
    if ((clone_flags & CLONE_VM) == 0) {
        mm = mm_create();
        if (mm == NULL) {
            return -E_NO_MEM;
        }

        int ret = setup_pgdir(mm);
        if (ret != 0) {
            mm_destroy(mm);
            return ret;
        }

        lock_mm(oldmm);
        bool copy_intr_flag;
        local_intr_save(copy_intr_flag);
        ret = dup_mmap(mm, oldmm);
        local_intr_restore(copy_intr_flag);
        unlock_mm(oldmm);

        if (ret != 0) {
            // 新地址空间的引用计数仍为 0，可以回收已复制的映射。
            exit_mmap(mm);
            put_pgdir(mm);
            mm_destroy(mm);
            return ret;
        }
    }

    bool intr_flag;
    local_intr_save(intr_flag);
    mm_count_inc(mm);
    local_intr_restore(intr_flag);

    proc->mm = mm;
    proc->pgdir = PADDR(mm->pgdir);
    return 0;
}


//lab5 function2 2512752
static int load_icode(unsigned char *binary, size_t size)
{
    int ret = -E_INVAL_ELF;

    if (size < sizeof(struct elfhdr)) {
        return ret;
    }

    struct elfhdr *elf = (struct elfhdr *)binary;

    if (elf->e_magic != ELF_MAGIC ||
        elf->e_phentsize != sizeof(struct proghdr) ||
        elf->e_phoff > size ||
        elf->e_phnum >
        (size - elf->e_phoff) / sizeof(struct proghdr)) {
        return ret;
    }

    struct mm_struct *mm = mm_create();

    if (mm == NULL) {
        return -E_NO_MEM;
    }

    if ((ret = setup_pgdir(mm)) != 0) {
        goto bad_mm;
    }

    struct proghdr *ph =
        (struct proghdr *)(binary + elf->e_phoff);

    for (int i = 0; i < elf->e_phnum; i++, ph++) {

        if (ph->p_type != ELF_PT_LOAD) {
            continue;
        }

        if (ph->p_filesz > ph->p_memsz ||
            ph->p_offset > size ||
            ph->p_filesz > size - ph->p_offset) {
            ret = -E_INVAL_ELF;
            goto bad_cleanup;
        }

        if (ph->p_memsz == 0) {
            continue;
        }

        if (ph->p_va < USERBASE ||
            ph->p_va >= USTACKTOP - USTACKSIZE ||
            ph->p_memsz >
            USTACKTOP - USTACKSIZE - ph->p_va) {
            ret = -E_INVAL_ELF;
            goto bad_cleanup;
        }

        uint32_t vm_flags = 0;
        uint32_t perm = PTE_U | PTE_A;

        if (ph->p_flags & ELF_PF_R) {
            vm_flags |= VM_READ;
            perm |= PTE_R;
        }

        if (ph->p_flags & ELF_PF_W) {
            vm_flags |= VM_WRITE;
            perm |= PTE_R | PTE_W | PTE_D;
        }

        if (ph->p_flags & ELF_PF_X) {
            vm_flags |= VM_EXEC;
            perm |= PTE_X;
        }

        if (vm_flags == 0) {
            ret = -E_INVAL_ELF;
            goto bad_cleanup;
        }

        ret = mm_map(mm, ph->p_va, ph->p_memsz,
                     vm_flags, NULL);

        if (ret != 0) {
            goto bad_cleanup;
        }

        uintptr_t start = ROUNDDOWN(ph->p_va, PGSIZE);
        uintptr_t end =
            ROUNDUP(ph->p_va + ph->p_memsz, PGSIZE);

        uintptr_t file_end = ph->p_va + ph->p_filesz;

        for (uintptr_t la = start; la < end; la += PGSIZE) {

            struct Page *page =
                pgdir_alloc_page(mm->pgdir, la, perm);

            if (page == NULL) {
                ret = -E_NO_MEM;
                goto bad_cleanup;
            }

            unsigned char *kva = page2kva(page);

            memset(kva, 0, PGSIZE);

            uintptr_t copy_start =
                la > ph->p_va ? la : ph->p_va;

            uintptr_t copy_end =
                la + PGSIZE < file_end ?
                la + PGSIZE : file_end;

            if (copy_start < copy_end) {

                memcpy(kva + copy_start - la,
                       binary + ph->p_offset +
                       copy_start - ph->p_va,
                       copy_end - copy_start);
            }
        }
    }

    struct vma_struct *entry_vma = find_vma(mm, elf->e_entry);

    if (entry_vma == NULL ||
        elf->e_entry < entry_vma->vm_start ||
        !(entry_vma->vm_flags & VM_EXEC)) {
        ret = -E_INVAL_ELF;
        goto bad_cleanup;
    }

    uintptr_t entry = elf->e_entry;

    ret = mm_map(mm, USTACKTOP - USTACKSIZE,
                 USTACKSIZE,
                 VM_READ | VM_WRITE | VM_STACK,
                 NULL);

    if (ret != 0) {
        goto bad_cleanup;
    }

    for (uintptr_t va = USTACKTOP - USTACKSIZE + PGSIZE;
         va < USTACKTOP; va += PGSIZE) {

        struct Page *page = pgdir_alloc_page(
            mm->pgdir, va,
            PTE_U | PTE_R | PTE_W | PTE_A | PTE_D);

        if (page == NULL) {
            ret = -E_NO_MEM;
            goto bad_cleanup;
        }

        memset(page2kva(page), 0, PGSIZE);
    }

    mm_count_inc(mm);
    current->mm = mm;
    current->pgdir = PADDR(mm->pgdir);

    uint64_t satp_value =
        ((uint64_t)SATP_MODE_SV39 << 60) |
        ((current->pgdir >> RISCV_PGSHIFT) & SATP64_PPN);

    write_csr(satp, satp_value);
    flush_tlb();

    struct trapframe *tf = current->tf;
    uintptr_t status = read_csr(sstatus);

    memset(tf, 0, sizeof(*tf));

    tf->gpr.sp = USTACKTOP;
    tf->epc = entry;
    tf->status = (status | SSTATUS_SPIE)
                 & ~(SSTATUS_SPP | SSTATUS_SIE);

    return 0;

bad_cleanup:
    exit_mmap(mm);
    put_pgdir(mm);

bad_mm:
    mm_destroy(mm);

    return ret;
}

int do_execve(const char *name, size_t len,
              unsigned char *binary, size_t size)
{
    struct mm_struct *old_mm = current->mm;
    char local_name[PROC_NAME_LEN + 1];

    if (len == 0 || size == 0) {
        return -E_INVAL;
    }

    if (len > PROC_NAME_LEN) {
        len = PROC_NAME_LEN;
    }

    if (!user_mem_check(old_mm, (uintptr_t)name, len, 0) ||
        !user_mem_check(old_mm, (uintptr_t)binary, size, 0)) {
        return -E_INVAL;
    }

    if (old_mm != NULL) {
        uintptr_t starts[2] = {
            (uintptr_t)name,
            (uintptr_t)binary
        };

        size_t lengths[2] = {len, size};

        for (int i = 0; i < 2; i++) {
            uintptr_t end = starts[i] + lengths[i];

            for (uintptr_t va = ROUNDDOWN(starts[i], PGSIZE);
                 va < end; va += PGSIZE) {

                pte_t *ptep = get_pte(old_mm->pgdir, va, 0);

                if (ptep == NULL ||
                    (*ptep & (PTE_V | PTE_U | PTE_R)) !=
                    (PTE_V | PTE_U | PTE_R)) {
                    return -E_INVAL;
                }
            }
        }
    }

    memset(local_name, 0, sizeof(local_name));
    memcpy(local_name, name, len);

    int ret = load_icode(binary, size);

    if (ret != 0) {
        return ret;
    }

    if (old_mm != NULL && mm_count_dec(old_mm) == 0) {
        exit_mmap(old_mm);
        put_pgdir(old_mm);
        mm_destroy(old_mm);
    }

    set_proc_name(current, local_name);

    return 0;
}
//lab5 function3 2512621
// Lab4 process creation path. User address-space handling belongs in copy_mm.
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)
{
    if (nr_process >= MAX_PROCESS) {
        return -E_NO_FREE_PROC;
    }

    struct proc_struct *proc = alloc_proc();
    if (proc == NULL) {
        return -E_NO_MEM;
    }
    proc->parent = current;

    int ret = setup_kstack(proc);
    if (ret != 0) {
        goto free_proc;
    }

    ret = copy_mm(clone_flags, proc);
    if (ret != 0) {
        goto free_kstack;
    }

    copy_thread(proc, stack, tf);

    bool intr_flag;
    local_intr_save(intr_flag);

    if (nr_process >= MAX_PROCESS) {
        struct mm_struct *mm = proc->mm;

        // 更新地址空间引用计数
        bool release_mm = mm != NULL && mm_count_dec(mm) == 0;
        local_intr_restore(intr_flag);

        if (release_mm) {
            exit_mmap(mm);
            put_pgdir(mm);
            mm_destroy(mm);
        }

        ret = -E_NO_FREE_PROC;
        goto free_kstack;
    }

    // 在同一个临界区内完成进程登记和唤醒
    int pid = get_pid();
    proc->pid = pid;
    hash_proc(proc);
    set_links(proc);
    wakeup_proc(proc);

    local_intr_restore(intr_flag);
    return pid;

free_kstack:
    put_kstack(proc);

free_proc:
    kfree(proc);
    return ret;
}
//lab5 function4 2512621
int do_exit(int error_code)
{
    if (current == idleproc || current == initproc) {
        panic("do_exit: idleproc or initproc cannot exit");
    }

    bool intr_flag;
    local_intr_save(intr_flag);

    struct mm_struct *mm = current->mm;
    if (mm != NULL) {
        // 先切换到内核启动页表，再回收原地址空间。
        uint64_t satp_value =
            ((uint64_t)SATP_MODE_SV39 << 60) |
            ((boot_pgdir_pa >> RISCV_PGSHIFT) & SATP64_PPN);

        write_csr(satp, satp_value);
        flush_tlb();
        current->pgdir = boot_pgdir_pa;

        if (mm_count_dec(mm) == 0) {
            exit_mmap(mm);
            put_pgdir(mm);
            mm_destroy(mm);
        }
        current->mm = NULL;
    }

    current->state = PROC_ZOMBIE;
    current->exit_code = error_code;

    struct proc_struct *parent = current->parent;
    if (parent != NULL && parent->state == PROC_SLEEPING &&
        parent->wait_state == WT_CHILD) {
        wakeup_proc(parent);
    }

    struct proc_struct *first_child = current->cptr;
    if (first_child != NULL) {
        struct proc_struct *last_child = first_child;
        bool has_zombie = 0;

        for (struct proc_struct *child = first_child; child != NULL;
             child = child->optr) {
            child->parent = initproc;
            last_child = child;
            if (child->state == PROC_ZOMBIE) {
                has_zombie = 1;
            }
        }

        // 将整段子进程链表接到 initproc 原有子进程之前，保留段内顺序。
        first_child->yptr = NULL;
        last_child->optr = initproc->cptr;
        if (initproc->cptr != NULL) {
            initproc->cptr->yptr = last_child;
        }
        initproc->cptr = first_child;
        current->cptr = NULL;

        if (has_zombie && initproc->state == PROC_SLEEPING &&
            initproc->wait_state == WT_CHILD) {
            wakeup_proc(initproc);
        }
    }

    local_intr_restore(intr_flag);
    schedule();
    panic("do_exit: zombie process resumed");
}

//lab5 function2 2512621 do_wait
int do_wait(int pid, int *code_store)
{
    if (pid < 0) {
        return -E_BAD_PROC;
    }

    if (code_store != NULL &&
        !user_mem_check(current->mm, (uintptr_t)code_store,
                        sizeof(*code_store), 1)) {
        return -E_INVAL;
    }

    for (;;) {
        bool intr_flag;
        local_intr_save(intr_flag);

        // 首次查找和每次唤醒后，都在关中断时检查退出标志。
        if ((current->flags & PF_EXITING) != 0) {
            local_intr_restore(intr_flag);
            return do_exit(-E_KILLED);
        }

        struct proc_struct *child;
        if (pid > 0) {
            child = find_proc(pid);
            if (child != NULL && child->parent != current) {
                child = NULL;
            }
        } else {
            // 没有僵尸子进程时，保留表头以判断是否还有子进程可等。
            child = current->cptr;
            for (struct proc_struct *p = child; p != NULL; p = p->optr) {
                if (p->state == PROC_ZOMBIE) {
                    child = p;
                    break;
                }
            }
        }

        if (child == NULL) {
            local_intr_restore(intr_flag);
            return -E_BAD_PROC;
        }

        if (child->state != PROC_ZOMBIE) {
            current->state = PROC_SLEEPING;
            current->wait_state = WT_CHILD;
            local_intr_restore(intr_flag);
            schedule();
            continue;
        }

        if (code_store != NULL) {
            int exit_code = child->exit_code;

            // 写入退出码可能等待 mm 锁，先恢复中断，写入成功后再回收。
            local_intr_restore(intr_flag);
            int ret = copy_to_user_checked(current->mm, code_store,
                                           &exit_code, sizeof(exit_code));
            if (ret != 0) {
                return ret;
            }
            local_intr_save(intr_flag);
        }

        unhash_proc(child);
        remove_links(child);
        local_intr_restore(intr_flag);

        put_kstack(child);
        kfree(child);
        return 0;
    }
}

//lab5 function4 2512621 do_yield
int do_yield(void)
{
    current->need_resched = 1;
    return 0;
}

//lab5 function4 2512621 do_kill
int do_kill(int pid)
{
    if (pid <= 0 || pid >= MAX_PID) {
        return -E_INVAL;
    }

    int ret = 0;
    bool intr_flag;
    local_intr_save(intr_flag);

    struct proc_struct *proc = find_proc(pid);
    if (proc == NULL) {
        ret = -E_BAD_PROC;
    } else if (proc == idleproc || proc == initproc ||
               proc->state == PROC_ZOMBIE ||
               (proc->flags & PF_EXITING) != 0) {
        ret = -E_INVAL;
    } else {
        proc->flags |= PF_EXITING;
        if (proc->state == PROC_SLEEPING &&
            (proc->wait_state & WT_INTERRUPTED) != 0) {
            wakeup_proc(proc);
        }
    }

    local_intr_restore(intr_flag);
    return ret;
}
#define __KERNEL_EXECVE(name, binary, size) ({           \
    cprintf("kernel_execve: pid = %d, name = \"%s\".\n", \
            current->pid, name);                         \
    kernel_execve(name, binary, (size_t)(size));         \
})

#define KERNEL_EXECVE(x) ({                                    \
    extern unsigned char _binary_obj___user_##x##_out_start[], \
        _binary_obj___user_##x##_out_size[];                   \
    __KERNEL_EXECVE(#x, _binary_obj___user_##x##_out_start,    \
                    _binary_obj___user_##x##_out_size);        \
})

#define __KERNEL_EXECVE2(x, xstart, xsize) ({   \
    extern unsigned char xstart[], xsize[];     \
    __KERNEL_EXECVE(#x, xstart, (size_t)xsize); \
})

#define KERNEL_EXECVE2(x, xstart, xsize) __KERNEL_EXECVE2(x, xstart, xsize)


//lab5 function2 2512752
static int kernel_execve(const char *name,
                         unsigned char *binary, size_t size)
{
    current->tf = (struct trapframe *)
        (current->kstack + KSTACKSIZE -
         sizeof(struct trapframe));

    int ret = do_execve(name, strlen(name), binary, size);

    if (ret != 0) {
        return ret;
    }

    forkrets(current->tf);

    panic("kernel_execve returned unexpectedly");

    return 0;
}
static int user_main(void *arg)
{
#ifdef TEST
    return KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
#else
    return KERNEL_EXECVE(exit);
#endif
}
static int init_main(void *arg)
{
    /* 仅在启用扩展调度算法时运行对应的测试。 */
#ifdef LAB6_STATIC_PRIORITY
    static_priority_run_demo();
#elif defined(LAB6_SJF)
    sjf_run_demo();
#elif defined(LAB6_FIFO) || defined(LAB6_LCFS)
    fifo_lcfs_run_demo();
#endif
    size_t free_pages_count = nr_free_pages();

    int pid = kernel_thread(user_main, NULL, 0);

    if (pid <= 0) {
        panic("create user_main failed");
    }

    while (do_wait(0, NULL) == 0) {
        schedule();
    }

    assert(current == initproc);
    assert(initproc->cptr == NULL);
    assert(nr_process == 2);

    cprintf("all user-mode processes have quit.\n");

    if (nr_free_pages() == free_pages_count) {
        cprintf("init check memory pass.\n");
    } else {
        cprintf("free pages before: %lu, after: %lu\n",
                free_pages_count, nr_free_pages());
    }

#ifdef DEBUG_GRADE
    cprintf("End of Test.\n");
    sbi_shutdown();
#endif
    while (1) {
        schedule();
    }

    return 0;
}
void proc_init(void)
{
    int pid;

    list_init(&proc_list);

    for (int i = 0; i < HASH_LIST_SIZE; i++) {
        list_init(&hash_list[i]);
    }

    idleproc = alloc_proc();

    if (idleproc == NULL) {
        panic("cannot allocate idleproc");
    }

    idleproc->pid = 0;
    idleproc->state = PROC_RUNNABLE;
    idleproc->kstack = (uintptr_t)bootstack;
    idleproc->need_resched = 1;

    memcpy(idleproc->name, "idle", sizeof("idle"));

    nr_process = 1;
    current = idleproc;

    pid = kernel_thread(init_main, NULL, 0);

    if (pid < 0) {
        panic("cannot create initproc");
    }

    initproc = find_proc(pid);

    if (initproc == NULL) {
        panic("cannot find initproc");
    }

    memcpy(initproc->name, "init", sizeof("init"));
}

void lab6_set_priority(uint32_t priority)
{
    cprintf("set priority to %d\n", priority);
    if (priority == 0) {
        current->lab6_priority = 1;
    } else {
        current->lab6_priority = priority;
    }
}
