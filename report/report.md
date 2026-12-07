# Lab5 实验报告

## 实验基本信息

| 项目 | 内容 |
|---|---|
| 实验名称 | Lab5：用户程序 |
| 小组成员 | 2511461-张壹钧、2512752-韩硕、2512621-尹雯婕 |
| 完成日期 | 2026-11-29 |
| 报告更新日期 | 2026-12-03 |

### 小组分工

| 成员 | 负责的练习与模块 |
|---|---|
| 2511461-张壹钧（A） | 模块一、系统调用与异常处理、RESTORE_ALL、Lab3 中断迁移、COW 写缺页异常处理、双 GDB 调试 |
| 2512752-韩硕 | 模块二（除 `do_wait`）、用户进程创建与装载、Lab4 进程初始化迁移、COW 测试与状态转换设计、Challenge 2 |
| 2512621-尹雯婕 | 模块三、模块四、`do_wait`、Lab2 内存管理前置代码、COW 页面共享与引用计数管理 |

实验报告由各成员分别整理自己负责的功能、Spec、Prompt、实现迭代和结果，最后合并。

## 一、实验目的

1. 理解 RISC-V 用户态与内核态之间的切换机制，掌握系统调用的触发、异常处理、参数传递及上下文恢复过程。

2. 掌握用户进程的创建与加载机制，理解 ELF 文件解析、用户地址空间建立、用户栈初始化以及第一个用户程序的启动过程。

3. 掌握用户进程的复制机制，理解进程控制块、内核栈、虚拟内存区域、页表及物理页面之间的关系，实现 fork 系统调用所需的相关功能。

4. 理解进程的完整生命周期，实现进程退出、等待、主动让出 CPU 和终止等功能，掌握进程状态转换、父子进程关系及资源回收机制。

5. 实现 COW（Copy on Write，写时复制）机制，掌握页面共享、页表权限控制、物理页引用计数及写缺页异常处理，减少进程复制过程中不必要的内存开销。

6. 巩固前置实验中的物理内存管理、中断处理、虚拟内存管理与进程调度知识，理解各个操作系统模块之间的协作关系。

7. 通过 QEMU、GDB 及相关测试程序验证系统功能的正确性，培养操作系统内核代码调试、故障定位和资源管理能力。

8. 学习基于 Spec 和 Prompt 的 AI 辅助编程方法，提高需求分析、提示词设计、代码审查及迭代优化能力，并通过实际测试验证生成代码的正确性。
## 二、实验环境

### AI 协作环境

| 成员 | AI 编程工具 | 底层模型 | 备注 |
|---|---|---|---|
| 2511461-张壹钧 | Codex | ChatGPT-6.2 Sol |  |
| 2512752-韩硕 | ChatGPT | ChatGPT 6.2 Sol |  |
| 2512621-尹雯婕 | ChatGPT | ChatGPT 6.2 Sol | |

## 三、实验整体逻辑分析

### 2.1 本章节的逻辑主线

本次实验围绕用户进程管理展开，核心目标是在已有内核线程管理、物理内存管理和虚拟内存管理的基础上，使操作系统具备运行和管理用户程序的能力。

在 Lab4 中，操作系统已经能够创建和调度内核线程，但这些线程始终运行在内核态。本次实验进一步引入用户态进程，通过建立独立的用户地址空间、加载 ELF 可执行文件、构造执行上下文以及切换处理器特权级，使用户程序能够真正运行在 U 态。

用户程序运行过程中，可以通过 ecall 指令主动进入内核，由系统调用机制完成进程创建、程序执行、进程等待、主动让出 CPU 和进程退出等操作。内核完成相应服务后，通过恢复 trapframe 和执行 sret 指令返回用户态，使用户程序继续执行。

在此基础上，实验进一步实现用户进程的复制与生命周期管理，使操作系统能够创建多个用户进程，维护父子进程关系，并在进程结束时正确回收内存和其他资源。

最后，通过引入 COW 写时复制机制，将进程创建时的物理页面深拷贝优化为延迟复制，减少不必要的内存分配，提高进程创建效率。

因此，本次实验形成了从用户程序加载、用户态执行、系统调用、进程复制与调度，到进程退出和资源回收的完整逻辑闭环。

### 2.2 功能的逐步实现

1. **完善前置实验代码**

   首先迁移并检查 Lab2 的物理内存管理、Lab3 的中断处理以及 Lab4 的虚拟内存管理和进程管理代码。这些功能为后续用户页表建立、内存分配、上下文切换和进程调度提供基础支持。

2. **实现功能模块一：用户态系统调用功能**

   完善异常处理函数、系统调用分发函数及各个系统调用接口，同时扩展 RESTORE_ALL 上下文恢复机制，使内核能够正确处理来自用户态的系统调用，并在完成服务后返回用户态。该模块建立了用户程序与操作系统内核之间的交互机制，是后续用户进程管理功能的基础。

3. **实现功能模块二：创建与加载第一个用户进程**

   完善进程初始化、ELF 文件解析、用户地址空间建立及用户程序加载功能。通过构造用户进程的 trapframe，设置用户程序入口地址、用户栈指针和处理器状态，最终利用 sret 指令完成从内核态到用户态的切换，使第一个用户程序能够正常执行。

4. **实现功能模块三：复制用户进程功能**

   在已经具备用户进程运行能力的基础上，实现 do_fork、copy_mm、dup_mmap 和 copy_range 等函数，完成进程控制块、内核栈、执行上下文、虚拟内存区域及物理页面映射的复制，使父进程能够创建新的子进程，并支持多个用户进程独立运行。

5. **实现功能模块四与进程等待机制**

   完善 do_exit、do_yield、do_kill 和 do_wait 等函数，实现进程退出、主动让出 CPU、进程终止及父进程等待与回收子进程的功能。同时正确维护进程状态、父子进程关系和资源引用计数，使用户进程从创建到退出形成完整的生命周期。

6. **实现 Challenge 1：COW 写时复制机制**

   在普通进程复制功能正确运行后，将物理页面的立即深拷贝优化为写时复制。父子进程最初共享物理页面，并通过页表权限和引用计数进行管理。当进程尝试修改共享页面时，通过写缺页异常完成必要的页面复制，实现父子进程之间的数据隔离，同时减少进程创建过程中的内存开销。

7. **分析 Challenge 2：用户程序的预加载机制**

   结合当前实验尚未实现文件系统的特点，分析用户程序在编译和链接阶段被嵌入内核镜像，以及在运行时通过 ELF 解析加载到用户地址空间的过程，并理解其与常规操作系统程序加载机制之间的区别。

8. **进行系统调试与整体验证**

   通过 QEMU、GDB 和相关用户程序测试，验证系统调用、用户进程加载、进程复制、状态转换、内存回收及 COW 机制的正确性。根据实际运行结果定位并修复代码中的问题，最终实现各功能模块之间的协同运行。

## 四、实验内容与实现

### 功能模块一 用户态系统调用功能

**负责人** 2511461-张壹钧

#### 模块功能描述

用户程序通过 `ecall` 请求内核服务。用户库按 Lab5 的约定把调用号放入 `a0`，参数放入 `a1` 至 `a5`。`trap()` 将本次异常现场挂到 `current->tf`，`exception_handler()` 识别来自 U 态的 `CAUSE_USER_ECALL` 后，先将 `epc` 增加四字节，再调用 `syscall()`。这样 `fork` 复制到的返回地址已经指向下一条指令，普通系统调用返回后也会从该位置继续。

#### 核心实现流程

`kern/syscall/syscall.c` 按完整的 RV64 调用号访问分发表。处理函数将 `exit`、`fork`、`wait`、程序替换、`yield` 和 `kill` 分别交给对应的 `do_*` 接口。`sys_getpid()` 读取当前进程号，`sys_putc()` 调用 `cputchar()`，`sys_pgdir()` 遍历当前用户地址空间的实际叶页表项并打印映射和权限。分发器将结果按有符号语义扩展到寄存器宽度后写回 `a0`。

| 输入或场景 | Spec |
|---|---|
| 编号越界或表项为空 | 返回 `-E_INVAL`。范围检查使用完整调用号。 |
| `fork` | 使用零标志、当前用户栈指针和本次 `trapframe`。父进程得到子进程号，子进程由 `copy_thread()` 设置返回值为零。 |
| `waitpid` 写回退出码 | `NULL` 表示省略写回。非空区间按 `sizeof(int)` 检查，先用 `user_mem_check()` 验证 VMA，再逐页检查实际映射，接受普通可写页及合法 COW 页。 |
| `sys_exec` | 按名称、名称长度、ELF 地址、ELF 大小的顺序交给 `do_execve()`。成功后从装载器写入的新入口和用户栈开始，失败时把错误码交给原调用者。 |
| 参数跨页、长度溢出或权限不足 | 在访问缓冲区前检查用户范围、区间长度和各页实际权限。非法区间返回 `-E_INVAL`。 |

#### 最终提示词

```text
[PROMPT]

在 RISC-V uCore Lab5 中完成成员 A 的模块一。把用户程序发出的系统调用接入对应的内核函数，并经异常返回把结果送回用户寄存器。复核已经迁入的双栈恢复，覆盖普通系统调用返回和首个用户进程启动。交付源码改动、各分支的规格和可重复的验收记录。

[RELY]

以 libs/unistd.h 的 SYS_* 和 user/libs/syscall.c 的传参约定为准。从 current->tf 指向的 trapframe 读取寄存器和异常信息。使用 CAUSE_USER_ECALL、trap_in_kernel、SSTATUS_SPP 和 SSTATUS_SIE，复用 SAVE_ALL、RESTORE_ALL、forkrets 与 __trapret。

依赖 do_exit、do_fork、do_wait、do_execve、do_yield 和 do_kill 的进程管理接口。使用 user_mem_check 检查地址区间和虚拟内存区域权限，配合 get_pte 核对实际用户页映射。用 cputchar 输出字符，用 print_trapframe 定位异常。映射检查可使用 PTE_V、PTE_U、PTE_R 和 PTE_W，错误返回使用 libs/error.h 中的定义。验收可从 tools/test_lab5.c 的测试入口开始。

[GUANRANTEE]

完成 kern/trap/trap.c 中 exception_handler 的系统调用分支，以及 kern/syscall/syscall.c 中的 syscall、sys_exit、sys_fork、sys_wait、sys_exec、sys_yield、sys_kill、sys_getpid、sys_putc、sys_pgdir。

使各处理函数在分发表处可见，核对用户态封装与汇编的输入输出约束，复核 kern/trap/trapentry.S 的 RESTORE_ALL。保留实验要求的 lab5 标注，使用现有的启动和进程回收接口。

[SPECIFICATION]

识别来自用户态的 CAUSE_USER_ECALL，在分发前把本次现场的 epc 增加四个字节。a0 是完整的六十四位调用编号，a1 至 a5 是参数。以 NUM_SYSCALLS 检查上界，再检查表项是否为空。越界或空项返回 -E_INVAL，有效请求将有符号结果按寄存器宽度写回 a0。保持指针和长度参数的原宽度，按各处理函数的签名转换整数。其他中断和同步异常沿用已有处理流程。

普通 fork 以零标志把用户栈指针和当前现场交给 do_fork，父进程接收子进程号，子进程从下一条指令继续并得到零。等待时按传入进程号选择子进程，零表示任一子进程。退出码指针可为空，非空时按 sizeof(int) 检查写权限和映射。程序替换按名称、名称长度、映像地址、映像大小的顺序调用 do_execve。成功时使用装载器设置的入口与栈，失败时传回错误码。

退出、让出和终止交给相应的进程接口。退出成功后进入进程回收流程，让出后由现有调度入口处理重新调度。取进程号返回 current->pid，字符输出通过 cputchar，成功返回零。页表查看展示当前进程有效的用户虚拟页与实际权限，无用户地址空间时返回参数错误。处理用户缓冲区时先检查区间端点是否溢出，再逐页核对地址、读写权限与映射。写回结果的处理层使用安全的用户内存复制接口。

修正用户态调用封装中的参数读取方式。每个包装函数只提供其实际参数，其余寄存器参数显式补零。让内联汇编的参数及返回值与寄存器宽度一致，回到 C 代码后再按接口类型转换，正确保留负错误码。

异常返回先屏蔽当前中断，再根据保存的 SSTATUS_SPP 设置 sscratch。回用户态时写入当前进程的内核栈顶，回内核态时置零。写回 sstatus 和 sepc，恢复通用寄存器后最后恢复 sp，交由 sret 返回。确认 forkrets 直接进入恢复时也满足同样的现场约定。

运行工程构建和现有系统调用测试。用 hello、exit、badarg、pgdir 验证正常结果、父子返回语义、错误指针和页表查看。覆盖未注册编号、越界编号和高位非零的编号。记录可复现的正常输出、通过条件和联调依赖。
```

