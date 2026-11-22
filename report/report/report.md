# 实验报告

## 实验基本信息

| 项目 | 内容 |
|------|------|
| **实验名称** | Lab4：进程管理（虚拟内存页操作、内核线程创建与调度） |
| **小组成员** | 2512621-尹雯婕；2512752-韩硕；2511461-张壹钧 |
| **完成日期** | 2026-11-18 |

### 小组分工
| 成员 | 负责的练习/模块 |
|------|----------------|
| 2512621-尹雯婕 | 补齐 Lab2、Lab3 代码，实现 `page_remove`、`page_insert`，完成 Challenge 1、Challenge 2 |
| 2512752-韩硕 | 进程（内核线程）创建及初始化 |
| 2511461-张壹钧 | 进程调度、上下文切换，实现模块三 `cpu_idle`、`proc_ run`、`schedule`、 `switch_to` |

实验报告按各自实现的功能模块分工撰写。

---

## 一、实验目的

本实验旨在前序物理内存管理和中断异常处理的基础上，建立基本的内核线程管理机制，使操作系统能够组织多个执行流、创建可运行线程，并通过调度和上下文切换实现线程的交替执行。

1. **掌握虚拟内存管理机制。** 理解 RISC-V Sv39 多级页表、虚拟内存区域与地址空间的组织方式，掌握页映射的建立、更新和撤销，以及物理页引用计数和 TLB 一致性维护。
2. **掌握进程控制块与内核线程的创建过程。** 理解进程状态、PID、内核栈、父子关系、地址空间及上下文等信息的作用，掌握进程控制块分配、线程资源初始化、登记与就绪状态转换，以及创建失败时的资源回收。
3. **理解进程调度与 CPU 时间的分配。** 掌握空闲线程、进程链表、可运行状态和调度标志的作用，理解调度器如何选择下一个运行线程，并在没有其他可运行线程时返回空闲线程。
4. **掌握上下文切换及线程首次运行机制。** 理解当前进程指针、页表基址、内核栈、保存寄存器、返回地址及 Trap 现场之间的关系，掌握从旧线程保存现场到新线程恢复现场的过程。
5. **理解内核共享数据的同步与保护。** 掌握临界区的中断状态保存、关闭及恢复机制，理解其对内存分配、进程登记及调度切换的意义，以及嵌套调用时保持中断状态一致的必要性。
6. **培养系统开发与综合调试能力。** 通过 AI 提示词设计、分模块实现、代码复核和 QEMU 运行测试，验证内存管理、线程创建和调度机制能否协同工作，理解操作系统各子系统之间的依赖关系。

---

## 二、实验环境

### AI 工具使用情况

| 成员 | AI 编程工具 | 底层模型 | 备注 |
|------|------------|---------|------|
| 2512621-尹雯婕 | Claude | Claude Fable 5.1 Medium |  |
| 2512752-韩硕 | ChatGPT | ChatGPT-6.2 sol |  |
| 2511461-张壹钧 | Codex vscode插件 | ChatGPT-6.2 sol |  |

---

## 三、实验整体逻辑分析

### 2.1 本章节的逻辑主线

本章围绕**从单一内核执行流到多个内核线程的管理与运行**展开。Lab2 已建立物理内存管理机制，Lab3 已提供中断异常处理和现场保存、恢复能力。本实验将这些基础能力与虚拟内存、进程管理、调度机制结合，使内核能够创建执行实体、维护其运行状态，并在多个线程之间切换 CPU 的执行权。

整个实验由三个相互依赖的功能模块组成：

| 功能模块 | 核心问题 | 提供的能力 |
|----------|----------|------------|
| 虚拟内存页操作（A） | 线程运行需要的内存如何管理？ | 管理物理页及虚拟页映射，维护引用计数与 TLB，为页表、进程控制块和内核栈等资源的管理提供基础 |
| 进程创建及初始化（B） | 操作系统如何产生一个可运行的线程？ | 建立进程控制块，分配内核栈和 PID，准备寄存器现场、入口及参数，登记线程并将其置为可运行状态 |
| 进程调度与切换（C） | 已创建的线程怎样真正获得 CPU？ | 根据进程状态和调度标志选择运行对象，切换当前线程、页表和寄存器上下文，使线程能够开始或继续执行 |

A 模块完善内存资源管理，B 模块利用内存和现场管理机制构建可运行线程，C 模块则把这些线程交给 CPU 执行。三者共同形成“准备运行资源—创建线程—选择线程—切换现场—执行线程”的基本过程。其中 Lab3 的 Trap 现场恢复与本实验线程首次运行相衔接，而中断状态保护贯穿共享资源维护和调度等关键操作。

需要注意，本实验的内核线程共享内核地址空间，虽已建立后续进程管理所需的基础结构，但并未实现完整的用户进程地址空间复制、用户态程序加载及进程退出回收机制。

### 2.2 功能的逐步实现

