#include <default_pmm.h>
#include <defs.h>
#include <error.h>
#include <kmalloc.h>
#include <memlayout.h>
#include <mmu.h>
#include <pmm.h>
#include <sbi.h>
#include <stdio.h>
#include <string.h>
#include <sync.h>
#include <vmm.h>
#include <riscv.h>
#include <dtb.h>

// virtual address of physical page array
struct Page *pages;
// amount of physical memory (in pages)
size_t npage = 0;
// The kernel image is mapped at VA=KERNBASE and PA=info.base
uint_t va_pa_offset;
// memory starts at 0x80000000 in RISC-V
const size_t nbase = DRAM_BASE / PGSIZE;

// virtual address of boot-time page directory
pde_t *boot_pgdir_va = NULL;
// physical address of boot-time page directory
uintptr_t boot_pgdir_pa;

// physical memory management
const struct pmm_manager *pmm_manager;

static void check_alloc_page(void);
static void check_pgdir(void);
static void check_boot_pgdir(void);

// init_pmm_manager - initialize a pmm_manager instance
static void init_pmm_manager(void)
{
    pmm_manager = &default_pmm_manager;
    cprintf("memory management: %s\n", pmm_manager->name);
    pmm_manager->init();
}

// init_memmap - call pmm->init_memmap to build Page struct for free memory
static void init_memmap(struct Page *base, size_t n)
{
    pmm_manager->init_memmap(base, n);
}

// alloc_pages - call pmm->alloc_pages to allocate a continuous n*PAGESIZE
// memory
struct Page *alloc_pages(size_t n)
{
    struct Page *page = NULL;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        page = pmm_manager->alloc_pages(n);
    }
    local_intr_restore(intr_flag);
    return page;
}

// free_pages - call pmm->free_pages to free a continuous n*PAGESIZE memory
void free_pages(struct Page *base, size_t n)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        pmm_manager->free_pages(base, n);
    }
    local_intr_restore(intr_flag);
}

// nr_free_pages - call pmm->nr_free_pages to get the size (nr*PAGESIZE)
// of current free memory
size_t nr_free_pages(void)
{
    size_t ret;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        ret = pmm_manager->nr_free_pages();
    }
    local_intr_restore(intr_flag);
    return ret;
}

//lab2 从上一版迁入物理内存初始化，保留 Lab4 的页表初始化流程
static void page_init(void) {
    extern char end[];
    uint64_t mem_base = get_memory_base();
    uint64_t mem_size = get_memory_size();

    if (mem_base == 0 || mem_size == 0 ||
        mem_size > ~(uint64_t)0 - mem_base) {
        panic("page_init: invalid physical memory information");
    }

    // 当前框架的 nbase 和启动映射均以 DRAM_BASE 为起点
    if (mem_base != DRAM_BASE) {
        panic("page_init: memory base does not match the boot layout");
    }

    uint64_t mem_end = mem_base + mem_size;
    cprintf("physical memory: [0x%016lx, 0x%016lx), %lu bytes\n",
            (unsigned long)mem_base, (unsigned long)mem_end,
            (unsigned long)mem_size);

    // 必须先设置偏移，才能使用 PADDR
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;

    uintptr_t maxpa = PADDR(KERNTOP);
    if (mem_end < maxpa) {
        maxpa = (uintptr_t)mem_end;
    }
    maxpa = ROUNDDOWN(maxpa, PGSIZE);

    if (maxpa <= PADDR(KERNBASE)) {
        panic("page_init: no manageable memory for the kernel");
    }

    // npage 是物理页号的排他上界
    npage = PPN(maxpa);

    uintptr_t kernel_end = (uintptr_t)end;
    if (kernel_end < KERNBASE || kernel_end > KERNTOP) {
        panic("page_init: kernel end is outside the mapped memory");
    }

    // 描述符数组放在内核结束后的页边界
    uintptr_t pages_va = ROUNDUP(kernel_end, PGSIZE);
    uintptr_t pages_pa = PADDR(pages_va);
    size_t page_count = npage - nbase;

    // 先确认整个数组都能放下，再写入描述符
    if (pages_pa > maxpa ||
        page_count > (maxpa - pages_pa) / sizeof(struct Page)) {
        panic("page_init: insufficient memory for Page descriptors");
    }

    pages = (struct Page *)pages_va;

    // 初始将所有页面标记为保留
    for (size_t i = 0; i < page_count; i++) {
        struct Page *p = &pages[i];
        p->flags = 0;
        p->property = 0;
        set_page_ref(p, 0);
        list_init(&p->page_link);
        SetPageReserved(p);
    }

    // 越过描述符数组，并向上对齐到完整页面
    uintptr_t free_begin = ROUNDUP(
        pages_pa + page_count * sizeof(struct Page), PGSIZE);

    cprintf("managed memory: [0x%016lx, 0x%016lx)\n",
            (unsigned long)mem_base, (unsigned long)maxpa);

    if (free_begin < maxpa) {
        size_t free_count = (maxpa - free_begin) / PGSIZE;
        init_memmap(pa2page(free_begin), free_count);

        cprintf("free memory: [0x%016lx, 0x%016lx), %lu pages\n",
                (unsigned long)free_begin, (unsigned long)maxpa,
                (unsigned long)free_count);
    } else {
        cprintf("free memory: no complete pages available\n");
    }
}