#### 实现迭代过程

1. 检查原用户库封装时发现，它固定读取五个可变参数，但有些调用实际只传入零个或一个参数。原实现还以 RV64 的 `sd` 写入 `int` 类型的返回变量。最终改为固定宽度参数和显式补零，由内联汇编直接读取 `a0`，返回到 C 层后再转换成接口规定的类型。
2. 将无效调用号与有效表项的分支写入 Spec，并补充高位非零、空表项和越界编号测试。测试分别核对调用结果及完整返回寄存器位宽。
3. 将用户区间检查从单纯的 VMA 权限检查扩展到逐页检查 PTE。合入 COW 时，`sys_wait()` 只做预检查，实际写回由 `do_wait()` 调用 `copy_to_user_checked()`，写回成功后再回收子进程。

#### 功能验证

在合并版本上复测 `make grade` 得到 `130/130`。`hello` 验证了用户输出与进程号，`pgdir` 验证了用户映射查询，`badarg` 和 `exit` 分别覆盖异常参数拒绝及父进程取得退出码。模块一开发阶段的 `exectest` 验证了程序替换后使用新入口和新栈。 [合并版评分日志](./docs/member_a/grade.log) · [程序替换日志](./docs/module1/qemu-exectest.log)

### 功能模块二：创建与加载第一个用户进程（除 `do_wait`）

**负责人：** 2512752-韩硕

#### 模块功能描述

本模块在 Lab4 内核线程创建的基础上，实现第一个用户进程的创建、程序加载、地址空间建立以及从内核态到用户态的切换。

**涉及文件：** `kern/process/proc.c`

| 函数 | 主要功能 |
|---|---|
| `alloc_proc()` | 分配并初始化进程控制块 |
| `kernel_thread()` | 构造内核线程的初始执行现场 |
| `proc_init()` | 初始化进程管理机制，创建 idleproc 和 initproc |
| `init_main()` | 创建用户进程并等待其退出 |
| `user_main()` | 选择需要执行的用户程序 |
| `kernel_execve()` | 组织程序加载并进入异常返回流程 |
| `do_execve()` | 检查参数并替换进程地址空间 |
| `load_icode()` | 解析 ELF 文件、建立用户页表和用户栈 |

#### 核心实现流程

```mermaid
flowchart TD
    A[proc_init] --> B[创建 idleproc 和 initproc]
    B --> C[init_main]
    C --> D[kernel_thread 创建 user_main]
    D --> E[user_main]
    E --> F[kernel_execve]
    F --> G[do_execve]
    G --> H[load_icode]
    H --> I[建立用户地址空间及 trapframe]
    I --> J[异常返回并进入用户态]
```

1. **进程初始化**

   `alloc_proc` 复用 Lab4 中的实现，通过 `memset` 初始化 PCB，并设置初始进程状态、PID、页表地址及链表节点。`proc_init` 初始化进程链表和哈希表，创建 idleproc，并通过 `kernel_thread` 创建 initproc。

2. **创建用户进程**

   `init_main` 调用 `kernel_thread` 创建执行 `user_main` 的线程。`user_main` 通过实验框架提供的宏获取嵌入内核镜像的用户程序，随后调用 `kernel_execve`。

3. **加载用户程序**

   `do_execve` 首先检查传入参数的合法性，然后调用 `load_icode` 加载新的用户程序。`load_icode` 解析 ELF 文件头和程序头，建立新的 `mm_struct`、页表及 VMA，根据程序段属性分配物理页面、设置页面权限，并将程序数据复制到对应页面。

   对于 BSS 区域，虽然 ELF 文件中没有保存实际数据，但仍需要分配空间并初始化为 0。

4. **建立用户栈并进入用户态**

   `load_icode` 建立用户栈，设置用户栈指针、程序入口地址以及 `sstatus` 中的相关状态位，同时更新 `satp` 并刷新 TLB。

   `kernel_execve` 通过 `forkrets` 进入异常返回流程，最终执行 `sret`，使处理器从 S 态进入 U 态，开始执行用户程序。

5. **程序退出后的检查**

   `init_main` 调用 `do_wait` 等待用户进程退出，检查子进程是否已经全部回收，以及空闲物理页数量是否恢复，随后继续参与调度。

#### 最终提示词

**提示词 1：alloc_proc**

```text
任务：
在 kern/process/proc.c 中完善 static struct proc_struct *alloc_proc(void)
完成进程控制块的分配和初始化，兼容 Lab5 新增的进程管理字段。

相关接口和依赖：
kmalloc(size) 分配内核内存，失败时返回 NULL
memset(ptr, value, size) 初始化内存
proc_struct 包含 state、pid、kstack、parent、mm、context、tf、
pgdir、flags、name、list_link、hash_link、exit_code、wait_state、
cptr、yptr、optr 等成员
boot_pgdir_pa 为内核启动页表的物理地址
list_init(le) 初始化链表节点

功能要求：
1、分配一个 proc_struct 大小的内存空间，失败返回 NULL
2、使用 memset 将整个进程控制块清零
3、将进程状态设置为 PROC_UNINIT，PID 设置为 -1
4、将初始页表地址设置为 boot_pgdir_pa
5、初始化 list_link 和 hash_link
6、成功返回初始化后的进程控制块指针

输出：
只输出完整 alloc_proc 函数及必要注释，不修改其他接口。
```

**提示词 2：kernel_thread**

```text
任务：
在 kern/process/proc.c 中完善内核线程创建函数
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags)
fn 为线程入口函数，arg 为入口参数，clone_flags 为创建标志。

相关接口和依赖：
trapframe 包含 gpr、epc 和 status
kernel_thread_entry 为内核线程的汇编入口
do_fork(clone_flags, stack, tf) 创建新进程
CLONE_VM 表示共享地址空间
read_csr(sstatus) 读取当前处理器状态
SSTATUS_SPP、SSTATUS_SPIE 和 SSTATUS_SIE 为已有状态位

功能要求：
1、创建并清零一个 trapframe
2、将入口函数 fn 和参数 arg 分别保存到 s0 和 s1
3、将 epc 设置为 kernel_thread_entry 的地址
4、设置处理器状态，使线程首先在内核态执行
5、设置 CLONE_VM 标志并调用 do_fork
6、返回 do_fork 的执行结果

输出：
只输出完整 kernel_thread 函数，复用已有接口。
```

**提示词 3：proc_init**

```text
任务：
在 kern/process/proc.c 中迁移并完善 void proc_init(void)
完成进程管理初始化以及 idleproc 和 initproc 的创建。

相关接口和依赖：
proc_list 为全局进程链表
hash_list 为进程哈希表，HASH_LIST_SIZE 为哈希表大小
alloc_proc() 分配并初始化 PCB
bootstack 为启动内核栈
kernel_thread(fn, arg, clone_flags) 创建内核线程
find_proc(pid) 根据 PID 查找进程
init_main 为初始化线程的入口函数
current 表示当前运行的进程

功能要求：
1、初始化全局进程链表和各个哈希桶
2、调用 alloc_proc 创建 idleproc
3、将 idleproc 的 PID 设置为 0，状态设置为 PROC_RUNNABLE
4、设置 idleproc 的内核栈、进程名称和调度标志
5、将 current 指向 idleproc，并初始化进程数量
6、调用 kernel_thread 创建执行 init_main 的内核线程
7、根据返回的 PID 找到 initproc，并设置其名称
8、分配或创建失败时调用 panic

输出：
只输出完整 proc_init 函数，不重复实现其他进程创建函数。
```

**提示词 4：init_main**

```text
任务：
在 kern/process/proc.c 中实现 static int init_main(void *arg)
负责创建用户程序对应的线程，并等待全部用户进程结束。

相关接口和依赖：
kernel_thread(fn, arg, clone_flags) 创建内核线程
user_main 为用户程序启动线程的入口函数
do_wait(pid, code_store) 等待并回收子进程
schedule() 执行进程调度
nr_free_pages() 获取当前空闲物理页数量
current、initproc 和 nr_process 为已有进程管理变量

功能要求：
1、记录创建用户进程前的空闲物理页数量
2、调用 kernel_thread 创建执行 user_main 的线程
3、创建失败时调用 panic
4、循环调用 do_wait，直到所有子进程均已退出并回收
5、检查当前进程为 initproc，且剩余进程数量为 2
6、检查空闲物理页数量是否恢复，并输出实际检查结果
7、完成检查后继续参与调度，不直接退出 initproc

输出：
只输出完整 init_main 函数，不重新实现 do_wait。
```

**提示词 5：user_main**

```text
任务：
在 kern/process/proc.c 中实现 static int user_main(void *arg)
选择并启动已经嵌入内核镜像的用户程序。

相关接口和依赖：
KERNEL_EXECVE(x) 获取指定用户程序的二进制数据并执行
KERNEL_EXECVE2(x, xstart, xsize) 根据编译时参数执行指定程序
TEST、TESTSTART、TESTSIZE 为自动测试时提供的宏

功能要求：
1、判断是否定义了 TEST 宏
2、定义 TEST 时，通过 KERNEL_EXECVE2 执行对应测试程序
3、未定义 TEST 时，默认通过 KERNEL_EXECVE 执行 exit 程序
4、返回程序加载函数的执行结果

输出：
只输出完整 user_main 函数，保留自动评分使用的宏。
```