1. **建立内存与中断基础。** 内核由 `kern_init` 开始初始化，首先通过 `pmm_init` 初始化物理内存分配器及页表，再设置中断异常入口，并通过 `vmm_init` 初始化与检查虚拟内存区域管理。只有具备可靠的内存分配和现场恢复机制，后续线程创建与切换才有基础。
2. **完善虚拟页映射操作。** 实现 `page_remove` 与 `page_insert`，借助 `get_pte` 查找或创建末级页表项，正确处理无映射、同页重复映射及异页替换等情况，使页表记录、物理页引用计数与地址翻译缓存保持一致。
3. **建立线程管理结构与初始线程。** `proc_init` 初始化进程管理结构，将内核当前的执行现场组织为 `idleproc`，并创建初始线程 `initproc`。空闲线程为系统提供没有其他可运行任务时的执行入口，初始线程则用于验证新线程能够从创建进入实际执行。
4. **实现内核线程的创建流程。** `kernel_thread` 将线程入口函数和参数组织为初始 Trap 现场，然后通过 `do_fork` 创建线程。`alloc_proc` 分配并初始化进程控制块，创建流程为其准备内核栈、PID 和其他资源；`copy_mm` 处理地址空间关系，`copy_thread` 设置新线程首次运行所需的 `trapframe` 和 `context`。线程资源准备完成后才能登记并进入可运行状态，确保调度器获得的是已完成初始化的执行实体。
5. **启动调度并切换线程。** 时钟初始化及开中断后，`cpu_idle` 根据调度需求进入 `schedule`，调度器从进程管理结构中选择可运行线程，并调用 `proc_run`。切换过程将目标线程设为 `current`，处理相应页表设置，再由汇编函数 `switch_to` 保存旧线程的返回地址、栈指针及被调用者保存寄存器，恢复新线程的上下文。调度和切换期间需要妥善保存、关闭及恢复中断状态。
6. **完成新线程首次运行及整体验证。** 新线程的上下文被预先设为进入 `forkret`，随后经 `forkrets` 与 `__trapret` 恢复初始 Trap 现场，通过 `sret` 到达 `kernel_thread_entry`，最终执行指定的线程函数。已经运行过的线程则可通过恢复此前保存的上下文继续执行。通过 PMM、Process Create、Schedule 三项测试，分别检查基础内存管理、线程创建和调度切换，并确认完整执行链能够运行。

### 2.3 内核运行主流程

```mermaid
flowchart TD
    START[内核初始化 kern_init] --> A[物理内存与页表初始化]
    A --> TRAP[中断异常入口初始化]
    TRAP --> VMM[vmm_init 虚拟内存区域管理]
    VMM --> B[proc_init 创建初始线程]
    B --> IRQ[时钟初始化并开启中断]
    IRQ --> IDLE[cpu_idle 空闲线程]
    IDLE --> SCHED[schedule 选择可运行线程]
    SCHED --> RUN[proc_run 更新当前线程]
    RUN --> SWITCH[switch_to 保存和恢复上下文]
    SWITCH --> FIRST{是否首次执行}
    FIRST -->|是| RESTORE[forkret 与 Trap 现场恢复]
    RESTORE --> ENTRY[kernel_thread_entry 调用线程函数]
    FIRST -->|否| CONT[继续此前的执行位置]
    ENTRY --> TASK[线程运行]
    CONT --> TASK
```

图中内存初始化阶段包含物理内存初始化及页表检查；中断异常入口设置完成后，`vmm_init` 进一步检查虚拟内存区域管理，随后进入 `proc_init`。在本实验的启动过程中，初始内核线程由调度器选中并完成首次运行，正常输出预期信息。完整的线程退出与回收机制不属于本次实验已实现的范围。

---

## 四、实验内容与实现

### 功能模块一：虚拟内存页操作及旧实验代码补齐

**负责人： 2512621-尹雯婕**

#### 模块功能描述

**需要实现/修改的函数：**

```c
void page_remove(pde_t *pgdir, uintptr_t la);
int page_insert(pde_t *pgdir, struct Page *page,
                uintptr_t la, uint32_t perm);
```

两个函数位于 `kern/mm/pmm.c`。其中 `pgdir` 是根页表的内核虚拟地址，`la` 为目标虚拟地址，`page` 为目标物理页的管理描述符指针，`perm` 为请求设置的访问权限。

**功能说明：**

- `page_remove`：查找并撤销指定虚拟页的映射；减少对应物理页的引用计数，仅在引用归零时释放物理页，并使旧 TLB 翻译失效。
- `page_insert`：建立或更新虚拟页到指定物理页的映射。根据原映射是否存在、是否指向同一物理页，正确调整引用计数及权限，并更新 TLB 状态。
- 两者利用框架已有的 `get_pte` 定位最终页表项；`get_pte` 返回页表项的地址，而 `*ptep` 表示该页表项的内容。`pte2page(*ptep)` 则返回被映射物理页的管理描述符地址。

