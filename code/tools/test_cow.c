/* ISOLATED ACCEPTANCE ONLY. check_cow.py copies this file to a temporary
 * kernel. Sharing below is a fixture for member C's still-missing fork code;
 * PTE walks, allocation, refcounts, COW, trap and user-copy code are real. */
#include <defs.h>
#include <assert.h>
#include <error.h>
#include <pmm.h>
#include <vmm.h>
#include <proc.h>
#include <trap.h>
#include <syscall.h>
#include <unistd.h>
#include <string.h>
#include <stdio.h>
#include <sbi.h>

#define DATA USERBASE
#define RW (PTE_U | PTE_R | PTE_W)
#define VALUE 0x123456789abcdef0ULL

extern void forkrets(struct trapframe *tf);
extern void exception_handler(struct trapframe *tf);
int __real_page_insert(pde_t *, struct Page *, uintptr_t, uint32_t);

/* Also expose the final hardware fault's state to GDB. */
int cow_hardware;
struct mm_struct *cow_test_mm, *cow_peer_mm;
struct Page *cow_source_page;
pte_t *cow_test_ptep;
static struct proc_struct process;
static char kernel_stack[KSTACKSIZE] __attribute__((aligned(PGSIZE)));
static size_t initial_free;
static int exit_calls, last_exit, fail_insert, race_action;
static struct mm_struct *race_mm;

int
__wrap_page_insert(pde_t *pgdir, struct Page *page, uintptr_t la, uint32_t perm)
{
    if (fail_insert && --fail_insert == 0) {
        return -E_NO_MEM;
    }
    return __real_page_insert(pgdir, page, la, perm);
}

/* Simulate an intervening mm owner exactly where lock_mm may schedule. */
void
__wrap_schedule(void)
{
    assert(race_action && race_mm->mm_lock);
    if (race_action == 3) {
        /* Another thread finishes the real shared-page split before the
         * original observer acquires the lock; the writable PPN has changed. */
        unlock_mm(race_mm);
        assert(cow_resolve(race_mm, DATA) == 0);
        race_action = 0;
        return;
    }
    if (race_action == 1) {
        pte_t pte = *get_pte(race_mm->pgdir, DATA, 0);
        assert(page_insert(race_mm->pgdir, pte2page(pte), DATA,
                           ((pte & 0x3ff) | PTE_W | PTE_A | PTE_D) & ~PTE_COW) == 0);
    } else {
        page_remove(race_mm->pgdir, DATA);
        exit_range(race_mm->pgdir, DATA, DATA + PGSIZE);
    }
    race_action = 0;
    unlock_mm(race_mm);
}

static struct mm_struct *
new_mm(void)
{
    struct mm_struct *mm = mm_create();
    struct Page *root = alloc_page();
    assert(mm != NULL && root != NULL);
    mm->pgdir = page2kva(root);
    memcpy(mm->pgdir, boot_pgdir_va, PGSIZE);
    assert(mm_map(mm, DATA, 4 * PGSIZE, VM_READ | VM_WRITE, NULL) == 0);
    return mm;
}

static void
drop_mm(struct mm_struct *mm)
{
    exit_mmap(mm);
    free_page(kva2page(mm->pgdir));
    mm_destroy(mm);
}

static struct Page *
map_data(struct mm_struct *mm, uintptr_t va, uint32_t perm)
{
    struct Page *page = alloc_page();
    assert(page != NULL);
    memset(page2kva(page), 0x5a, PGSIZE);
    assert(page_insert(mm->pgdir, page, va, perm) == 0);
    return page;
}

/* This explicitly prepares the agreed private-fork input; it is not dup_mmap. */
static void
share(struct mm_struct *from, struct mm_struct *to, uintptr_t va)
{
    lock_mm(from);
    bool intr_flag;
    local_intr_save(intr_flag);
    pte_t pte = *get_pte(from->pgdir, va, 0);
    uint32_t perm = pte & 0x3ff;
    if (perm & (PTE_W | PTE_COW)) {
        perm = (perm | PTE_COW) & ~PTE_W;
    }
    assert(page_insert(to->pgdir, pte2page(pte), va, perm) == 0);
    assert(page_insert(from->pgdir, pte2page(pte), va, perm) == 0);
    unlock_mm(from);
    local_intr_restore(intr_flag);
}