**提示词 6：load_icode**

```text
任务：
在 kern/process/proc.c 中实现 ELF 程序加载函数
static int load_icode(unsigned char *binary, size_t size)
binary 为 ELF 文件的数据起始地址，size 为文件长度。

相关接口和依赖：
elfhdr 包含 ELF 标识、程序入口地址和程序头信息
proghdr 包含程序段类型、虚拟地址、文件偏移、文件大小、
内存大小和权限属性
mm_create() 创建内存管理结构
setup_pgdir(mm) 创建新页表
mm_map(mm, addr, len, flags, vma_store) 建立虚拟内存区域
pgdir_alloc_page(pgdir, va, perm) 分配物理页并建立映射
page2kva(page) 获取物理页面对应的内核虚拟地址
find_vma(mm, addr) 查找对应虚拟内存区域
exit_mmap、put_pgdir、mm_destroy 用于释放地址空间
USERBASE、USTACKTOP、USTACKSIZE、PGSIZE 为已有地址和大小常量
VM_READ、VM_WRITE、VM_EXEC、VM_STACK 为 VMA 权限标志
PTE_U、PTE_R、PTE_W、PTE_X、PTE_A、PTE_D 为页表权限和状态位

功能要求：
1、检查 ELF 文件头、程序头及程序段范围是否合法
2、创建独立的 mm_struct 和用户页表
3、遍历程序头，加载类型为 ELF_PT_LOAD 的程序段
4、根据 ELF 程序段属性设置 VMA 和页表权限
5、按页分配物理内存，正确复制文件中的程序数据
6、初始化 BSS 区域和未初始化的数据空间
7、确认程序入口位于有效的可执行内存区域
8、建立用户栈并保留栈底保护页
9、在新地址空间准备成功后更新当前进程的 mm 和 pgdir
10、切换 satp 并刷新 TLB
11、初始化 trapframe，设置程序入口地址和用户栈指针，
    为返回用户态做好准备
12、加载失败时释放已经分配的页面、页表和内存管理结构
13、成功返回 0，失败返回对应错误码

输出：
只输出完整 load_icode 函数及必要注释，不修改其他内存管理接口。
```

**提示词 7：do_execve**

```text
任务：
在 kern/process/proc.c 中实现程序替换函数
int do_execve(const char *name, size_t len,
              unsigned char *binary, size_t size)
name 和 len 表示程序名称及其长度，binary 和 size 表示 ELF 数据及其大小。

相关接口和依赖：
current->mm 为当前进程的地址空间
PROC_NAME_LEN 为进程名称的最大长度
user_mem_check(mm, addr, len, write) 检查内存访问权限
get_pte(pgdir, va, create) 查询页表项
load_icode(binary, size) 加载新的 ELF 程序
mm_count_dec(mm) 减少地址空间的引用计数
exit_mmap、put_pgdir、mm_destroy 用于回收旧地址空间
set_proc_name(proc, name) 设置进程名称
E_INVAL 为已有参数错误码

功能要求：
1、检查程序名称和 ELF 数据参数的合法性
2、限制进程名称长度，检查输入内存的可读性和有效映射
3、在切换地址空间之前保存程序名称
4、调用 load_icode 建立新的程序运行环境
5、加载失败时返回错误码，保留原有地址空间
6、加载成功后减少旧地址空间的引用计数
7、只有引用计数降为 0 时才释放旧地址空间
8、更新当前进程的名称，成功返回 0

输出：
只输出完整 do_execve 函数，不重复实现 load_icode。
```

**提示词 8：kernel_execve**

```text
任务：
在 kern/process/proc.c 中实现
static int kernel_execve(const char *name,
                         unsigned char *binary, size_t size)
使内核线程能够加载指定的用户程序并进入用户态。

相关接口和依赖：
current 为当前进程
current->kstack 为内核栈基址
KSTACKSIZE 为内核栈大小
current->tf 指向进程的 trapframe
do_execve(name, len, binary, size) 负责程序加载
forkrets(tf) 进入已有的异常返回流程
strlen(name) 获取程序名称长度

功能要求：
1、在当前进程的内核栈中设置 trapframe 的位置
2、调用 do_execve 加载指定的用户程序
3、加载失败时返回对应错误码
4、加载成功后调用 forkrets，复用已有上下文恢复流程
5、通过异常返回机制进入用户态执行程序
6、正常进入用户态后不应再次返回该函数

输出：
只输出完整 kernel_execve 函数，不修改异常处理和上下文恢复代码。
```

#### 实现迭代过程

首先参考 Lab4 中已经完成的进程初始化和内核线程创建代码。由于 Lab5 增加了退出状态、等待状态和进程关系等字段，因此不能直接使用 Lab4 的完整文件覆盖 Lab5，而是选择性迁移相关函数。

随后重点实现 ELF 加载和用户态切换。在检查 AI 生成代码时，主要关注内核栈与用户栈的区别、页表物理地址与虚拟地址的转换，以及 `trapframe` 中寄存器的设置。

在地址空间替换过程中，为避免过早释放原程序占用的内存，最终采用先建立新地址空间、再释放旧地址空间的方式。

完成代码后进行了 C 语言语法检查，随后与其他成员负责的系统调用、进程复制和进程回收模块进行合并。

### 功能模块二：创建加载第一个用户进程功能中的 `do_wait`

**负责人：** 2512621-尹雯婕

#### 模块功能描述

**需要实现的函数：** `kern/process/proc.c`

```c
int do_wait(int pid, int *code_store);
```

父进程调用 wait 等待子进程退出。当指定子进程不存在时返回错误；子进程尚未退出时，当前进程进入 `PROC_SLEEPING`，在 `WT_CHILD` 状态下等待调度。子进程退出后，父进程写回退出码，删除子进程的哈希和链表关系，最后释放其内核栈及 PCB。

本实现区分 `pid > 0` 和 `pid == 0` 两种查找方式，并拒绝负 PID。退出码通过已有的 `copy_to_user_checked` 写回，可兼容 COW；写入失败时不得提前回收僵尸进程。

#### 最终提示词

```text
任务：
在 kern/process/proc.c 中实现 int do_wait(int pid, int *code_store)
pid 大于 0 表示等待指定子进程，等于 0 表示等待任意子进程
code_store 用于接收退出码，可以为 NULL

相关接口依赖：
current 指向父进程，proc_struct 包含 parent、cptr、optr、state、wait_state、flags、exit_code、mm
find_proc(pid) 根据 PID 查找进程，user_mem_check(mm, addr, len, write) 检查用户地址写权限
copy_to_user_checked(mm, dst, src, len) 支持正常页面和 COW 页面，成功返回 0，失败返回负数，不得在持有 mm 锁时调用
unhash_proc(proc) 删除哈希表项，remove_links(proc) 删除进程关系和全局链表并减少 nr_process
put_kstack(proc) 和 kfree(proc) 分别释放内核栈和 PCB
schedule() 调用调度器，do_exit(error_code) 终止当前进程
使用 PROC_ZOMBIE、PROC_SLEEPING、WT_CHILD、PF_EXITING、E_BAD_PROC、E_INVAL、E_KILLED
local_intr_save(intr_flag) 和 local_intr_restore(intr_flag) 用于中断保护

功能要求：
1、pid 小于 0 返回 -E_BAD_PROC，与项目已有测试约定一致
2、code_store 非空时检查整个退出码地址范围的写权限，非法返回 -E_INVAL
3、在关中断区内查找指定子进程并验证 parent 为 current，pid 为 0 时沿 cptr 和 optr 遍历寻找僵尸子进程
4、没有符合条件的子进程时返回 -E_BAD_PROC，有子进程但尚未退出时设置 PROC_SLEEPING 和 WT_CHILD 并调用 schedule
5、首次等待和每次唤醒后检查 PF_EXITING，被终止时恢复中断并调用 do_exit(-E_KILLED)
6、找到僵尸子进程后，退出码必须通过 copy_to_user_checked 写入，不直接解引用用户指针
7、调用写回接口前恢复中断，写入失败时保留僵尸进程并返回错误码
8、成功写回后在关中断区内解除哈希和进程关系，随后释放内核栈和 PCB
9、用户地址空间已由 do_exit 回收，不重复释放，成功返回 0

输出：
只输出完整 do_wait 函数和必要注释，不重定义接口，不修改其他函数
项目使用 0 和 1 表示布尔值
```

#### 实现迭代过程

第一次生成的实现已经处理重复等待、失败时保留僵尸进程，以及将 `copy_to_user_checked` 调用放在进程关系临界区之外。代码审查时进一步核对 `user/syscalltest.c`，发现其中要求 `sys_wait(-1, NULL)` 返回 `-E_BAD_PROC`，而最初的提示词将负 PID 定义为 `-E_INVAL`。因此修正了 Spec 中的返回值和 `do_wait` 对应分支。

关键改进是确保 `do_wait` 与已有系统调用测试约定一致，而不只是满足一般意义上的参数合法性。`badarg`、`syscalltest`、`exit` 和 `waitkill` 均通过，COW 启用之后再次通过。这里的 wait 状态写回依赖 A 提供的接口，不重复实现 A 的 COW 拆页逻辑。

### 功能模块三：复制用户进程功能

**负责人：** 2512621-尹雯婕

#### 模块功能描述

| 函数 | 所在文件 | 作用 |
|---|---|---|
| `copy_range` | `kern/mm/pmm.c` | 复制一段虚拟地址范围对应的物理页面或映射 |
| `dup_mmap` | `kern/mm/vmm.c` | 遍历并复制父进程的 VMA，组织逐区域的页面复制 |
| `copy_mm` | `kern/process/proc.c` | 创建或共享整个地址空间，维护 `mm_count` 和页表物理地址 |
| `do_fork` | `kern/process/proc.c` | 创建 PCB、内核栈、地址空间与执行上下文，登记并唤醒子进程 |

```c
int copy_range(pde_t *to, pde_t *from, uintptr_t start,
               uintptr_t end, bool share);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
```

普通深拷贝阶段，父子进程分别持有各自的物理页。`copy_range` 查询父页表，分配物理页并复制 4096 字节，再由 `page_insert` 建立子映射。`dup_mmap` 为每个父 VMA 创建对应的子 VMA，先插入链表，再复制实际页面，使上层能依据 VMA 范围清理中途失败的映射。

`copy_mm` 根据 `current->mm` 与 `CLONE_VM` 分情况处理：内核线程使用启动页表，共享模式复用同一个 `mm_struct` 并增加 `mm_count`，普通 fork 创建独立地址空间。`do_fork` 将四个层次组织起来，复用已有的 `copy_thread` 准备 trapframe 和 context，使父进程得到子进程 PID、子进程从 `fork` 返回 0。

#### 最终提示词（普通复制阶段）