#### Lab2、Lab3 代码补齐

本实验以此前完成的 Lab3 代码包为基础，按 Lab4 原有标记迁入必要的实现。

| 来源 | 目标文件 | 补齐内容 |
|------|----------|----------|
| Lab2 | `kern/mm/pmm.c` | `page_init`：获取物理内存信息，设置映射偏移和物理页描述符数组，将剩余可用页交给分配器 |
| Lab2 | `kern/mm/default_pmm.c` | Best-fit 初始化、最小适配块查找、分配切分、释放及相邻空闲块合并、空闲页数统计与管理器接口 |
| Lab3 | `kern/trap/trap.c` | `interrupt_handler`、`exception_handler`：中断分类、时钟事件更新、异常处理 |
| Lab3 | `kern/trap/trapentry.S` | `RESTORE_ALL` 恢复 CSR 和通用寄存器；在 `__alltraps` 中通过 `mv a0, sp`、`jal trap` 调用 C 语言处理函数 |

迁移时使用 Lab4 的 `default_pmm_manager` 接口连接 Best-fit，并保留框架的原始自检；将缺失的 `best_fit_pmm.h` 引用统一为已有的 `default_pmm.h`。旧 Lab3 的定时关机默认关闭，避免在 Lab4 线程执行期间提前结束；保留 Lab4 新增的 `forkrets` 入口及页表、内核堆初始化流程。

#### 最终提示词

以下提示词依据实际提供给 AI 的两张截图整理，保留原有实现要求和接口约束。

##### （1）`page_remove` 的最终提示词

````markdown
编写：
void page_remove(pde_t *pgdir, uintptr_t la);

函数作用：删除虚拟地址 la 所在虚拟页的映射，并正确维护对应物理页的引用计数。

可以使用的接口包括：
- get_pte(pgdir, la, create)：查找页表项，返回页表项地址；create 为 0 时不创建缺失的页表。
- PTE_V：页表项有效标志。
- pte2page(pte)：根据页表项内容找到物理页的管理描述符。
- page_ref_dec(page)：引用计数减一，并返回减少后的计数。
- free_page(page)：释放一个物理页。
- tlb_invalidate(pgdir, la)：使对应地址的旧翻译缓存失效。

实现要求：
1. 查找 la 对应的页表项，不允许为了删除映射而创建新页表。
2. 如果找不到页表项，直接返回。
3. 如果页表项无效，直接返回。
4. 如果存在有效映射，找到对应物理页，将其引用计数减一。
5. 只有引用计数变成 0 时，才释放物理页；仍有其他引用时保留物理页。
6. 清空当前页表项，并使相关 TLB 翻译失效。
7. 重复删除同一地址应当安全，不得重复释放物理页。
8. 不回收中间层页表页，不修改其他映射。

请给出 page_remove 的完整实现，暂时直接在这个函数中完成操作，不额外添加辅助函数。
````

##### （2）`page_insert` 的最终提示词

````markdown
实现：
int page_insert(pde_t *pgdir, struct Page *page,
                uintptr_t la, uint32_t perm);

作用：把虚拟地址 la 所在页映射到 page 对应的物理页，权限设为 perm。

项目上下文：
- pde_t、pte_t 均为 uintptr_t 的类型别名。
- struct Page 是物理页管理描述符。
- PTE_V 定义为 0x001。
- NULL、E_NO_MEM 已定义。

以下接口均已提供，不要重复实现：
- get_pte(pgdir, la, create)：返回页表项指针；create=1 时允许创建缺失页表，失败返回 NULL。
- pte2page(*ptep)：根据有效页表项取得物理页描述符。
- page_ref_inc(page)、page_ref_dec(page)：引用计数加一、减一，返回修改后的计数。
- page_remove(pgdir, la)：删除旧映射、减少旧页引用，归零时释放旧页，并处理 TLB。
- page2ppn(page)：返回物理页号。
- pte_create(ppn, perm)：返回 (ppn << 10) | PTE_V | perm。
- tlb_invalidate(pgdir, la)：使对应旧地址翻译失效。

实现要求：
1. 使用 get_pte(pgdir, la, 1)；失败返回 -E_NO_MEM，不能改变目标页引用。
2. 原地址无映射：新页引用加一。
3. 原地址映射到另一物理页：正确增加新页引用，并调用已有 page_remove 撤销旧映射。
4. 原地址已映射到同一物理页：引用净变化为零，避免误释放，但仍更新权限。
5. 写入新页表项，处理 TLB，成功返回 0。

只生成 page_insert 函数，不添加宏、类型定义或辅助函数。
````

#### 实现迭代过程

本模块经过提示词完善和生成代码复核两个阶段，最终实现完成后合入小组工程。

##### 第一次迭代：明确功能与边界条件

初始提示词先描述 `page_remove` 的删除目标、可用接口和引用计数规则，并要求直接实现函数。生成结果采用 `get_pte(pgdir, la, 0)` 查找，检查空指针和有效位后处理引用计数、清空页表项和 TLB。代码逻辑基本正确。