static void enable_paging(void)
{
    write_csr(satp, 0x8000000000000000 | (boot_pgdir_pa >> RISCV_PGSHIFT));
}

// boot_map_segment - setup&enable the paging mechanism
// parameters
//  la:   linear address of this memory need to map (after x86 segment map)
//  size: memory size
//  pa:   physical address of this memory
//  perm: permission of this memory
static void boot_map_segment(pde_t *pgdir, uintptr_t la, size_t size,
                             uintptr_t pa, uint32_t perm)
{
    assert(PGOFF(la) == PGOFF(pa));
    size_t n = ROUNDUP(size + PGOFF(la), PGSIZE) / PGSIZE;
    la = ROUNDDOWN(la, PGSIZE);
    pa = ROUNDDOWN(pa, PGSIZE);
    for (; n > 0; n--, la += PGSIZE, pa += PGSIZE)
    {
        pte_t *ptep = get_pte(pgdir, la, 1);
        assert(ptep != NULL);
        *ptep = pte_create(pa >> PGSHIFT, PTE_V | perm);
    }
}

// boot_alloc_page - allocate one page using pmm->alloc_pages(1)
// return value: the kernel virtual address of this allocated page
// note: this function is used to get the memory for PDT(Page Directory
// Table)&PT(Page Table)
static void *boot_alloc_page(void)
{
    struct Page *p = alloc_page();
    if (p == NULL)
    {
        panic("boot_alloc_page failed.\n");
    }
    return page2kva(p);
}

// pmm_init - setup a pmm to manage physical memory, build PDT&PT to setup
// paging mechanism
//         - check the correctness of pmm & paging mechanism, print PDT&PT
void pmm_init(void)
{
    // We need to alloc/free the physical memory (granularity is 4KB or other
    // size).
    // So a framework of physical memory manager (struct pmm_manager)is defined
    // in pmm.h
    // First we should init a physical memory manager(pmm) based on the
    // framework.
    // Then pmm can alloc/free the physical memory.
    // Now the first_fit/best_fit/worst_fit/buddy_system pmm are available.
    init_pmm_manager();

    // detect physical memory space, reserve already used memory,
    // then use pmm->init_memmap to create free page list
    page_init();

    // use pmm->check to verify the correctness of the alloc/free function in a
    // pmm
    check_alloc_page();
    // create boot_pgdir, an initial page directory(Page Directory Table, PDT)
    extern char boot_page_table_sv39[];
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
    boot_pgdir_pa = PADDR(boot_pgdir_va);

    check_pgdir();

    static_assert(KERNBASE % PTSIZE == 0 && KERNTOP % PTSIZE == 0);

    // now the basic virtual memory map(see memalyout.h) is established.
    // check the correctness of the basic virtual memory map.
    check_boot_pgdir();

    kmalloc_init();
}