static pte_t
entry(struct mm_struct *mm, uintptr_t va)
{
    pte_t *ptep = get_pte(mm->pgdir, va, 0);
    return ptep == NULL ? 0 : *ptep;
}

static void
fault(struct mm_struct *mm, uintptr_t addr, uintptr_t cause, int expected_exit)
{
    struct trapframe tf;
    memset(&tf, 0, sizeof(tf));
    tf.cause = cause;
    tf.epc = UTEXT + 0x102; /* A 2-byte-aligned compressed store must also retry. */
    tf.tval = addr;
    process.mm = mm;
    process.tf = &tf;
    int before = exit_calls;
    exception_handler(&tf);
    assert(tf.epc == UTEXT + 0x102);
    assert(exit_calls == before + (expected_exit != 0));
    assert(expected_exit == 0 || last_exit == expected_exit);
    process.tf = NULL;
}

static void
check_writer_order(bool child_first)
{
    struct mm_struct *parent = new_mm(), *child = new_mm();
    struct Page *old = map_data(parent, DATA, RW | PTE_X | 0x200);
    share(parent, child, DATA);
    struct mm_struct *first = child_first ? child : parent;
    struct mm_struct *second = child_first ? parent : child;
    pte_t before = entry(first, DATA);
    assert((before & (PTE_COW | PTE_W)) == PTE_COW && page_ref(old) == 2);
    size_t free_before = nr_free_pages();
    fault(first, DATA + 37, CAUSE_STORE_PAGE_FAULT, 0);
    pte_t after = entry(first, DATA);
    struct Page *fresh = pte2page(after);
    assert(fresh != old && page_ref(fresh) == 1 && page_ref(old) == 1);
    assert((after & 0x3ff) == (((before & 0x3ff) | PTE_W | PTE_A | PTE_D) & ~PTE_COW));
    assert(memcmp(page2kva(old), page2kva(fresh), PGSIZE) == 0);
    assert(nr_free_pages() + 1 == free_before);
    ((char *)page2kva(fresh))[37] = 'A';
    assert(((char *)page2kva(old))[37] == 0x5a);
    cprintf("[COW] %s first: pte=%lx -> %lx ref=2 -> 1+1 free_delta=-1 epc=%lx -> %lx\n",
            child_first ? "child" : "parent", before, after, UTEXT + 0x102UL, UTEXT + 0x102UL);
    free_before = nr_free_pages();
    fault(second, DATA + 37, CAUSE_STORE_PAGE_FAULT, 0);
    assert(pte2page(entry(second, DATA)) == old && page_ref(old) == 1);
    assert(nr_free_pages() == free_before);
    ((char *)page2kva(old))[37] = 'B';
    assert(((char *)page2kva(fresh))[37] == 'A');
    drop_mm(child);
    drop_mm(parent);
    assert(nr_free_pages() == initial_free);
}

static void
check_rejections(void)
{
    struct mm_struct *mm = new_mm();
    struct Page *page = map_data(mm, DATA, RW);
    pte_t *ptep = get_pte(mm->pgdir, DATA, 0);
    pte_t cow = (*ptep | PTE_COW) & ~PTE_W;
    *ptep = cow;
    size_t before = nr_free_pages();
    uintptr_t bad[] = {0, USERBASE - 1, USERTOP, (uintptr_t)-1, DATA + PGSIZE};
    for (size_t i = 0; i < sizeof(bad) / sizeof(bad[0]); i++) {
        assert(cow_resolve(mm, bad[i]) == -E_INVAL);
        fault(mm, bad[i], CAUSE_STORE_PAGE_FAULT, -E_KILLED);
    }
    pte_t invalid[] = {cow & ~PTE_V, cow & ~PTE_U, cow & ~PTE_COW,
                       (cow & ~PTE_R) | PTE_X, cow & ~(PTE_R | PTE_X),
                       cow | PTE_W, (cow & ~PTE_COW) | PTE_W};
    for (size_t i = 0; i < sizeof(invalid) / sizeof(invalid[0]); i++) {
        *ptep = invalid[i];
        fault(mm, DATA, CAUSE_STORE_PAGE_FAULT, -E_KILLED);
        assert(*ptep == invalid[i] && page_ref(page) == 1);
    }
    *ptep = cow;
    fault(mm, DATA, CAUSE_LOAD_PAGE_FAULT, -E_KILLED);
    fault(mm, DATA, CAUSE_FETCH_PAGE_FAULT, -E_KILLED);
    struct vma_struct *vma = find_vma(mm, DATA);
    vma->vm_flags = VM_READ;
    fault(mm, DATA, CAUSE_STORE_PAGE_FAULT, -E_KILLED);
    vma->vm_flags = VM_READ | VM_WRITE | VM_STACK;
    fault(mm, DATA, CAUSE_STORE_PAGE_FAULT, -E_KILLED);
    vma->vm_flags = VM_READ | VM_WRITE;
    fault(NULL, DATA, CAUSE_STORE_PAGE_FAULT, -E_KILLED);
    pde_t *pgdir = mm->pgdir;
    mm->pgdir = NULL;
    fault(mm, DATA, CAUSE_STORE_PAGE_FAULT, -E_KILLED);
    mm->pgdir = pgdir;
    assert(*ptep == cow && page_ref(page) == 1 && nr_free_pages() == before);
    cprintf("[COW] PASS invalid/VMA/guard/read/fetch/no-mm: pte=%lx ref=1 free_delta=0 epc unchanged\n", cow);
    drop_mm(mm);
}