**发现的问题及改进：** 如果只说明功能而缺少项目上下文，AI 容易假设其他版本的类型、宏和页表项构造方式。随后补充了已有宏和函数签名等上下文，特别是在 `page_insert` 提示词中明确 `pte_create` 的实际编码公式及 `-E_NO_MEM` 的返回约定，同时限定只能使用已有接口。

##### 第二次迭代：复核引用计数与特殊场景

对生成的 `page_insert` 重点检查了同页重映射与异页替换。若直接删除原映射再插入，且新旧物理页恰好相同，唯一的引用可能被错误释放。因此要求识别同页情况，直接更新权限并保持引用计数不变。对于不同物理页，则撤销旧映射并建立新映射。

| 原映射情况 | 处理方式 | 引用计数的最终变化 |
|------------|----------|-------------------|
| 无有效映射 | 建立新映射 | 新页 +1 |
| 已映射同一物理页 | 就地更新权限 | 不变 |
| 已映射另一物理页 | 撤销旧映射、建立新映射 | 旧页 −1，新页 +1 |
| 页表分配失败 | 返回 `-E_NO_MEM` | 目标数据页的引用计数不变 |

删除操作同样需要检查页表项不存在、无效以及重复删除等情况。删除一条映射并不意味着必须释放物理页；仍有其他有效引用时，物理页继续保留，当前页表项仍应清零。

复核时还区分了两类内存不足：目标数据页的引用计数尚未变化，但原 `get_pte` 可能已分配部分中间页表并设置其引用。注释中应准确限定为“目标数据页引用不变”，而不是“任何页的引用计数都未变化”。

**最终结果：** 小组工程编译通过，内核内存自检通过，QEMU 中 `[Test PMM] PASS` 已实际出现；详见第五节。

### 功能模块二：进程创建及初始化

**负责人：2512752-韩硕**

#### 模块功能描述

**需要实现的函数：**

```c
static struct proc_struct *alloc_proc(void);
void proc_init(void);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static void copy_thread(struct proc_struct *proc, uintptr_t esp,
                        struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
```

以上六个函数均位于 `kern/process/proc.c` 中，共同完成内核线程的创建与初始化，为后续的进程调度和上下文切换提供基础。

**功能说明：**

- `alloc_proc`：申请进程控制块（PCB），初始化进程状态、PID、页表地址、上下文及链表结点等信息。
- `proc_init`：初始化进程链表和哈希表，建立空闲线程 `idleproc`，并创建初始内核线程 `initproc`。
- `kernel_thread`：将线程入口函数及参数保存到初始 Trap 现场中，并调用 `do_fork` 创建线程。
- `do_fork`：分配进程控制块和内核栈，初始化线程资源，分配 PID，将线程登记到进程链表和哈希表中，最后设置为可运行状态。
- `copy_thread`：将初始 Trap 现场复制到新线程的内核栈中，并设置线程首次运行时的返回地址和栈指针。
- `copy_mm`：处理新线程的地址空间关系。本实验中的内核线程共享内核页表，因此无需复制独立的地址空间。

本模块完成后，系统能够创建具有独立 PCB、内核栈和寄存器上下文的内核线程，并将其交给调度器执行。线程创建过程中若出现资源分配失败，还需要释放已经申请的资源，避免内存泄漏。

#### 最终提示词

**[PROMPT] 任务说明**

使用 C 语言实现内核线程的创建与初始化功能，包括进程控制块分配、内核栈初始化、线程运行现场构造、进程登记以及初始线程的创建。

**[RELY] 上下文信息**

- 使用已有的 `struct proc_struct`、`struct context`、`struct trapframe` 数据结构。
- 使用已有的全局变量 `proc_list`、`hash_list`、`nr_process`、`idleproc`、`initproc`、`current`。
- 复用 `kmalloc`、`kfree`、`setup_kstack`、`put_kstack`、`get_pid`、`hash_proc`、`find_proc`、`wakeup_proc` 等接口。
- 内核线程共享内核地址空间，使用 `boot_pgdir_pa` 作为根页表物理地址。
- 使用 `local_intr_save` 和 `local_intr_restore` 保护进程管理结构的修改。

**[GUARANTEE] 接口清单**

```c
static struct proc_struct *alloc_proc(void);
void proc_init(void);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static void copy_thread(struct proc_struct *proc, uintptr_t esp,
                        struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
```

**[SPECIFICATION] 行为规范**

1. `alloc_proc` 分配并初始化 PCB，将状态设为 `PROC_UNINIT`，PID 设为 -1，初始化页表地址及链表结点，分配失败返回 `NULL`。

2. `proc_init` 初始化进程链表和哈希表，创建 PID 为 0 的 `idleproc`，复用启动内核栈并设置调度标志。随后创建 PID 为 1 的 `initproc`，令其执行 `init_main`。

