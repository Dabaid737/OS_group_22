/* Native unit tests for the actual kernel dispatcher and VMA checker.
 * Process operations and physical PTE lookup are recorded test doubles;
 * this does not test process creation, sleeping, loading, or reaping. */
#include <defs.h>
#include <proc.h>
#include <trap.h>
#include <syscall.h>
#include <unistd.h>
#include <error.h>
#include <vmm.h>
#include <pmm.h>
#include <string.h>
#include <stdio.h>
#include <assert.h>

extern int printf(const char *, ...);
extern int vprintf(const char *, va_list);
extern char *strstr(const char *, const char *);
extern void exit(int) __attribute__((noreturn));

static struct proc_struct process;
struct proc_struct *current = &process;
static struct trapframe tf;
static struct mm_struct mm;
static struct vma_struct vma;
static pde_t pgdir[NPDEENTRY];
static pte_t ptes[4];
static unsigned checks, calls, pte_calls;
static int last_int, last_char;
static int *last_store;
static uint32_t last_flags;
static uintptr_t last_stack;
static struct trapframe *last_tf;
static const char *last_name;
static unsigned char *last_binary;
static size_t last_len, last_size;
static int exec_result;
static char output[4096];
static size_t output_len;

#define CHECK(x) do { checks++; assert(x); } while (0)

void
__panic(const char *file, int line, const char *fmt, ...)
{
    va_list ap;
    printf("FAIL %s:%d: ", file, line);
    va_start(ap, fmt);
    vprintf(fmt, ap);
    va_end(ap);
    printf("\n");
    exit(1);
}

int
cprintf(const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    int n = vsnprintf(output + output_len, sizeof(output) - output_len, fmt, ap);
    va_end(ap);
    assert(n >= 0 && (size_t)n < sizeof(output) - output_len);
    output_len += n;
    return n;
}

void cputchar(int c) { last_char = c; }
int do_exit(int code) { calls++; last_int = code; return -E_KILLED; }
int do_fork(uint32_t flags, uintptr_t stack, struct trapframe *frame)
{
    calls++; last_flags = flags; last_stack = stack; last_tf = frame;
    return 47;
}
int do_wait(int pid, int *store)
{
    calls++; last_int = pid; last_store = store;
    return -E_BAD_PROC;
}
int do_yield(void) { calls++; current->need_resched = 1; return 0; }
int do_kill(int pid) { calls++; last_int = pid; return -E_INVAL; }
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size)
{
    calls++; last_name = name; last_len = len;
    last_binary = binary; last_size = size;
    if (exec_result == 0) {
        memset(current->tf, 0, sizeof(*current->tf));
        current->tf->gpr.sp = USTACKTOP;
        current->tf->epc = UTEXT;
        current->tf->status = SSTATUS_SPIE;
    }
    return exec_result;
}

pte_t *
get_pte(pde_t *directory, uintptr_t va, bool create)
{
    pte_calls++;
    assert(directory == pgdir && !create);
    if (va < USERBASE || va >= USERBASE + sizeof(ptes) / sizeof(ptes[0]) * PGSIZE) {
        return NULL;
    }
    return &ptes[(va - USERBASE) / PGSIZE];
}

static void
reset(void)
{
    memset(&tf, 0, sizeof(tf));
    memset(&mm, 0, sizeof(mm));
    memset(&vma, 0, sizeof(vma));
    memset(&process, 0, sizeof(process));
    list_init(&mm.mmap_list);
    mm.pgdir = pgdir;
    vma.vm_start = USERBASE;
    vma.vm_end = USERBASE + 4 * PGSIZE;
    vma.vm_flags = VM_READ | VM_WRITE;
    insert_vma_struct(&mm, &vma);
    process.mm = &mm;
    process.tf = &tf;
    process.pid = 29;
    tf.gpr.sp = 0x7fffff80;
    tf.epc = UTEXT + 4;
    for (size_t i = 0; i < 4; i++) {
        ptes[i] = ((0x100 + i) << PTE_PPN_SHIFT) | PTE_V | PTE_U | PTE_R | PTE_W;
    }
    calls = pte_calls = 0;
    output_len = 0;
    output[0] = '\0';
    exec_result = -E_INVAL_ELF;
}