static void
check_revalidation(void)
{
    for (int action = 1; action <= 3; action++) {
        struct mm_struct *mm = new_mm();
        struct Page *old = map_data(mm, DATA, PTE_U | PTE_R | PTE_COW);
        struct mm_struct *peer = action == 3 ? new_mm() : NULL;
        if (peer != NULL) {
            share(mm, peer, DATA);
        }
        size_t before = nr_free_pages();
        race_mm = mm;
        race_action = action;
        lock_mm(mm);
        int ret = cow_resolve(mm, DATA);
        assert(ret == (action == 2 ? -E_INVAL : 0));
        assert(!mm->mm_lock && !race_action);
        if (action != 2) {
            assert((entry(mm, DATA) & (PTE_W | PTE_COW)) == PTE_W);
            assert(page_ref(pte2page(entry(mm, DATA))) == 1);
        } else {
            assert(entry(mm, DATA) == 0);
        }
        if (peer != NULL) {
            assert(pte2page(entry(mm, DATA)) != old && page_ref(old) == 1);
            assert(nr_free_pages() + 1 == before);
            drop_mm(peer);
        }
        drop_mm(mm);
        assert(nr_free_pages() == initial_free);
    }
    cprintf("[COW] PASS lock revalidation: writable with same/new PPN; unmapped table reclaimed\n");
}

static void
check_copies(void)
{
    const char data[] = "12345678";
    for (int mode = 0; mode < 3; mode++) {
        struct mm_struct *a = new_mm(), *b = new_mm();
        struct Page *p0 = map_data(a, DATA, RW);
        struct Page *p1 = map_data(a, DATA + PGSIZE, RW);
        share(a, b, DATA);
        share(a, b, DATA + PGSIZE);
        pte_t before0 = entry(a, DATA), before1 = entry(a, DATA + PGSIZE);
        if (mode == 1) {
            *get_pte(a->pgdir, DATA + PGSIZE, 0) &= ~PTE_COW;
        }
        size_t before = nr_free_pages();
        fail_insert = mode == 2 ? 2 : 0;
        int ret = copy_to_user_checked(a, (void *)(DATA + PGSIZE - 4), data, 8);
        assert(ret == (mode == 0 ? 0 : mode == 1 ? -E_INVAL : -E_NO_MEM));
        assert(fail_insert == 0);
        struct Page *q0 = pte2page(entry(a, DATA));
        struct Page *q1 = pte2page(entry(a, DATA + PGSIZE));
        assert(((char *)page2kva(p0))[PGSIZE - 4] == 0x5a);
        assert(((char *)page2kva(p1))[0] == 0x5a);
        if (mode == 0) {
            assert(memcmp((char *)page2kva(q0) + PGSIZE - 4, data, 4) == 0);
            assert(memcmp(page2kva(q1), data + 4, 4) == 0);
            assert(nr_free_pages() + 2 == before);
        } else {
            assert(((char *)page2kva(q0))[PGSIZE - 4] == 0x5a);
            assert(((char *)page2kva(q1))[0] == 0x5a);
            assert(nr_free_pages() + (mode == 2) == before);
            assert(entry(a, DATA + PGSIZE) == (mode == 1 ? before1 & ~PTE_COW : before1));
            assert(page_ref(p1) == 2);
            if (mode == 1) {
                assert(entry(a, DATA) == before0 && page_ref(p0) == 2);
            }
        }
        assert(copy_to_user_checked(a, (void *)((uintptr_t)-3), data, 8) == -E_INVAL);
        assert(!copy_to_user(a, (void *)(DATA + 4 * PGSIZE - 4), data, 8));
        drop_mm(b);
        drop_mm(a);
        assert(nr_free_pages() == initial_free);
    }
    struct mm_struct *a = new_mm();
    struct Page *p = map_data(a, DATA, PTE_U | PTE_R | PTE_COW);
    pte_t before = entry(a, DATA);
    size_t free_before = nr_free_pages();
    /* The second page has a writable VMA but no resident mapping. */
    assert(copy_to_user_checked(a, (void *)(DATA + PGSIZE - 4), data, 8) == -E_INVAL);
    assert(entry(a, DATA) == before && page_ref(p) == 1 && nr_free_pages() == free_before);
    find_vma(a, DATA)->vm_flags |= VM_STACK;
    assert(copy_to_user_checked(a, (void *)DATA, data, 8) == -E_INVAL);
    find_vma(a, DATA)->vm_flags &= ~VM_STACK;
    assert(copy_to_user(a, (void *)DATA, data, 8));
    assert(memcmp(page2kva(p), data, 8) == 0 && nr_free_pages() == free_before);
    assert(copy_to_user(NULL, kernel_stack, data, 8));
    assert(memcmp(kernel_stack, data, 8) == 0);
    drop_mm(a);
    assert(nr_free_pages() == initial_free);
    cprintf("[COW] PASS copy_to_user: cross-page isolation, full preflight, no bytes on second-page OOM\n");
}