3. `kernel_thread` 构造初始 `trapframe`，通过 `s0` 和 `s1` 保存线程函数地址及参数，将 `epc` 设置为 `kernel_thread_entry` 的地址，正确设置 `sstatus` 后调用 `do_fork`。

4. `do_fork` 检查进程数量上限，分配 PCB 和内核栈，设置父线程关系，完成地址空间及运行现场初始化。在中断保护下分配 PID、登记进程并更新进程计数，随后唤醒线程。创建失败时释放已申请的资源，并返回相应错误码。

5. `copy_thread` 将初始 Trap 现场复制到新线程内核栈中，将 `context.ra` 设置为 `forkret` 的地址，将 `context.sp` 设置为新线程 Trap 现场的地址。

6. `copy_mm` 保持 `mm` 为 `NULL`，沿用内核页表，返回 0。

请按函数依赖顺序输出上述六个函数的完整实现，复用已有接口，并保证初始化结果和线程首次运行路径正确。

#### 实现迭代过程

##### 第一次迭代：完成线程创建的基本功能

首先明确六个函数之间的调用关系，根据已有的数据结构和辅助函数设计提示词，借助 AI 生成初步代码。

通过 `alloc_proc` 分配并初始化 PCB，通过 `kernel_thread` 构造线程的初始运行现场，再由 `do_fork` 完成内核栈分配、PID 分配、进程登记和状态设置。

**发现的问题及改进：**

在检查生成代码时，发现原有的 `set_proc_name` 函数固定复制 15 个字节，直接传入 `"idle"` 或 `"init"` 可能造成越界读取。因此改用 `memcpy`，按照字符串的实际长度完成名称初始化。

```c
memcpy(idleproc->name, "idle", sizeof("idle"));
memcpy(initproc->name, "init", sizeof("init"));
```

##### 第二次迭代：完善运行现场与资源管理

进一步检查新线程首次运行时的寄存器设置，确保 `context` 和 `trapframe` 能够与调度模块及汇编入口正确衔接。

| 关键字段 | 设置内容 | 作用 |
|----------|----------|------|
| `context.ra` | `forkret` 的地址 | 确定首次上下文切换的入口 |
| `context.sp` | `trapframe` 的地址 | 设置新线程的初始栈指针 |
| `tf.epc` | `kernel_thread_entry` 的地址 | 确定执行 `sret` 后的入口 |
| `tf.gpr.s0` | 线程函数地址 | 保存需要执行的函数 |
| `tf.gpr.s1` | 线程函数参数 | 在线程启动时传递参数 |

同时检查了 `do_fork` 的错误处理过程。当内核栈或其他资源分配失败时，通过相应的清理分支释放已申请的资源，避免内存泄漏。对于 PID 分配、链表登记和进程计数等共享数据的修改，使用关中断机制进行保护。

#### 最终结果

完成代码合并后，通过 QEMU 运行及 `make grade` 进行验证。`Process Create` 测试通过，说明空闲线程和初始线程的 PID、运行状态、父子关系、内核栈及上下文等信息符合实验要求。

随后，初始线程成功获得 CPU 的执行权，并输出预期的问候信息，验证了线程创建模块与调度模块之间的正确衔接。最终小组三项评分测试均通过，总分为 30/30。

### 功能模块三：进程调度

**负责人： 2511461-张壹钧**

#### 模块功能描述

**需要实现的函数**

```c
void cpu_idle(void);
void schedule(void);
void proc_run(struct proc_struct *proc);
void switch_to(struct context *from, struct context *to);
```

`cpu_idle` 和 `proc_run` 位于 `kern/process/proc.c`，`schedule` 位于 `kern/schedule/sched.c`，`switch_to` 由 `kern/process/switch.S` 实现。`proc` 指向将要运行的进程控制块，`from` 和 `to` 分别指向旧线程和目标线程的上下文。

**功能说明**

- `cpu_idle` 持续检查当前线程的 `need_resched`，标记置位时调用 `schedule`。
- `schedule` 从进程链表中轮转查找就绪线程，并更新被选中线程的 `runs`。
- `proc_run` 在本地中断屏蔽期间更新 `current`、切换根页表，再调用 `switch_to`。
- `switch_to` 按 `struct context` 的字段顺序保存旧线程的寄存器，并恢复目标线程的执行现场。

本实验采用协作式轮转调度。启动时由 `idleproc` 发起调度，已运行的内核线程可以主动让出 CPU。时钟中断负责计数和预约下一次定时事件。

#### 最终提示词：
[PROMPT]
补齐 RV64/Sv39 uCore Lab4 功能模块三，让 idleproc 调度 initproc 等就绪内核线程。保留实验标记。

[RELY]
复用 struct proc_struct、struct context、proc_list、current、idleproc、PROC_RUNNABLE、list_next、le2proc、list_link。使用 local_intr_save、local_intr_restore、write_csr、SATP_MODE_SV39、RISCV_PGSHIFT、flush_tlb、LOAD、STORE、REGBYTES。