static intptr_t
invoke(uint64_t num, uintptr_t a1, uintptr_t a2, uintptr_t a3, uintptr_t a4)
{
    tf.gpr.a0 = num;
    tf.gpr.a1 = a1; tf.gpr.a2 = a2; tf.gpr.a3 = a3; tf.gpr.a4 = a4;
    tf.gpr.a5 = 0xdeadbeef;
    syscall();
    return (intptr_t)tf.gpr.a0;
}

int
main(void)
{
    reset();
    uint64_t invalid[] = {0, SYS_clone, SYS_pgdir + 1, (uint64_t)-1,
                         ((uint64_t)1 << 32) | SYS_getpid};
    for (size_t i = 0; i < sizeof(invalid) / sizeof(invalid[0]); i++) {
        CHECK(invoke(invalid[i], 0, 0, 0, 0) == -E_INVAL);
        CHECK(tf.gpr.a0 == (uintptr_t)(intptr_t)-E_INVAL);
    }
    CHECK(calls == 0);
    CHECK(invoke(SYS_getpid, 0, 0, 0, 0) == process.pid);
    CHECK(invoke(SYS_exit, (uintptr_t)-0x10384, 0, 0, 0) == -E_KILLED);
    CHECK(last_int == -0x10384);
    CHECK(invoke(SYS_fork, 0, 0, 0, 0) == 47);
    CHECK(last_flags == 0 && last_stack == tf.gpr.sp && last_tf == &tf);
    CHECK(tf.epc == UTEXT + 4);
    CHECK(invoke(SYS_yield, 0, 0, 0, 0) == 0 && process.need_resched);
    CHECK(invoke(SYS_kill, 0x1ffffffffULL, 0, 0, 0) == -E_INVAL);
    CHECK(last_int == -1);
    CHECK(invoke(SYS_putc, 0x100000041ULL, 0, 0, 0) == 0 && last_char == 'A');
    printf("PASS dispatch: full-width IDs, signed returns, process arguments, fork forwarding\n");

    reset();
    CHECK(invoke(SYS_wait, 0, 0, 0, 0) == -E_BAD_PROC);
    CHECK(last_int == 0 && last_store == NULL);
    uintptr_t store = USERBASE + PGSIZE - 2;
    CHECK(invoke(SYS_wait, 17, store, 0, 0) == -E_BAD_PROC);
    CHECK(last_int == 17 && last_store == (int *)store && pte_calls == 2);
    ptes[0] = (ptes[0] & ~PTE_W) | PTE_COW;
    ptes[1] = (ptes[1] & ~PTE_W) | PTE_COW;
    CHECK(invoke(SYS_wait, 17, store, 0, 0) == -E_BAD_PROC);
    CHECK((ptes[0] & (PTE_W | PTE_COW)) == PTE_COW);
    CHECK((ptes[1] & (PTE_W | PTE_COW)) == PTE_COW);
    ptes[0] = (ptes[0] | PTE_W) & ~PTE_COW;
    ptes[1] = (ptes[1] | PTE_W) & ~PTE_COW;
    unsigned before = calls;
    ptes[1] &= ~PTE_W;
    CHECK(invoke(SYS_wait, 17, store, 0, 0) == -E_INVAL && calls == before);
    ptes[1] |= PTE_W;
    vma.vm_flags = VM_READ;
    CHECK(invoke(SYS_wait, 17, store, 0, 0) == -E_INVAL && calls == before);
    vma.vm_flags |= VM_WRITE;
    uintptr_t bad[] = {0xC0000000, (uintptr_t)-2, USERBASE - 1,
                       USERBASE + 4 * PGSIZE - 2};
    for (size_t i = 0; i < sizeof(bad) / sizeof(bad[0]); i++) {
        CHECK(invoke(SYS_wait, 17, bad[i], 0, 0) == -E_INVAL && calls == before);
    }
    pte_t bits[] = {PTE_V, PTE_U, PTE_R, PTE_W};
    for (size_t i = 0; i < sizeof(bits) / sizeof(bits[0]); i++) {
        pte_t saved = ptes[0];
        ptes[0] &= ~bits[i];
        CHECK(invoke(SYS_wait, 17, USERBASE, 0, 0) == -E_INVAL && calls == before);
        ptes[0] = saved;
    }
    vma.vm_flags |= VM_STACK;
    CHECK(invoke(SYS_wait, 17, USERBASE, 0, 0) == -E_INVAL && calls == before);
    printf("PASS wait validation: null, sizeof(int), overflow, VMA, guard, cross-page PTE permissions\n");

    reset();
    uintptr_t name = USERBASE + 3, image = USERBASE + PGSIZE - 8;
    CHECK(invoke(SYS_exec, name, 16, image, 32) == -E_INVAL_ELF);
    CHECK(last_name == (const char *)name && last_len == 16);
    CHECK(last_binary == (unsigned char *)image && last_size == 32);
    CHECK(tf.epc == UTEXT + 4 && tf.gpr.sp == 0x7fffff80);
    unsigned exec_calls = calls;
    CHECK(invoke(SYS_exec, name, 0, image, 32) == -E_INVAL);
    CHECK(invoke(SYS_exec, name, 16, (uintptr_t)-8, 32) == -E_INVAL);
    CHECK(invoke(SYS_exec, name, 16, image, ((size_t)1 << 32) + 32) == -E_INVAL);
    CHECK(invoke(SYS_exec, name, ((size_t)1 << 32) + 16, image, 32) == -E_INVAL);
    ptes[1] &= ~PTE_U;
    CHECK(invoke(SYS_exec, name, 16, image, 32) == -E_INVAL);
    ptes[1] |= PTE_U;
    ptes[1] &= ~PTE_R;
    CHECK(invoke(SYS_exec, name, 16, image, 32) == -E_INVAL);
    ptes[1] |= PTE_R;
    ptes[2] = 0;
    CHECK(invoke(SYS_exec, name, 16, USERBASE + 2 * PGSIZE, 4) == -E_INVAL);
    CHECK(calls == exec_calls);
    exec_result = 0;
    CHECK(invoke(SYS_exec, name, 16, image, 32) == 0);
    CHECK(tf.epc == UTEXT && tf.gpr.sp == USTACKTOP && tf.status == SSTATUS_SPIE);
    printf("PASS exec validation: argument order/width, cross-page reads, replacement frame preservation\n");

    reset();
    process.mm = NULL;
    CHECK(invoke(SYS_pgdir, 0, 0, 0, 0) == -E_INVAL);
    CHECK(invoke(SYS_exec, USERBASE, 1, USERBASE, 1) == -E_INVAL);
    CHECK(invoke(SYS_wait, 0, USERBASE, 0, 0) == -E_INVAL);
    process.mm = &mm;
    mm.pgdir = NULL;
    CHECK(invoke(SYS_pgdir, 0, 0, 0, 0) == -E_INVAL);
    mm.pgdir = pgdir;
    ptes[0] = (0x100 << PTE_PPN_SHIFT) | PTE_V | PTE_U | PTE_R | PTE_X;
    ptes[1] = (0x101 << PTE_PPN_SHIFT) | PTE_V | PTE_U | PTE_R | PTE_W;
    ptes[2] = PTE_V | PTE_R; /* supervisor-only */
    ptes[3] = PTE_V | PTE_U | PTE_W; /* invalid RISC-V leaf */
    CHECK(invoke(SYS_pgdir, 0, 0, 0, 0) == 0);
    CHECK(strstr(output, "0x0000000000200000") != NULL);
    CHECK(strstr(output, "r-xu") != NULL && strstr(output, "rw-u") != NULL);
    CHECK(strstr(output, "0x0000000000203000, 0x0000000000204000") == NULL);
    CHECK(strstr(output, "0x0000000000202000, 0x0000000000203000") == NULL);
    printf("PASS pgdir: actual user leaves and actual permissions; no address space\n");
    printf("PASS module1 native: %u assertions (process operations are test doubles)\n", checks);
    return 0;
}