static void
check_oom(void)
{
    struct mm_struct *a = new_mm(), *b = new_mm();
    struct Page *page = map_data(a, DATA, RW);
    share(a, b, DATA);
    pte_t pte = entry(a, DATA);
    size_t before = nr_free_pages();
    fail_insert = 1;
    assert(cow_resolve(a, DATA) == -E_NO_MEM);
    assert(entry(a, DATA) == pte && page_ref(page) == 2 && nr_free_pages() == before);
    list_entry_t held;
    list_init(&held);
    struct Page *p;
    while ((p = alloc_page()) != NULL) {
        list_add(&held, &p->page_link);
    }
    assert(nr_free_pages() == 0);
    fault(a, DATA, CAUSE_STORE_PAGE_FAULT, -E_NO_MEM);
    assert(copy_to_user_checked(a, (void *)DATA, "x", 1) == -E_NO_MEM);
    assert(entry(a, DATA) == pte && entry(b, DATA) == pte && page_ref(page) == 2);
    assert(((char *)page2kva(page))[0] == 0x5a && nr_free_pages() == 0);
    while (!list_empty(&held)) {
        list_entry_t *le = list_next(&held);
        list_del(le);
        free_page(le2page(le, page_link));
    }
    assert(nr_free_pages() == before);
    cprintf("[COW] PASS OOM: allocation exhausted; exit=%d pte=%lx ref=2; insertion failure freed unpublished page\n",
            last_exit, pte);
    drop_mm(b); /* The only remaining mapping must resolve without allocating. */
    before = nr_free_pages();
    assert(cow_resolve(a, DATA) == 0 && pte2page(entry(a, DATA)) == page);
    assert(page_ref(page) == 1 && nr_free_pages() == before);
    drop_mm(a);
    assert(nr_free_pages() == initial_free);
}

static void
check_repeat_and_reclaim(void)
{
    for (int i = 0; i < 8; i++) {
        struct mm_struct *a = new_mm(), *b = new_mm(), *c = new_mm();
        struct Page *p = map_data(a, DATA, RW);
        share(a, b, DATA);
        share(b, c, DATA); /* Forking an already-COW page stays shared. */
        assert(page_ref(p) == 3);
        assert(cow_resolve(c, DATA) == 0 && page_ref(p) == 2);
        drop_mm(c);
        drop_mm(b);
        assert(page_ref(p) == 1);
        size_t before = nr_free_pages();
        assert(cow_resolve(a, DATA) == 0 && nr_free_pages() == before);
        drop_mm(a);
        assert(nr_free_pages() == initial_free);
    }
    struct mm_struct *a = new_mm();
    map_data(a, DATA, RW);
    assert(mm_map(a, DATA + PTSIZE, PGSIZE, VM_READ | VM_WRITE, NULL) == 0);
    struct Page *p = map_data(a, DATA + PTSIZE, RW);
    page_remove(a->pgdir, DATA);
    exit_range(a->pgdir, DATA, DATA + PGSIZE);
    assert(pte2page(entry(a, DATA + PTSIZE)) == p && page_ref(p) == 1);
    drop_mm(a);
    assert(nr_free_pages() == initial_free);
    cprintf("[COW] PASS repeated sharing/reclaim: ref=3 -> 2 -> 1; free=%lu (baseline=%lu)\n",
            nr_free_pages(), initial_free);
}