// get_pte - get pte and return the kernel virtual address of this pte for la
//        - if the PT contians this pte didn't exist, alloc a page for PT
// parameter:
//  pgdir:  the kernel virtual base address of PDT
//  la:     the linear address need to map
//  create: a logical value to decide if alloc a page for PT
// return vaule: the kernel virtual address of this pte
//找到虚拟地址对应的最终页表项，返回该项的地址
pte_t *get_pte(pde_t *pgdir, uintptr_t la, bool create)//pgdir根页表的内核虚拟地址，la要处理的虚拟地址
{
    /*| 宏 | 用途 |
| `PDX1(la)` | 根页表索引 |
| `PDX0(la)` | 下一级页表索引 |
| `PTX(la)` | 最末级页表索引 |
| `PGOFF(la)` | 页内偏移 |*/
    pde_t *pdep1 = &pgdir[PDX1(la)];
    //用虚拟地址的第一个索引，从根页表里找到一个项
    //pte_t *ptep指向某个页表项的指针
    if (!(*pdep1 & PTE_V))//PTE_V 是有效位。这句话检查这个项是否无效
    { 
        struct Page *page;
        //两种情况会失败：1. 调用者不允许创建缺失的页表2. 允许创建，但是分配不到物理页
        if (!create || (page = alloc_page()) == NULL)
        {
            return NULL;
        }
        set_page_ref(page, 1);
        //新分配的物理页的引用计数 ref在管理记录
        uintptr_t pa = page2pa(page);
        //根据物理页的管理描述符，算出它对应的物理地址，并保存在 pa 中
        memset(KADDR(pa), 0, PGSIZE);
        //从这个物理页对应的内核虚拟地址开始，将整整一页的每个字节都设置为 0，KADDR将物理地址转化为内核虚拟地址
        *pdep1 = pte_create(page2ppn(page), PTE_U | PTE_V);
        //取得物理页号，把物理页号放到页表项中规定的位置，再组合标志位，生成一个页表项数值
        //在上一级页表的对应项中，记录新建的下一级页表的物理页号和标志
    }
    //找到下一级页表，再用第二个索引选中其中一个项，取得这个项的地址
    pde_t *pdep0 = &((pte_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
    /*// 读取上级页表项的内容
pde_t entry = *pdep1;
// 从该项中提取下一级页表的物理地址
uintptr_t table_pa = PDE_ADDR(entry);
// 转成内核可以访问的地址，并把它当作页表项数组
pte_t *table = (pte_t *)KADDR(table_pa);
// 选中这张页表中的一个项，取得该项的地址
pde_t *pdep0 = &table[PDX0(la)];*/
    if (!(*pdep0 & PTE_V))
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
        *pdep0 = pte_create(page2ppn(page), PTE_U | PTE_V);
    }
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
    /*// ① 读取 pdep0 指向的页表项
pde_t entry = *pdep0;
// ② 提取最末级页表的物理地址
uintptr_t table_pa = PDE_ADDR(entry);
// ③ 得到该页表的内核虚拟地址
pte_t *table = (pte_t *)KADDR(table_pa);
// ④ 计算目标地址在最末级页表中的索引
size_t index = PTX(la);
// ⑤ 返回目标页表项的地址,不是目标物理页地址
return &table[index];*/
}

// get_page - get related Page struct for linear address la using PDT pgdir
struct Page *get_page(pde_t *pgdir, uintptr_t la, pte_t **ptep_store)
//pte_t **ptep_store指向指针变量，
{
    pte_t *ptep = get_pte(pgdir, la, 0);
    //ptep=页表项的地址，*ptep保存的是页表项里存的内容，0可以保证只读
    if (ptep_store != NULL)
    {
        *ptep_store = ptep;
    }
    //后面是防止出现全零，且还要求有效位为1
    if (ptep != NULL && *ptep & PTE_V)
    {
        return pte2page(*ptep);
        //根据页表项的记录找到对应物理页的管理描述符对应指针
    }
    return NULL;
}

//LAB4 function1 2512621
void page_remove(pde_t *pgdir, uintptr_t la) {
    // 1. 只查找页表项，create = 0，不为删除映射而创建新页表
    pte_t *ptep = get_pte(pgdir, la, 0);
    // 2. 找不到页表项，直接返回
    if (ptep == NULL) {
        return;
    }
    // 3. 页表项无效（没有映射），直接返回
    //    这也保证了重复删除同一地址是安全的：第二次调用时PTE已被清零
    if (!(*ptep & PTE_V)) {
        return;
    }
    // 4. 有效映射：找到对应的物理页描述符
    struct Page *page = pte2page(*ptep);
    // 5. 引用计数减一，仅当减到 0 时才释放物理页
    if (page_ref_dec(page) == 0) {
        free_page(page);
    }
    // 6. 清空当前页表项，并使该虚拟地址对应的TLB翻译失效
    *ptep = 0;
    tlb_invalidate(pgdir, la);
}
int page_insert(pde_t *pgdir, struct Page *page, uintptr_t la, uint32_t perm) {
    // 1. 查找（必要时创建）页表项，失败时直接返回，目标页引用不变
    pte_t *ptep = get_pte(pgdir, la, 1);
    if (ptep == NULL) {
        return -E_NO_MEM;
    }
    // 2. 先给新页引用加一
    //    必须先加后删：若原映射恰好是同一物理页，
    //    先加一可避免 page_remove 把引用减到 0 而误释放该页
    page_ref_inc(page);
    // 3. 原地址已有有效映射
    if (*ptep & PTE_V) {
        struct Page *old = pte2page(*ptep);
        if (old == page) {
            // 同一物理页：撤销刚才的加一，引用净变化为零，仅更新权限
            page_ref_dec(page);
        } else {
            // 另一物理页：撤销旧映射（内部会减旧页引用，归零则释放，并处理TLB）
            page_remove(pgdir, la);
        }
    }
    // 4. 写入新页表项
    *ptep = pte_create(page2ppn(page), perm);
    // 5. 使旧翻译失效
    tlb_invalidate(pgdir, la);
    return 0;
}





// invalidate a TLB entry, but only if the page tables being
// edited are the ones currently in use by the processor.
void tlb_invalidate(pde_t *pgdir, uintptr_t la)
{
    // flush_tlb();
    // The flush_tlb flush the entire TLB, is there any better way?
    asm volatile("sfence.vma %0" : : "r"(la));
}

static void check_alloc_page(void)
{
    pmm_manager->check();
    cprintf("check_alloc_page() succeeded!\n");
}

static void check_pgdir(void)
{
    // assert(npage <= KMEMSIZE / PGSIZE);
    // The memory starts at 2GB in RISC-V
    // so npage is always larger than KMEMSIZE / PGSIZE
    size_t nr_free_store;

    nr_free_store = nr_free_pages();

    assert(npage <= KERNTOP / PGSIZE);
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);

    struct Page *p1, *p2;
    p1 = alloc_page();
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);

    pte_t *ptep;
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
    assert(pte2page(*ptep) == p1);
    assert(page_ref(p1) == 1);

    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);

    p2 = alloc_page();
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
    assert(*ptep & PTE_U);
    assert(*ptep & PTE_W);
    assert(boot_pgdir_va[0] & PTE_U);
    assert(page_ref(p2) == 1);

    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
    assert(page_ref(p1) == 2);
    assert(page_ref(p2) == 0);
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
    assert(pte2page(*ptep) == p1);
    assert((*ptep & PTE_U) == 0);

    page_remove(boot_pgdir_va, 0x0);
    assert(page_ref(p1) == 1);
    assert(page_ref(p2) == 0);

    page_remove(boot_pgdir_va, PGSIZE);
    assert(page_ref(p1) == 0);
    assert(page_ref(p2) == 0);

    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
    free_page(pde2page(pd0[0]));
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
    flush_tlb();

    assert(nr_free_store == nr_free_pages());

    cprintf("check_pgdir() succeeded!\n");
}