**提示词 1：copy_range**

```text
任务：
在 kern/mm/pmm.c 中实现普通 fork 的物理页面深拷贝函数
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share)
to 为子进程页表，from 为父进程页表
start 和 end 为已按页对齐的用户虚拟地址范围，end 不包含在范围内
share 为 0 时执行深拷贝，本阶段暂不支持 COW

相关接口和依赖：
get_pte(pgdir, la, create) 返回 pte_t 指针，create 为 0 时不创建页表
pte2page(pte) 获取物理页描述符，alloc_page() 申请一个物理页，free_page(page) 释放一个物理页
page2kva(page) 获取物理页对应的内核虚拟地址，memcpy(dst, src, n) 复制内容
page_insert(pgdir, page, la, perm) 建立映射并自动增加页面引用计数，成功返回 0
PGSIZE 为 4096，PTE_USER 包含 R、W、X、U、V，PTE_A 和 PTE_D 为状态标志
PTE_V 表示有效页表项，E_NO_MEM 和 E_INVAL 为已有错误码

功能要求：
1、逐页遍历 [start, end)，查询源页表并跳过不存在或无效的页面
2、分配独立物理页，复制整个页面内容，保留原有访问权限和 A、D 位
3、通过 page_insert 建立子映射，不重复增加引用计数
4、内存分配失败返回 -E_NO_MEM，映射失败释放本次未成功映射的物理页并返回错误码
5、之前已成功映射的页面由上层调用者统一清理
6、不修改父页表和页面内容，share 非 0 时返回 -E_INVAL，成功返回 0

输出
只输出完整 copy_range 函数及必要注释，不重定义项目接口
```

**提示词 2：dup_mmap**

```text
任务：
在 kern/mm/vmm.c 中实现 int dup_mmap(struct mm_struct *to, struct mm_struct *from)
to 和 from 分别为子进程与父进程的内存管理结构

相关接口和依赖：
mm_struct 包含 mmap_list 和 pgdir，mmap_list 为双向循环链表头
vma_struct 包含 vm_start、vm_end、vm_flags 和 list_link
list_next(le) 获取下一节点，le2vma(le, list_link) 取得对应 VMA
vma_create(start, end, flags) 创建 VMA，失败返回 NULL
insert_vma_struct(mm, vma) 插入 VMA 且维护顺序与数量
copy_range(to, from, start, end, share) 复制页面，share 为 0 表示深拷贝
E_NO_MEM 为已有错误码，调用者已经持有源 mm 锁

功能要求：
1、遍历父进程的 VMA 链表，对每个 VMA 创建独立的子 VMA
2、保留起始地址、结束地址和权限属性
3、先将新 VMA 插入目标 mm 再调用 copy_range，以便失败时能清理部分映射
4、copy_range 的前两个参数必须为 to->pgdir 和 from->pgdir，share 传 0
5、VMA 分配失败返回 -E_NO_MEM，复制页面失败返回原错误码
6、不修改父 VMA 和页面内容，成功返回 0，失败时由上层清理目标地址空间
7、不重复获取源 mm 锁

输出：
给出完整 dup_mmap 函数，不修改其他接口，使用数字 0 和 1 而不是 false 和 true
```

**提示词 3：copy_mm**

```text
任务：
在 kern/process/proc.c 中实现 static int copy_mm(uint32_t clone_flags, struct proc_struct *proc)
clone_flags 包含 CLONE_VM 时共享地址空间，proc 为新建子进程

相关接口：
current 为父进程，boot_pgdir_pa 为内核启动页表物理地址
proc_struct 的 mm 为地址空间指针，pgdir 为页表物理地址
mm_struct 的 pgdir 为页表内核虚拟地址，mm_count 为引用该地址空间的进程数量
mm_create() 初始化新 mm 且引用计数为 0，失败返回 NULL
setup_pgdir(mm) 创建页表并初始化内核映射，dup_mmap(to, from) 复制地址空间，两者成功返回 0
lock_mm(mm) 和 unlock_mm(mm) 串行访问地址空间
mm_count_inc(mm) 增加引用计数，PADDR(kva) 将内核虚拟地址转换为物理地址
exit_mmap(mm) 清理用户映射且要求 mm_count 为 0，put_pgdir(mm) 释放根页表，mm_destroy(mm) 销毁 mm 和 VMA
local_intr_save 和 local_intr_restore 保护引用计数更新，E_NO_MEM 为已有错误码

功能要求：
1、若 current->mm 为 NULL，设置子进程 mm 为 NULL、pgdir 为 boot_pgdir_pa
2、若包含 CLONE_VM，直接复用父进程 mm 并在适当的临界区内增加 mm_count
3、普通 fork 创建新 mm，创建页表，在父 mm 锁保护下调用 dup_mmap，之后解锁
4、仅在成功后增加引用计数并设置 proc->mm 和 proc->pgdir，页表地址通过 PADDR 转换
5、mm_create 失败返回 -E_NO_MEM，setup_pgdir 失败销毁新 mm
6、dup_mmap 失败依次 exit_mmap、put_pgdir、mm_destroy，不泄漏资源
7、成功返回 0，失败返回对应错误码，不能将未完成的地址空间交给子进程

输出：
只输出完整 copy_mm 函数及必要注释，不重定义已有接口，布尔值使用 0 和 1
```

**提示词 4：do_fork**

```text
任务：
在 kern/process/proc.c 中完善 int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)
clone_flags 为创建标志，stack 为子进程栈指针，tf 为父进程 trapframe

相关接口：
current 为当前进程，nr_process 和 MAX_PROCESS 分别为当前数量和上限
alloc_proc() 创建 PCB，setup_kstack(proc) 分配内核栈
copy_mm(clone_flags, proc) 准备地址空间，失败时自行清理内部资源
copy_thread(proc, stack, tf) 初始化执行上下文并将子进程 a0 设置为 0
get_pid() 获取唯一 PID，hash_proc(proc) 加入哈希表，set_links(proc) 建立进程关系并自动增加 nr_process
wakeup_proc(proc) 设置可运行状态，put_kstack(proc) 和 kfree(proc) 释放资源
mm_count_dec(mm) 返回减少后的引用计数，exit_mmap、put_pgdir、mm_destroy 用于最后一个引用的清理
使用 E_NO_FREE_PROC、E_NO_MEM、local_intr_save 和 local_intr_restore

功能要求：
1、检查进程数上限，分配 PCB，设置 parent 为 current，分配内核栈
2、调用 copy_mm 和 copy_thread 完成地址空间和上下文初始化
3、关闭中断后再次检查进程上限，随后分配 PID、建立哈希和进程关系并唤醒子进程
4、进程登记及唤醒在同一临界区完成，不重复增加 nr_process
5、失败时按实际分配情况逆序回收地址空间、内核栈和 PCB
6、copy_mm 已成功但后续失败时，安全减少 mm_count，只有降为 0 才销毁地址空间
7、所有路径正确恢复中断，成功返回子进程 PID，失败返回负数错误码

输出：
只提供完整 do_fork 函数，不重写其他函数，布尔值使用 0 和 1
```

#### 实现迭代过程

##### 第一次迭代：从底层页面复制到上层进程复制

先完成 `copy_range`，审查重点是 `page_insert` 已经维护引用计数，因此不额外调用 `page_ref_inc`；保留页表的 R/W/X/U/V 与 A/D 标志。随后完成 `dup_mmap`，明确先插入 VMA，再复制物理页面。这样，若 `get_pte` 或数据页分配在中途失败，目标地址空间仍包含可供清理的 VMA。

##### 第二次迭代：解决 bool 常量不兼容

编译 `dup_mmap` 时出现 `error: 'false' undeclared`。原因是本工程提供自定义 `bool` 类型，但未定义标准布尔常量 `false`、`true`。生成代码中调用 `copy_range` 的最后一个参数使用了 `false`，与工程实际约定不一致。

将其改为 `0`，并在后续 Prompt 中统一要求使用数字 0 和 1。这是对提示词的项目依赖约束进行补充，而不是增加无关的头文件或修改已有类型定义。

![dup_mmap 编译错误](./images/member_c/09_bool_error.png)

##### 第三次迭代：完善创建失败清理与临界区

`copy_mm` 成功之后，若 `do_fork` 二次检查进程上限失败，必须撤销已经取得的地址空间引用。生成代码增加 `mm_count_dec`，引用数为零才清理页表和 VMA，防止误释放共有地址空间。

人工审查又将 `wakeup_proc` 移到恢复中断之前，与 PID 分配、哈希登记、`set_links` 放入同一临界区，保证进程在完整登记后才成为可运行状态。普通复制模式先通过 `exit` 和多进程功能测试，随后在 COW 阶段升级相同的调用链。

#### 普通进程复制功能验证

在启用 COW 之前，首先通过 `make build-exit` 编译测试程序，并在 QEMU 中运行。父进程成功创建子进程，等待子进程退出，最终输出 `exit pass.`、`all user-mode processes have quit.` 和 `init check memory pass.`。

![普通复制模式下的 exit 测试](./images/member_c/01_exit.png)

随后使用 `forktest` 检查批量创建 32 个子进程的能力。子进程均成功运行并退出，但首次内存检查发现两个空闲物理页的计数差异，后续通过本节的前置任务（Lab2 内存管理检查与 SLOB 回收修复）完成定位和修复。该阶段性测试用于验证成员 C 实现的复制与资源回收调用链。

### 功能模块四：其余系统调用功能

**负责人：** 2512621-尹雯婕

#### 模块功能描述

**需要实现的函数：** `kern/process/proc.c`

```c
int do_exit(int error_code);
int do_yield(void);
int do_kill(int pid);
```

`do_exit` 结束当前进程的用户态执行并负责用户地址空间的清理；`do_yield` 设置重新调度标志；`do_kill` 使指定进程收到退出请求，在必要时唤醒可中断的睡眠进程。它们与 `do_wait` 共同组成完整的进程控制及资源回收流程。

```mermaid
stateDiagram-v2
    [*] --> UNINIT: 创建 PCB
    UNINIT --> RUNNABLE: 登记并唤醒
    RUNNABLE --> SLEEPING: wait 等待子进程
    SLEEPING --> RUNNABLE: wakeup_proc
    RUNNABLE --> RUNNABLE: yield 重新调度
    RUNNABLE --> ZOMBIE: do_exit
    ZOMBIE --> [*]: 父进程 wait 回收
```

#### 最终提示词

**提示词 5：do_exit**