[GUANRANTEE]
实现 kern/process/proc.c 的 cpu_idle、proc_run，kern/schedule/sched.c 的 schedule 和 kern/process/switch.S 的全局 switch_to。make qemu 输出 initproc 问候，make grade 的 Schedule 项通过。

[SPECIFICATION]
1. cpu_idle 循环检查 current 的 need_resched，置位才调用 schedule。
2. schedule 屏蔽本地中断并清除调度标记。空闲线程从首项起扫，普通线程从自身后继起环扫一圈，跳过表头和非就绪项，最后可选自身。无就绪项则选 idleproc。选中者 runs 加一，仅在目标变化时调用 proc_run。
3. proc_run 遇到当前线程直接返回。切换时关中断，记录旧 PCB 并更新 current。按 64 位格式写 satp，Sv39 模式占高 4 位，PPN 为目标 pgdir 右移 RISCV_PGSHIFT，ASID 为 0。随即刷新 TLB。共享页表也要切换上下文。schedule 和 proc_run 切回原线程时各自恢复保存的中断状态。
4. switch_to 的 a0/a1 指向旧/新上下文，按 context 的 8 字节槽位保存旧 ra、sp、s0–s11，再恢复新上下文并返回。新线程经 forkret → forkrets → __trapret → kernel_thread_entry 启动，旧线程从原切换点续行。


#### 实现迭代过程

##### 第一次迭代：明确接口与边界条件

检查原始骨架时，`make` 在链接阶段报告 `undefined reference to cpu_idle`。编写提示词时先对照 `kern_init` 到 `switch_to` 的调用链，明确四个待实现的接口。`proc_init` 已为 `idleproc` 设置 `need_resched`，并将 `initproc` 登记为就绪线程，因此调度实现可以直接复用现有的进程链表、状态和初始上下文。

**发现的问题及改进**

框架中的 `lsatp` 按 Sv32 编码，Lab4 的启动页表采用 Sv39。为此，提示词明确 `satp` 的 64 位布局。实现将 `SATP_MODE_SV39` 放入高 4 位，ASID 置 0，并由根页表物理地址得到低 44 位的 PPN。写入 `satp` 后调用 `flush_tlb`，再切换寄存器现场。

##### 第二次迭代：复核轮转选择与上下文恢复

`schedule` 先保存并屏蔽本地中断，清除当前线程的 `need_resched`。遍历时跳过链表头，仅选择 `PROC_RUNNABLE` 的线程。被选中的线程每次都增加一次 `runs`，目标发生变化时才调用 `proc_run`。

| 调度情况 | 处理方式 |
|----------|----------|
| 当前线程是 `idleproc` | 从进程链表的首个进程结点开始查找 |
| 当前线程是普通线程 | 从当前线程的后继结点开始环形扫描 |
| 只有当前普通线程就绪 | 绕回后选中当前线程并更新 `runs` |
| 链表为空或没有普通线程就绪 | 选 `idleproc` 继续执行 |

`proc_run` 在更新 `current` 前记录旧 PCB。即使两个内核线程共享根页表，也要通过 `switch_to` 切换各自的栈和寄存器。汇编按 8 字节槽位保存并恢复 `ra`、`sp` 和 `s0` 至 `s11`。旧线程切回后，从调用点继续执行，`proc_run` 和 `schedule` 依次恢复各自保存的中断状态。

首次调度新线程时，`copy_thread` 预置的返回地址指向 `forkret`。执行经过 `forkrets` 和 `__trapret`，恢复 `trapframe` 后由 `sret` 进入 `kernel_thread_entry`。对 `initproc` 来说，此时会调用 `init_main`。

**最终结果**

第五节记录的初次评分遇到了 QEMU 启动参数兼容问题。改用 `-kernel` 直接加载注入评分测试的镜像后，实际输出 `[Test Schedule] PASS`，两个测试线程均获得执行，`initproc` 也输出了 PID 和问候。问候结束后进入框架的 `do_exit`。

---

### Challenge 1：中断状态的保存与恢复

**负责人：** 2512621-尹雯婕

**问题：** 说明 `local_intr_save(intr_flag); ... local_intr_restore(intr_flag);` 是如何实现开关中断的。

在本实验的 `kern/sync/sync.h` 中，相关宏与函数如下：

```c
#define local_intr_save(x) \
    do { x = __intr_save(); } while (0)
#define local_intr_restore(x) __intr_restore(x);

static inline bool __intr_save(void) {
    if (read_csr(sstatus) & SSTATUS_SIE) {
        intr_disable();
        return 1;
    }
    return 0;
}

static inline void __intr_restore(bool flag) {
    if (flag) {
        intr_enable();
    }
}
```