int
do_exit(int code)
{
    exit_calls++;
    last_exit = code;
    if (!cow_hardware) {
        return -E_KILLED; /* Only record synthetic exception dispatch. */
    }
    assert(code == 0 && current->tf->cause == CAUSE_USER_ECALL);
    assert(current->tf->epc == UTEXT + 16);
    pte_t pte = *cow_test_ptep;
    assert((pte & (PTE_W | PTE_COW | PTE_A | PTE_D)) == (PTE_W | PTE_A | PTE_D));
    assert(pte2page(pte) != cow_source_page && page_ref(cow_source_page) == 1);
    assert(*(uint64_t *)((char *)page2kva(pte2page(pte)) + 64) == VALUE);
    assert(*(uint64_t *)((char *)page2kva(cow_source_page) + 64) == 0x5a5a5a5a5a5a5a5aULL);
    cprintf("[COW] PASS hardware store retry: store_pc=%lx next_ecall_epc=%lx private=%lx peer=%lx\n",
            (uintptr_t)UTEXT, current->tf->epc, PTE_ADDR(pte), page2pa(cow_source_page));
    lsatp(boot_pgdir_pa);
    flush_tlb();
    drop_mm(cow_test_mm);
    drop_mm(cow_peer_mm);
    assert(nr_free_pages() == initial_free);
    cprintf("[COW] PASS all A checks; final free=%lu baseline=%lu (process lifecycle is a fixture)\n",
            nr_free_pages(), initial_free);
    sbi_shutdown();
    panic("shutdown returned");
}

int do_wait(int pid, int *store) { return -E_BAD_PROC; }
int do_kill(int pid) { return -E_BAD_PROC; }
int do_yield(void) { return 0; }

void
cow_check(void)
{
    memset(&process, 0, sizeof(process));
    current = &process;
    process.pid = 42;
    initial_free = nr_free_pages();
    check_writer_order(0);
    check_writer_order(1);
    check_rejections();
    assert(nr_free_pages() == initial_free);
    check_revalidation();
    check_copies();
    check_oom();
    check_repeat_and_reclaim();

    cow_test_mm = new_mm();
    cow_peer_mm = new_mm();
    cow_source_page = map_data(cow_test_mm, DATA, RW);
    share(cow_test_mm, cow_peer_mm, DATA);
    cow_test_ptep = get_pte(cow_test_mm->pgdir, DATA, 0);
    assert(mm_map(cow_test_mm, UTEXT, PGSIZE, VM_READ | VM_EXEC, NULL) == 0);
    struct Page *text = map_data(cow_test_mm, UTEXT, PTE_U | PTE_R | PTE_X);
    /* sd a1,0(a0); li a0,SYS_exit; li a1,0; ecall. No user stack access. */
    const uint32_t code[] = {0x00b53023, 0x00100513, 0x00000593, 0x00000073};
    memcpy(page2kva(text), code, sizeof(code));
    asm volatile("fence.i" ::: "memory");
    process.mm = cow_test_mm;
    process.kstack = (uintptr_t)kernel_stack;
    process.tf = (struct trapframe *)(kernel_stack + KSTACKSIZE) - 1;
    memset(process.tf, 0, sizeof(*process.tf));
    process.tf->epc = UTEXT;
    process.tf->status = SSTATUS_SPIE;
    process.tf->gpr.sp = USTACKTOP;
    process.tf->gpr.a0 = DATA + 64;
    process.tf->gpr.a1 = VALUE;
    cow_hardware = 1;
    lsatp(PADDR(cow_test_mm->pgdir));
    flush_tlb();
    forkrets(process.tf);
    panic("forkrets returned");
}