```text
任务：
在 kern/process/proc.c 中实现 int do_exit(int error_code)
error_code 为当前进程退出状态码

相关接口：
current、idleproc、initproc 为已有进程指针，boot_pgdir_pa 为启动页表物理地址
proc_struct 包含 mm、pgdir、state、exit_code、wait_state、parent、cptr、optr、yptr
cptr 指向最新子进程，optr 指向较早的兄弟进程，yptr 指向较晚的兄弟进程
mm_count_dec、exit_mmap、put_pgdir、mm_destroy 负责地址空间引用及清理
write_csr(satp, value) 更新 SATP，flush_tlb() 刷新 TLB
Sv39 页表切换值由 SATP_MODE_SV39 左移 60 位及 boot_pgdir_pa 的物理页号组成
使用 RISCV_PGSHIFT 和 SATP64_PPN 提取页号
wakeup_proc 和 schedule 用于唤醒与调度，panic 报告不可恢复错误
使用 PROC_ZOMBIE、PROC_SLEEPING、WT_CHILD 和中断保存恢复接口

功能要求：
1、禁止 idleproc 和 initproc 退出
2、若存在用户 mm，先切换到启动页表并刷新 TLB，再更新 pgdir 并减少 mm_count
3、只有引用计数降为 0 才依次调用 exit_mmap、put_pgdir、mm_destroy，最终令 current->mm 为 NULL
4、在关中断区内设置 PROC_ZOMBIE 和 exit_code，唤醒处于 WT_CHILD 的睡眠父进程
5、把当前进程的所有子进程托付给 initproc，正确维护 parent、cptr、optr、yptr
6、若托付中存在僵尸子进程且 initproc 正在等待，则唤醒 initproc
7、托付不增减 nr_process，不使用会改变全局进程数量的 remove_links 或 set_links
8、恢复中断后 schedule，禁止在当前进程执行期间释放其内核栈和 PCB
9、正常退出不返回，若退出进程被意外重新调度则 panic

输出：
只输出完整 do_exit 函数及必要注释，布尔值使用 0 和 1
```

**提示词 6：do_yield**

```text
任务：
在 kern/process/proc.c 中实现 int do_yield(void)

相关接口：
current 指向当前进程，proc_struct 包含 need_resched 字段
已有的用户态中断返回逻辑会在 need_resched 非零时调用 schedule

功能要求：
1、将 current->need_resched 设置为 1
2、不改变当前进程的可运行状态，不在本函数直接调用 schedule
3、成功返回 0

输出：
仅输出完整 do_yield 函数，不修改其他函数
```

**提示词 7：do_kill**

```text
任务：
在 kern/process/proc.c 中实现 int do_kill(int pid)

相关接口：
idleproc 和 initproc 为不可终止的特殊进程
find_proc(pid) 根据 PID 查找进程，找不到返回 NULL
proc_struct 包含 state、flags、wait_state
MAX_PID 为 PID 的排他上界，PF_EXITING 为退出标志
PROC_SLEEPING、PROC_ZOMBIE 和 WT_INTERRUPTED 为已有常量
wakeup_proc(proc) 唤醒进程，local_intr_save 与 local_intr_restore 用于中断保护
E_INVAL 和 E_BAD_PROC 为已有错误码

功能要求：
1、pid 小于等于 0 或大于等于 MAX_PID 时返回 -E_INVAL
2、关中断后查找目标进程，不存在返回 -E_BAD_PROC
3、禁止终止 idleproc、initproc、僵尸进程以及已设置 PF_EXITING 的进程
4、按位或设置 PF_EXITING，保留其他标志
5、若目标处于 PROC_SLEEPING 且 wait_state 含 WT_INTERRUPTED，则唤醒目标
6、只发出退出请求，不直接调用 do_exit，不直接释放目标资源
7、所有退出路径恢复中断，成功返回 0

输出：
只输出完整 do_kill 函数，不修改其他函数，布尔值使用 0 和 1
```

#### 实现迭代过程与关键设计

本模块的首次生成代码通过审查后填入工程。`do_exit` 的资源释放顺序是先切换 `satp` 并刷新 TLB，再减少地址空间引用、释放资源，避免 CPU 正在使用待释放页表；当前进程的内核栈在退出过程中仍然在使用，因此留给 `do_wait` 释放。

孤儿进程采用整段子链表拼接的方式托付给 `initproc`，原有段内兄弟关系得到保留，不改变全局进程数量。若父进程或 `initproc` 在等待子进程时满足唤醒条件，则通过 `wakeup_proc` 恢复其可运行状态。

`do_yield` 不直接执行上下文切换，通过 `need_resched` 与已有 trap 返回逻辑衔接。`do_kill` 不直接回收目标进程，而是标记 `PF_EXITING`，在可中断睡眠时将其唤醒。`waitkill` 中成功终止等待中的父进程及另一个子进程，验证了这套处理路径的协作。

#### 进程生命周期与等待机制验证

普通复制模式在 SLOB 回收修复后，依次执行 `syscalltest`、`spin`、`badarg` 与 `waitkill`，检查系统调用返回值、进程终止、等待及异常参数处理。

![普通复制模式下的生命周期回归验证](./images/member_c/04_basic_regression.png)

| 测试程序 | 验证重点 | 实际结果 |
|---|---|---|
| `syscalltest` | 系统调用接口与返回值约定 | `syscalltest pass.` |
| `badarg` | 等待参数及退出码地址检查 | `badarg pass.` |
| `spin` | 终止与等待操作协作 | kill、wait 均返回 0，`spin may pass.` |
| `waitkill` | 等待中的父进程被终止，子进程退出及托付 | `kill parent ok.`、`kill child1 ok.` |

四项测试均输出全部用户进程退出及 `init check memory pass.`，说明该阶段的退出、等待与资源回收能正常协作。最终小组合并版本的正式评分结果见第五部分。

### 前置任务：Lab2 内存管理检查与 SLOB 回收修复

**负责人：** 2512621-尹雯婕

#### 前置代码检查

初始共享工程已经包含 `page_init`、物理页分配器 `default_pmm_manager`、`get_pte`、`page_insert` 和 `page_remove` 等 Lab2/Lab4 前置实现，因此没有将以前独立实验中的分配器机械覆盖到当前工程。当前版本使用 First Fit 页面分配；启动时 `check_alloc_page`、`check_pgdir`、`check_boot_pgdir`、`check_vma_struct` 与 `check_vmm` 均显示成功。

![前置内存管理自检](./images/member_c/10_prerequisite_checks.png)

#### 问题发现及定位

普通 fork 通过 `exit` 测试后，运行 `forktest`，32 个子进程均创建成功并被回收，但最后的空闲物理页计数由 31533 减少到 31531。这意味着进程功能通过了，内存计数检查却没有通过，不能直接将其当作完整通过。

![首次 forktest 内存计数差异](./images/member_c/02_forktest_initial.png)

检查 `kern/mm/kmalloc.c` 发现，现有 SLOB 分配器释放小对象时将其放回 SLOB 空闲链表，而不会主动将完整空闲的底层物理页归还 PMM。由于批量创建进程需要分配多个 PCB、mm 和 VMA，我们怀疑这两个页面可能仍在 SLOB 中，而非用户地址空间泄漏。

为了验证而不是盲目修改底层代码，临时加入 `slob_count_reclaimable_pages`，遍历 SLOB 空闲块并计算其中完整页对齐的空闲页数量。该函数只统计、不释放内存。在 `init_main` 的测试起点和全部用户进程退出之后分别记录物理页计数与 SLOB 统计结果。

| 指标 | 测试前 | 测试后 | 差值 |
|---|---:|---:|---:|
| PMM 空闲物理页 | 31533 | 31531 | -2 |
| SLOB 中完整空闲页 | 1 | 3 | +2 |
| 两者之和 | 31534 | 31534 | 0 |

![SLOB 诊断数据](./images/member_c/03_slob_diagnosis.png)

两页的差异与 SLOB 中增加的完整空闲页数量一致，定位到分配器保留空闲页的行为。期间曾因未将诊断函数放在 `slob_init` 外部而出现 `undefined reference to slob_count_reclaimable_pages`；将其改为独立的全局函数后，链接和统计输出均恢复正常。

#### 最终修复提示词

```text
任务：
修复 kern/mm/kmalloc.c 中 SLOB 完整空闲物理页未归还 PMM 的问题
forktest 实测 PMM 空闲页由 31533 减为 31531，SLOB 完整空闲页由 1 增为 3
因此需要回收完整空闲页，不修改已经实现的进程管理功能

相关接口：
static void *slob_alloc(size_t size, gfp_t gfp, int align) 从 SLOB 空闲链表获取满足大小和对齐要求的内存块
原断言为 assert((size + SLOB_UNIT) < PAGE_SIZE)
当 size 为 PAGE_SIZE 且找不到足够空间时，slob_alloc 直接返回 NULL 而不会向 PMM 申请新页
slob_free(block, size) 将对象归还 SLOB 并合并相邻空闲块
__slob_free_pages(unsigned long kva, int order) 归还底层物理页，order 为 0 表示一个页面
kfree 大对象路径包含 slob_free(bb, sizeof(bigblock_t)) 后 return
kfree 小对象路径包含 slob_free((slob_t *)block - 1, 0) 后 return
PAGE_SIZE 为 4096，SLOB_UNIT 为分配单位

功能要求：
1、保留原小对象分配限制，同时允许 size 和 align 均为 PAGE_SIZE 的整页请求
2、新增独立函数 static void slob_trim(void)
3、循环调用 slob_alloc(PAGE_SIZE, 0, PAGE_SIZE)，取出完整且页对齐的空闲页
4、调用 __slob_free_pages 将取出的页归还底层分配器，不存在完整页时结束循环
5、在 kfree 大对象和小对象释放路径的 slob_free 之后分别调用 slob_trim
6、不在 slob_free 内部调用 slob_trim，避免干扰 SLOB 扩展空闲链表的流程
7、不得释放仍包含已分配对象的页面，不修改实验内存检查条件或评分代码
8、暂时保留诊断统计以便验证修复效果

输出：
给出替换后的断言、完整 slob_trim 函数及两条 kfree 路径的添加位置，不重写整个分配器
```

#### 修复结果

由扩展断言和 `slob_trim`，由人工检查其使用已有的整页分配退出路径，避免为了回收而重新申请物理页。`kfree` 的两条释放分支都在合并小内存块后尝试释放完整空闲页。

修复后，`forktest` 再次通过，后续四项基础回归均显示 SLOB 完整空闲页前后为 0，且 `init check memory pass.`。最终提交代码删除了临时统计函数及两处打印，但保留 `slob_trim` 和正式内存检查原逻辑。

### 前置任务 Lab3 中断迁移与上下文恢复

**负责人** 2511461-张壹钧

#### 前置代码检查

`idt_init()` 将 `stvec` 指向 `__alltraps`，并在内核执行期间将 `sscratch` 清零。`interrupt_handler()` 沿用 Lab3 对中断原因的区分。S 态时钟中断会重新设置下次时钟事件、更新节拍数并标记重新调度。S 态的非法指令和断点处理保留了对指令长度的检查。

#### 核心实现流程

`SAVE_ALL` 通过 `csrrw sp, sscratch, sp` 区分两种入口。U 态进入时，`sscratch` 中的内核栈顶变成当前 `sp`，旧用户栈指针存入现场。S 态进入时，从 `sscratch` 取回原内核栈指针并继续使用原栈。通用寄存器及 `sstatus`、`sepc`、`stval`、`scause` 在 RV64 上共占 288 字节。