`SSTATUS_SIE` 为 `0x00000002`，用于检查 `sstatus` 中的 SIE 位。执行保存宏时，`__intr_save` 读取 SIE：原先开启中断时，调用 `intr_disable()` 清除该位，并返回 1；原先已关闭时，直接返回 0。返回值被保存到 `intr_flag`。在 S 态执行时，清除该位可以屏蔽受其控制的中断，但不会阻止同步异常。

退出临界区时，`__intr_restore` 根据保存的 `intr_flag` 决定是否调用 `intr_enable()` 设置 SIE。两种情况如下：

| 进入前 SIE | 保存的 `intr_flag` | 临界区 SIE | 退出后 SIE |
|-----------:|-------------------:|------------:|------------:|
| 1 | 1 | 0 | 1 |
| 0 | 0 | 0 | 0 |

恢复操作不能无条件开启中断，否则嵌套临界区可能提前失去保护。例如，外层临界区保存 1 并关闭中断，内层进入时发现 SIE 已为 0，因而保存 0。内层退出时保持关中断，外层操作完成后才依据其保存的 1 恢复中断。这保证了在正常配对调用且临界区内未自行开中断的前提下，退出后的中断使能状态与进入前一致。

在 `alloc_pages`、`free_pages` 等操作中，这种机制保护了共享的空闲页链表及页计数。在本实验的单核场景中，可以避免受该机制控制的中断在共享结构修改过程中打断临界区；多核环境还需其他同步机制。

### Challenge 2：深入理解不同分页模式的工作原理

**负责人：** 2512621-尹雯婕

#### （1）`get_pte` 中为何存在两段相似代码？结合 Sv32、Sv39、Sv48 分析

本实验中的 `get_pte` 采用 Sv39 三级页表。在普通 4KB 页的查找路径中，虚拟地址划分为三个 9 位索引和一个 12 位页内偏移。根页表已存在，因此在返回最终页表项之前，需要依次确保两张下级页表存在。

两段代码分别操作 `pdep1` 与 `pdep0`。每段都检查当前页表项的有效位；若无效且 `create` 为 1，则分配一个物理页用于存放下一级页表，设置引用计数、清零该页并建立上级页表项与新页表的联系；否则在不能创建或创建失败时返回 `NULL`。两段代码形式相似，是因为多级页表的每一级都采用相同的“按索引查找页表项，再进入下一级”的组织方式。

| 分页模式 | 有效虚拟地址位数 | 页表层数 | 各级索引位数 | 页内偏移 | 每项大小 | 每张页表项数 |
|----------|----------------:|---------:|-------------|----------:|---------:|-------------:|
| Sv32 | 32 | 2 | 10 + 10 | 12 位 | 4 字节 | 1024 |
| Sv39 | 39 | 3 | 9 + 9 + 9 | 12 位 | 8 字节 | 512 |
| Sv48 | 48 | 4 | 9 + 9 + 9 + 9 | 12 位 | 8 字节 | 512 |

三种模式的基本页大小均为 4KiB，因此在根页表已存在、查找普通 4KiB 叶子项的条件下，Sv32、Sv39、Sv48 分别需要处理 1、2、3 层中间页表。更多的层级可以覆盖更大的虚拟地址空间，但也可能增加页表内存占用和遍历开销。高层叶子项表示大页映射时，可提前结束遍历。本实验的 `get_pte` 针对普通末级页表项的查找路径进行操作。

#### （2）是否应将页表项查找和页表页分配拆分？

当前 `get_pte(pgdir, la, create)` 将两种行为放在同一个函数中，通过 `create` 参数区分调用目的。`page_remove` 传入 0，只查找已有页表项；`page_insert` 传入 1，允许补齐缺失的中间页表。

这种设计的优点是查找和创建共用多级页表遍历逻辑，减少代码重复，适合本次规模较小的实验。不足在于函数兼具查询和修改系统状态的能力，调用者若误传 `create`，可能分配不需要的内存，且创建路径还必须处理分配失败及部分创建等情况。

因此，本组认为当前实验没有必要强制拆分。对于更复杂的系统，可提供含义明确的两个对外接口，如 `lookup_pte` 和 `get_or_create_pte`，同时保留共用的内部遍历逻辑，并将页表页分配、清零和初始化提取为辅助操作。这样能够在复用代码的同时明确调用者是否允许分配内存，并便于管理失败处理及同步约束。

## 五、测试与验证

### 5.1 编译与运行

在 WSL 中进入仓库的 `code` 目录，依次执行：

```bash
make clean
make
```

编译、链接成功，生成 `bin/kernel` 和 `bin/ucore.img`。编译过程中存在指针类型转换等警告，但未阻止构建。

初次使用 `make grade`，评分脚本报告 0/30，三项测试均缺少成功输出。进一步检查 OpenSBI 启动日志，发现 `Domain0 Next Address` 显示为 `0x0`，内核未按预期开始执行。通过直接使用 QEMU 的 `-kernel` 参数加载内核镜像，解决了当前环境中的启动参数兼容问题，未修改项目的 Makefile 或评分脚本。