static void check_boot_pgdir(void)
{
    size_t nr_free_store;
    pte_t *ptep;
    int i;

    nr_free_store = nr_free_pages();

    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
    {
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
        assert(PTE_ADDR(*ptep) == i);
    }

    assert(boot_pgdir_va[0] == 0);

    struct Page *p;
    p = alloc_page();
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
    assert(page_ref(p) == 1);
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
    assert(page_ref(p) == 2);

    const char *str = "ucore: Hello world!!";
    strcpy((void *)0x100, str);
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);

    *(char *)(page2kva(p) + 0x100) = '\0';
    assert(strlen((const char *)0x100) == 0);

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
    free_page(p);
    free_page(pde2page(pd0[0]));
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
    flush_tlb();

    assert(nr_free_store == nr_free_pages());

    cprintf("check_boot_pgdir() succeeded!\n");
}

// perm2str - use string 'u,r,w,-' to present the permission
static const char *perm2str(int perm)
{
    static char str[4];
    str[0] = (perm & PTE_U) ? 'u' : '-';
    str[1] = 'r';
    str[2] = (perm & PTE_W) ? 'w' : '-';
    str[3] = '\0';
    return str;
}

// get_pgtable_items - In [left, right] range of PDT or PT, find a continuous
// linear addr space
//                  - (left_store*X_SIZE~right_store*X_SIZE) for PDT or PT
//                  - X_SIZE=PTSIZE=4M, if PDT; X_SIZE=PGSIZE=4K, if PT
// paramemters:
//  left:        no use ???
//  right:       the high side of table's range
//  start:       the low side of table's range
//  table:       the beginning addr of table
//  left_store:  the pointer of the high side of table's next range
//  right_store: the pointer of the low side of table's next range
//  return value: 0 - not a invalid item range, perm - a valid item range with
//  perm permission
static int get_pgtable_items(size_t left, size_t right, size_t start,
                             uintptr_t *table, size_t *left_store,
                             size_t *right_store)
{
    if (start >= right)
    {
        return 0;
    }
    while (start < right && !(table[start] & PTE_V))
    {
        start++;
    }
    if (start < right)
    {
        if (left_store != NULL)
        {
            *left_store = start;
        }
        int perm = (table[start++] & PTE_USER);
        while (start < right && (table[start] & PTE_USER) == perm)
        {
            start++;
        }
        if (right_store != NULL)
        {
            *right_store = start;
        }
        return perm;
    }
    return 0;
}