`RESTORE_ALL` 先关当前中断，再按现场的 `SPP` 准备下一次陷入所需的 `sscratch`。返回 U 态时保存内核栈顶，返回 S 态时保持零值。恢复 `sstatus`、`sepc` 和通用寄存器，最后恢复 `sp`，由 `sret` 采用保存的返回级别及中断状态。`forkrets` 使用同一恢复路径启动新线程或用户进程。 [RISC-V 监管态指令规范](https://docs.riscv.org/reference/isa/priv/supervisor.html)

#### 实现改动与验证

首个用户程序可以由内核直接进入 `forkrets`。因此恢复宏既要在入口清除实时的 `SIE`，写回保存的 `sstatus` 时也要保持 `SIE` 为零直到 `sret`。这使 `sscratch` 的设置和栈恢复在同一受保护区间中完成。合并版评分中的用户程序启动、时钟输出及 `yield`、`spin` 测试均通过。 [合并版评分日志](./docs/member_a/grade.log)

### Challenge 1：COW 写时复制机制（页面共享与引用计数部分）

**负责人：** 2512621-尹雯婕

#### 设计思路与接口协作

普通深拷贝在 fork 时复制全部用户页面，但很多页面可能始终不发生修改。COW 允许父子进程使用不同页表映射同一物理页，仅在第一次写入共享页面时分裂映射，减少 fork 时的复制开销。

本人的实现负责在地址空间复制时建立共享引用，将原本可写的私有映射清除 `PTE_W` 并设置 `PTE_COW`。真正的只读代码页保持只读且不被标记为 COW。已是 COW 的页面再次 fork 时继续共享。`PTE_COW` 使用 RISC-V 页表项软件保留位 bit 8（`0x100`），由成员 A 已经定义。

必须区分两种引用计数：`mm_count` 统计多少进程共用同一地址空间，`page_ref` 统计物理页被映射的引用次数。当 `CLONE_VM` 共享同一套页表时，仅增加 `mm_count`；普通 fork 采用独立页表共享物理页，因此 `page_insert` 会对每个新增的页面映射增加一次 `page_ref`。

```mermaid
flowchart TD
    A[父进程原有可写页] --> B[独立子页表共享原物理页]
    B --> C[父子均清 W 置 COW]
    C --> D[用户首次写入]
    D --> E{物理页引用数}
    E -->|大于 1| F[复制新页并替换当前映射]
    E -->|等于 1| G[原地恢复写权限]
    F --> H[清 COW 刷新 TLB 后重试]
    G --> H
```

图中前半部分由 C 实现；缺页解析、复制后映射替换及内核写回由 A 现有的 `cow_resolve` 和 `copy_to_user_checked` 提供。本实验保留深拷贝模式 `share = 0` 作为基础能力，普通 fork 在 `dup_mmap` 中传入 `share = 1` 以启用 COW。

#### 最终提示词（COW 扩展）

```text
任务：
升级 kern/mm/pmm.c 中的 copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share)
to 为子页表，from 为父页表，start 和 end 为按页对齐的用户地址范围
share 为 0 表示普通深拷贝，为 1 表示 COW 页面共享

相关接口：
get_pte、pte2page、alloc_page、free_page、page2kva、memcpy 和 page_insert 为已有接口
page_insert 自动维护引用计数，成功返回 0，失败返回负数
tlb_invalidate(pgdir, la) 刷新对应虚拟地址的 TLB
PTE_USER 包含 R、W、X、U、V，PTE_A、PTE_D、PTE_G、PTE_SOFT 为状态和软件权限掩码
PTE_COW 为 0x100，合法 COW 叶项要求 V、U、R 有效，W 清零
local_intr_save 与 local_intr_restore 用于关中断保护
E_NO_MEM 与 E_INVAL 为已有错误码，调用者持有源地址空间 mm 锁

功能要求：
1、逐页遍历地址范围，跳过未映射页面
2、share 为 0 时申请新物理页并深拷贝，若原页带 COW 标志则对独立副本恢复写权限并清除 COW
3、share 为 1 时不立即分配数据物理页，子页表映射到原有物理页
4、原本可写的私有用户页清除 W 并设置 COW，父子页表都保持这一属性
5、原本只读且未带 COW 的页保留权限，不能错误赋予 COW 标志
6、已有 COW 的页面再次 fork 仍保持共享和 COW 标记
7、通过 page_insert 建立共享映射并增加一次引用计数，不重复增加
8、关中断保护共享映射与父页表更新，先建立子映射成功再修改父页表并刷新父 TLB
9、失败时上层清理此前已建立的子映射，父页可保留合法的 COW 状态
10、所有退出路径恢复中断，保留普通复制模式，不重新实现缺页异常处理

输出：
只输出完整 copy_range 函数及必要注释，不修改其他接口，布尔值使用 0 和 1
```

#### 实现迭代与同步保护

生成后的 `copy_range` 对 COW 与普通深拷贝两种模式分别处理，并通过权限掩码保留页表低位属性，避免复制物理页号到权限参数中。共享模式先调用 `page_insert`，只有成功后才把源 PTE 变为只读 COW 并刷新父页表的 TLB。若分配失败，上层仍可按 VMA 统一释放部分子映射。

进行人工审查时，发现 A 的 `pmm.h` 明确要求多 PTE 的 COW 发布操作必须全程关中断。因此仅在 `copy_range` 中逐页保护还不够，我们进一步修改 `copy_mm`：先获取父 `mm` 锁，再保存并关闭中断，覆盖完整 `dup_mmap` 过程，恢复中断后解锁。先加锁的原因是 `lock_mm` 等待期间可能调用 `schedule`。

```c
lock_mm(oldmm);
bool copy_intr_flag;
local_intr_save(copy_intr_flag);
ret = dup_mmap(mm, oldmm);
local_intr_restore(copy_intr_flag);
unlock_mm(oldmm);
```

最后在 `dup_mmap` 中将 `copy_range` 的 `share` 参数从 0 改为 1。整个复制流程保持同样的失败清理结构，不需要重新修改退出和等待实现。此前 `do_wait` 已接入 COW 安全写回接口，因而 COW 开启后父进程的退出码写回也能正常完成。

#### 状态与引用计数分析

| 状态 | 父映射 | 子映射 | 物理页引用关系 |
|---|---|---|---|
| fork 前 | 可写原页 | 无 | 原页 1 个映射 |
| COW fork 后 | 原页，W=0、COW=1 | 原页，W=0、COW=1 | 原页 2 个映射 |
| 一方先写 | 保留原页或获得私有新页 | 保留原页或获得私有新页 | 两页分别有 1 个映射 |
| 另一方写入 | 对引用为 1 的原页原地恢复写权限 | 已私有页面不受影响 | 不再额外复制原页 |
| 进程退出 | 对应映射解除 | 对应映射解除 | 引用降为 0 时回收物理页 |

此表是依据实现得出的状态分析。专项运行日志直接观测到物理地址与读写权限的变化，而没有直接打印每一步的 `page_ref` 数值，不能将表中的理论计数冒充调试器实测值。

#### 启用 COW 后的回归验证

将普通 fork 切换为 COW 模式之后，再次运行 `exit`，并对与成员 C 实现相关的五个程序进行回归测试，检查修改复制方式后，进程生命周期与资源回收功能是否保持不变。

![COW 模式下的 exit 测试](./images/member_c/05_cow_exit.png)

![COW 模式下的五项回归测试](./images/member_c/06_cow_regression.png)

| 测试程序 | 普通复制阶段 | COW 阶段 |
|---|---|---|
| `exit` | 通过 | 通过 |
| `forktest` | 通过 | `forktest pass.` |
| `badarg` | 通过 | `badarg pass.` |
| `spin` | 通过 | kill、wait 均返回 0 |
| `waitkill` | 通过 | 父进程与子进程终止检查通过 |
| `syscalltest` | 通过 | `syscalltest pass.` |

普通复制阶段的 `exit` 在首次测试中通过，其余项目在 SLOB 修复后通过。六项 COW 回归均显示 `all user-mode processes have quit.` 与 `init check memory pass.`。普通复制模式和 COW 模式的功能结果一致，表明复制策略的变化未破坏这些已验证的生命周期功能。

早期 COW 专项测试还观察到数据页在写入前共享，写入后分离；对应的原始日志保存在 [cowtest_pre_cleanup.log](./docs/member_c/cowtest_pre_cleanup.log)。这是清理临时 SLOB 统计输出前的阶段性记录。最终合并版本的页表实测结果与自动评分统一呈现在第五部分，不重复列出旧的物理地址。

### Challenge 1 写缺页异常处理与用户缓冲区写回

**负责人** 2511461-张壹钧

#### 模块功能描述

共享映射建立后，用户进程首次向 COW 页写入时，处理器产生 `CAUSE_STORE_PAGE_FAULT`。异常入口取 `tf->tval` 作为故障地址并调用 `cow_resolve()`。修复成功后保留原 `epc`，使 `sret` 返回时重试触发缺页的写指令。`PTE_COW` 使用页表项的软件保留位 bit 8，供复制阶段和缺页处理共同识别。

#### 核心实现流程

1. 检查故障来自 U 态，且地址落在允许写入的用户 VMA 中。页表项必须是有效、用户可读、带 COW 标记且写位为零的叶项。取得 `mm_lock` 后重新查表，避免使用等待锁前的旧页表项。单 hart 上用关中断保护跨地址空间的物理页引用变更。
2. 物理页只有一个映射引用时，直接在原项恢复写位并清除 COW。仍有多个引用时，先分配并复制整页，再用 `page_insert()` 替换当前映射和维护引用计数。两条成功路径都刷新目标地址对应的 TLB 项。
3. 内核写回使用 `copy_to_user_checked()`。它先验证整个区间，再准备所有目标页，最后复制数据。合并后的 `do_wait()` 使用返回值判断是否可以继续回收子进程。

| 场景 | Spec |
|---|---|
| 非法地址、读或取指缺页、真正的只读映射 | 沿用原有异常处理流程。 |
| 等待锁期间同一地址已合法恢复可写 | 复查权限与映射后刷新 TLB，原指令重试。 |
| 分配或映射安装失败 | 故障页原映射及引用保持有效，回收尚未发布的临时页。用户写缺页由退出路径传出 `-E_NO_MEM`。 |
| 跨页写回中第二页准备失败 | 返回错误，各目标页都尚未写入数据。已经准备的私有页由正常的解除映射流程管理。 |

#### 最终提示词

```text
[PROMPT]

在 RISC-V uCore Lab5 中完成成员 A 的写时复制异常处理。把用户态写缺页接入 COW 解析流程，让父子进程起初共享物理页，发生合法写入时只更新当前地址空间的映射。与成员 C 确认页表标记和拆页接口，并为成员 B 的测试和状态说明提供可观察的结果。

[RELY]

在 kern/trap/trap.c 使用 CAUSE_STORE_PAGE_FAULT、trap_in_kernel 和 tf->tval，依据 current->mm、USER_ACCESS、find_vma、VM_WRITE、VM_STACK 及 PGSIZE 检查目标地址。用 get_pte 查询页表项，结合 PTE_V、PTE_U、PTE_R、PTE_W、PTE_X 判定映射及权限。PTE_SOFT 提供软件保留位。

复用 pte2page、page2kva、page_ref、alloc_page、free_page、page_insert 与 tlb_invalidate。根据 lock_mm、unlock_mm 及项目的临界区约定保护页表与引用计数。复用 do_exit 及已有异常处理路径，并核对 copy_to_user 的用户缓冲区写入流程。

[GUANRANTEE]

在 exception_handler 中接入写缺页处理。与成员 C 约定 PTE_COW 使用的软件保留位、解析函数以及成功、无效访问和内存不足的返回值。标记适用于原本可写的私有映射，已标记的页在再次复制进程时可继续共享。由异常入口决定重试或退出，并与内核向用户缓冲区写回共用解析规则。

提交异常分支实现和联调记录。用页表权限、物理页引用计数以及故障前后的指令位置说明每条分支的验收条件。

[SPECIFICATION]

先确认异常来自用户态且属于存储缺页，再确认当前进程有有效的地址空间。检查 tval 落在用户范围和允许写入的虚拟内存区域内，并排除用户栈保护页。按页向下对齐，在当前页表中查询已有映射。只有有效的用户叶项同时带 COW 标记且写位为零时，才尝试恢复写入。

空映射、真正只读页、越界地址、读缺页和取指缺页继续走原有异常路径。内核态故障也按现有规则处理。内核向用户地址写回时，由 copy_to_user 的处理层先核对目标区间，再逐页解析合法 COW 并准备可写映射，所有目标页通过检查后再复制数据。

在约定的临界区内重新核对当前页表项和页引用，使映射替换、取消映射和页回收按同一同步规则运行。锁内若发现同一映射已合法恢复可写，刷新该地址后重试。映射已被撤销则交给原异常路径。物理页只被当前映射引用时，就地恢复写权限。物理页仍被多个映射引用时，分配新页，复制整页内容，再把当前映射换成新页。

提交映射时设置写位并清除 COW 位，保留原有用户、读、执行等合法标志，按架构规则处理访问位和脏位。采用 page_insert 替换时，由它维护新旧页的映射引用。两条成功路径都在返回前刷新当前地址的 TLB，保留 epc 以重试发生缺页的原指令。

分配或映射更新失败时回收尚未发布的临时页，保留原映射并维持引用一致。用户指令引发合法 COW 缺页但内存不足时，沿用内核约定的错误退出流程，使父进程能够回收该进程。内核写回遇到无效地址或内存不足时，把错误传回调用者。

联调时分别让父进程和子进程先写共享页，验证双方读取的内容彼此独立。验证共享方退出后独占页恢复写权且不额外分配，记录只读页的权限检查结果与内存不足后的清理结果。对照页表、页引用和可用页数，检查多次复制、退出与回收后的状态。复核地址空间共享模式沿用既定语义，并确认同一物理页的引用只在映射关系实际改变时增减。
```

#### 实现迭代过程

先实现共享页拆分和独占页恢复，再把资格判定及提交拆页的规则用于内核写回。审查锁等待路径时，将取锁前的 PTE 指针改为仅记录候选状态，取锁后重新查询当前地址的映射。为防止跨页写回写到一半失败，将 `copy_to_user_checked()` 分为全区间检查、逐页准备和复制数据三步。与成员 C 对齐的接口约定及各分支报告保存在 [COW 验收说明](./docs/cow/acceptance.txt)。

#### 功能验证

开发阶段的隔离测试覆盖了父子任一方先写、独占页直写、真正只读页拒绝、锁等待重查、内存不足及跨页写回。合并后用 `make build-cowtest` 构建实际父子进程测试并重新运行。当前数据页 `0x801000` 写入前共享 `0x804e6000`，父进程写后转为 `0x805f0000`，子进程随后在原页恢复写权。测试输出 `COW test pass.` 和 `init check memory pass.`，页表和回收检查与小组第五部分的结论一致。 [隔离测试摘要](./docs/cow/summary.txt) · [合并版 COW 日志](./docs/member_a/cowtest.log)

### Challenge 1：COW 测试与状态转换设计

**负责人：** 2512752-韩硕

#### 测试设计

为了验证写时复制机制的正确性，使用 `user/cowtest.c` 测试程序观察父子进程写入共享数据前后的变化。

测试程序定义一个页对齐的静态数组，初始值为 7。创建子进程后，父子进程分别读取数据并打印页表。随后父进程将数据修改为 10，子进程将数据修改为 20，再次打印页表并检查数据是否相互独立。

| 测试内容 | 预期结果 |
|---|---|
| fork 后读取数据 | 父子进程均读取到初始值 7 |
| 写入前的页面映射 | 父子进程共享同一个物理页 |
| 写入前的页面权限 | 共享数据页暂时不可写 |
| 写入后的页面映射 | 父子进程拥有独立的物理页 |
| 写入后的数据 | 父进程为 10，子进程为 20 |
| 进程退出 | 页面引用被正确解除，内存得到回收 |

#### COW 状态转换

```mermaid
stateDiagram-v2
    [*] --> Private: 初始可写页
    Private --> Shared: fork
    Shared --> Shared: 读取数据
    Shared --> Private: 写入并完成私有化
    Shared --> Exclusive: 其他进程解除引用
    Exclusive --> Private: 恢复写权限
    Private --> [*]: 退出并释放
    Exclusive --> [*]: 退出并释放
```

Private 表示私有可写页面，Shared 表示多个进程共享的只读 COW 页面，Exclusive 表示仅剩一个引用的 COW 页面。

COW 不改变用户进程独立运行的语义，仅改变物理页面复制的时机。对于原本只读的代码页，应当保持原来的访问权限，而不能将其错误地转换为可写页面。

#### 安全性分析

Dirty COW 是历史上与写时复制并发一致性有关的安全问题，说明页面权限、映射关系及引用计数必须保持一致。

本实验需要保证原本只读的页面不会因 COW 获得额外权限，同时在修改页面映射后及时刷新 TLB，并正确管理物理页面的引用计数。普通 COW 功能测试能够验证数据隔离和资源回收，但不能代替完整的安全性验证。

### Challenge 2：用户程序预加载机制

**负责人：** 2512752-韩硕

#### 用户程序何时被预先加载到内存？

在编译阶段，Makefile 会将 user 目录下的用户程序编译并链接为 ELF 文件。随后在链接内核时，通过 `--format=binary` 将这些 ELF 文件嵌入内核镜像。

因此，当 QEMU 将内核镜像加载到内存时，用户程序的 ELF 数据也随之进入内存。

不过，此时用户程序还没有真正建立自己的地址空间。只有当 `user_main` 调用 `kernel_execve`，再通过 `do_execve` 和 `load_icode` 完成 ELF 解析、页面分配及用户栈初始化后，用户程序才能正式运行。

#### 与常用操作系统的区别

| 比较项 | Lab5 ucore | 常用操作系统 |
|---|---|---|
| 程序来源 | 嵌入内核镜像的 ELF 文件 | 文件系统中的可执行文件 |
| 加载时间 | ELF 数据随内核镜像进入内存 | 通常在运行程序时读取或映射 |
| 程序选择 | 默认程序或编译时指定的测试程序 | 用户在运行时指定 |
| 页面分配 | 主动分配并加载程序段 | 可以采用按需加载机制 |

产生这种区别的原因是当前实验尚未实现完整的文件系统，主要目的是学习用户进程的创建、地址空间建立以及用户态切换机制。因此，将用户程序直接嵌入内核镜像，可以简化程序加载过程，使实验更加集中于进程管理相关知识。

## 五、测试与验证

本节对小组合并后的 Lab5 实验进行整体验收，覆盖系统调用与异常处理、用户进程的创建和加载、进程复制、调度与生命周期管理、内存检查以及 COW 写时复制。各成员开发阶段的具体排错和功能回归结果见第四部分相应模块。

### 5.1 测试环境与方法

通过 QEMU 启动内核，观察内核初始化、用户程序加载、进程运行及资源回收过程。

![QEMU 运行结果（上）](./images/member_b/01_qemu.png)

![QEMU 运行结果（下）](./images/member_b/02_qemu.png)

运行结果表明，用户程序能够正常加载和执行，进程退出后相关资源得到正确回收。

实验在 WSL 环境下使用 RISC-V 交叉编译工具链和 QEMU 运行内核。基础实验采用原有自动评分脚本，综合检查测试程序的执行结果及内核输出；Challenge 1 采用独立的 `cowtest` 程序，结合实际页表输出验证共享与写时复制过程。Challenge 2 则结合代码和链接机制进行分析，并利用已有用户程序加载测试辅助验证。

#### 评分运行环境适配与提前结束问题

初次在本机 WSL 中运行评分时，原有 QEMU `-device loader,file=bin/ucore.img,addr=0x80200000` 加载方式未能正常启动内核。将当前工程 `tools/grade.sh` 中的镜像加载参数改为 `-kernel bin/ucore.img` 后，内核能够正常启动，13 项测试均通过，但每项仍耗时约 91 秒。

进一步检查发现，评分时间是在编译完成后开始计量的，耗时过长并非内核功能执行缓慢，而是 QEMU 没有按预期提前结束。评分脚本首先执行普通 `make`，随后才在各项测试的编译命令中增加 `-DDEBUG_GRADE`。由于 Makefile 中的 `TOUCH_FILES` 仅包含 `kern/process/proc.c`，已生成的 `trap.o` 不会仅因编译参数改变而重新编译。实际编译计划检查也显示该目标处于最新状态。这样，`trap.c` 中由 `DEBUG_GRADE` 控制的 `End of Test.` 及关机逻辑没有生效；正常调度循环继续运行，直到达到评分脚本设置的 90 秒 CPU 时间限制。

为保持实验功能和评分规则不变，在当前工程 Makefile 的 `grade` 目标前增加一行目标专用的导出变量：

```makefile
grade: export DEFS += -DDEBUG_GRADE
grade:
```

原有 `grade` 配方保持不变。该配置使评分的首次编译也携带 `DEBUG_GRADE`，从而使用老师原有的提前结束机制，而普通 `make`、COW 测试及非评分模式不受此配置影响。本次仅调整编译配置和 QEMU 镜像加载方式，没有修改内核功能实现、测试用例、评分分值或通过条件。

修复后重新执行完整的 `make grade`，所有测试仍通过，单项耗时由约 91 秒缩短至 2.0～2.1 秒，验证了上述排错与修复的有效性。

### 5.2 基础实验自动评分

在工程根目录执行：

```bash
make grade
```

自动评分脚本依次编译并运行 13 个用户测试程序，通过 `check result` 检查程序预期结果，通过 `check output` 检查内核公共输出，包括进程创建、系统调用、进程控制、物理内存管理、页表和 VMA 自检以及时钟中断初始化。每项满分 10 分，基础实验总分 130 分。

![图 5-1 小组基础实验自动评分结果](./images/group_validation/01_grade_result.png)

图 5-1 为修复评分提前结束问题后的最终整体验证实测结果，13 项测试均在约 2.0～2.1 秒内完成，统计如下。

| 测试程序 | 主要验证内容 | 结果检查 | 输出检查 | 得分 |
|---|---|---|---|---:|
| `badsegment` | 异常访问处理与进程回收 | OK | OK | 10/10 |
| `divzero` | RISC-V 整数除零行为及程序正常结束 | OK | OK | 10/10 |
| `softint` | 用户程序异常处理与退出 | OK | OK | 10/10 |
| `faultread` | 非法地址访问的异常处理 | OK | OK | 10/10 |
| `faultreadkernel` | 用户态与内核态地址访问权限隔离 | OK | OK | 10/10 |
| `hello` | 用户程序加载、执行和系统调用输出 | OK | OK | 10/10 |
| `testbss` | ELF 的 BSS 区域初始化及边界处理 | OK | OK | 10/10 |
| `pgdir` | 用户页表建立与查询 | OK | OK | 10/10 |
| `yield` | 主动让出 CPU 与进程重新调度 | OK | OK | 10/10 |
| `badarg` | 系统调用非法参数处理 | OK | OK | 10/10 |
| `exit` | 父子进程创建、退出与等待回收 | OK | OK | 10/10 |
| `spin` | 进程终止与等待机制的协作 | OK | OK | 10/10 |
| `forktest` | 多进程复制与退出后的资源回收 | OK | OK | 10/10 |
| **总计** | **13 项测试全部通过** | **13/13** | **13/13** | **130/130** |

最终输出为 `Total Score: 130/130`，全部 26 项结果与输出检查均为 OK，表明各基础功能模块在合并后能够正常协作，满足自动评分脚本的验收要求。

### 5.3 Challenge 1：COW 写时复制专项验证

基础评分未包含 `cowtest`，因此小组另外执行写时复制专项测试，验证普通 fork 的行为保持正确，同时确认页面复制发生在实际写入阶段，而非 fork 阶段。

#### 测试方法

`user/cowtest.c` 定义一个页对齐的静态数据数组，初始值为 7。fork 后父进程（PID 2）和子进程（PID 3）分别检查初值、打印用户页表，之后各自将数据修改为 10 和 20，再打印写入后的页表并检查结果。父进程等待子进程退出，内核最终检查资源回收情况。

```bash
make build-cowtest
timeout 15s qemu-system-riscv64 -machine virt -nographic -bios default -kernel bin/ucore.img > cowtest.log 2>&1
grep -E 'COW|user page table|init check memory|panic' cowtest.log
grep -A 6 'user page table' cowtest.log
```

#### 功能结果

![图 5-2 COW 专项测试结果](./images/group_validation/02_cow_result.png)

图 5-2 显示目标数据的虚拟地址为 `0x0000000000801000`，父子进程均完成写入前和写入后的页表输出。程序最终输出 `COW test pass.`，表明测试中的数据值检查和等待检查通过；`init check memory pass.` 表明本次运行的内存回收检查通过。

#### 页表实测结果

![图 5-3 父子进程写入前后的页表实测结果](./images/group_validation/03_cow_page_tables.png)

根据图 5-2 中记录的页表输出顺序及图 5-3 中对应的 PID，提取目标虚拟数据页 `[0x801000, 0x802000)` 的实际映射如下。

| 状态 | 父进程 PID 2：物理页地址 | 父进程权限 | 子进程 PID 3：物理页地址 | 子进程权限 |
|---|---|---|---|---|
| 写入前 | `0x804e6000` | `r--u` | `0x804e6000` | `r--u` |
| 写入后 | `0x805f0000` | `rw-u` | `0x804e6000` | `rw-u` |

由实测结果可知：

1. fork 后，父子进程的目标数据页映射到同一物理页，且写权限均已取消，证实了延迟复制前的页面共享。
2. 父进程写入后映射到物理地址 `0x805f0000`，子进程最终仍映射到原物理页 `0x804e6000`。两个页面分别具有写权限，符合共享页首次写入时执行复制、剩余唯一引用可原地恢复权限的设计。
3. 两个进程的代码页 `[0x800000, 0x801000)` 始终映射到同一物理页 `0x804e3000`，权限保持为 `r-xu`，说明本次测试中的只读代码页没有被错误改为可写。
4. 程序的数据断言和内存检查均通过，表明本次父子进程写入相互独立，且测试结束后资源能够正常回收。

本次截图直接验证了映射地址与权限变化，并未直接显示每一步的物理页引用计数，因此引用计数的变化属于对实现机制的分析，而非独立实测数据。

### 5.4 补充验证与总体结论

为覆盖基础评分之外的任务，开发阶段还对程序替换和用户态/内核态切换进行了专项验证。归档的隔离测试日志中，`exectest` 输出 `exec replacement pass.`，来宾态切换测试也通过；相关结果见 [程序替换日志](./docs/module1/qemu-exectest.log) 和 [模块一测试记录](./docs/module1/summary.txt)。这些是合并前的专项记录，与本次最终整体验收结果区分。Challenge 2 的预加载分析以 Makefile 的链接方式和 `kernel_execve`、`load_icode` 的加载过程为依据，相关机制讨论见第四部分。

| 验证范围 | 验证依据 | 结论 |
|---|---|---|
| 前置内存管理与四个基础功能模块 | 官方自动评分 | 13 项测试全部通过，130/130 |
| Challenge 1 写时复制 | cowtest 功能断言、页表输出和内存检查 | 页面共享、写时分离、权限恢复及本次资源回收检查通过 |
| Challenge 2 程序预加载机制 | 链接与加载流程分析、已有程序加载测试 | 完成机制分析，用户程序加载功能已获运行验证 |

综上，本次 Lab5 完成了用户程序加载、内核与用户态交互、进程创建和复制、调度、退出与等待的完整功能链路。最终自动评分达到满分，且 COW 专项实测满足页面共享与写后隔离的预期。测试结论限于上述已验证的场景，不将其扩展为对所有并发、内存耗尽或安全性边界条件的证明。

## 六、实验总结与收获

### 对操作系统的理解

| 实验知识点 | 对应 OS 原理及理解 |
|---|---|
| PCB、context、trapframe | PCB 记录进程管理信息，context 保存内核上下文切换所需寄存器，trapframe 保存用户与内核切换现场，三者共同支持进程执行 |
| 地址空间与 VMA | VMA 描述一段虚拟地址范围及其属性，页表记录实际虚拟到物理页面映射；复制区域描述不等于复制物理页面 |
| `mm_count` 与 `page_ref` | 一个统计共享地址空间的进程数，另一个记录物理页映射引用；二者不能混为一谈 |
| `fork` 与 COW | fork 的用户可见语义保持独立进程和独立修改效果；COW 只是将物理数据复制延迟到实际写入 |
| PTE 权限与 TLB | 更新页表后必须刷新旧的地址转换缓存，否则硬件可能继续使用旧权限；COW 依靠只读映射触发缺页 |
| 僵尸进程与等待机制 | 进程退出并非立刻释放所有资源，需要保留退出状态和 PCB 等交由父进程回收，形成生命周期闭环 |
| 中断临界区与 mm 锁 | 单 hart 内核用关中断保护共享进程关系和页面引用更新，mm 锁串行化同一地址空间操作，等待锁可能调度，必须注意顺序 |
| PMM 与 SLOB | PMM 管理物理页，SLOB 管理小对象，释放小对象不意味着物理页立刻归还 PMM，统计差异必须按层分析 |

在一般操作系统原理中，多核并行、跨核 TLB shootdown、更加复杂的进程同步、换页和缺页调入、文件映射、资源限制及更复杂的调度策略同样重要。本实验主要面向单 hart 教学内核，并未全面实现这些机制，因此不能直接将本实验的同步方案推广到完整的多核生产操作系统。

### AI 协作开发的经验

### [2511461-张壹钧]

我按异常入口、系统调用分发和底层进程接口拆解需求，将寄存器宽度、错误返回和用户缓冲区权限写进 Spec。检查 AI 给出的实现时，用非法编号、跨页指针和程序替换后的新现场判断接口行为是否符合约定。合并后再用正式评分确认系统调用与真实的进程创建、等待和回收可以协作。

这次 COW 的重点是同一个可写 VMA 在页表上可能暂时只读。设计 Prompt 时将真正只读页、合法 COW 页和已恢复可写页分别描述，并要求内核写回与异常处理采用同一套规则。跨页写回和内存不足测试让我能够检查各页的准备顺序，以及错误发生时数据与引用计数的状态。

### [2512621-尹雯婕]

本次实验最大的收获是把 AI 当作有明确输入输出约束的代码生成工具，而不是直接复制未知来源的实现。对于每个待实现函数，先理解其在调用链中的位置，再将函数签名、已有接口、数据结构、错误码、资源所有权与功能边界写入 Prompt。生成代码之后，根据现有工程检查其是否符合约定，再编译和运行测试。

实验中的 `false` 未定义问题说明，即使看似正确的 C 语言写法也可能不满足具体内核的类型定义；`do_wait` 的负 PID 错误码问题说明必须结合实际测试进行接口核对；`do_fork` 临界区调整和 COW 整体发布保护说明生成代码不能代替对并发和资源生命周期的审查。

SLOB 调试尤其说明了证据的重要性：看到物理空闲页减少时，不能立即将问题归咎于 `do_exit`。先统计 PMM 与 SLOB 各自的空闲页，确认数量变化相互抵消之后，再针对真正的原因编写修复 Prompt。修复后重新运行基础测试以及 COW 回归，既验证了改动本身，也检查了此前功能是否受到影响。

通过本实验，我对普通进程复制、写时复制和进程退出回收三个阶段之间的关联有了更具体的认识，也理解了如何把提示词约束、代码审查、可复现测试和实验报告组织起来。

### [2512752-韩硕]

通过本次实验，我进一步理解了内核线程与用户进程之间的区别。创建用户进程不仅需要初始化进程控制块，还需要建立独立的用户地址空间、加载程序、设置用户栈及执行现场。

在实现 load_icode 和 kernel_execve 的过程中，我对 ELF 文件、页表、trapframe 以及 RISC-V 特权级切换之间的关系有了更深入的认识。通过 COW 测试，也理解了操作系统如何在保证进程间数据隔离的同时减少物理页面复制。

在使用 AI 辅助编程时，我先根据实验手册和已有代码明确函数的功能、可用接口和实现要求，再设计提示词。生成代码后，需要检查其是否符合当前工程的结构，并通过编译和运行测试验证正确性。此次实验使我认识到，各个内核模块之间存在紧密联系，只有通过完整的集成测试，才能判断整个系统是否正常运行。