```bash
qemu-system-riscv64 -machine virt -nographic -bios default -kernel bin/ucore.img
```

运行结果如下。

![Lab4 内核启动与内存管理自检](./images/kernel_boot.png)

图中 `check_alloc_page()`、`check_pgdir()`、`check_boot_pgdir()`、`kmalloc_init()`、`check_vma_struct()` 和 `check_vmm()` 均显示成功，说明物理内存管理、页映射操作和虚拟内存管理的启动自检通过。随后 init 内核线程正常运行并输出预期字符串。末尾 `process exit!!` 是当前实验框架 `do_exit` 的预设行为。

### 5.2 评分测试验证

在 VS Code 的 WSL Ubuntu 集成终端中进入 Lab4 工程根目录，并输入make grade

![VS Code 的 WSL 集成终端中 make grade 的评分结果](./images/make_grade.png)

| 评分项 | 实际结果 | 验证内容 |
|--------|----------|----------|
| `PMM` | `OK` | 页映射的建立、更新、撤销与引用计数维护 |
| `Process Create` | `OK` | 内核线程创建及初始化 |
| `Schedule` | `OK` | 就绪线程选择、上下文切换与 `initproc` 执行 |

三项测试均通过，评分脚本输出 `Total Score: 30/30`，命令的退出状态为 `0`。

#### 进程创建与初始化测试

本模块通过 `tools/test_lab4.c` 中的 `test_lab4_process_create()` 函数进行验证，主要检查 `proc_init()` 执行完成后两个初始线程的状态。

| 检查项目 | `idleproc` | `initproc` |
|----------|------------|------------|
| PID | 0 | 1 |
| 进程状态 | `PROC_RUNNABLE` | `PROC_RUNNABLE` |
| 父进程 | `NULL` | `idleproc` |
| 内存管理结构 `mm` | `NULL` | `NULL` |
| 内核栈 | 复用 `bootstack` | 新分配的内核栈 |
| 初始上下文 | 尚未保存运行现场 | 已设置首次运行入口和栈指针 |

测试还检查了初始化结束后 `current` 是否指向 `idleproc`，以及 `initproc` 的 `context.ra` 和 `context.sp` 是否均为非零值。

最终 `make grade` 中的 `Process Create` 项显示 `OK`，表明进程创建与初始化符合测试要求。后续 `Schedule` 测试通过，也进一步验证了新线程的初始运行现场能够被正确恢复。

---

## 六、实验总结与收获

### 对操作系统的理解

| 本实验知识点 | 对应操作系统原理及理解 |
|-------------|----------------------|
| Sv39 多级页表 | 虚拟地址通过多级索引定位页表项。硬件进行实际地址翻译，软件的 `get_pte` 则定位页表项供内核维护。 |
| 物理页引用计数 | 同一物理页可以有多个映射引用；删除一条映射时应减少引用，仅在归零时释放。 |
| TLB | 地址翻译缓存需要与页表更新保持一致；撤销或更改映射时，应使相关旧翻译失效。 |
| 中断状态保存与恢复 | 在临界区前记录并关闭中断，退出时依据原状态恢复，支持正常的嵌套调用。 |
| 进程管理与调度 | 通过进程控制块记录线程状态和上下文，调度器选择可运行实体，上下文切换保存旧现场并恢复新现场。 |

操作系统原理中还包括完整的用户进程生命周期、系统调用、缺页处理、页面置换、进程间通信及多核同步等内容。本实验主要实现基础内核线程机制与页映射操作，为后续实验提供必要支持，尚未完整覆盖这些机制。

### AI 协作开发的经验

Function1：本次实验中，AI 辅助开发的重点是将抽象功能要求转化为具体接口约束和边界条件。通过补充项目实际使用的宏、类型、函数行为以及返回值语义，能够减少 AI 对其他版本代码的错误假设。先完成 `page_remove`，再在 `page_insert` 中复用删除逻辑，使实现过程更加清晰。

对于生成结果，需要人工复核引用计数的变化、同页重映射和重复删除等特殊情况，不能仅凭代码可以编译就判断功能正确。实际运行时也应区分编译失败、内核启动失败和功能测试失败。此次初次评分为 0/30，通过检查 OpenSBI 的入口信息发现启动参数不匹配，随后直接加载测试镜像验证三项功能均通过。这个过程进一步说明，AI 的代码生成需要与项目上下文和真实运行结果结合，才能得到可靠结论。

Function2：本次实验通过设计四段式提示词，借助 AI 完成了内核线程创建及初始化功能。在代码生成后，结合已有的数据结构、辅助函数和汇编入口进行检查，并对进程名称初始化等细节进行了修改。

通过本次实验，我进一步理解了进程控制块、内核栈、寄存器上下文和 Trap 现场之间的关系，认识到线程创建不仅需要分配资源，还需要提前准备线程首次运行的现场。同时，我对中断保护和资源分配失败后的清理过程有了更深入的认识。

