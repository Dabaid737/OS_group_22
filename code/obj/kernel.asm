
bin/kernel:     file format elf64-littleriscv


Disassembly of section .text:

ffffffffc0200000 <kern_entry>:
    .globl kern_entry
kern_entry:
    # a0: hartid
    # a1: dtb physical address
    # save hartid and dtb address
    la t0, boot_hartid
ffffffffc0200000:	0000c297          	auipc	t0,0xc
ffffffffc0200004:	00028293          	mv	t0,t0
    sd a0, 0(t0)
ffffffffc0200008:	00a2b023          	sd	a0,0(t0) # ffffffffc020c000 <boot_hartid>
    la t0, boot_dtb
ffffffffc020000c:	0000c297          	auipc	t0,0xc
ffffffffc0200010:	ffc28293          	addi	t0,t0,-4 # ffffffffc020c008 <boot_dtb>
    sd a1, 0(t0)
ffffffffc0200014:	00b2b023          	sd	a1,0(t0)

    # t0 := 三级页表的虚拟地址
    lui     t0, %hi(boot_page_table_sv39)
ffffffffc0200018:	c020b2b7          	lui	t0,0xc020b
    # t1 := 0xffffffff40000000 即虚实映射偏移量
    li      t1, 0xffffffffc0000000 - 0x80000000
ffffffffc020001c:	ffd0031b          	addiw	t1,zero,-3
ffffffffc0200020:	037a                	slli	t1,t1,0x1e
    # t0 减去虚实映射偏移量 0xffffffff40000000，变为三级页表的物理地址
    sub     t0, t0, t1
ffffffffc0200022:	406282b3          	sub	t0,t0,t1
    # t0 >>= 12，变为三级页表的物理页号
    srli    t0, t0, 12
ffffffffc0200026:	00c2d293          	srli	t0,t0,0xc

    # t1 := 8 << 60，设置 satp 的 MODE 字段为 Sv39
    li      t1, 8 << 60
ffffffffc020002a:	fff0031b          	addiw	t1,zero,-1
ffffffffc020002e:	137e                	slli	t1,t1,0x3f
    # 将刚才计算出的预设三级页表物理页号附加到 satp 中
    or      t0, t0, t1
ffffffffc0200030:	0062e2b3          	or	t0,t0,t1
    # 将算出的 t0(即新的MODE|页表基址物理页号) 覆盖到 satp 中
    csrw    satp, t0
ffffffffc0200034:	18029073          	csrw	satp,t0
    # 使用 sfence.vma 指令刷新 TLB
    sfence.vma
ffffffffc0200038:	12000073          	sfence.vma
    # 从此，我们给内核搭建出了一个完美的虚拟内存空间！
    #nop # 可能映射的位置有些bug。。插入一个nop
    
    # 我们在虚拟内存空间中：随意将 sp 设置为虚拟地址！
    lui sp, %hi(bootstacktop)
ffffffffc020003c:	c020b137          	lui	sp,0xc020b

    # 我们在虚拟内存空间中：随意跳转到虚拟地址！
    # 跳转到 kern_init
    lui t0, %hi(kern_init)
ffffffffc0200040:	c02002b7          	lui	t0,0xc0200
    addi t0, t0, %lo(kern_init)
ffffffffc0200044:	04a28293          	addi	t0,t0,74 # ffffffffc020004a <kern_init>
    jr t0
ffffffffc0200048:	8282                	jr	t0

ffffffffc020004a <kern_init>:
void grade_backtrace(void);

int kern_init(void)
{
    extern char edata[], end[];
    memset(edata, 0, end - edata);
ffffffffc020004a:	000b6517          	auipc	a0,0xb6
ffffffffc020004e:	ba650513          	addi	a0,a0,-1114 # ffffffffc02b5bf0 <buf>
ffffffffc0200052:	000ba617          	auipc	a2,0xba
ffffffffc0200056:	07e60613          	addi	a2,a2,126 # ffffffffc02ba0d0 <end>
{
ffffffffc020005a:	1141                	addi	sp,sp,-16 # ffffffffc020aff0 <bootstack+0x1ff0>
    memset(edata, 0, end - edata);
ffffffffc020005c:	8e09                	sub	a2,a2,a0
ffffffffc020005e:	4581                	li	a1,0
{
ffffffffc0200060:	e406                	sd	ra,8(sp)
    memset(edata, 0, end - edata);
ffffffffc0200062:	542060ef          	jal	ffffffffc02065a4 <memset>
    cons_init(); // init the console
ffffffffc0200066:	4cc000ef          	jal	ffffffffc0200532 <cons_init>

    const char *message = "(THU.CST) os is loading ...";
    cprintf("%s\n\n", message);
ffffffffc020006a:	00006597          	auipc	a1,0x6
ffffffffc020006e:	56658593          	addi	a1,a1,1382 # ffffffffc02065d0 <etext+0x2>
ffffffffc0200072:	00006517          	auipc	a0,0x6
ffffffffc0200076:	57e50513          	addi	a0,a0,1406 # ffffffffc02065f0 <etext+0x22>
ffffffffc020007a:	11e000ef          	jal	ffffffffc0200198 <cprintf>

    print_kerninfo();
ffffffffc020007e:	160000ef          	jal	ffffffffc02001de <print_kerninfo>

    // grade_backtrace();

    dtb_init(); // init dtb
ffffffffc0200082:	522000ef          	jal	ffffffffc02005a4 <dtb_init>

    pmm_init(); // init physical memory management
ffffffffc0200086:	7d2020ef          	jal	ffffffffc0202858 <pmm_init>

    pic_init(); // init interrupt controller
ffffffffc020008a:	0a3000ef          	jal	ffffffffc020092c <pic_init>
    idt_init(); // init interrupt descriptor table
ffffffffc020008e:	0a1000ef          	jal	ffffffffc020092e <idt_init>

    vmm_init(); // init virtual memory management
ffffffffc0200092:	35b030ef          	jal	ffffffffc0203bec <vmm_init>
    sched_init();
ffffffffc0200096:	347050ef          	jal	ffffffffc0205bdc <sched_init>
    proc_init(); // init process table
ffffffffc020009a:	6a0050ef          	jal	ffffffffc020573a <proc_init>

    clock_init();  // init clock interrupt
ffffffffc020009e:	44c000ef          	jal	ffffffffc02004ea <clock_init>
    intr_enable(); // enable irq interrupt
ffffffffc02000a2:	07f000ef          	jal	ffffffffc0200920 <intr_enable>

    cpu_idle(); // run idle process
ffffffffc02000a6:	5ac040ef          	jal	ffffffffc0204652 <cpu_idle>

ffffffffc02000aa <readline>:
 * The readline() function returns the text of the line read. If some errors
 * are happened, NULL is returned. The return value is a global variable,
 * thus it should be copied before it is used.
 * */
char *
readline(const char *prompt) {
ffffffffc02000aa:	715d                	addi	sp,sp,-80
ffffffffc02000ac:	e486                	sd	ra,72(sp)
ffffffffc02000ae:	e0a2                	sd	s0,64(sp)
ffffffffc02000b0:	fc26                	sd	s1,56(sp)
ffffffffc02000b2:	f84a                	sd	s2,48(sp)
ffffffffc02000b4:	f44e                	sd	s3,40(sp)
ffffffffc02000b6:	f052                	sd	s4,32(sp)
ffffffffc02000b8:	ec56                	sd	s5,24(sp)
ffffffffc02000ba:	e85a                	sd	s6,16(sp)
    if (prompt != NULL) {
ffffffffc02000bc:	c901                	beqz	a0,ffffffffc02000cc <readline+0x22>
ffffffffc02000be:	85aa                	mv	a1,a0
        cprintf("%s", prompt);
ffffffffc02000c0:	00006517          	auipc	a0,0x6
ffffffffc02000c4:	53850513          	addi	a0,a0,1336 # ffffffffc02065f8 <etext+0x2a>
ffffffffc02000c8:	0d0000ef          	jal	ffffffffc0200198 <cprintf>
        if (c < 0) {
            return NULL;
        }
        else if (c >= ' ' && i < BUFSIZE - 1) {
            cputchar(c);
            buf[i ++] = c;
ffffffffc02000cc:	4401                	li	s0,0
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000ce:	44fd                	li	s1,31
        }
        else if (c == '\b' && i > 0) {
ffffffffc02000d0:	4921                	li	s2,8
            cputchar(c);
            i --;
        }
        else if (c == '\n' || c == '\r') {
ffffffffc02000d2:	4a29                	li	s4,10
ffffffffc02000d4:	4ab5                	li	s5,13
            buf[i ++] = c;
ffffffffc02000d6:	000b6b17          	auipc	s6,0xb6
ffffffffc02000da:	b1ab0b13          	addi	s6,s6,-1254 # ffffffffc02b5bf0 <buf>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000de:	3fe00993          	li	s3,1022
        c = getchar();
ffffffffc02000e2:	0ec000ef          	jal	ffffffffc02001ce <getchar>
        if (c < 0) {
ffffffffc02000e6:	00054a63          	bltz	a0,ffffffffc02000fa <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000ea:	00a4da63          	bge	s1,a0,ffffffffc02000fe <readline+0x54>
ffffffffc02000ee:	0289d263          	bge	s3,s0,ffffffffc0200112 <readline+0x68>
        c = getchar();
ffffffffc02000f2:	0dc000ef          	jal	ffffffffc02001ce <getchar>
        if (c < 0) {
ffffffffc02000f6:	fe055ae3          	bgez	a0,ffffffffc02000ea <readline+0x40>
            return NULL;
ffffffffc02000fa:	4501                	li	a0,0
ffffffffc02000fc:	a091                	j	ffffffffc0200140 <readline+0x96>
        else if (c == '\b' && i > 0) {
ffffffffc02000fe:	03251463          	bne	a0,s2,ffffffffc0200126 <readline+0x7c>
ffffffffc0200102:	04804963          	bgtz	s0,ffffffffc0200154 <readline+0xaa>
        c = getchar();
ffffffffc0200106:	0c8000ef          	jal	ffffffffc02001ce <getchar>
        if (c < 0) {
ffffffffc020010a:	fe0548e3          	bltz	a0,ffffffffc02000fa <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc020010e:	fea4d8e3          	bge	s1,a0,ffffffffc02000fe <readline+0x54>
            cputchar(c);
ffffffffc0200112:	e42a                	sd	a0,8(sp)
ffffffffc0200114:	0b8000ef          	jal	ffffffffc02001cc <cputchar>
            buf[i ++] = c;
ffffffffc0200118:	6522                	ld	a0,8(sp)
ffffffffc020011a:	008b07b3          	add	a5,s6,s0
ffffffffc020011e:	2405                	addiw	s0,s0,1
ffffffffc0200120:	00a78023          	sb	a0,0(a5)
ffffffffc0200124:	bf7d                	j	ffffffffc02000e2 <readline+0x38>
        else if (c == '\n' || c == '\r') {
ffffffffc0200126:	01450463          	beq	a0,s4,ffffffffc020012e <readline+0x84>
ffffffffc020012a:	fb551ce3          	bne	a0,s5,ffffffffc02000e2 <readline+0x38>
            cputchar(c);
ffffffffc020012e:	09e000ef          	jal	ffffffffc02001cc <cputchar>
            buf[i] = '\0';
ffffffffc0200132:	000b6517          	auipc	a0,0xb6
ffffffffc0200136:	abe50513          	addi	a0,a0,-1346 # ffffffffc02b5bf0 <buf>
ffffffffc020013a:	942a                	add	s0,s0,a0
ffffffffc020013c:	00040023          	sb	zero,0(s0)
            return buf;
        }
    }
}
ffffffffc0200140:	60a6                	ld	ra,72(sp)
ffffffffc0200142:	6406                	ld	s0,64(sp)
ffffffffc0200144:	74e2                	ld	s1,56(sp)
ffffffffc0200146:	7942                	ld	s2,48(sp)
ffffffffc0200148:	79a2                	ld	s3,40(sp)
ffffffffc020014a:	7a02                	ld	s4,32(sp)
ffffffffc020014c:	6ae2                	ld	s5,24(sp)
ffffffffc020014e:	6b42                	ld	s6,16(sp)
ffffffffc0200150:	6161                	addi	sp,sp,80
ffffffffc0200152:	8082                	ret
            cputchar(c);
ffffffffc0200154:	4521                	li	a0,8
ffffffffc0200156:	076000ef          	jal	ffffffffc02001cc <cputchar>
            i --;
ffffffffc020015a:	347d                	addiw	s0,s0,-1
ffffffffc020015c:	b759                	j	ffffffffc02000e2 <readline+0x38>

ffffffffc020015e <cputch>:
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt)
{
ffffffffc020015e:	1141                	addi	sp,sp,-16
ffffffffc0200160:	e022                	sd	s0,0(sp)
ffffffffc0200162:	e406                	sd	ra,8(sp)
ffffffffc0200164:	842e                	mv	s0,a1
    cons_putc(c);
ffffffffc0200166:	3ce000ef          	jal	ffffffffc0200534 <cons_putc>
    (*cnt)++;
ffffffffc020016a:	401c                	lw	a5,0(s0)
}
ffffffffc020016c:	60a2                	ld	ra,8(sp)
    (*cnt)++;
ffffffffc020016e:	2785                	addiw	a5,a5,1
ffffffffc0200170:	c01c                	sw	a5,0(s0)
}
ffffffffc0200172:	6402                	ld	s0,0(sp)
ffffffffc0200174:	0141                	addi	sp,sp,16
ffffffffc0200176:	8082                	ret

ffffffffc0200178 <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int vcprintf(const char *fmt, va_list ap)
{
ffffffffc0200178:	1101                	addi	sp,sp,-32
ffffffffc020017a:	862a                	mv	a2,a0
ffffffffc020017c:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc020017e:	00000517          	auipc	a0,0x0
ffffffffc0200182:	fe050513          	addi	a0,a0,-32 # ffffffffc020015e <cputch>
ffffffffc0200186:	006c                	addi	a1,sp,12
{
ffffffffc0200188:	ec06                	sd	ra,24(sp)
    int cnt = 0;
ffffffffc020018a:	c602                	sw	zero,12(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc020018c:	7e1050ef          	jal	ffffffffc020616c <vprintfmt>
    return cnt;
}
ffffffffc0200190:	60e2                	ld	ra,24(sp)
ffffffffc0200192:	4532                	lw	a0,12(sp)
ffffffffc0200194:	6105                	addi	sp,sp,32
ffffffffc0200196:	8082                	ret

ffffffffc0200198 <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int cprintf(const char *fmt, ...)
{
ffffffffc0200198:	711d                	addi	sp,sp,-96
    va_list ap;
    int cnt;
    va_start(ap, fmt);
ffffffffc020019a:	02810313          	addi	t1,sp,40
{
ffffffffc020019e:	f42e                	sd	a1,40(sp)
ffffffffc02001a0:	f832                	sd	a2,48(sp)
ffffffffc02001a2:	fc36                	sd	a3,56(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02001a4:	862a                	mv	a2,a0
ffffffffc02001a6:	004c                	addi	a1,sp,4
ffffffffc02001a8:	00000517          	auipc	a0,0x0
ffffffffc02001ac:	fb650513          	addi	a0,a0,-74 # ffffffffc020015e <cputch>
ffffffffc02001b0:	869a                	mv	a3,t1
{
ffffffffc02001b2:	ec06                	sd	ra,24(sp)
ffffffffc02001b4:	e0ba                	sd	a4,64(sp)
ffffffffc02001b6:	e4be                	sd	a5,72(sp)
ffffffffc02001b8:	e8c2                	sd	a6,80(sp)
ffffffffc02001ba:	ecc6                	sd	a7,88(sp)
    va_start(ap, fmt);
ffffffffc02001bc:	e41a                	sd	t1,8(sp)
    int cnt = 0;
ffffffffc02001be:	c202                	sw	zero,4(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02001c0:	7ad050ef          	jal	ffffffffc020616c <vprintfmt>
    cnt = vcprintf(fmt, ap);
    va_end(ap);
    return cnt;
}
ffffffffc02001c4:	60e2                	ld	ra,24(sp)
ffffffffc02001c6:	4512                	lw	a0,4(sp)
ffffffffc02001c8:	6125                	addi	sp,sp,96
ffffffffc02001ca:	8082                	ret

ffffffffc02001cc <cputchar>:

/* cputchar - writes a single character to stdout */
void cputchar(int c)
{
    cons_putc(c);
ffffffffc02001cc:	a6a5                	j	ffffffffc0200534 <cons_putc>

ffffffffc02001ce <getchar>:
    return cnt;
}

/* getchar - reads a single non-zero character from stdin */
int getchar(void)
{
ffffffffc02001ce:	1141                	addi	sp,sp,-16
ffffffffc02001d0:	e406                	sd	ra,8(sp)
    int c;
    while ((c = cons_getc()) == 0)
ffffffffc02001d2:	396000ef          	jal	ffffffffc0200568 <cons_getc>
ffffffffc02001d6:	dd75                	beqz	a0,ffffffffc02001d2 <getchar+0x4>
        /* do nothing */;
    return c;
}
ffffffffc02001d8:	60a2                	ld	ra,8(sp)
ffffffffc02001da:	0141                	addi	sp,sp,16
ffffffffc02001dc:	8082                	ret

ffffffffc02001de <print_kerninfo>:
/* *
 * print_kerninfo - print the information about kernel, including the location
 * of kernel entry, the start addresses of data and text segements, the start
 * address of free memory and how many memory that kernel has used.
 * */
void print_kerninfo(void) {
ffffffffc02001de:	1141                	addi	sp,sp,-16
    extern char etext[], edata[], end[], kern_init[];
    cprintf("Special kernel symbols:\n");
ffffffffc02001e0:	00006517          	auipc	a0,0x6
ffffffffc02001e4:	42050513          	addi	a0,a0,1056 # ffffffffc0206600 <etext+0x32>
void print_kerninfo(void) {
ffffffffc02001e8:	e406                	sd	ra,8(sp)
    cprintf("Special kernel symbols:\n");
ffffffffc02001ea:	fafff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  entry  0x%08x (virtual)\n", kern_init);
ffffffffc02001ee:	00000597          	auipc	a1,0x0
ffffffffc02001f2:	e5c58593          	addi	a1,a1,-420 # ffffffffc020004a <kern_init>
ffffffffc02001f6:	00006517          	auipc	a0,0x6
ffffffffc02001fa:	42a50513          	addi	a0,a0,1066 # ffffffffc0206620 <etext+0x52>
ffffffffc02001fe:	f9bff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  etext  0x%08x (virtual)\n", etext);
ffffffffc0200202:	00006597          	auipc	a1,0x6
ffffffffc0200206:	3cc58593          	addi	a1,a1,972 # ffffffffc02065ce <etext>
ffffffffc020020a:	00006517          	auipc	a0,0x6
ffffffffc020020e:	43650513          	addi	a0,a0,1078 # ffffffffc0206640 <etext+0x72>
ffffffffc0200212:	f87ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  edata  0x%08x (virtual)\n", edata);
ffffffffc0200216:	000b6597          	auipc	a1,0xb6
ffffffffc020021a:	9da58593          	addi	a1,a1,-1574 # ffffffffc02b5bf0 <buf>
ffffffffc020021e:	00006517          	auipc	a0,0x6
ffffffffc0200222:	44250513          	addi	a0,a0,1090 # ffffffffc0206660 <etext+0x92>
ffffffffc0200226:	f73ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  end    0x%08x (virtual)\n", end);
ffffffffc020022a:	000ba597          	auipc	a1,0xba
ffffffffc020022e:	ea658593          	addi	a1,a1,-346 # ffffffffc02ba0d0 <end>
ffffffffc0200232:	00006517          	auipc	a0,0x6
ffffffffc0200236:	44e50513          	addi	a0,a0,1102 # ffffffffc0206680 <etext+0xb2>
ffffffffc020023a:	f5fff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("Kernel executable memory footprint: %dKB\n",
            (end - kern_init + 1023) / 1024);
ffffffffc020023e:	000ba797          	auipc	a5,0xba
ffffffffc0200242:	29178793          	addi	a5,a5,657 # ffffffffc02ba4cf <end+0x3ff>
ffffffffc0200246:	00000717          	auipc	a4,0x0
ffffffffc020024a:	e0470713          	addi	a4,a4,-508 # ffffffffc020004a <kern_init>
ffffffffc020024e:	8f99                	sub	a5,a5,a4
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200250:	43f7d593          	srai	a1,a5,0x3f
}
ffffffffc0200254:	60a2                	ld	ra,8(sp)
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200256:	3ff5f593          	andi	a1,a1,1023
ffffffffc020025a:	95be                	add	a1,a1,a5
ffffffffc020025c:	85a9                	srai	a1,a1,0xa
ffffffffc020025e:	00006517          	auipc	a0,0x6
ffffffffc0200262:	44250513          	addi	a0,a0,1090 # ffffffffc02066a0 <etext+0xd2>
}
ffffffffc0200266:	0141                	addi	sp,sp,16
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200268:	bf05                	j	ffffffffc0200198 <cprintf>

ffffffffc020026a <print_stackframe>:
 * Note that, the length of ebp-chain is limited. In boot/bootasm.S, before
 * jumping
 * to the kernel entry, the value of ebp has been set to zero, that's the
 * boundary.
 * */
void print_stackframe(void) {
ffffffffc020026a:	1141                	addi	sp,sp,-16
    panic("Not Implemented!");
ffffffffc020026c:	00006617          	auipc	a2,0x6
ffffffffc0200270:	46460613          	addi	a2,a2,1124 # ffffffffc02066d0 <etext+0x102>
ffffffffc0200274:	04d00593          	li	a1,77
ffffffffc0200278:	00006517          	auipc	a0,0x6
ffffffffc020027c:	47050513          	addi	a0,a0,1136 # ffffffffc02066e8 <etext+0x11a>
void print_stackframe(void) {
ffffffffc0200280:	e406                	sd	ra,8(sp)
    panic("Not Implemented!");
ffffffffc0200282:	1bc000ef          	jal	ffffffffc020043e <__panic>

ffffffffc0200286 <mon_help>:
    }
}

/* mon_help - print the information about mon_* functions */
int
mon_help(int argc, char **argv, struct trapframe *tf) {
ffffffffc0200286:	1141                	addi	sp,sp,-16
    int i;
    for (i = 0; i < NCOMMANDS; i ++) {
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc0200288:	00006617          	auipc	a2,0x6
ffffffffc020028c:	47860613          	addi	a2,a2,1144 # ffffffffc0206700 <etext+0x132>
ffffffffc0200290:	00006597          	auipc	a1,0x6
ffffffffc0200294:	49058593          	addi	a1,a1,1168 # ffffffffc0206720 <etext+0x152>
ffffffffc0200298:	00006517          	auipc	a0,0x6
ffffffffc020029c:	49050513          	addi	a0,a0,1168 # ffffffffc0206728 <etext+0x15a>
mon_help(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002a0:	e406                	sd	ra,8(sp)
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc02002a2:	ef7ff0ef          	jal	ffffffffc0200198 <cprintf>
ffffffffc02002a6:	00006617          	auipc	a2,0x6
ffffffffc02002aa:	49260613          	addi	a2,a2,1170 # ffffffffc0206738 <etext+0x16a>
ffffffffc02002ae:	00006597          	auipc	a1,0x6
ffffffffc02002b2:	4b258593          	addi	a1,a1,1202 # ffffffffc0206760 <etext+0x192>
ffffffffc02002b6:	00006517          	auipc	a0,0x6
ffffffffc02002ba:	47250513          	addi	a0,a0,1138 # ffffffffc0206728 <etext+0x15a>
ffffffffc02002be:	edbff0ef          	jal	ffffffffc0200198 <cprintf>
ffffffffc02002c2:	00006617          	auipc	a2,0x6
ffffffffc02002c6:	4ae60613          	addi	a2,a2,1198 # ffffffffc0206770 <etext+0x1a2>
ffffffffc02002ca:	00006597          	auipc	a1,0x6
ffffffffc02002ce:	4c658593          	addi	a1,a1,1222 # ffffffffc0206790 <etext+0x1c2>
ffffffffc02002d2:	00006517          	auipc	a0,0x6
ffffffffc02002d6:	45650513          	addi	a0,a0,1110 # ffffffffc0206728 <etext+0x15a>
ffffffffc02002da:	ebfff0ef          	jal	ffffffffc0200198 <cprintf>
    }
    return 0;
}
ffffffffc02002de:	60a2                	ld	ra,8(sp)
ffffffffc02002e0:	4501                	li	a0,0
ffffffffc02002e2:	0141                	addi	sp,sp,16
ffffffffc02002e4:	8082                	ret

ffffffffc02002e6 <mon_kerninfo>:
/* *
 * mon_kerninfo - call print_kerninfo in kern/debug/kdebug.c to
 * print the memory occupancy in kernel.
 * */
int
mon_kerninfo(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002e6:	1141                	addi	sp,sp,-16
ffffffffc02002e8:	e406                	sd	ra,8(sp)
    print_kerninfo();
ffffffffc02002ea:	ef5ff0ef          	jal	ffffffffc02001de <print_kerninfo>
    return 0;
}
ffffffffc02002ee:	60a2                	ld	ra,8(sp)
ffffffffc02002f0:	4501                	li	a0,0
ffffffffc02002f2:	0141                	addi	sp,sp,16
ffffffffc02002f4:	8082                	ret

ffffffffc02002f6 <mon_backtrace>:
/* *
 * mon_backtrace - call print_stackframe in kern/debug/kdebug.c to
 * print a backtrace of the stack.
 * */
int
mon_backtrace(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002f6:	1141                	addi	sp,sp,-16
ffffffffc02002f8:	e406                	sd	ra,8(sp)
    print_stackframe();
ffffffffc02002fa:	f71ff0ef          	jal	ffffffffc020026a <print_stackframe>
    return 0;
}
ffffffffc02002fe:	60a2                	ld	ra,8(sp)
ffffffffc0200300:	4501                	li	a0,0
ffffffffc0200302:	0141                	addi	sp,sp,16
ffffffffc0200304:	8082                	ret

ffffffffc0200306 <kmonitor>:
kmonitor(struct trapframe *tf) {
ffffffffc0200306:	7115                	addi	sp,sp,-224
ffffffffc0200308:	f15a                	sd	s6,160(sp)
ffffffffc020030a:	8b2a                	mv	s6,a0
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc020030c:	00006517          	auipc	a0,0x6
ffffffffc0200310:	49450513          	addi	a0,a0,1172 # ffffffffc02067a0 <etext+0x1d2>
kmonitor(struct trapframe *tf) {
ffffffffc0200314:	ed86                	sd	ra,216(sp)
ffffffffc0200316:	e9a2                	sd	s0,208(sp)
ffffffffc0200318:	e5a6                	sd	s1,200(sp)
ffffffffc020031a:	e1ca                	sd	s2,192(sp)
ffffffffc020031c:	fd4e                	sd	s3,184(sp)
ffffffffc020031e:	f952                	sd	s4,176(sp)
ffffffffc0200320:	f556                	sd	s5,168(sp)
ffffffffc0200322:	ed5e                	sd	s7,152(sp)
ffffffffc0200324:	e962                	sd	s8,144(sp)
ffffffffc0200326:	e566                	sd	s9,136(sp)
ffffffffc0200328:	e16a                	sd	s10,128(sp)
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc020032a:	e6fff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("Type 'help' for a list of commands.\n");
ffffffffc020032e:	00006517          	auipc	a0,0x6
ffffffffc0200332:	49a50513          	addi	a0,a0,1178 # ffffffffc02067c8 <etext+0x1fa>
ffffffffc0200336:	e63ff0ef          	jal	ffffffffc0200198 <cprintf>
    if (tf != NULL) {
ffffffffc020033a:	000b0563          	beqz	s6,ffffffffc0200344 <kmonitor+0x3e>
        print_trapframe(tf);
ffffffffc020033e:	855a                	mv	a0,s6
ffffffffc0200340:	7e0000ef          	jal	ffffffffc0200b20 <print_trapframe>
ffffffffc0200344:	00008c17          	auipc	s8,0x8
ffffffffc0200348:	044c0c13          	addi	s8,s8,68 # ffffffffc0208388 <commands>
        if ((buf = readline("K> ")) != NULL) {
ffffffffc020034c:	00006917          	auipc	s2,0x6
ffffffffc0200350:	4a490913          	addi	s2,s2,1188 # ffffffffc02067f0 <etext+0x222>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200354:	00006497          	auipc	s1,0x6
ffffffffc0200358:	4a448493          	addi	s1,s1,1188 # ffffffffc02067f8 <etext+0x22a>
        if (argc == MAXARGS - 1) {
ffffffffc020035c:	49bd                	li	s3,15
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc020035e:	00006a97          	auipc	s5,0x6
ffffffffc0200362:	4a2a8a93          	addi	s5,s5,1186 # ffffffffc0206800 <etext+0x232>
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc0200366:	4a0d                	li	s4,3
    cprintf("Unknown command '%s'\n", argv[0]);
ffffffffc0200368:	00006b97          	auipc	s7,0x6
ffffffffc020036c:	4b8b8b93          	addi	s7,s7,1208 # ffffffffc0206820 <etext+0x252>
        if ((buf = readline("K> ")) != NULL) {
ffffffffc0200370:	854a                	mv	a0,s2
ffffffffc0200372:	d39ff0ef          	jal	ffffffffc02000aa <readline>
ffffffffc0200376:	842a                	mv	s0,a0
ffffffffc0200378:	dd65                	beqz	a0,ffffffffc0200370 <kmonitor+0x6a>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc020037a:	00054583          	lbu	a1,0(a0)
    int argc = 0;
ffffffffc020037e:	4c81                	li	s9,0
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200380:	e59d                	bnez	a1,ffffffffc02003ae <kmonitor+0xa8>
    if (argc == 0) {
ffffffffc0200382:	fe0c87e3          	beqz	s9,ffffffffc0200370 <kmonitor+0x6a>
ffffffffc0200386:	00008d17          	auipc	s10,0x8
ffffffffc020038a:	002d0d13          	addi	s10,s10,2 # ffffffffc0208388 <commands>
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc020038e:	4401                	li	s0,0
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc0200390:	6582                	ld	a1,0(sp)
ffffffffc0200392:	000d3503          	ld	a0,0(s10)
ffffffffc0200396:	198060ef          	jal	ffffffffc020652e <strcmp>
ffffffffc020039a:	c53d                	beqz	a0,ffffffffc0200408 <kmonitor+0x102>
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc020039c:	2405                	addiw	s0,s0,1
ffffffffc020039e:	0d61                	addi	s10,s10,24
ffffffffc02003a0:	ff4418e3          	bne	s0,s4,ffffffffc0200390 <kmonitor+0x8a>
    cprintf("Unknown command '%s'\n", argv[0]);
ffffffffc02003a4:	6582                	ld	a1,0(sp)
ffffffffc02003a6:	855e                	mv	a0,s7
ffffffffc02003a8:	df1ff0ef          	jal	ffffffffc0200198 <cprintf>
    return 0;
ffffffffc02003ac:	b7d1                	j	ffffffffc0200370 <kmonitor+0x6a>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc02003ae:	8526                	mv	a0,s1
ffffffffc02003b0:	1de060ef          	jal	ffffffffc020658e <strchr>
ffffffffc02003b4:	c901                	beqz	a0,ffffffffc02003c4 <kmonitor+0xbe>
ffffffffc02003b6:	00144583          	lbu	a1,1(s0)
            *buf ++ = '\0';
ffffffffc02003ba:	00040023          	sb	zero,0(s0)
ffffffffc02003be:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc02003c0:	d1e9                	beqz	a1,ffffffffc0200382 <kmonitor+0x7c>
ffffffffc02003c2:	b7f5                	j	ffffffffc02003ae <kmonitor+0xa8>
        if (*buf == '\0') {
ffffffffc02003c4:	00044783          	lbu	a5,0(s0)
ffffffffc02003c8:	dfcd                	beqz	a5,ffffffffc0200382 <kmonitor+0x7c>
        if (argc == MAXARGS - 1) {
ffffffffc02003ca:	033c8a63          	beq	s9,s3,ffffffffc02003fe <kmonitor+0xf8>
        argv[argc ++] = buf;
ffffffffc02003ce:	003c9793          	slli	a5,s9,0x3
ffffffffc02003d2:	08078793          	addi	a5,a5,128
ffffffffc02003d6:	978a                	add	a5,a5,sp
ffffffffc02003d8:	f887b023          	sd	s0,-128(a5)
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc02003dc:	00044583          	lbu	a1,0(s0)
        argv[argc ++] = buf;
ffffffffc02003e0:	2c85                	addiw	s9,s9,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc02003e2:	e591                	bnez	a1,ffffffffc02003ee <kmonitor+0xe8>
ffffffffc02003e4:	bf79                	j	ffffffffc0200382 <kmonitor+0x7c>
ffffffffc02003e6:	00144583          	lbu	a1,1(s0)
            buf ++;
ffffffffc02003ea:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc02003ec:	d9d9                	beqz	a1,ffffffffc0200382 <kmonitor+0x7c>
ffffffffc02003ee:	8526                	mv	a0,s1
ffffffffc02003f0:	19e060ef          	jal	ffffffffc020658e <strchr>
ffffffffc02003f4:	d96d                	beqz	a0,ffffffffc02003e6 <kmonitor+0xe0>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc02003f6:	00044583          	lbu	a1,0(s0)
ffffffffc02003fa:	d5c1                	beqz	a1,ffffffffc0200382 <kmonitor+0x7c>
ffffffffc02003fc:	bf4d                	j	ffffffffc02003ae <kmonitor+0xa8>
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc02003fe:	45c1                	li	a1,16
ffffffffc0200400:	8556                	mv	a0,s5
ffffffffc0200402:	d97ff0ef          	jal	ffffffffc0200198 <cprintf>
ffffffffc0200406:	b7e1                	j	ffffffffc02003ce <kmonitor+0xc8>
            return commands[i].func(argc - 1, argv + 1, tf);
ffffffffc0200408:	00141793          	slli	a5,s0,0x1
ffffffffc020040c:	97a2                	add	a5,a5,s0
ffffffffc020040e:	078e                	slli	a5,a5,0x3
ffffffffc0200410:	97e2                	add	a5,a5,s8
ffffffffc0200412:	6b9c                	ld	a5,16(a5)
ffffffffc0200414:	865a                	mv	a2,s6
ffffffffc0200416:	002c                	addi	a1,sp,8
ffffffffc0200418:	fffc851b          	addiw	a0,s9,-1
ffffffffc020041c:	9782                	jalr	a5
            if (runcmd(buf, tf) < 0) {
ffffffffc020041e:	f40559e3          	bgez	a0,ffffffffc0200370 <kmonitor+0x6a>
}
ffffffffc0200422:	60ee                	ld	ra,216(sp)
ffffffffc0200424:	644e                	ld	s0,208(sp)
ffffffffc0200426:	64ae                	ld	s1,200(sp)
ffffffffc0200428:	690e                	ld	s2,192(sp)
ffffffffc020042a:	79ea                	ld	s3,184(sp)
ffffffffc020042c:	7a4a                	ld	s4,176(sp)
ffffffffc020042e:	7aaa                	ld	s5,168(sp)
ffffffffc0200430:	7b0a                	ld	s6,160(sp)
ffffffffc0200432:	6bea                	ld	s7,152(sp)
ffffffffc0200434:	6c4a                	ld	s8,144(sp)
ffffffffc0200436:	6caa                	ld	s9,136(sp)
ffffffffc0200438:	6d0a                	ld	s10,128(sp)
ffffffffc020043a:	612d                	addi	sp,sp,224
ffffffffc020043c:	8082                	ret

ffffffffc020043e <__panic>:
 * __panic - __panic is called on unresolvable fatal errors. it prints
 * "panic: 'message'", and then enters the kernel monitor.
 * */
void
__panic(const char *file, int line, const char *fmt, ...) {
    if (is_panic) {
ffffffffc020043e:	000ba317          	auipc	t1,0xba
ffffffffc0200442:	c0a30313          	addi	t1,t1,-1014 # ffffffffc02ba048 <is_panic>
ffffffffc0200446:	00033e03          	ld	t3,0(t1)
__panic(const char *file, int line, const char *fmt, ...) {
ffffffffc020044a:	715d                	addi	sp,sp,-80
ffffffffc020044c:	ec06                	sd	ra,24(sp)
ffffffffc020044e:	f436                	sd	a3,40(sp)
ffffffffc0200450:	f83a                	sd	a4,48(sp)
ffffffffc0200452:	fc3e                	sd	a5,56(sp)
ffffffffc0200454:	e0c2                	sd	a6,64(sp)
ffffffffc0200456:	e4c6                	sd	a7,72(sp)
    if (is_panic) {
ffffffffc0200458:	020e1c63          	bnez	t3,ffffffffc0200490 <__panic+0x52>
        goto panic_dead;
    }
    is_panic = 1;
ffffffffc020045c:	4785                	li	a5,1
ffffffffc020045e:	00f33023          	sd	a5,0(t1)

    // print the 'message'
    va_list ap;
    va_start(ap, fmt);
ffffffffc0200462:	e822                	sd	s0,16(sp)
ffffffffc0200464:	103c                	addi	a5,sp,40
ffffffffc0200466:	8432                	mv	s0,a2
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc0200468:	862e                	mv	a2,a1
ffffffffc020046a:	85aa                	mv	a1,a0
ffffffffc020046c:	00006517          	auipc	a0,0x6
ffffffffc0200470:	3cc50513          	addi	a0,a0,972 # ffffffffc0206838 <etext+0x26a>
    va_start(ap, fmt);
ffffffffc0200474:	e43e                	sd	a5,8(sp)
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc0200476:	d23ff0ef          	jal	ffffffffc0200198 <cprintf>
    vcprintf(fmt, ap);
ffffffffc020047a:	65a2                	ld	a1,8(sp)
ffffffffc020047c:	8522                	mv	a0,s0
ffffffffc020047e:	cfbff0ef          	jal	ffffffffc0200178 <vcprintf>
    cprintf("\n");
ffffffffc0200482:	00006517          	auipc	a0,0x6
ffffffffc0200486:	3d650513          	addi	a0,a0,982 # ffffffffc0206858 <etext+0x28a>
ffffffffc020048a:	d0fff0ef          	jal	ffffffffc0200198 <cprintf>
ffffffffc020048e:	6442                	ld	s0,16(sp)
#endif
}

static inline void sbi_shutdown(void)
{
	SBI_CALL_0(SBI_SHUTDOWN);
ffffffffc0200490:	4501                	li	a0,0
ffffffffc0200492:	4581                	li	a1,0
ffffffffc0200494:	4601                	li	a2,0
ffffffffc0200496:	48a1                	li	a7,8
ffffffffc0200498:	00000073          	ecall
    va_end(ap);

panic_dead:
    // No debug monitor here
    sbi_shutdown();
    intr_disable();
ffffffffc020049c:	48a000ef          	jal	ffffffffc0200926 <intr_disable>
    while (1) {
        kmonitor(NULL);
ffffffffc02004a0:	4501                	li	a0,0
ffffffffc02004a2:	e65ff0ef          	jal	ffffffffc0200306 <kmonitor>
    while (1) {
ffffffffc02004a6:	bfed                	j	ffffffffc02004a0 <__panic+0x62>

ffffffffc02004a8 <__warn>:
    }
}

/* __warn - like panic, but don't */
void
__warn(const char *file, int line, const char *fmt, ...) {
ffffffffc02004a8:	715d                	addi	sp,sp,-80
ffffffffc02004aa:	e822                	sd	s0,16(sp)
ffffffffc02004ac:	fc3e                	sd	a5,56(sp)
ffffffffc02004ae:	8432                	mv	s0,a2
    va_list ap;
    va_start(ap, fmt);
ffffffffc02004b0:	103c                	addi	a5,sp,40
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004b2:	862e                	mv	a2,a1
ffffffffc02004b4:	85aa                	mv	a1,a0
ffffffffc02004b6:	00006517          	auipc	a0,0x6
ffffffffc02004ba:	3aa50513          	addi	a0,a0,938 # ffffffffc0206860 <etext+0x292>
__warn(const char *file, int line, const char *fmt, ...) {
ffffffffc02004be:	ec06                	sd	ra,24(sp)
ffffffffc02004c0:	f436                	sd	a3,40(sp)
ffffffffc02004c2:	f83a                	sd	a4,48(sp)
ffffffffc02004c4:	e0c2                	sd	a6,64(sp)
ffffffffc02004c6:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc02004c8:	e43e                	sd	a5,8(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004ca:	ccfff0ef          	jal	ffffffffc0200198 <cprintf>
    vcprintf(fmt, ap);
ffffffffc02004ce:	65a2                	ld	a1,8(sp)
ffffffffc02004d0:	8522                	mv	a0,s0
ffffffffc02004d2:	ca7ff0ef          	jal	ffffffffc0200178 <vcprintf>
    cprintf("\n");
ffffffffc02004d6:	00006517          	auipc	a0,0x6
ffffffffc02004da:	38250513          	addi	a0,a0,898 # ffffffffc0206858 <etext+0x28a>
ffffffffc02004de:	cbbff0ef          	jal	ffffffffc0200198 <cprintf>
    va_end(ap);
}
ffffffffc02004e2:	60e2                	ld	ra,24(sp)
ffffffffc02004e4:	6442                	ld	s0,16(sp)
ffffffffc02004e6:	6161                	addi	sp,sp,80
ffffffffc02004e8:	8082                	ret

ffffffffc02004ea <clock_init>:
 * clock_init - initialize 8253 clock to interrupt 100 times per second,
 * and then enable IRQ_TIMER.
 * */
void clock_init(void)
{
    set_csr(sie, MIP_STIP);
ffffffffc02004ea:	02000793          	li	a5,32
ffffffffc02004ee:	1047a7f3          	csrrs	a5,sie,a5
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc02004f2:	c0102573          	rdtime	a0
    ticks = 0;

    cprintf("++ setup timer interrupts\n");
}

void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc02004f6:	67e1                	lui	a5,0x18
ffffffffc02004f8:	6a078793          	addi	a5,a5,1696 # 186a0 <_binary_obj___user_matrix_out_size+0xce30>
ffffffffc02004fc:	953e                	add	a0,a0,a5
	SBI_CALL_1(SBI_SET_TIMER, stime_value);
ffffffffc02004fe:	4581                	li	a1,0
ffffffffc0200500:	4601                	li	a2,0
ffffffffc0200502:	4881                	li	a7,0
ffffffffc0200504:	00000073          	ecall
    cprintf("++ setup timer interrupts\n");
ffffffffc0200508:	00006517          	auipc	a0,0x6
ffffffffc020050c:	37850513          	addi	a0,a0,888 # ffffffffc0206880 <etext+0x2b2>
    ticks = 0;
ffffffffc0200510:	000ba797          	auipc	a5,0xba
ffffffffc0200514:	b407b023          	sd	zero,-1216(a5) # ffffffffc02ba050 <ticks>
    cprintf("++ setup timer interrupts\n");
ffffffffc0200518:	b141                	j	ffffffffc0200198 <cprintf>

ffffffffc020051a <clock_set_next_event>:
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc020051a:	c0102573          	rdtime	a0
void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc020051e:	67e1                	lui	a5,0x18
ffffffffc0200520:	6a078793          	addi	a5,a5,1696 # 186a0 <_binary_obj___user_matrix_out_size+0xce30>
ffffffffc0200524:	953e                	add	a0,a0,a5
ffffffffc0200526:	4581                	li	a1,0
ffffffffc0200528:	4601                	li	a2,0
ffffffffc020052a:	4881                	li	a7,0
ffffffffc020052c:	00000073          	ecall
ffffffffc0200530:	8082                	ret

ffffffffc0200532 <cons_init>:

/* serial_intr - try to feed input characters from serial port */
void serial_intr(void) {}

/* cons_init - initializes the console devices */
void cons_init(void) {}
ffffffffc0200532:	8082                	ret

ffffffffc0200534 <cons_putc>:
#include <assert.h>
#include <atomic.h>

static inline bool __intr_save(void)
{
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0200534:	100027f3          	csrr	a5,sstatus
ffffffffc0200538:	8b89                	andi	a5,a5,2
	SBI_CALL_1(SBI_CONSOLE_PUTCHAR, ch);
ffffffffc020053a:	0ff57513          	zext.b	a0,a0
ffffffffc020053e:	e799                	bnez	a5,ffffffffc020054c <cons_putc+0x18>
ffffffffc0200540:	4581                	li	a1,0
ffffffffc0200542:	4601                	li	a2,0
ffffffffc0200544:	4885                	li	a7,1
ffffffffc0200546:	00000073          	ecall
    return 0;
}

static inline void __intr_restore(bool flag)
{
    if (flag)
ffffffffc020054a:	8082                	ret

/* cons_putc - print a single character @c to console devices */
void cons_putc(int c) {
ffffffffc020054c:	1101                	addi	sp,sp,-32
ffffffffc020054e:	ec06                	sd	ra,24(sp)
ffffffffc0200550:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0200552:	3d4000ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc0200556:	6522                	ld	a0,8(sp)
ffffffffc0200558:	4581                	li	a1,0
ffffffffc020055a:	4601                	li	a2,0
ffffffffc020055c:	4885                	li	a7,1
ffffffffc020055e:	00000073          	ecall
    local_intr_save(intr_flag);
    {
        sbi_console_putchar((unsigned char)c);
    }
    local_intr_restore(intr_flag);
}
ffffffffc0200562:	60e2                	ld	ra,24(sp)
ffffffffc0200564:	6105                	addi	sp,sp,32
    {
        intr_enable();
ffffffffc0200566:	ae6d                	j	ffffffffc0200920 <intr_enable>

ffffffffc0200568 <cons_getc>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0200568:	100027f3          	csrr	a5,sstatus
ffffffffc020056c:	8b89                	andi	a5,a5,2
ffffffffc020056e:	eb89                	bnez	a5,ffffffffc0200580 <cons_getc+0x18>
	return SBI_CALL_0(SBI_CONSOLE_GETCHAR);
ffffffffc0200570:	4501                	li	a0,0
ffffffffc0200572:	4581                	li	a1,0
ffffffffc0200574:	4601                	li	a2,0
ffffffffc0200576:	4889                	li	a7,2
ffffffffc0200578:	00000073          	ecall
ffffffffc020057c:	2501                	sext.w	a0,a0
    {
        c = sbi_console_getchar();
    }
    local_intr_restore(intr_flag);
    return c;
}
ffffffffc020057e:	8082                	ret
int cons_getc(void) {
ffffffffc0200580:	1101                	addi	sp,sp,-32
ffffffffc0200582:	ec06                	sd	ra,24(sp)
        intr_disable();
ffffffffc0200584:	3a2000ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc0200588:	4501                	li	a0,0
ffffffffc020058a:	4581                	li	a1,0
ffffffffc020058c:	4601                	li	a2,0
ffffffffc020058e:	4889                	li	a7,2
ffffffffc0200590:	00000073          	ecall
ffffffffc0200594:	2501                	sext.w	a0,a0
ffffffffc0200596:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc0200598:	388000ef          	jal	ffffffffc0200920 <intr_enable>
}
ffffffffc020059c:	60e2                	ld	ra,24(sp)
ffffffffc020059e:	6522                	ld	a0,8(sp)
ffffffffc02005a0:	6105                	addi	sp,sp,32
ffffffffc02005a2:	8082                	ret

ffffffffc02005a4 <dtb_init>:

// 保存解析出的系统物理内存信息
static uint64_t memory_base = 0;
static uint64_t memory_size = 0;

void dtb_init(void) {
ffffffffc02005a4:	711d                	addi	sp,sp,-96
    cprintf("DTB Init\n");
ffffffffc02005a6:	00006517          	auipc	a0,0x6
ffffffffc02005aa:	2fa50513          	addi	a0,a0,762 # ffffffffc02068a0 <etext+0x2d2>
void dtb_init(void) {
ffffffffc02005ae:	ec86                	sd	ra,88(sp)
ffffffffc02005b0:	e8a2                	sd	s0,80(sp)
    cprintf("DTB Init\n");
ffffffffc02005b2:	be7ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("HartID: %ld\n", boot_hartid);
ffffffffc02005b6:	0000c597          	auipc	a1,0xc
ffffffffc02005ba:	a4a5b583          	ld	a1,-1462(a1) # ffffffffc020c000 <boot_hartid>
ffffffffc02005be:	00006517          	auipc	a0,0x6
ffffffffc02005c2:	2f250513          	addi	a0,a0,754 # ffffffffc02068b0 <etext+0x2e2>
ffffffffc02005c6:	bd3ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("DTB Address: 0x%lx\n", boot_dtb);
ffffffffc02005ca:	0000c417          	auipc	s0,0xc
ffffffffc02005ce:	a3e40413          	addi	s0,s0,-1474 # ffffffffc020c008 <boot_dtb>
ffffffffc02005d2:	600c                	ld	a1,0(s0)
ffffffffc02005d4:	00006517          	auipc	a0,0x6
ffffffffc02005d8:	2ec50513          	addi	a0,a0,748 # ffffffffc02068c0 <etext+0x2f2>
ffffffffc02005dc:	bbdff0ef          	jal	ffffffffc0200198 <cprintf>
    
    if (boot_dtb == 0) {
ffffffffc02005e0:	6018                	ld	a4,0(s0)
        cprintf("Error: DTB address is null\n");
ffffffffc02005e2:	00006517          	auipc	a0,0x6
ffffffffc02005e6:	2f650513          	addi	a0,a0,758 # ffffffffc02068d8 <etext+0x30a>
    if (boot_dtb == 0) {
ffffffffc02005ea:	12070d63          	beqz	a4,ffffffffc0200724 <dtb_init+0x180>
        return;
    }
    
    // 转换为虚拟地址
    uintptr_t dtb_vaddr = boot_dtb + PHYSICAL_MEMORY_OFFSET;
ffffffffc02005ee:	57f5                	li	a5,-3
ffffffffc02005f0:	07fa                	slli	a5,a5,0x1e
ffffffffc02005f2:	973e                	add	a4,a4,a5
    const struct fdt_header *header = (const struct fdt_header *)dtb_vaddr;
    
    // 验证DTB
    uint32_t magic = fdt32_to_cpu(header->magic);
ffffffffc02005f4:	431c                	lw	a5,0(a4)
ffffffffc02005f6:	f456                	sd	s5,40(sp)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02005f8:	00ff0637          	lui	a2,0xff0
ffffffffc02005fc:	0087d59b          	srliw	a1,a5,0x8
ffffffffc0200600:	0187969b          	slliw	a3,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200604:	0187d51b          	srliw	a0,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200608:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020060c:	0107d79b          	srliw	a5,a5,0x10
ffffffffc0200610:	6ac1                	lui	s5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200612:	8df1                	and	a1,a1,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200614:	8ec9                	or	a3,a3,a0
ffffffffc0200616:	0087979b          	slliw	a5,a5,0x8
ffffffffc020061a:	1afd                	addi	s5,s5,-1 # ffff <_binary_obj___user_matrix_out_size+0x478f>
ffffffffc020061c:	0157f7b3          	and	a5,a5,s5
ffffffffc0200620:	8dd5                	or	a1,a1,a3
ffffffffc0200622:	8ddd                	or	a1,a1,a5
    if (magic != 0xd00dfeed) {
ffffffffc0200624:	d00e07b7          	lui	a5,0xd00e0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200628:	2581                	sext.w	a1,a1
    if (magic != 0xd00dfeed) {
ffffffffc020062a:	eed78793          	addi	a5,a5,-275 # ffffffffd00dfeed <end+0xfe25e1d>
ffffffffc020062e:	0ef59f63          	bne	a1,a5,ffffffffc020072c <dtb_init+0x188>
ffffffffc0200632:	471c                	lw	a5,8(a4)
ffffffffc0200634:	4754                	lw	a3,12(a4)
ffffffffc0200636:	fc4e                	sd	s3,56(sp)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200638:	0087d99b          	srliw	s3,a5,0x8
ffffffffc020063c:	0086d41b          	srliw	s0,a3,0x8
ffffffffc0200640:	0186951b          	slliw	a0,a3,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200644:	0186d89b          	srliw	a7,a3,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200648:	0187959b          	slliw	a1,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020064c:	0187d81b          	srliw	a6,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200650:	0104141b          	slliw	s0,s0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200654:	0106d69b          	srliw	a3,a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200658:	0109999b          	slliw	s3,s3,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020065c:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200660:	8c71                	and	s0,s0,a2
ffffffffc0200662:	00c9f9b3          	and	s3,s3,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200666:	01156533          	or	a0,a0,a7
ffffffffc020066a:	0086969b          	slliw	a3,a3,0x8
ffffffffc020066e:	0105e633          	or	a2,a1,a6
ffffffffc0200672:	0087979b          	slliw	a5,a5,0x8
ffffffffc0200676:	8c49                	or	s0,s0,a0
ffffffffc0200678:	0156f6b3          	and	a3,a3,s5
ffffffffc020067c:	00c9e9b3          	or	s3,s3,a2
ffffffffc0200680:	0157f7b3          	and	a5,a5,s5
ffffffffc0200684:	8c55                	or	s0,s0,a3
ffffffffc0200686:	00f9e9b3          	or	s3,s3,a5
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc020068a:	1402                	slli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc020068c:	1982                	slli	s3,s3,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc020068e:	9001                	srli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc0200690:	0209d993          	srli	s3,s3,0x20
ffffffffc0200694:	e4a6                	sd	s1,72(sp)
ffffffffc0200696:	e0ca                	sd	s2,64(sp)
ffffffffc0200698:	ec5e                	sd	s7,24(sp)
ffffffffc020069a:	e862                	sd	s8,16(sp)
ffffffffc020069c:	e466                	sd	s9,8(sp)
ffffffffc020069e:	e06a                	sd	s10,0(sp)
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006a0:	f852                	sd	s4,48(sp)
    int in_memory_node = 0;
ffffffffc02006a2:	4b81                	li	s7,0
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006a4:	943a                	add	s0,s0,a4
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006a6:	99ba                	add	s3,s3,a4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006a8:	00ff0cb7          	lui	s9,0xff0
        switch (token) {
ffffffffc02006ac:	4c0d                	li	s8,3
ffffffffc02006ae:	4911                	li	s2,4
ffffffffc02006b0:	4d05                	li	s10,1
ffffffffc02006b2:	4489                	li	s1,2
        uint32_t token = fdt32_to_cpu(*struct_ptr++);
ffffffffc02006b4:	0009a703          	lw	a4,0(s3)
ffffffffc02006b8:	00498a13          	addi	s4,s3,4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006bc:	0087569b          	srliw	a3,a4,0x8
ffffffffc02006c0:	0187179b          	slliw	a5,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006c4:	0187561b          	srliw	a2,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006c8:	0106969b          	slliw	a3,a3,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006cc:	0107571b          	srliw	a4,a4,0x10
ffffffffc02006d0:	8fd1                	or	a5,a5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006d2:	0196f6b3          	and	a3,a3,s9
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006d6:	0087171b          	slliw	a4,a4,0x8
ffffffffc02006da:	8fd5                	or	a5,a5,a3
ffffffffc02006dc:	00eaf733          	and	a4,s5,a4
ffffffffc02006e0:	8fd9                	or	a5,a5,a4
ffffffffc02006e2:	2781                	sext.w	a5,a5
        switch (token) {
ffffffffc02006e4:	09878263          	beq	a5,s8,ffffffffc0200768 <dtb_init+0x1c4>
ffffffffc02006e8:	00fc6963          	bltu	s8,a5,ffffffffc02006fa <dtb_init+0x156>
ffffffffc02006ec:	05a78963          	beq	a5,s10,ffffffffc020073e <dtb_init+0x19a>
ffffffffc02006f0:	00979763          	bne	a5,s1,ffffffffc02006fe <dtb_init+0x15a>
ffffffffc02006f4:	4b81                	li	s7,0
ffffffffc02006f6:	89d2                	mv	s3,s4
ffffffffc02006f8:	bf75                	j	ffffffffc02006b4 <dtb_init+0x110>
ffffffffc02006fa:	ff278ee3          	beq	a5,s2,ffffffffc02006f6 <dtb_init+0x152>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
        // 保存到全局变量，供 PMM 查询
        memory_base = mem_base;
        memory_size = mem_size;
    } else {
        cprintf("Warning: Could not extract memory info from DTB\n");
ffffffffc02006fe:	00006517          	auipc	a0,0x6
ffffffffc0200702:	2a250513          	addi	a0,a0,674 # ffffffffc02069a0 <etext+0x3d2>
ffffffffc0200706:	a93ff0ef          	jal	ffffffffc0200198 <cprintf>
    }
    cprintf("DTB init completed\n");
ffffffffc020070a:	64a6                	ld	s1,72(sp)
ffffffffc020070c:	6906                	ld	s2,64(sp)
ffffffffc020070e:	79e2                	ld	s3,56(sp)
ffffffffc0200710:	7a42                	ld	s4,48(sp)
ffffffffc0200712:	7aa2                	ld	s5,40(sp)
ffffffffc0200714:	6be2                	ld	s7,24(sp)
ffffffffc0200716:	6c42                	ld	s8,16(sp)
ffffffffc0200718:	6ca2                	ld	s9,8(sp)
ffffffffc020071a:	6d02                	ld	s10,0(sp)
ffffffffc020071c:	00006517          	auipc	a0,0x6
ffffffffc0200720:	2bc50513          	addi	a0,a0,700 # ffffffffc02069d8 <etext+0x40a>
}
ffffffffc0200724:	6446                	ld	s0,80(sp)
ffffffffc0200726:	60e6                	ld	ra,88(sp)
ffffffffc0200728:	6125                	addi	sp,sp,96
    cprintf("DTB init completed\n");
ffffffffc020072a:	b4bd                	j	ffffffffc0200198 <cprintf>
}
ffffffffc020072c:	6446                	ld	s0,80(sp)
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc020072e:	7aa2                	ld	s5,40(sp)
}
ffffffffc0200730:	60e6                	ld	ra,88(sp)
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc0200732:	00006517          	auipc	a0,0x6
ffffffffc0200736:	1c650513          	addi	a0,a0,454 # ffffffffc02068f8 <etext+0x32a>
}
ffffffffc020073a:	6125                	addi	sp,sp,96
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc020073c:	bcb1                	j	ffffffffc0200198 <cprintf>
                int name_len = strlen(name);
ffffffffc020073e:	8552                	mv	a0,s4
ffffffffc0200740:	5a7050ef          	jal	ffffffffc02064e6 <strlen>
ffffffffc0200744:	89aa                	mv	s3,a0
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc0200746:	4619                	li	a2,6
ffffffffc0200748:	00006597          	auipc	a1,0x6
ffffffffc020074c:	1d858593          	addi	a1,a1,472 # ffffffffc0206920 <etext+0x352>
ffffffffc0200750:	8552                	mv	a0,s4
                int name_len = strlen(name);
ffffffffc0200752:	2981                	sext.w	s3,s3
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc0200754:	613050ef          	jal	ffffffffc0206566 <strncmp>
ffffffffc0200758:	e111                	bnez	a0,ffffffffc020075c <dtb_init+0x1b8>
                    in_memory_node = 1;
ffffffffc020075a:	4b85                	li	s7,1
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + name_len + 4) & ~3);
ffffffffc020075c:	0a11                	addi	s4,s4,4
ffffffffc020075e:	9a4e                	add	s4,s4,s3
ffffffffc0200760:	ffca7a13          	andi	s4,s4,-4
        switch (token) {
ffffffffc0200764:	89d2                	mv	s3,s4
ffffffffc0200766:	b7b9                	j	ffffffffc02006b4 <dtb_init+0x110>
                uint32_t prop_len = fdt32_to_cpu(*struct_ptr++);
ffffffffc0200768:	0049a783          	lw	a5,4(s3)
ffffffffc020076c:	f05a                	sd	s6,32(sp)
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc020076e:	0089a683          	lw	a3,8(s3)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200772:	0087d71b          	srliw	a4,a5,0x8
ffffffffc0200776:	01879b1b          	slliw	s6,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020077a:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020077e:	0107171b          	slliw	a4,a4,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200782:	0107d79b          	srliw	a5,a5,0x10
ffffffffc0200786:	00cb6b33          	or	s6,s6,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020078a:	01977733          	and	a4,a4,s9
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020078e:	0087979b          	slliw	a5,a5,0x8
ffffffffc0200792:	00eb6b33          	or	s6,s6,a4
ffffffffc0200796:	00faf7b3          	and	a5,s5,a5
ffffffffc020079a:	00fb6b33          	or	s6,s6,a5
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc020079e:	00c98a13          	addi	s4,s3,12
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007a2:	2b01                	sext.w	s6,s6
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007a4:	000b9c63          	bnez	s7,ffffffffc02007bc <dtb_init+0x218>
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + prop_len + 3) & ~3);
ffffffffc02007a8:	1b02                	slli	s6,s6,0x20
ffffffffc02007aa:	020b5b13          	srli	s6,s6,0x20
ffffffffc02007ae:	0a0d                	addi	s4,s4,3
ffffffffc02007b0:	9a5a                	add	s4,s4,s6
ffffffffc02007b2:	ffca7a13          	andi	s4,s4,-4
                break;
ffffffffc02007b6:	7b02                	ld	s6,32(sp)
        switch (token) {
ffffffffc02007b8:	89d2                	mv	s3,s4
ffffffffc02007ba:	bded                	j	ffffffffc02006b4 <dtb_init+0x110>
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007bc:	0086d51b          	srliw	a0,a3,0x8
ffffffffc02007c0:	0186979b          	slliw	a5,a3,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007c4:	0186d71b          	srliw	a4,a3,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007c8:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007cc:	0106d69b          	srliw	a3,a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007d0:	01957533          	and	a0,a0,s9
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007d4:	8fd9                	or	a5,a5,a4
ffffffffc02007d6:	0086969b          	slliw	a3,a3,0x8
ffffffffc02007da:	8d5d                	or	a0,a0,a5
ffffffffc02007dc:	00daf6b3          	and	a3,s5,a3
ffffffffc02007e0:	8d55                	or	a0,a0,a3
                const char *prop_name = strings_base + prop_nameoff;
ffffffffc02007e2:	1502                	slli	a0,a0,0x20
ffffffffc02007e4:	9101                	srli	a0,a0,0x20
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007e6:	00006597          	auipc	a1,0x6
ffffffffc02007ea:	14258593          	addi	a1,a1,322 # ffffffffc0206928 <etext+0x35a>
ffffffffc02007ee:	9522                	add	a0,a0,s0
ffffffffc02007f0:	53f050ef          	jal	ffffffffc020652e <strcmp>
ffffffffc02007f4:	f955                	bnez	a0,ffffffffc02007a8 <dtb_init+0x204>
ffffffffc02007f6:	47bd                	li	a5,15
ffffffffc02007f8:	fb67f8e3          	bgeu	a5,s6,ffffffffc02007a8 <dtb_init+0x204>
                    *mem_base = fdt64_to_cpu(reg_data[0]);
ffffffffc02007fc:	00c9b783          	ld	a5,12(s3)
                    *mem_size = fdt64_to_cpu(reg_data[1]);
ffffffffc0200800:	0149b703          	ld	a4,20(s3)
        cprintf("Physical Memory from DTB:\n");
ffffffffc0200804:	00006517          	auipc	a0,0x6
ffffffffc0200808:	12c50513          	addi	a0,a0,300 # ffffffffc0206930 <etext+0x362>
           fdt32_to_cpu(x >> 32);
ffffffffc020080c:	4207d693          	srai	a3,a5,0x20
ffffffffc0200810:	42075813          	srai	a6,a4,0x20
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200814:	0187d39b          	srliw	t2,a5,0x18
ffffffffc0200818:	0186d29b          	srliw	t0,a3,0x18
ffffffffc020081c:	01875f9b          	srliw	t6,a4,0x18
ffffffffc0200820:	01885f1b          	srliw	t5,a6,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200824:	0087d49b          	srliw	s1,a5,0x8
ffffffffc0200828:	0087541b          	srliw	s0,a4,0x8
ffffffffc020082c:	01879e9b          	slliw	t4,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200830:	0107d59b          	srliw	a1,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200834:	01869e1b          	slliw	t3,a3,0x18
ffffffffc0200838:	0187131b          	slliw	t1,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020083c:	0107561b          	srliw	a2,a4,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200840:	0188189b          	slliw	a7,a6,0x18
ffffffffc0200844:	83e1                	srli	a5,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200846:	0106d69b          	srliw	a3,a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020084a:	8361                	srli	a4,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020084c:	0108581b          	srliw	a6,a6,0x10
ffffffffc0200850:	005e6e33          	or	t3,t3,t0
ffffffffc0200854:	01e8e8b3          	or	a7,a7,t5
ffffffffc0200858:	0088181b          	slliw	a6,a6,0x8
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020085c:	0104949b          	slliw	s1,s1,0x10
ffffffffc0200860:	0104141b          	slliw	s0,s0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200864:	0085959b          	slliw	a1,a1,0x8
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200868:	0197f7b3          	and	a5,a5,s9
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020086c:	0086969b          	slliw	a3,a3,0x8
ffffffffc0200870:	0086161b          	slliw	a2,a2,0x8
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200874:	01977733          	and	a4,a4,s9
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200878:	00daf6b3          	and	a3,s5,a3
ffffffffc020087c:	007eeeb3          	or	t4,t4,t2
ffffffffc0200880:	01f36333          	or	t1,t1,t6
ffffffffc0200884:	01c7e7b3          	or	a5,a5,t3
ffffffffc0200888:	00caf633          	and	a2,s5,a2
ffffffffc020088c:	01176733          	or	a4,a4,a7
ffffffffc0200890:	00baf5b3          	and	a1,s5,a1
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200894:	0194f4b3          	and	s1,s1,s9
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200898:	010afab3          	and	s5,s5,a6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020089c:	01947433          	and	s0,s0,s9
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008a0:	01d4e4b3          	or	s1,s1,t4
ffffffffc02008a4:	00646433          	or	s0,s0,t1
ffffffffc02008a8:	8fd5                	or	a5,a5,a3
ffffffffc02008aa:	01576733          	or	a4,a4,s5
ffffffffc02008ae:	8c51                	or	s0,s0,a2
ffffffffc02008b0:	8ccd                	or	s1,s1,a1
           fdt32_to_cpu(x >> 32);
ffffffffc02008b2:	1782                	slli	a5,a5,0x20
ffffffffc02008b4:	1702                	slli	a4,a4,0x20
ffffffffc02008b6:	9381                	srli	a5,a5,0x20
ffffffffc02008b8:	9301                	srli	a4,a4,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc02008ba:	1482                	slli	s1,s1,0x20
ffffffffc02008bc:	1402                	slli	s0,s0,0x20
ffffffffc02008be:	8cdd                	or	s1,s1,a5
ffffffffc02008c0:	8c59                	or	s0,s0,a4
        cprintf("Physical Memory from DTB:\n");
ffffffffc02008c2:	8d7ff0ef          	jal	ffffffffc0200198 <cprintf>
        cprintf("  Base: 0x%016lx\n", mem_base);
ffffffffc02008c6:	85a6                	mv	a1,s1
ffffffffc02008c8:	00006517          	auipc	a0,0x6
ffffffffc02008cc:	08850513          	addi	a0,a0,136 # ffffffffc0206950 <etext+0x382>
ffffffffc02008d0:	8c9ff0ef          	jal	ffffffffc0200198 <cprintf>
        cprintf("  Size: 0x%016lx (%ld MB)\n", mem_size, mem_size / (1024 * 1024));
ffffffffc02008d4:	01445613          	srli	a2,s0,0x14
ffffffffc02008d8:	85a2                	mv	a1,s0
ffffffffc02008da:	00006517          	auipc	a0,0x6
ffffffffc02008de:	08e50513          	addi	a0,a0,142 # ffffffffc0206968 <etext+0x39a>
ffffffffc02008e2:	8b7ff0ef          	jal	ffffffffc0200198 <cprintf>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
ffffffffc02008e6:	009405b3          	add	a1,s0,s1
ffffffffc02008ea:	15fd                	addi	a1,a1,-1
ffffffffc02008ec:	00006517          	auipc	a0,0x6
ffffffffc02008f0:	09c50513          	addi	a0,a0,156 # ffffffffc0206988 <etext+0x3ba>
ffffffffc02008f4:	8a5ff0ef          	jal	ffffffffc0200198 <cprintf>
        memory_base = mem_base;
ffffffffc02008f8:	7b02                	ld	s6,32(sp)
ffffffffc02008fa:	000b9797          	auipc	a5,0xb9
ffffffffc02008fe:	7697b323          	sd	s1,1894(a5) # ffffffffc02ba060 <memory_base>
        memory_size = mem_size;
ffffffffc0200902:	000b9797          	auipc	a5,0xb9
ffffffffc0200906:	7487bb23          	sd	s0,1878(a5) # ffffffffc02ba058 <memory_size>
ffffffffc020090a:	b501                	j	ffffffffc020070a <dtb_init+0x166>

ffffffffc020090c <get_memory_base>:

uint64_t get_memory_base(void) {
    return memory_base;
}
ffffffffc020090c:	000b9517          	auipc	a0,0xb9
ffffffffc0200910:	75453503          	ld	a0,1876(a0) # ffffffffc02ba060 <memory_base>
ffffffffc0200914:	8082                	ret

ffffffffc0200916 <get_memory_size>:

uint64_t get_memory_size(void) {
    return memory_size;
}
ffffffffc0200916:	000b9517          	auipc	a0,0xb9
ffffffffc020091a:	74253503          	ld	a0,1858(a0) # ffffffffc02ba058 <memory_size>
ffffffffc020091e:	8082                	ret

ffffffffc0200920 <intr_enable>:
#include <intr.h>
#include <riscv.h>

/* intr_enable - enable irq interrupt */
void intr_enable(void) { set_csr(sstatus, SSTATUS_SIE); }
ffffffffc0200920:	100167f3          	csrrsi	a5,sstatus,2
ffffffffc0200924:	8082                	ret

ffffffffc0200926 <intr_disable>:

/* intr_disable - disable irq interrupt */
void intr_disable(void) { clear_csr(sstatus, SSTATUS_SIE); }
ffffffffc0200926:	100177f3          	csrrci	a5,sstatus,2
ffffffffc020092a:	8082                	ret

ffffffffc020092c <pic_init>:
#include <picirq.h>

void pic_enable(unsigned int irq) {}

/* pic_init - initialize the 8259A interrupt controllers */
void pic_init(void) {}
ffffffffc020092c:	8082                	ret

ffffffffc020092e <idt_init>:
void idt_init(void)
{
    extern void __alltraps(void);
    /* Set sscratch register to 0, indicating to exception vector that we are
     * presently executing in the kernel */
    write_csr(sscratch, 0);
ffffffffc020092e:	14005073          	csrwi	sscratch,0
    /* Set the exception vector address */
    write_csr(stvec, &__alltraps);
ffffffffc0200932:	00000797          	auipc	a5,0x0
ffffffffc0200936:	53e78793          	addi	a5,a5,1342 # ffffffffc0200e70 <__alltraps>
ffffffffc020093a:	10579073          	csrw	stvec,a5
    /* Allow kernel to access user memory */
    set_csr(sstatus, SSTATUS_SUM);
ffffffffc020093e:	000407b7          	lui	a5,0x40
ffffffffc0200942:	1007a7f3          	csrrs	a5,sstatus,a5
}
ffffffffc0200946:	8082                	ret

ffffffffc0200948 <trap_in_kernel>:

/* trap_in_kernel - test if trap happened in kernel */
bool trap_in_kernel(struct trapframe *tf)
{
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200948:	10053503          	ld	a0,256(a0)
ffffffffc020094c:	8121                	srli	a0,a0,0x8
}
ffffffffc020094e:	8905                	andi	a0,a0,1
ffffffffc0200950:	8082                	ret

ffffffffc0200952 <print_regs>:
    cprintf("  cause    0x%08x\n", tf->cause);
}

void print_regs(struct pushregs *gpr)
{
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc0200952:	610c                	ld	a1,0(a0)
{
ffffffffc0200954:	1141                	addi	sp,sp,-16
ffffffffc0200956:	e022                	sd	s0,0(sp)
ffffffffc0200958:	842a                	mv	s0,a0
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc020095a:	00006517          	auipc	a0,0x6
ffffffffc020095e:	09650513          	addi	a0,a0,150 # ffffffffc02069f0 <etext+0x422>
{
ffffffffc0200962:	e406                	sd	ra,8(sp)
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc0200964:	835ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  ra       0x%08x\n", gpr->ra);
ffffffffc0200968:	640c                	ld	a1,8(s0)
ffffffffc020096a:	00006517          	auipc	a0,0x6
ffffffffc020096e:	09e50513          	addi	a0,a0,158 # ffffffffc0206a08 <etext+0x43a>
ffffffffc0200972:	827ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  sp       0x%08x\n", gpr->sp);
ffffffffc0200976:	680c                	ld	a1,16(s0)
ffffffffc0200978:	00006517          	auipc	a0,0x6
ffffffffc020097c:	0a850513          	addi	a0,a0,168 # ffffffffc0206a20 <etext+0x452>
ffffffffc0200980:	819ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  gp       0x%08x\n", gpr->gp);
ffffffffc0200984:	6c0c                	ld	a1,24(s0)
ffffffffc0200986:	00006517          	auipc	a0,0x6
ffffffffc020098a:	0b250513          	addi	a0,a0,178 # ffffffffc0206a38 <etext+0x46a>
ffffffffc020098e:	80bff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  tp       0x%08x\n", gpr->tp);
ffffffffc0200992:	700c                	ld	a1,32(s0)
ffffffffc0200994:	00006517          	auipc	a0,0x6
ffffffffc0200998:	0bc50513          	addi	a0,a0,188 # ffffffffc0206a50 <etext+0x482>
ffffffffc020099c:	ffcff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  t0       0x%08x\n", gpr->t0);
ffffffffc02009a0:	740c                	ld	a1,40(s0)
ffffffffc02009a2:	00006517          	auipc	a0,0x6
ffffffffc02009a6:	0c650513          	addi	a0,a0,198 # ffffffffc0206a68 <etext+0x49a>
ffffffffc02009aa:	feeff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  t1       0x%08x\n", gpr->t1);
ffffffffc02009ae:	780c                	ld	a1,48(s0)
ffffffffc02009b0:	00006517          	auipc	a0,0x6
ffffffffc02009b4:	0d050513          	addi	a0,a0,208 # ffffffffc0206a80 <etext+0x4b2>
ffffffffc02009b8:	fe0ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  t2       0x%08x\n", gpr->t2);
ffffffffc02009bc:	7c0c                	ld	a1,56(s0)
ffffffffc02009be:	00006517          	auipc	a0,0x6
ffffffffc02009c2:	0da50513          	addi	a0,a0,218 # ffffffffc0206a98 <etext+0x4ca>
ffffffffc02009c6:	fd2ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s0       0x%08x\n", gpr->s0);
ffffffffc02009ca:	602c                	ld	a1,64(s0)
ffffffffc02009cc:	00006517          	auipc	a0,0x6
ffffffffc02009d0:	0e450513          	addi	a0,a0,228 # ffffffffc0206ab0 <etext+0x4e2>
ffffffffc02009d4:	fc4ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s1       0x%08x\n", gpr->s1);
ffffffffc02009d8:	642c                	ld	a1,72(s0)
ffffffffc02009da:	00006517          	auipc	a0,0x6
ffffffffc02009de:	0ee50513          	addi	a0,a0,238 # ffffffffc0206ac8 <etext+0x4fa>
ffffffffc02009e2:	fb6ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  a0       0x%08x\n", gpr->a0);
ffffffffc02009e6:	682c                	ld	a1,80(s0)
ffffffffc02009e8:	00006517          	auipc	a0,0x6
ffffffffc02009ec:	0f850513          	addi	a0,a0,248 # ffffffffc0206ae0 <etext+0x512>
ffffffffc02009f0:	fa8ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  a1       0x%08x\n", gpr->a1);
ffffffffc02009f4:	6c2c                	ld	a1,88(s0)
ffffffffc02009f6:	00006517          	auipc	a0,0x6
ffffffffc02009fa:	10250513          	addi	a0,a0,258 # ffffffffc0206af8 <etext+0x52a>
ffffffffc02009fe:	f9aff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  a2       0x%08x\n", gpr->a2);
ffffffffc0200a02:	702c                	ld	a1,96(s0)
ffffffffc0200a04:	00006517          	auipc	a0,0x6
ffffffffc0200a08:	10c50513          	addi	a0,a0,268 # ffffffffc0206b10 <etext+0x542>
ffffffffc0200a0c:	f8cff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  a3       0x%08x\n", gpr->a3);
ffffffffc0200a10:	742c                	ld	a1,104(s0)
ffffffffc0200a12:	00006517          	auipc	a0,0x6
ffffffffc0200a16:	11650513          	addi	a0,a0,278 # ffffffffc0206b28 <etext+0x55a>
ffffffffc0200a1a:	f7eff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  a4       0x%08x\n", gpr->a4);
ffffffffc0200a1e:	782c                	ld	a1,112(s0)
ffffffffc0200a20:	00006517          	auipc	a0,0x6
ffffffffc0200a24:	12050513          	addi	a0,a0,288 # ffffffffc0206b40 <etext+0x572>
ffffffffc0200a28:	f70ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  a5       0x%08x\n", gpr->a5);
ffffffffc0200a2c:	7c2c                	ld	a1,120(s0)
ffffffffc0200a2e:	00006517          	auipc	a0,0x6
ffffffffc0200a32:	12a50513          	addi	a0,a0,298 # ffffffffc0206b58 <etext+0x58a>
ffffffffc0200a36:	f62ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  a6       0x%08x\n", gpr->a6);
ffffffffc0200a3a:	604c                	ld	a1,128(s0)
ffffffffc0200a3c:	00006517          	auipc	a0,0x6
ffffffffc0200a40:	13450513          	addi	a0,a0,308 # ffffffffc0206b70 <etext+0x5a2>
ffffffffc0200a44:	f54ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  a7       0x%08x\n", gpr->a7);
ffffffffc0200a48:	644c                	ld	a1,136(s0)
ffffffffc0200a4a:	00006517          	auipc	a0,0x6
ffffffffc0200a4e:	13e50513          	addi	a0,a0,318 # ffffffffc0206b88 <etext+0x5ba>
ffffffffc0200a52:	f46ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s2       0x%08x\n", gpr->s2);
ffffffffc0200a56:	684c                	ld	a1,144(s0)
ffffffffc0200a58:	00006517          	auipc	a0,0x6
ffffffffc0200a5c:	14850513          	addi	a0,a0,328 # ffffffffc0206ba0 <etext+0x5d2>
ffffffffc0200a60:	f38ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s3       0x%08x\n", gpr->s3);
ffffffffc0200a64:	6c4c                	ld	a1,152(s0)
ffffffffc0200a66:	00006517          	auipc	a0,0x6
ffffffffc0200a6a:	15250513          	addi	a0,a0,338 # ffffffffc0206bb8 <etext+0x5ea>
ffffffffc0200a6e:	f2aff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s4       0x%08x\n", gpr->s4);
ffffffffc0200a72:	704c                	ld	a1,160(s0)
ffffffffc0200a74:	00006517          	auipc	a0,0x6
ffffffffc0200a78:	15c50513          	addi	a0,a0,348 # ffffffffc0206bd0 <etext+0x602>
ffffffffc0200a7c:	f1cff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s5       0x%08x\n", gpr->s5);
ffffffffc0200a80:	744c                	ld	a1,168(s0)
ffffffffc0200a82:	00006517          	auipc	a0,0x6
ffffffffc0200a86:	16650513          	addi	a0,a0,358 # ffffffffc0206be8 <etext+0x61a>
ffffffffc0200a8a:	f0eff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s6       0x%08x\n", gpr->s6);
ffffffffc0200a8e:	784c                	ld	a1,176(s0)
ffffffffc0200a90:	00006517          	auipc	a0,0x6
ffffffffc0200a94:	17050513          	addi	a0,a0,368 # ffffffffc0206c00 <etext+0x632>
ffffffffc0200a98:	f00ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s7       0x%08x\n", gpr->s7);
ffffffffc0200a9c:	7c4c                	ld	a1,184(s0)
ffffffffc0200a9e:	00006517          	auipc	a0,0x6
ffffffffc0200aa2:	17a50513          	addi	a0,a0,378 # ffffffffc0206c18 <etext+0x64a>
ffffffffc0200aa6:	ef2ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s8       0x%08x\n", gpr->s8);
ffffffffc0200aaa:	606c                	ld	a1,192(s0)
ffffffffc0200aac:	00006517          	auipc	a0,0x6
ffffffffc0200ab0:	18450513          	addi	a0,a0,388 # ffffffffc0206c30 <etext+0x662>
ffffffffc0200ab4:	ee4ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s9       0x%08x\n", gpr->s9);
ffffffffc0200ab8:	646c                	ld	a1,200(s0)
ffffffffc0200aba:	00006517          	auipc	a0,0x6
ffffffffc0200abe:	18e50513          	addi	a0,a0,398 # ffffffffc0206c48 <etext+0x67a>
ffffffffc0200ac2:	ed6ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s10      0x%08x\n", gpr->s10);
ffffffffc0200ac6:	686c                	ld	a1,208(s0)
ffffffffc0200ac8:	00006517          	auipc	a0,0x6
ffffffffc0200acc:	19850513          	addi	a0,a0,408 # ffffffffc0206c60 <etext+0x692>
ffffffffc0200ad0:	ec8ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  s11      0x%08x\n", gpr->s11);
ffffffffc0200ad4:	6c6c                	ld	a1,216(s0)
ffffffffc0200ad6:	00006517          	auipc	a0,0x6
ffffffffc0200ada:	1a250513          	addi	a0,a0,418 # ffffffffc0206c78 <etext+0x6aa>
ffffffffc0200ade:	ebaff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  t3       0x%08x\n", gpr->t3);
ffffffffc0200ae2:	706c                	ld	a1,224(s0)
ffffffffc0200ae4:	00006517          	auipc	a0,0x6
ffffffffc0200ae8:	1ac50513          	addi	a0,a0,428 # ffffffffc0206c90 <etext+0x6c2>
ffffffffc0200aec:	eacff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  t4       0x%08x\n", gpr->t4);
ffffffffc0200af0:	746c                	ld	a1,232(s0)
ffffffffc0200af2:	00006517          	auipc	a0,0x6
ffffffffc0200af6:	1b650513          	addi	a0,a0,438 # ffffffffc0206ca8 <etext+0x6da>
ffffffffc0200afa:	e9eff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  t5       0x%08x\n", gpr->t5);
ffffffffc0200afe:	786c                	ld	a1,240(s0)
ffffffffc0200b00:	00006517          	auipc	a0,0x6
ffffffffc0200b04:	1c050513          	addi	a0,a0,448 # ffffffffc0206cc0 <etext+0x6f2>
ffffffffc0200b08:	e90ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b0c:	7c6c                	ld	a1,248(s0)
}
ffffffffc0200b0e:	6402                	ld	s0,0(sp)
ffffffffc0200b10:	60a2                	ld	ra,8(sp)
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b12:	00006517          	auipc	a0,0x6
ffffffffc0200b16:	1c650513          	addi	a0,a0,454 # ffffffffc0206cd8 <etext+0x70a>
}
ffffffffc0200b1a:	0141                	addi	sp,sp,16
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b1c:	e7cff06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0200b20 <print_trapframe>:
{
ffffffffc0200b20:	1141                	addi	sp,sp,-16
ffffffffc0200b22:	e022                	sd	s0,0(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b24:	85aa                	mv	a1,a0
{
ffffffffc0200b26:	842a                	mv	s0,a0
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b28:	00006517          	auipc	a0,0x6
ffffffffc0200b2c:	1c850513          	addi	a0,a0,456 # ffffffffc0206cf0 <etext+0x722>
{
ffffffffc0200b30:	e406                	sd	ra,8(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b32:	e66ff0ef          	jal	ffffffffc0200198 <cprintf>
    print_regs(&tf->gpr);
ffffffffc0200b36:	8522                	mv	a0,s0
ffffffffc0200b38:	e1bff0ef          	jal	ffffffffc0200952 <print_regs>
    cprintf("  status   0x%08x\n", tf->status);
ffffffffc0200b3c:	10043583          	ld	a1,256(s0)
ffffffffc0200b40:	00006517          	auipc	a0,0x6
ffffffffc0200b44:	1c850513          	addi	a0,a0,456 # ffffffffc0206d08 <etext+0x73a>
ffffffffc0200b48:	e50ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  epc      0x%08x\n", tf->epc);
ffffffffc0200b4c:	10843583          	ld	a1,264(s0)
ffffffffc0200b50:	00006517          	auipc	a0,0x6
ffffffffc0200b54:	1d050513          	addi	a0,a0,464 # ffffffffc0206d20 <etext+0x752>
ffffffffc0200b58:	e40ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  tval 0x%08x\n", tf->tval);
ffffffffc0200b5c:	11043583          	ld	a1,272(s0)
ffffffffc0200b60:	00006517          	auipc	a0,0x6
ffffffffc0200b64:	1d850513          	addi	a0,a0,472 # ffffffffc0206d38 <etext+0x76a>
ffffffffc0200b68:	e30ff0ef          	jal	ffffffffc0200198 <cprintf>
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200b6c:	11843583          	ld	a1,280(s0)
}
ffffffffc0200b70:	6402                	ld	s0,0(sp)
ffffffffc0200b72:	60a2                	ld	ra,8(sp)
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200b74:	00006517          	auipc	a0,0x6
ffffffffc0200b78:	1d450513          	addi	a0,a0,468 # ffffffffc0206d48 <etext+0x77a>
}
ffffffffc0200b7c:	0141                	addi	sp,sp,16
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200b7e:	e1aff06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0200b82 <interrupt_handler>:
#define SHUTDOWN_AFTER 0
#endif

void interrupt_handler(struct trapframe *tf)
{
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << 63);
ffffffffc0200b82:	11853583          	ld	a1,280(a0)
{
ffffffffc0200b86:	1141                	addi	sp,sp,-16
ffffffffc0200b88:	e406                	sd	ra,8(sp)
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << 63);
ffffffffc0200b8a:	0586                	slli	a1,a1,0x1

    switch (cause) {
ffffffffc0200b8c:	47ad                	li	a5,11
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << 63);
ffffffffc0200b8e:	8185                	srli	a1,a1,0x1
    switch (cause) {
ffffffffc0200b90:	0eb7ee63          	bltu	a5,a1,ffffffffc0200c8c <interrupt_handler+0x10a>
ffffffffc0200b94:	00008717          	auipc	a4,0x8
ffffffffc0200b98:	83c70713          	addi	a4,a4,-1988 # ffffffffc02083d0 <commands+0x48>
ffffffffc0200b9c:	058a                	slli	a1,a1,0x2
ffffffffc0200b9e:	95ba                	add	a1,a1,a4
ffffffffc0200ba0:	419c                	lw	a5,0(a1)
ffffffffc0200ba2:	97ba                	add	a5,a5,a4
ffffffffc0200ba4:	8782                	jr	a5
    default:
        cprintf("Unknown interrupt: cause %lu\n", (unsigned long)cause);
        print_trapframe(tf);
        break;
    }
}
ffffffffc0200ba6:	60a2                	ld	ra,8(sp)
        cprintf("Hypervisor external interrupt\n");
ffffffffc0200ba8:	00006517          	auipc	a0,0x6
ffffffffc0200bac:	2e050513          	addi	a0,a0,736 # ffffffffc0206e88 <etext+0x8ba>
}
ffffffffc0200bb0:	0141                	addi	sp,sp,16
        cprintf("Hypervisor external interrupt\n");
ffffffffc0200bb2:	de6ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200bb6:	60a2                	ld	ra,8(sp)
        cprintf("Machine external interrupt\n");
ffffffffc0200bb8:	00006517          	auipc	a0,0x6
ffffffffc0200bbc:	2f050513          	addi	a0,a0,752 # ffffffffc0206ea8 <etext+0x8da>
}
ffffffffc0200bc0:	0141                	addi	sp,sp,16
        cprintf("Machine external interrupt\n");
ffffffffc0200bc2:	dd6ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200bc6:	60a2                	ld	ra,8(sp)
        cprintf("User software interrupt\n");
ffffffffc0200bc8:	00006517          	auipc	a0,0x6
ffffffffc0200bcc:	19850513          	addi	a0,a0,408 # ffffffffc0206d60 <etext+0x792>
}
ffffffffc0200bd0:	0141                	addi	sp,sp,16
        cprintf("User software interrupt\n");
ffffffffc0200bd2:	dc6ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200bd6:	60a2                	ld	ra,8(sp)
        cprintf("Supervisor software interrupt\n");
ffffffffc0200bd8:	00006517          	auipc	a0,0x6
ffffffffc0200bdc:	1a850513          	addi	a0,a0,424 # ffffffffc0206d80 <etext+0x7b2>
}
ffffffffc0200be0:	0141                	addi	sp,sp,16
        cprintf("Supervisor software interrupt\n");
ffffffffc0200be2:	db6ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200be6:	60a2                	ld	ra,8(sp)
        cprintf("Hypervisor software interrupt\n");
ffffffffc0200be8:	00006517          	auipc	a0,0x6
ffffffffc0200bec:	1b850513          	addi	a0,a0,440 # ffffffffc0206da0 <etext+0x7d2>
}
ffffffffc0200bf0:	0141                	addi	sp,sp,16
        cprintf("Hypervisor software interrupt\n");
ffffffffc0200bf2:	da6ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200bf6:	60a2                	ld	ra,8(sp)
        cprintf("Machine software interrupt\n");
ffffffffc0200bf8:	00006517          	auipc	a0,0x6
ffffffffc0200bfc:	1c850513          	addi	a0,a0,456 # ffffffffc0206dc0 <etext+0x7f2>
}
ffffffffc0200c00:	0141                	addi	sp,sp,16
        cprintf("Machine software interrupt\n");
ffffffffc0200c02:	d96ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200c06:	60a2                	ld	ra,8(sp)
        cprintf("User timer interrupt\n");
ffffffffc0200c08:	00006517          	auipc	a0,0x6
ffffffffc0200c0c:	1d850513          	addi	a0,a0,472 # ffffffffc0206de0 <etext+0x812>
}
ffffffffc0200c10:	0141                	addi	sp,sp,16
        cprintf("User timer interrupt\n");
ffffffffc0200c12:	d86ff06f          	j	ffffffffc0200198 <cprintf>
        clock_set_next_event();
ffffffffc0200c16:	e022                	sd	s0,0(sp)
ffffffffc0200c18:	903ff0ef          	jal	ffffffffc020051a <clock_set_next_event>
        ticks++;
ffffffffc0200c1c:	000b9417          	auipc	s0,0xb9
ffffffffc0200c20:	43440413          	addi	s0,s0,1076 # ffffffffc02ba050 <ticks>
ffffffffc0200c24:	601c                	ld	a5,0(s0)
        if (current != NULL) {
ffffffffc0200c26:	000b9517          	auipc	a0,0xb9
ffffffffc0200c2a:	48253503          	ld	a0,1154(a0) # ffffffffc02ba0a8 <current>
        ticks++;
ffffffffc0200c2e:	0785                	addi	a5,a5,1 # 40001 <_binary_obj___user_matrix_out_size+0x34791>
ffffffffc0200c30:	e01c                	sd	a5,0(s0)
        if (current != NULL) {
ffffffffc0200c32:	c119                	beqz	a0,ffffffffc0200c38 <interrupt_handler+0xb6>
            sched_class_proc_tick(current);
ffffffffc0200c34:	781040ef          	jal	ffffffffc0205bb4 <sched_class_proc_tick>
        if (ticks % TICK_NUM == 0) {
ffffffffc0200c38:	601c                	ld	a5,0(s0)
ffffffffc0200c3a:	06400713          	li	a4,100
ffffffffc0200c3e:	02e7f7b3          	remu	a5,a5,a4
ffffffffc0200c42:	c3b5                	beqz	a5,ffffffffc0200ca6 <interrupt_handler+0x124>
ffffffffc0200c44:	6402                	ld	s0,0(sp)
}
ffffffffc0200c46:	60a2                	ld	ra,8(sp)
ffffffffc0200c48:	0141                	addi	sp,sp,16
ffffffffc0200c4a:	8082                	ret
ffffffffc0200c4c:	60a2                	ld	ra,8(sp)
        cprintf("Hypervisor timer interrupt\n");
ffffffffc0200c4e:	00006517          	auipc	a0,0x6
ffffffffc0200c52:	1ba50513          	addi	a0,a0,442 # ffffffffc0206e08 <etext+0x83a>
}
ffffffffc0200c56:	0141                	addi	sp,sp,16
        cprintf("Hypervisor timer interrupt\n");
ffffffffc0200c58:	d40ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200c5c:	60a2                	ld	ra,8(sp)
        cprintf("User external interrupt\n");
ffffffffc0200c5e:	00006517          	auipc	a0,0x6
ffffffffc0200c62:	1ea50513          	addi	a0,a0,490 # ffffffffc0206e48 <etext+0x87a>
}
ffffffffc0200c66:	0141                	addi	sp,sp,16
        cprintf("User external interrupt\n");
ffffffffc0200c68:	d30ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200c6c:	60a2                	ld	ra,8(sp)
        cprintf("Supervisor external interrupt\n");
ffffffffc0200c6e:	00006517          	auipc	a0,0x6
ffffffffc0200c72:	1fa50513          	addi	a0,a0,506 # ffffffffc0206e68 <etext+0x89a>
}
ffffffffc0200c76:	0141                	addi	sp,sp,16
        cprintf("Supervisor external interrupt\n");
ffffffffc0200c78:	d20ff06f          	j	ffffffffc0200198 <cprintf>
}
ffffffffc0200c7c:	60a2                	ld	ra,8(sp)
        cprintf("Machine timer interrupt\n");
ffffffffc0200c7e:	00006517          	auipc	a0,0x6
ffffffffc0200c82:	1aa50513          	addi	a0,a0,426 # ffffffffc0206e28 <etext+0x85a>
}
ffffffffc0200c86:	0141                	addi	sp,sp,16
        cprintf("Machine timer interrupt\n");
ffffffffc0200c88:	d10ff06f          	j	ffffffffc0200198 <cprintf>
ffffffffc0200c8c:	e022                	sd	s0,0(sp)
ffffffffc0200c8e:	842a                	mv	s0,a0
        cprintf("Unknown interrupt: cause %lu\n", (unsigned long)cause);
ffffffffc0200c90:	00006517          	auipc	a0,0x6
ffffffffc0200c94:	23850513          	addi	a0,a0,568 # ffffffffc0206ec8 <etext+0x8fa>
ffffffffc0200c98:	d00ff0ef          	jal	ffffffffc0200198 <cprintf>
        print_trapframe(tf);
ffffffffc0200c9c:	8522                	mv	a0,s0
ffffffffc0200c9e:	6402                	ld	s0,0(sp)
}
ffffffffc0200ca0:	60a2                	ld	ra,8(sp)
ffffffffc0200ca2:	0141                	addi	sp,sp,16
        print_trapframe(tf);
ffffffffc0200ca4:	bdb5                	j	ffffffffc0200b20 <print_trapframe>
    cprintf("%d ticks\n", TICK_NUM);
ffffffffc0200ca6:	6402                	ld	s0,0(sp)
}
ffffffffc0200ca8:	60a2                	ld	ra,8(sp)
    cprintf("%d ticks\n", TICK_NUM);
ffffffffc0200caa:	06400593          	li	a1,100
ffffffffc0200cae:	00006517          	auipc	a0,0x6
ffffffffc0200cb2:	14a50513          	addi	a0,a0,330 # ffffffffc0206df8 <etext+0x82a>
}
ffffffffc0200cb6:	0141                	addi	sp,sp,16
    cprintf("%d ticks\n", TICK_NUM);
ffffffffc0200cb8:	ce0ff06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0200cbc <exception_handler>:
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200cbc:	10053783          	ld	a5,256(a0)


//lab5 请补充你在lab5中的代码
void exception_handler(struct trapframe *tf)
{
    if (tf->cause == CAUSE_USER_ECALL && !trap_in_kernel(tf)) {
ffffffffc0200cc0:	11853703          	ld	a4,280(a0)
{
ffffffffc0200cc4:	1141                	addi	sp,sp,-16
ffffffffc0200cc6:	e022                	sd	s0,0(sp)
ffffffffc0200cc8:	e406                	sd	ra,8(sp)
    if (tf->cause == CAUSE_USER_ECALL && !trap_in_kernel(tf)) {
ffffffffc0200cca:	46a1                	li	a3,8
{
ffffffffc0200ccc:	842a                	mv	s0,a0
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200cce:	1007f613          	andi	a2,a5,256
    if (tf->cause == CAUSE_USER_ECALL && !trap_in_kernel(tf)) {
ffffffffc0200cd2:	06d70d63          	beq	a4,a3,ffffffffc0200d4c <exception_handler+0x90>
        tf->epc += 4;
        syscall();
        return;
    }

    if (tf->cause == CAUSE_STORE_PAGE_FAULT && !trap_in_kernel(tf) &&
ffffffffc0200cd6:	46bd                	li	a3,15
ffffffffc0200cd8:	02d71463          	bne	a4,a3,ffffffffc0200d00 <exception_handler+0x44>
ffffffffc0200cdc:	ea2d                	bnez	a2,ffffffffc0200d4e <exception_handler+0x92>
        current != NULL && current->mm != NULL) {
ffffffffc0200cde:	000b9797          	auipc	a5,0xb9
ffffffffc0200ce2:	3ca7b783          	ld	a5,970(a5) # ffffffffc02ba0a8 <current>
    if (tf->cause == CAUSE_STORE_PAGE_FAULT && !trap_in_kernel(tf) &&
ffffffffc0200ce6:	cfe9                	beqz	a5,ffffffffc0200dc0 <exception_handler+0x104>
        current != NULL && current->mm != NULL) {
ffffffffc0200ce8:	7788                	ld	a0,40(a5)
ffffffffc0200cea:	c979                	beqz	a0,ffffffffc0200dc0 <exception_handler+0x104>
        int ret = cow_resolve(current->mm, tf->tval);
ffffffffc0200cec:	11043583          	ld	a1,272(s0)
ffffffffc0200cf0:	49c030ef          	jal	ffffffffc020418c <cow_resolve>
        if (ret == 0) {
ffffffffc0200cf4:	c95d                	beqz	a0,ffffffffc0200daa <exception_handler+0xee>
            return;
        }
        if (ret == -E_NO_MEM) {
ffffffffc0200cf6:	5771                	li	a4,-4
ffffffffc0200cf8:	0ce50863          	beq	a0,a4,ffffffffc0200dc8 <exception_handler+0x10c>
ffffffffc0200cfc:	10043783          	ld	a5,256(s0)
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200d00:	1007f793          	andi	a5,a5,256
            do_exit(ret);
            return;
        }
    }

    if (!trap_in_kernel(tf)) {
ffffffffc0200d04:	cfd5                	beqz	a5,ffffffffc0200dc0 <exception_handler+0x104>
        print_trapframe(tf);
        do_exit(-E_KILLED);
        return;
    }

    switch (tf->cause) {
ffffffffc0200d06:	11843783          	ld	a5,280(s0)
ffffffffc0200d0a:	4709                	li	a4,2
ffffffffc0200d0c:	06e79063          	bne	a5,a4,ffffffffc0200d6c <exception_handler+0xb0>
    case CAUSE_ILLEGAL_INSTRUCTION: {
        cprintf("Illegal instruction at 0x%llx\n",
ffffffffc0200d10:	10843583          	ld	a1,264(s0)
ffffffffc0200d14:	00006517          	auipc	a0,0x6
ffffffffc0200d18:	1d450513          	addi	a0,a0,468 # ffffffffc0206ee8 <etext+0x91a>
ffffffffc0200d1c:	c7cff0ef          	jal	ffffffffc0200198 <cprintf>
                (unsigned long long)tf->epc);
        const volatile uint16_t *insn = (const volatile uint16_t *)tf->epc;
ffffffffc0200d20:	10843703          	ld	a4,264(s0)
        uint16_t first = insn[0];
        if ((first & 0x3) != 0x3) {
ffffffffc0200d24:	468d                	li	a3,3
        uint16_t first = insn[0];
ffffffffc0200d26:	00075783          	lhu	a5,0(a4)
        if ((first & 0x3) != 0x3) {
ffffffffc0200d2a:	0037f613          	andi	a2,a5,3
        uint16_t first = insn[0];
ffffffffc0200d2e:	17c2                	slli	a5,a5,0x30
ffffffffc0200d30:	93c1                	srli	a5,a5,0x30
        if ((first & 0x3) != 0x3) {
ffffffffc0200d32:	08d61063          	bne	a2,a3,ffffffffc0200db2 <exception_handler+0xf6>
            tf->epc += 2;
            return;
        }
        if ((first & 0x1f) != 0x1f) {
ffffffffc0200d36:	8bfd                	andi	a5,a5,31
ffffffffc0200d38:	46fd                	li	a3,31
ffffffffc0200d3a:	00d78a63          	beq	a5,a3,ffffffffc0200d4e <exception_handler+0x92>
            tf->epc += 4;
ffffffffc0200d3e:	0711                	addi	a4,a4,4
        break;
    }

    print_trapframe(tf);
    panic("unhandled supervisor exception");
}
ffffffffc0200d40:	60a2                	ld	ra,8(sp)
            tf->epc += 4;
ffffffffc0200d42:	10e43423          	sd	a4,264(s0)
}
ffffffffc0200d46:	6402                	ld	s0,0(sp)
ffffffffc0200d48:	0141                	addi	sp,sp,16
ffffffffc0200d4a:	8082                	ret
    if (tf->cause == CAUSE_USER_ECALL && !trap_in_kernel(tf)) {
ffffffffc0200d4c:	c659                	beqz	a2,ffffffffc0200dda <exception_handler+0x11e>
    print_trapframe(tf);
ffffffffc0200d4e:	8522                	mv	a0,s0
ffffffffc0200d50:	dd1ff0ef          	jal	ffffffffc0200b20 <print_trapframe>
    panic("unhandled supervisor exception");
ffffffffc0200d54:	00006617          	auipc	a2,0x6
ffffffffc0200d58:	1cc60613          	addi	a2,a2,460 # ffffffffc0206f20 <etext+0x952>
ffffffffc0200d5c:	0e100593          	li	a1,225
ffffffffc0200d60:	00006517          	auipc	a0,0x6
ffffffffc0200d64:	1e050513          	addi	a0,a0,480 # ffffffffc0206f40 <etext+0x972>
ffffffffc0200d68:	ed6ff0ef          	jal	ffffffffc020043e <__panic>
    switch (tf->cause) {
ffffffffc0200d6c:	470d                	li	a4,3
ffffffffc0200d6e:	fee790e3          	bne	a5,a4,ffffffffc0200d4e <exception_handler+0x92>
        cprintf("Breakpoint at 0x%llx\n", (unsigned long long)tf->epc);
ffffffffc0200d72:	10843583          	ld	a1,264(s0)
ffffffffc0200d76:	00006517          	auipc	a0,0x6
ffffffffc0200d7a:	19250513          	addi	a0,a0,402 # ffffffffc0206f08 <etext+0x93a>
ffffffffc0200d7e:	c1aff0ef          	jal	ffffffffc0200198 <cprintf>
        const volatile uint16_t *insn = (const volatile uint16_t *)tf->epc;
ffffffffc0200d82:	10843783          	ld	a5,264(s0)
        if (first == MATCH_C_EBREAK) {
ffffffffc0200d86:	66a5                	lui	a3,0x9
ffffffffc0200d88:	0689                	addi	a3,a3,2 # 9002 <_binary_obj___user_softint_out_size-0x3c6>
        uint16_t first = insn[0];
ffffffffc0200d8a:	0007d703          	lhu	a4,0(a5)
        if (first == MATCH_C_EBREAK) {
ffffffffc0200d8e:	04d70263          	beq	a4,a3,ffffffffc0200dd2 <exception_handler+0x116>
        if (first == (MATCH_EBREAK & 0xffff) && insn[1] == (MATCH_EBREAK >> 16)) {
ffffffffc0200d92:	07300693          	li	a3,115
ffffffffc0200d96:	fad71ce3          	bne	a4,a3,ffffffffc0200d4e <exception_handler+0x92>
ffffffffc0200d9a:	0027d683          	lhu	a3,2(a5)
ffffffffc0200d9e:	4741                	li	a4,16
ffffffffc0200da0:	fae697e3          	bne	a3,a4,ffffffffc0200d4e <exception_handler+0x92>
            tf->epc += 4;
ffffffffc0200da4:	0791                	addi	a5,a5,4
ffffffffc0200da6:	10f43423          	sd	a5,264(s0)
}
ffffffffc0200daa:	60a2                	ld	ra,8(sp)
ffffffffc0200dac:	6402                	ld	s0,0(sp)
ffffffffc0200dae:	0141                	addi	sp,sp,16
ffffffffc0200db0:	8082                	ret
            tf->epc += 2;
ffffffffc0200db2:	0709                	addi	a4,a4,2
}
ffffffffc0200db4:	60a2                	ld	ra,8(sp)
            tf->epc += 2;
ffffffffc0200db6:	10e43423          	sd	a4,264(s0)
}
ffffffffc0200dba:	6402                	ld	s0,0(sp)
ffffffffc0200dbc:	0141                	addi	sp,sp,16
ffffffffc0200dbe:	8082                	ret
        print_trapframe(tf);
ffffffffc0200dc0:	8522                	mv	a0,s0
ffffffffc0200dc2:	d5fff0ef          	jal	ffffffffc0200b20 <print_trapframe>
        do_exit(-E_KILLED);
ffffffffc0200dc6:	555d                	li	a0,-9
}
ffffffffc0200dc8:	6402                	ld	s0,0(sp)
ffffffffc0200dca:	60a2                	ld	ra,8(sp)
ffffffffc0200dcc:	0141                	addi	sp,sp,16
        do_exit(-E_KILLED);
ffffffffc0200dce:	3c20406f          	j	ffffffffc0205190 <do_exit>
            tf->epc += 2;
ffffffffc0200dd2:	0789                	addi	a5,a5,2
ffffffffc0200dd4:	10f43423          	sd	a5,264(s0)
            return;
ffffffffc0200dd8:	bfc9                	j	ffffffffc0200daa <exception_handler+0xee>
        tf->epc += 4;
ffffffffc0200dda:	10853783          	ld	a5,264(a0)
}
ffffffffc0200dde:	6402                	ld	s0,0(sp)
ffffffffc0200de0:	60a2                	ld	ra,8(sp)
        tf->epc += 4;
ffffffffc0200de2:	0791                	addi	a5,a5,4
ffffffffc0200de4:	10f53423          	sd	a5,264(a0)
}
ffffffffc0200de8:	0141                	addi	sp,sp,16
        syscall();
ffffffffc0200dea:	28c0506f          	j	ffffffffc0206076 <syscall>

ffffffffc0200dee <trap>:
 * trap - handles or dispatches an exception/interrupt. if and when trap() returns,
 * the code in kern/trap/trapentry.S restores the old CPU state saved in the
 * trapframe and then uses the iret instruction to return from the exception.
 * */
void trap(struct trapframe *tf)
{
ffffffffc0200dee:	1101                	addi	sp,sp,-32
ffffffffc0200df0:	e822                	sd	s0,16(sp)
    // dispatch based on what type of trap occurred
    //    cputs("some trap");
    if (current == NULL)
ffffffffc0200df2:	000b9417          	auipc	s0,0xb9
ffffffffc0200df6:	2b640413          	addi	s0,s0,694 # ffffffffc02ba0a8 <current>
ffffffffc0200dfa:	6018                	ld	a4,0(s0)
{
ffffffffc0200dfc:	ec06                	sd	ra,24(sp)
    if ((intptr_t)tf->cause < 0)
ffffffffc0200dfe:	11853683          	ld	a3,280(a0)
    if (current == NULL)
ffffffffc0200e02:	c329                	beqz	a4,ffffffffc0200e44 <trap+0x56>
ffffffffc0200e04:	e426                	sd	s1,8(sp)
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200e06:	10053483          	ld	s1,256(a0)
ffffffffc0200e0a:	e04a                	sd	s2,0(sp)
    {
        trap_dispatch(tf);
    }
    else
    {
        struct trapframe *otf = current->tf;
ffffffffc0200e0c:	0a073903          	ld	s2,160(a4)
        current->tf = tf;
ffffffffc0200e10:	f348                	sd	a0,160(a4)
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200e12:	1004f493          	andi	s1,s1,256
    if ((intptr_t)tf->cause < 0)
ffffffffc0200e16:	0206c463          	bltz	a3,ffffffffc0200e3e <trap+0x50>
        exception_handler(tf);
ffffffffc0200e1a:	ea3ff0ef          	jal	ffffffffc0200cbc <exception_handler>

        bool in_kernel = trap_in_kernel(tf);

        trap_dispatch(tf);

        current->tf = otf;
ffffffffc0200e1e:	601c                	ld	a5,0(s0)
ffffffffc0200e20:	0b27b023          	sd	s2,160(a5)
        if (!in_kernel)
ffffffffc0200e24:	e499                	bnez	s1,ffffffffc0200e32 <trap+0x44>
        {
            if (current->flags & PF_EXITING)
ffffffffc0200e26:	0b07a703          	lw	a4,176(a5)
ffffffffc0200e2a:	8b05                	andi	a4,a4,1
ffffffffc0200e2c:	ef0d                	bnez	a4,ffffffffc0200e66 <trap+0x78>
            {
                do_exit(-E_KILLED);
            }
            if (current->need_resched)
ffffffffc0200e2e:	6f9c                	ld	a5,24(a5)
ffffffffc0200e30:	e785                	bnez	a5,ffffffffc0200e58 <trap+0x6a>
            {
                schedule();
            }
        }
    }
}
ffffffffc0200e32:	60e2                	ld	ra,24(sp)
ffffffffc0200e34:	6442                	ld	s0,16(sp)
ffffffffc0200e36:	64a2                	ld	s1,8(sp)
ffffffffc0200e38:	6902                	ld	s2,0(sp)
ffffffffc0200e3a:	6105                	addi	sp,sp,32
ffffffffc0200e3c:	8082                	ret
        interrupt_handler(tf);
ffffffffc0200e3e:	d45ff0ef          	jal	ffffffffc0200b82 <interrupt_handler>
ffffffffc0200e42:	bff1                	j	ffffffffc0200e1e <trap+0x30>
    if ((intptr_t)tf->cause < 0)
ffffffffc0200e44:	0006c663          	bltz	a3,ffffffffc0200e50 <trap+0x62>
}
ffffffffc0200e48:	6442                	ld	s0,16(sp)
ffffffffc0200e4a:	60e2                	ld	ra,24(sp)
ffffffffc0200e4c:	6105                	addi	sp,sp,32
        exception_handler(tf);
ffffffffc0200e4e:	b5bd                	j	ffffffffc0200cbc <exception_handler>
}
ffffffffc0200e50:	6442                	ld	s0,16(sp)
ffffffffc0200e52:	60e2                	ld	ra,24(sp)
ffffffffc0200e54:	6105                	addi	sp,sp,32
        interrupt_handler(tf);
ffffffffc0200e56:	b335                	j	ffffffffc0200b82 <interrupt_handler>
}
ffffffffc0200e58:	6442                	ld	s0,16(sp)
                schedule();
ffffffffc0200e5a:	64a2                	ld	s1,8(sp)
ffffffffc0200e5c:	6902                	ld	s2,0(sp)
}
ffffffffc0200e5e:	60e2                	ld	ra,24(sp)
ffffffffc0200e60:	6105                	addi	sp,sp,32
                schedule();
ffffffffc0200e62:	6d30406f          	j	ffffffffc0205d34 <schedule>
                do_exit(-E_KILLED);
ffffffffc0200e66:	555d                	li	a0,-9
ffffffffc0200e68:	328040ef          	jal	ffffffffc0205190 <do_exit>
            if (current->need_resched)
ffffffffc0200e6c:	601c                	ld	a5,0(s0)
ffffffffc0200e6e:	b7c1                	j	ffffffffc0200e2e <trap+0x40>

ffffffffc0200e70 <__alltraps>:
    LOAD x2, 2*REGBYTES(sp)
    .endm

    .globl __alltraps
__alltraps:
    SAVE_ALL
ffffffffc0200e70:	14011173          	csrrw	sp,sscratch,sp
ffffffffc0200e74:	00011463          	bnez	sp,ffffffffc0200e7c <__alltraps+0xc>
ffffffffc0200e78:	14002173          	csrr	sp,sscratch
ffffffffc0200e7c:	712d                	addi	sp,sp,-288
ffffffffc0200e7e:	e002                	sd	zero,0(sp)
ffffffffc0200e80:	e406                	sd	ra,8(sp)
ffffffffc0200e82:	ec0e                	sd	gp,24(sp)
ffffffffc0200e84:	f012                	sd	tp,32(sp)
ffffffffc0200e86:	f416                	sd	t0,40(sp)
ffffffffc0200e88:	f81a                	sd	t1,48(sp)
ffffffffc0200e8a:	fc1e                	sd	t2,56(sp)
ffffffffc0200e8c:	e0a2                	sd	s0,64(sp)
ffffffffc0200e8e:	e4a6                	sd	s1,72(sp)
ffffffffc0200e90:	e8aa                	sd	a0,80(sp)
ffffffffc0200e92:	ecae                	sd	a1,88(sp)
ffffffffc0200e94:	f0b2                	sd	a2,96(sp)
ffffffffc0200e96:	f4b6                	sd	a3,104(sp)
ffffffffc0200e98:	f8ba                	sd	a4,112(sp)
ffffffffc0200e9a:	fcbe                	sd	a5,120(sp)
ffffffffc0200e9c:	e142                	sd	a6,128(sp)
ffffffffc0200e9e:	e546                	sd	a7,136(sp)
ffffffffc0200ea0:	e94a                	sd	s2,144(sp)
ffffffffc0200ea2:	ed4e                	sd	s3,152(sp)
ffffffffc0200ea4:	f152                	sd	s4,160(sp)
ffffffffc0200ea6:	f556                	sd	s5,168(sp)
ffffffffc0200ea8:	f95a                	sd	s6,176(sp)
ffffffffc0200eaa:	fd5e                	sd	s7,184(sp)
ffffffffc0200eac:	e1e2                	sd	s8,192(sp)
ffffffffc0200eae:	e5e6                	sd	s9,200(sp)
ffffffffc0200eb0:	e9ea                	sd	s10,208(sp)
ffffffffc0200eb2:	edee                	sd	s11,216(sp)
ffffffffc0200eb4:	f1f2                	sd	t3,224(sp)
ffffffffc0200eb6:	f5f6                	sd	t4,232(sp)
ffffffffc0200eb8:	f9fa                	sd	t5,240(sp)
ffffffffc0200eba:	fdfe                	sd	t6,248(sp)
ffffffffc0200ebc:	14001473          	csrrw	s0,sscratch,zero
ffffffffc0200ec0:	100024f3          	csrr	s1,sstatus
ffffffffc0200ec4:	14102973          	csrr	s2,sepc
ffffffffc0200ec8:	143029f3          	csrr	s3,stval
ffffffffc0200ecc:	14202a73          	csrr	s4,scause
ffffffffc0200ed0:	e822                	sd	s0,16(sp)
ffffffffc0200ed2:	e226                	sd	s1,256(sp)
ffffffffc0200ed4:	e64a                	sd	s2,264(sp)
ffffffffc0200ed6:	ea4e                	sd	s3,272(sp)
ffffffffc0200ed8:	ee52                	sd	s4,280(sp)

    #lab3 pass the trapframe to the C dispatcher
    mv a0, sp
ffffffffc0200eda:	850a                	mv	a0,sp
    jal trap
ffffffffc0200edc:	f13ff0ef          	jal	ffffffffc0200dee <trap>

ffffffffc0200ee0 <__trapret>:
    # sp should be the same as before "jal trap"

    .globl __trapret
__trapret:
    RESTORE_ALL
ffffffffc0200ee0:	10017073          	csrci	sstatus,2
ffffffffc0200ee4:	6412                	ld	s0,256(sp)
ffffffffc0200ee6:	64b2                	ld	s1,264(sp)
ffffffffc0200ee8:	9875                	andi	s0,s0,-3
ffffffffc0200eea:	14001073          	csrw	sscratch,zero
ffffffffc0200eee:	10047913          	andi	s2,s0,256
ffffffffc0200ef2:	00091663          	bnez	s2,ffffffffc0200efe <__trapret+0x1e>
ffffffffc0200ef6:	12010913          	addi	s2,sp,288
ffffffffc0200efa:	14091073          	csrw	sscratch,s2
ffffffffc0200efe:	10041073          	csrw	sstatus,s0
ffffffffc0200f02:	14149073          	csrw	sepc,s1
ffffffffc0200f06:	60a2                	ld	ra,8(sp)
ffffffffc0200f08:	61e2                	ld	gp,24(sp)
ffffffffc0200f0a:	7202                	ld	tp,32(sp)
ffffffffc0200f0c:	72a2                	ld	t0,40(sp)
ffffffffc0200f0e:	7342                	ld	t1,48(sp)
ffffffffc0200f10:	73e2                	ld	t2,56(sp)
ffffffffc0200f12:	6406                	ld	s0,64(sp)
ffffffffc0200f14:	64a6                	ld	s1,72(sp)
ffffffffc0200f16:	6546                	ld	a0,80(sp)
ffffffffc0200f18:	65e6                	ld	a1,88(sp)
ffffffffc0200f1a:	7606                	ld	a2,96(sp)
ffffffffc0200f1c:	76a6                	ld	a3,104(sp)
ffffffffc0200f1e:	7746                	ld	a4,112(sp)
ffffffffc0200f20:	77e6                	ld	a5,120(sp)
ffffffffc0200f22:	680a                	ld	a6,128(sp)
ffffffffc0200f24:	68aa                	ld	a7,136(sp)
ffffffffc0200f26:	694a                	ld	s2,144(sp)
ffffffffc0200f28:	69ea                	ld	s3,152(sp)
ffffffffc0200f2a:	7a0a                	ld	s4,160(sp)
ffffffffc0200f2c:	7aaa                	ld	s5,168(sp)
ffffffffc0200f2e:	7b4a                	ld	s6,176(sp)
ffffffffc0200f30:	7bea                	ld	s7,184(sp)
ffffffffc0200f32:	6c0e                	ld	s8,192(sp)
ffffffffc0200f34:	6cae                	ld	s9,200(sp)
ffffffffc0200f36:	6d4e                	ld	s10,208(sp)
ffffffffc0200f38:	6dee                	ld	s11,216(sp)
ffffffffc0200f3a:	7e0e                	ld	t3,224(sp)
ffffffffc0200f3c:	7eae                	ld	t4,232(sp)
ffffffffc0200f3e:	7f4e                	ld	t5,240(sp)
ffffffffc0200f40:	7fee                	ld	t6,248(sp)
ffffffffc0200f42:	6142                	ld	sp,16(sp)
    # return from supervisor call
    sret
ffffffffc0200f44:	10200073          	sret

ffffffffc0200f48 <forkrets>:
 
    .globl forkrets
forkrets:
    # set stack to this new process's trapframe
    move sp, a0
ffffffffc0200f48:	812a                	mv	sp,a0
    j __trapret
ffffffffc0200f4a:	bf59                	j	ffffffffc0200ee0 <__trapret>
	...

ffffffffc0200f4e <default_init>:
 * list_init - initialize a new entry
 * @elm:        new entry to be initialized
 * */
static inline void
list_init(list_entry_t *elm) {
    elm->prev = elm->next = elm;
ffffffffc0200f4e:	000b5797          	auipc	a5,0xb5
ffffffffc0200f52:	0a278793          	addi	a5,a5,162 # ffffffffc02b5ff0 <free_area>
ffffffffc0200f56:	e79c                	sd	a5,8(a5)
ffffffffc0200f58:	e39c                	sd	a5,0(a5)
#define nr_free (free_area.nr_free)

static void
default_init(void) {
    list_init(&free_list);
    nr_free = 0;
ffffffffc0200f5a:	0007a823          	sw	zero,16(a5)
}
ffffffffc0200f5e:	8082                	ret

ffffffffc0200f60 <default_nr_free_pages>:
}

static size_t
default_nr_free_pages(void) {
    return nr_free;
}
ffffffffc0200f60:	000b5517          	auipc	a0,0xb5
ffffffffc0200f64:	0a056503          	lwu	a0,160(a0) # ffffffffc02b6000 <free_area+0x10>
ffffffffc0200f68:	8082                	ret

ffffffffc0200f6a <default_check>:

// below code is used to check the first fit allocation algorithm (your EXERCISE 1)
// NOTICE: You SHOULD NOT CHANGE basic_check, default_check functions!
static void
default_check(void)
{
ffffffffc0200f6a:	715d                	addi	sp,sp,-80
ffffffffc0200f6c:	e0a2                	sd	s0,64(sp)
 * list_next - get the next entry
 * @listelm:    the list head
 **/
static inline list_entry_t *
list_next(list_entry_t *listelm) {
    return listelm->next;
ffffffffc0200f6e:	000b5417          	auipc	s0,0xb5
ffffffffc0200f72:	08240413          	addi	s0,s0,130 # ffffffffc02b5ff0 <free_area>
ffffffffc0200f76:	641c                	ld	a5,8(s0)
ffffffffc0200f78:	e486                	sd	ra,72(sp)
ffffffffc0200f7a:	fc26                	sd	s1,56(sp)
ffffffffc0200f7c:	f84a                	sd	s2,48(sp)
ffffffffc0200f7e:	f44e                	sd	s3,40(sp)
ffffffffc0200f80:	f052                	sd	s4,32(sp)
ffffffffc0200f82:	ec56                	sd	s5,24(sp)
ffffffffc0200f84:	e85a                	sd	s6,16(sp)
ffffffffc0200f86:	e45e                	sd	s7,8(sp)
ffffffffc0200f88:	e062                	sd	s8,0(sp)
    int count = 0, total = 0;
    list_entry_t *le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc0200f8a:	2a878963          	beq	a5,s0,ffffffffc020123c <default_check+0x2d2>
    int count = 0, total = 0;
ffffffffc0200f8e:	4481                	li	s1,0
ffffffffc0200f90:	4901                	li	s2,0
 * test_bit - Determine whether a bit is set
 * @nr:     the bit to test
 * @addr:   the address to count from
 * */
static inline bool test_bit(int nr, volatile void *addr) {
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc0200f92:	ff07b703          	ld	a4,-16(a5)
    {
        struct Page *p = le2page(le, page_link);
        assert(PageProperty(p));
ffffffffc0200f96:	8b09                	andi	a4,a4,2
ffffffffc0200f98:	2a070663          	beqz	a4,ffffffffc0201244 <default_check+0x2da>
        count++, total += p->property;
ffffffffc0200f9c:	ff87a703          	lw	a4,-8(a5)
ffffffffc0200fa0:	679c                	ld	a5,8(a5)
ffffffffc0200fa2:	2905                	addiw	s2,s2,1
ffffffffc0200fa4:	9cb9                	addw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc0200fa6:	fe8796e3          	bne	a5,s0,ffffffffc0200f92 <default_check+0x28>
    }
    assert(total == nr_free_pages());
ffffffffc0200faa:	89a6                	mv	s3,s1
ffffffffc0200fac:	799000ef          	jal	ffffffffc0201f44 <nr_free_pages>
ffffffffc0200fb0:	6f351a63          	bne	a0,s3,ffffffffc02016a4 <default_check+0x73a>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0200fb4:	4505                	li	a0,1
ffffffffc0200fb6:	711000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0200fba:	8aaa                	mv	s5,a0
ffffffffc0200fbc:	42050463          	beqz	a0,ffffffffc02013e4 <default_check+0x47a>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0200fc0:	4505                	li	a0,1
ffffffffc0200fc2:	705000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0200fc6:	89aa                	mv	s3,a0
ffffffffc0200fc8:	6e050e63          	beqz	a0,ffffffffc02016c4 <default_check+0x75a>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0200fcc:	4505                	li	a0,1
ffffffffc0200fce:	6f9000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0200fd2:	8a2a                	mv	s4,a0
ffffffffc0200fd4:	48050863          	beqz	a0,ffffffffc0201464 <default_check+0x4fa>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0200fd8:	293a8663          	beq	s5,s3,ffffffffc0201264 <default_check+0x2fa>
ffffffffc0200fdc:	28aa8463          	beq	s5,a0,ffffffffc0201264 <default_check+0x2fa>
ffffffffc0200fe0:	28a98263          	beq	s3,a0,ffffffffc0201264 <default_check+0x2fa>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0200fe4:	000aa783          	lw	a5,0(s5)
ffffffffc0200fe8:	28079e63          	bnez	a5,ffffffffc0201284 <default_check+0x31a>
ffffffffc0200fec:	0009a783          	lw	a5,0(s3)
ffffffffc0200ff0:	28079a63          	bnez	a5,ffffffffc0201284 <default_check+0x31a>
ffffffffc0200ff4:	411c                	lw	a5,0(a0)
ffffffffc0200ff6:	28079763          	bnez	a5,ffffffffc0201284 <default_check+0x31a>
extern uint_t va_pa_offset;

static inline ppn_t
page2ppn(struct Page *page)
{
    return page - pages + nbase;
ffffffffc0200ffa:	000b9797          	auipc	a5,0xb9
ffffffffc0200ffe:	09e7b783          	ld	a5,158(a5) # ffffffffc02ba098 <pages>
ffffffffc0201002:	40fa8733          	sub	a4,s5,a5
ffffffffc0201006:	00008617          	auipc	a2,0x8
ffffffffc020100a:	e5263603          	ld	a2,-430(a2) # ffffffffc0208e58 <nbase>
ffffffffc020100e:	8719                	srai	a4,a4,0x6
ffffffffc0201010:	9732                	add	a4,a4,a2
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc0201012:	000b9697          	auipc	a3,0xb9
ffffffffc0201016:	07e6b683          	ld	a3,126(a3) # ffffffffc02ba090 <npage>
ffffffffc020101a:	06b2                	slli	a3,a3,0xc
}

static inline uintptr_t
page2pa(struct Page *page)
{
    return page2ppn(page) << PGSHIFT;
ffffffffc020101c:	0732                	slli	a4,a4,0xc
ffffffffc020101e:	28d77363          	bgeu	a4,a3,ffffffffc02012a4 <default_check+0x33a>
    return page - pages + nbase;
ffffffffc0201022:	40f98733          	sub	a4,s3,a5
ffffffffc0201026:	8719                	srai	a4,a4,0x6
ffffffffc0201028:	9732                	add	a4,a4,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc020102a:	0732                	slli	a4,a4,0xc
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc020102c:	4ad77c63          	bgeu	a4,a3,ffffffffc02014e4 <default_check+0x57a>
    return page - pages + nbase;
ffffffffc0201030:	40f507b3          	sub	a5,a0,a5
ffffffffc0201034:	8799                	srai	a5,a5,0x6
ffffffffc0201036:	97b2                	add	a5,a5,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc0201038:	07b2                	slli	a5,a5,0xc
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc020103a:	30d7f563          	bgeu	a5,a3,ffffffffc0201344 <default_check+0x3da>
    assert(alloc_page() == NULL);
ffffffffc020103e:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0201040:	00043c03          	ld	s8,0(s0)
ffffffffc0201044:	00843b83          	ld	s7,8(s0)
    unsigned int nr_free_store = nr_free;
ffffffffc0201048:	01042b03          	lw	s6,16(s0)
    elm->prev = elm->next = elm;
ffffffffc020104c:	e400                	sd	s0,8(s0)
ffffffffc020104e:	e000                	sd	s0,0(s0)
    nr_free = 0;
ffffffffc0201050:	000b5797          	auipc	a5,0xb5
ffffffffc0201054:	fa07a823          	sw	zero,-80(a5) # ffffffffc02b6000 <free_area+0x10>
    assert(alloc_page() == NULL);
ffffffffc0201058:	66f000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc020105c:	2c051463          	bnez	a0,ffffffffc0201324 <default_check+0x3ba>
    free_page(p0);
ffffffffc0201060:	4585                	li	a1,1
ffffffffc0201062:	8556                	mv	a0,s5
ffffffffc0201064:	6a1000ef          	jal	ffffffffc0201f04 <free_pages>
    free_page(p1);
ffffffffc0201068:	4585                	li	a1,1
ffffffffc020106a:	854e                	mv	a0,s3
ffffffffc020106c:	699000ef          	jal	ffffffffc0201f04 <free_pages>
    free_page(p2);
ffffffffc0201070:	4585                	li	a1,1
ffffffffc0201072:	8552                	mv	a0,s4
ffffffffc0201074:	691000ef          	jal	ffffffffc0201f04 <free_pages>
    assert(nr_free == 3);
ffffffffc0201078:	4818                	lw	a4,16(s0)
ffffffffc020107a:	478d                	li	a5,3
ffffffffc020107c:	28f71463          	bne	a4,a5,ffffffffc0201304 <default_check+0x39a>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0201080:	4505                	li	a0,1
ffffffffc0201082:	645000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0201086:	89aa                	mv	s3,a0
ffffffffc0201088:	24050e63          	beqz	a0,ffffffffc02012e4 <default_check+0x37a>
    assert((p1 = alloc_page()) != NULL);
ffffffffc020108c:	4505                	li	a0,1
ffffffffc020108e:	639000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0201092:	8aaa                	mv	s5,a0
ffffffffc0201094:	3a050863          	beqz	a0,ffffffffc0201444 <default_check+0x4da>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201098:	4505                	li	a0,1
ffffffffc020109a:	62d000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc020109e:	8a2a                	mv	s4,a0
ffffffffc02010a0:	38050263          	beqz	a0,ffffffffc0201424 <default_check+0x4ba>
    assert(alloc_page() == NULL);
ffffffffc02010a4:	4505                	li	a0,1
ffffffffc02010a6:	621000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc02010aa:	34051d63          	bnez	a0,ffffffffc0201404 <default_check+0x49a>
    free_page(p0);
ffffffffc02010ae:	4585                	li	a1,1
ffffffffc02010b0:	854e                	mv	a0,s3
ffffffffc02010b2:	653000ef          	jal	ffffffffc0201f04 <free_pages>
    assert(!list_empty(&free_list));
ffffffffc02010b6:	641c                	ld	a5,8(s0)
ffffffffc02010b8:	20878663          	beq	a5,s0,ffffffffc02012c4 <default_check+0x35a>
    assert((p = alloc_page()) == p0);
ffffffffc02010bc:	4505                	li	a0,1
ffffffffc02010be:	609000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc02010c2:	30a99163          	bne	s3,a0,ffffffffc02013c4 <default_check+0x45a>
    assert(alloc_page() == NULL);
ffffffffc02010c6:	4505                	li	a0,1
ffffffffc02010c8:	5ff000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc02010cc:	2c051c63          	bnez	a0,ffffffffc02013a4 <default_check+0x43a>
    assert(nr_free == 0);
ffffffffc02010d0:	481c                	lw	a5,16(s0)
ffffffffc02010d2:	2a079963          	bnez	a5,ffffffffc0201384 <default_check+0x41a>
    free_page(p);
ffffffffc02010d6:	854e                	mv	a0,s3
ffffffffc02010d8:	4585                	li	a1,1
    free_list = free_list_store;
ffffffffc02010da:	01843023          	sd	s8,0(s0)
ffffffffc02010de:	01743423          	sd	s7,8(s0)
    nr_free = nr_free_store;
ffffffffc02010e2:	01642823          	sw	s6,16(s0)
    free_page(p);
ffffffffc02010e6:	61f000ef          	jal	ffffffffc0201f04 <free_pages>
    free_page(p1);
ffffffffc02010ea:	4585                	li	a1,1
ffffffffc02010ec:	8556                	mv	a0,s5
ffffffffc02010ee:	617000ef          	jal	ffffffffc0201f04 <free_pages>
    free_page(p2);
ffffffffc02010f2:	4585                	li	a1,1
ffffffffc02010f4:	8552                	mv	a0,s4
ffffffffc02010f6:	60f000ef          	jal	ffffffffc0201f04 <free_pages>

    basic_check();

    struct Page *p0 = alloc_pages(5), *p1, *p2;
ffffffffc02010fa:	4515                	li	a0,5
ffffffffc02010fc:	5cb000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0201100:	89aa                	mv	s3,a0
    assert(p0 != NULL);
ffffffffc0201102:	26050163          	beqz	a0,ffffffffc0201364 <default_check+0x3fa>
ffffffffc0201106:	651c                	ld	a5,8(a0)
    assert(!PageProperty(p0));
ffffffffc0201108:	8b89                	andi	a5,a5,2
ffffffffc020110a:	52079d63          	bnez	a5,ffffffffc0201644 <default_check+0x6da>

    list_entry_t free_list_store = free_list;
    list_init(&free_list);
    assert(list_empty(&free_list));
    assert(alloc_page() == NULL);
ffffffffc020110e:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0201110:	00043b83          	ld	s7,0(s0)
ffffffffc0201114:	00843b03          	ld	s6,8(s0)
ffffffffc0201118:	e000                	sd	s0,0(s0)
ffffffffc020111a:	e400                	sd	s0,8(s0)
    assert(alloc_page() == NULL);
ffffffffc020111c:	5ab000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0201120:	50051263          	bnez	a0,ffffffffc0201624 <default_check+0x6ba>

    unsigned int nr_free_store = nr_free;
    nr_free = 0;

    free_pages(p0 + 2, 3);
ffffffffc0201124:	08098a13          	addi	s4,s3,128
ffffffffc0201128:	8552                	mv	a0,s4
ffffffffc020112a:	458d                	li	a1,3
    unsigned int nr_free_store = nr_free;
ffffffffc020112c:	01042c03          	lw	s8,16(s0)
    nr_free = 0;
ffffffffc0201130:	000b5797          	auipc	a5,0xb5
ffffffffc0201134:	ec07a823          	sw	zero,-304(a5) # ffffffffc02b6000 <free_area+0x10>
    free_pages(p0 + 2, 3);
ffffffffc0201138:	5cd000ef          	jal	ffffffffc0201f04 <free_pages>
    assert(alloc_pages(4) == NULL);
ffffffffc020113c:	4511                	li	a0,4
ffffffffc020113e:	589000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0201142:	4c051163          	bnez	a0,ffffffffc0201604 <default_check+0x69a>
ffffffffc0201146:	0889b783          	ld	a5,136(s3)
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc020114a:	8b89                	andi	a5,a5,2
ffffffffc020114c:	48078c63          	beqz	a5,ffffffffc02015e4 <default_check+0x67a>
ffffffffc0201150:	0909a703          	lw	a4,144(s3)
ffffffffc0201154:	478d                	li	a5,3
ffffffffc0201156:	48f71763          	bne	a4,a5,ffffffffc02015e4 <default_check+0x67a>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc020115a:	450d                	li	a0,3
ffffffffc020115c:	56b000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0201160:	8aaa                	mv	s5,a0
ffffffffc0201162:	46050163          	beqz	a0,ffffffffc02015c4 <default_check+0x65a>
    assert(alloc_page() == NULL);
ffffffffc0201166:	4505                	li	a0,1
ffffffffc0201168:	55f000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc020116c:	42051c63          	bnez	a0,ffffffffc02015a4 <default_check+0x63a>
    assert(p0 + 2 == p1);
ffffffffc0201170:	415a1a63          	bne	s4,s5,ffffffffc0201584 <default_check+0x61a>

    p2 = p0 + 1;
    free_page(p0);
ffffffffc0201174:	4585                	li	a1,1
ffffffffc0201176:	854e                	mv	a0,s3
ffffffffc0201178:	58d000ef          	jal	ffffffffc0201f04 <free_pages>
    free_pages(p1, 3);
ffffffffc020117c:	458d                	li	a1,3
ffffffffc020117e:	8552                	mv	a0,s4
ffffffffc0201180:	585000ef          	jal	ffffffffc0201f04 <free_pages>
ffffffffc0201184:	0089b783          	ld	a5,8(s3)
    p2 = p0 + 1;
ffffffffc0201188:	04098a93          	addi	s5,s3,64
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc020118c:	8b89                	andi	a5,a5,2
ffffffffc020118e:	3c078b63          	beqz	a5,ffffffffc0201564 <default_check+0x5fa>
ffffffffc0201192:	0109a703          	lw	a4,16(s3)
ffffffffc0201196:	4785                	li	a5,1
ffffffffc0201198:	3cf71663          	bne	a4,a5,ffffffffc0201564 <default_check+0x5fa>
ffffffffc020119c:	008a3783          	ld	a5,8(s4)
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc02011a0:	8b89                	andi	a5,a5,2
ffffffffc02011a2:	3a078163          	beqz	a5,ffffffffc0201544 <default_check+0x5da>
ffffffffc02011a6:	010a2703          	lw	a4,16(s4)
ffffffffc02011aa:	478d                	li	a5,3
ffffffffc02011ac:	38f71c63          	bne	a4,a5,ffffffffc0201544 <default_check+0x5da>

    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc02011b0:	4505                	li	a0,1
ffffffffc02011b2:	515000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc02011b6:	36a99763          	bne	s3,a0,ffffffffc0201524 <default_check+0x5ba>
    free_page(p0);
ffffffffc02011ba:	4585                	li	a1,1
ffffffffc02011bc:	549000ef          	jal	ffffffffc0201f04 <free_pages>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc02011c0:	4509                	li	a0,2
ffffffffc02011c2:	505000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc02011c6:	32aa1f63          	bne	s4,a0,ffffffffc0201504 <default_check+0x59a>

    free_pages(p0, 2);
ffffffffc02011ca:	4589                	li	a1,2
ffffffffc02011cc:	539000ef          	jal	ffffffffc0201f04 <free_pages>
    free_page(p2);
ffffffffc02011d0:	4585                	li	a1,1
ffffffffc02011d2:	8556                	mv	a0,s5
ffffffffc02011d4:	531000ef          	jal	ffffffffc0201f04 <free_pages>

    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc02011d8:	4515                	li	a0,5
ffffffffc02011da:	4ed000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc02011de:	89aa                	mv	s3,a0
ffffffffc02011e0:	48050263          	beqz	a0,ffffffffc0201664 <default_check+0x6fa>
    assert(alloc_page() == NULL);
ffffffffc02011e4:	4505                	li	a0,1
ffffffffc02011e6:	4e1000ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc02011ea:	2c051d63          	bnez	a0,ffffffffc02014c4 <default_check+0x55a>

    assert(nr_free == 0);
ffffffffc02011ee:	481c                	lw	a5,16(s0)
ffffffffc02011f0:	2a079a63          	bnez	a5,ffffffffc02014a4 <default_check+0x53a>
    nr_free = nr_free_store;

    free_list = free_list_store;
    free_pages(p0, 5);
ffffffffc02011f4:	4595                	li	a1,5
ffffffffc02011f6:	854e                	mv	a0,s3
    nr_free = nr_free_store;
ffffffffc02011f8:	01842823          	sw	s8,16(s0)
    free_list = free_list_store;
ffffffffc02011fc:	01743023          	sd	s7,0(s0)
ffffffffc0201200:	01643423          	sd	s6,8(s0)
    free_pages(p0, 5);
ffffffffc0201204:	501000ef          	jal	ffffffffc0201f04 <free_pages>
    return listelm->next;
ffffffffc0201208:	641c                	ld	a5,8(s0)

    le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc020120a:	00878963          	beq	a5,s0,ffffffffc020121c <default_check+0x2b2>
    {
        struct Page *p = le2page(le, page_link);
        count--, total -= p->property;
ffffffffc020120e:	ff87a703          	lw	a4,-8(a5)
ffffffffc0201212:	679c                	ld	a5,8(a5)
ffffffffc0201214:	397d                	addiw	s2,s2,-1
ffffffffc0201216:	9c99                	subw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc0201218:	fe879be3          	bne	a5,s0,ffffffffc020120e <default_check+0x2a4>
    }
    assert(count == 0);
ffffffffc020121c:	26091463          	bnez	s2,ffffffffc0201484 <default_check+0x51a>
    assert(total == 0);
ffffffffc0201220:	46049263          	bnez	s1,ffffffffc0201684 <default_check+0x71a>
}
ffffffffc0201224:	60a6                	ld	ra,72(sp)
ffffffffc0201226:	6406                	ld	s0,64(sp)
ffffffffc0201228:	74e2                	ld	s1,56(sp)
ffffffffc020122a:	7942                	ld	s2,48(sp)
ffffffffc020122c:	79a2                	ld	s3,40(sp)
ffffffffc020122e:	7a02                	ld	s4,32(sp)
ffffffffc0201230:	6ae2                	ld	s5,24(sp)
ffffffffc0201232:	6b42                	ld	s6,16(sp)
ffffffffc0201234:	6ba2                	ld	s7,8(sp)
ffffffffc0201236:	6c02                	ld	s8,0(sp)
ffffffffc0201238:	6161                	addi	sp,sp,80
ffffffffc020123a:	8082                	ret
    while ((le = list_next(le)) != &free_list)
ffffffffc020123c:	4981                	li	s3,0
    int count = 0, total = 0;
ffffffffc020123e:	4481                	li	s1,0
ffffffffc0201240:	4901                	li	s2,0
ffffffffc0201242:	b3ad                	j	ffffffffc0200fac <default_check+0x42>
        assert(PageProperty(p));
ffffffffc0201244:	00006697          	auipc	a3,0x6
ffffffffc0201248:	d1468693          	addi	a3,a3,-748 # ffffffffc0206f58 <etext+0x98a>
ffffffffc020124c:	00006617          	auipc	a2,0x6
ffffffffc0201250:	d1c60613          	addi	a2,a2,-740 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201254:	0c300593          	li	a1,195
ffffffffc0201258:	00006517          	auipc	a0,0x6
ffffffffc020125c:	d2850513          	addi	a0,a0,-728 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201260:	9deff0ef          	jal	ffffffffc020043e <__panic>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0201264:	00006697          	auipc	a3,0x6
ffffffffc0201268:	db468693          	addi	a3,a3,-588 # ffffffffc0207018 <etext+0xa4a>
ffffffffc020126c:	00006617          	auipc	a2,0x6
ffffffffc0201270:	cfc60613          	addi	a2,a2,-772 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201274:	08e00593          	li	a1,142
ffffffffc0201278:	00006517          	auipc	a0,0x6
ffffffffc020127c:	d0850513          	addi	a0,a0,-760 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201280:	9beff0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0201284:	00006697          	auipc	a3,0x6
ffffffffc0201288:	dbc68693          	addi	a3,a3,-580 # ffffffffc0207040 <etext+0xa72>
ffffffffc020128c:	00006617          	auipc	a2,0x6
ffffffffc0201290:	cdc60613          	addi	a2,a2,-804 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201294:	08f00593          	li	a1,143
ffffffffc0201298:	00006517          	auipc	a0,0x6
ffffffffc020129c:	ce850513          	addi	a0,a0,-792 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02012a0:	99eff0ef          	jal	ffffffffc020043e <__panic>
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc02012a4:	00006697          	auipc	a3,0x6
ffffffffc02012a8:	ddc68693          	addi	a3,a3,-548 # ffffffffc0207080 <etext+0xab2>
ffffffffc02012ac:	00006617          	auipc	a2,0x6
ffffffffc02012b0:	cbc60613          	addi	a2,a2,-836 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02012b4:	09100593          	li	a1,145
ffffffffc02012b8:	00006517          	auipc	a0,0x6
ffffffffc02012bc:	cc850513          	addi	a0,a0,-824 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02012c0:	97eff0ef          	jal	ffffffffc020043e <__panic>
    assert(!list_empty(&free_list));
ffffffffc02012c4:	00006697          	auipc	a3,0x6
ffffffffc02012c8:	e4468693          	addi	a3,a3,-444 # ffffffffc0207108 <etext+0xb3a>
ffffffffc02012cc:	00006617          	auipc	a2,0x6
ffffffffc02012d0:	c9c60613          	addi	a2,a2,-868 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02012d4:	0aa00593          	li	a1,170
ffffffffc02012d8:	00006517          	auipc	a0,0x6
ffffffffc02012dc:	ca850513          	addi	a0,a0,-856 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02012e0:	95eff0ef          	jal	ffffffffc020043e <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc02012e4:	00006697          	auipc	a3,0x6
ffffffffc02012e8:	cd468693          	addi	a3,a3,-812 # ffffffffc0206fb8 <etext+0x9ea>
ffffffffc02012ec:	00006617          	auipc	a2,0x6
ffffffffc02012f0:	c7c60613          	addi	a2,a2,-900 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02012f4:	0a300593          	li	a1,163
ffffffffc02012f8:	00006517          	auipc	a0,0x6
ffffffffc02012fc:	c8850513          	addi	a0,a0,-888 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201300:	93eff0ef          	jal	ffffffffc020043e <__panic>
    assert(nr_free == 3);
ffffffffc0201304:	00006697          	auipc	a3,0x6
ffffffffc0201308:	df468693          	addi	a3,a3,-524 # ffffffffc02070f8 <etext+0xb2a>
ffffffffc020130c:	00006617          	auipc	a2,0x6
ffffffffc0201310:	c5c60613          	addi	a2,a2,-932 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201314:	0a100593          	li	a1,161
ffffffffc0201318:	00006517          	auipc	a0,0x6
ffffffffc020131c:	c6850513          	addi	a0,a0,-920 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201320:	91eff0ef          	jal	ffffffffc020043e <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201324:	00006697          	auipc	a3,0x6
ffffffffc0201328:	dbc68693          	addi	a3,a3,-580 # ffffffffc02070e0 <etext+0xb12>
ffffffffc020132c:	00006617          	auipc	a2,0x6
ffffffffc0201330:	c3c60613          	addi	a2,a2,-964 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201334:	09c00593          	li	a1,156
ffffffffc0201338:	00006517          	auipc	a0,0x6
ffffffffc020133c:	c4850513          	addi	a0,a0,-952 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201340:	8feff0ef          	jal	ffffffffc020043e <__panic>
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc0201344:	00006697          	auipc	a3,0x6
ffffffffc0201348:	d7c68693          	addi	a3,a3,-644 # ffffffffc02070c0 <etext+0xaf2>
ffffffffc020134c:	00006617          	auipc	a2,0x6
ffffffffc0201350:	c1c60613          	addi	a2,a2,-996 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201354:	09300593          	li	a1,147
ffffffffc0201358:	00006517          	auipc	a0,0x6
ffffffffc020135c:	c2850513          	addi	a0,a0,-984 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201360:	8deff0ef          	jal	ffffffffc020043e <__panic>
    assert(p0 != NULL);
ffffffffc0201364:	00006697          	auipc	a3,0x6
ffffffffc0201368:	dec68693          	addi	a3,a3,-532 # ffffffffc0207150 <etext+0xb82>
ffffffffc020136c:	00006617          	auipc	a2,0x6
ffffffffc0201370:	bfc60613          	addi	a2,a2,-1028 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201374:	0cb00593          	li	a1,203
ffffffffc0201378:	00006517          	auipc	a0,0x6
ffffffffc020137c:	c0850513          	addi	a0,a0,-1016 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201380:	8beff0ef          	jal	ffffffffc020043e <__panic>
    assert(nr_free == 0);
ffffffffc0201384:	00006697          	auipc	a3,0x6
ffffffffc0201388:	dbc68693          	addi	a3,a3,-580 # ffffffffc0207140 <etext+0xb72>
ffffffffc020138c:	00006617          	auipc	a2,0x6
ffffffffc0201390:	bdc60613          	addi	a2,a2,-1060 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201394:	0b000593          	li	a1,176
ffffffffc0201398:	00006517          	auipc	a0,0x6
ffffffffc020139c:	be850513          	addi	a0,a0,-1048 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02013a0:	89eff0ef          	jal	ffffffffc020043e <__panic>
    assert(alloc_page() == NULL);
ffffffffc02013a4:	00006697          	auipc	a3,0x6
ffffffffc02013a8:	d3c68693          	addi	a3,a3,-708 # ffffffffc02070e0 <etext+0xb12>
ffffffffc02013ac:	00006617          	auipc	a2,0x6
ffffffffc02013b0:	bbc60613          	addi	a2,a2,-1092 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02013b4:	0ae00593          	li	a1,174
ffffffffc02013b8:	00006517          	auipc	a0,0x6
ffffffffc02013bc:	bc850513          	addi	a0,a0,-1080 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02013c0:	87eff0ef          	jal	ffffffffc020043e <__panic>
    assert((p = alloc_page()) == p0);
ffffffffc02013c4:	00006697          	auipc	a3,0x6
ffffffffc02013c8:	d5c68693          	addi	a3,a3,-676 # ffffffffc0207120 <etext+0xb52>
ffffffffc02013cc:	00006617          	auipc	a2,0x6
ffffffffc02013d0:	b9c60613          	addi	a2,a2,-1124 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02013d4:	0ad00593          	li	a1,173
ffffffffc02013d8:	00006517          	auipc	a0,0x6
ffffffffc02013dc:	ba850513          	addi	a0,a0,-1112 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02013e0:	85eff0ef          	jal	ffffffffc020043e <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc02013e4:	00006697          	auipc	a3,0x6
ffffffffc02013e8:	bd468693          	addi	a3,a3,-1068 # ffffffffc0206fb8 <etext+0x9ea>
ffffffffc02013ec:	00006617          	auipc	a2,0x6
ffffffffc02013f0:	b7c60613          	addi	a2,a2,-1156 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02013f4:	08a00593          	li	a1,138
ffffffffc02013f8:	00006517          	auipc	a0,0x6
ffffffffc02013fc:	b8850513          	addi	a0,a0,-1144 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201400:	83eff0ef          	jal	ffffffffc020043e <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201404:	00006697          	auipc	a3,0x6
ffffffffc0201408:	cdc68693          	addi	a3,a3,-804 # ffffffffc02070e0 <etext+0xb12>
ffffffffc020140c:	00006617          	auipc	a2,0x6
ffffffffc0201410:	b5c60613          	addi	a2,a2,-1188 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201414:	0a700593          	li	a1,167
ffffffffc0201418:	00006517          	auipc	a0,0x6
ffffffffc020141c:	b6850513          	addi	a0,a0,-1176 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201420:	81eff0ef          	jal	ffffffffc020043e <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201424:	00006697          	auipc	a3,0x6
ffffffffc0201428:	bd468693          	addi	a3,a3,-1068 # ffffffffc0206ff8 <etext+0xa2a>
ffffffffc020142c:	00006617          	auipc	a2,0x6
ffffffffc0201430:	b3c60613          	addi	a2,a2,-1220 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201434:	0a500593          	li	a1,165
ffffffffc0201438:	00006517          	auipc	a0,0x6
ffffffffc020143c:	b4850513          	addi	a0,a0,-1208 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201440:	ffffe0ef          	jal	ffffffffc020043e <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0201444:	00006697          	auipc	a3,0x6
ffffffffc0201448:	b9468693          	addi	a3,a3,-1132 # ffffffffc0206fd8 <etext+0xa0a>
ffffffffc020144c:	00006617          	auipc	a2,0x6
ffffffffc0201450:	b1c60613          	addi	a2,a2,-1252 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201454:	0a400593          	li	a1,164
ffffffffc0201458:	00006517          	auipc	a0,0x6
ffffffffc020145c:	b2850513          	addi	a0,a0,-1240 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201460:	fdffe0ef          	jal	ffffffffc020043e <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201464:	00006697          	auipc	a3,0x6
ffffffffc0201468:	b9468693          	addi	a3,a3,-1132 # ffffffffc0206ff8 <etext+0xa2a>
ffffffffc020146c:	00006617          	auipc	a2,0x6
ffffffffc0201470:	afc60613          	addi	a2,a2,-1284 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201474:	08c00593          	li	a1,140
ffffffffc0201478:	00006517          	auipc	a0,0x6
ffffffffc020147c:	b0850513          	addi	a0,a0,-1272 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201480:	fbffe0ef          	jal	ffffffffc020043e <__panic>
    assert(count == 0);
ffffffffc0201484:	00006697          	auipc	a3,0x6
ffffffffc0201488:	e1c68693          	addi	a3,a3,-484 # ffffffffc02072a0 <etext+0xcd2>
ffffffffc020148c:	00006617          	auipc	a2,0x6
ffffffffc0201490:	adc60613          	addi	a2,a2,-1316 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201494:	0f900593          	li	a1,249
ffffffffc0201498:	00006517          	auipc	a0,0x6
ffffffffc020149c:	ae850513          	addi	a0,a0,-1304 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02014a0:	f9ffe0ef          	jal	ffffffffc020043e <__panic>
    assert(nr_free == 0);
ffffffffc02014a4:	00006697          	auipc	a3,0x6
ffffffffc02014a8:	c9c68693          	addi	a3,a3,-868 # ffffffffc0207140 <etext+0xb72>
ffffffffc02014ac:	00006617          	auipc	a2,0x6
ffffffffc02014b0:	abc60613          	addi	a2,a2,-1348 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02014b4:	0ed00593          	li	a1,237
ffffffffc02014b8:	00006517          	auipc	a0,0x6
ffffffffc02014bc:	ac850513          	addi	a0,a0,-1336 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02014c0:	f7ffe0ef          	jal	ffffffffc020043e <__panic>
    assert(alloc_page() == NULL);
ffffffffc02014c4:	00006697          	auipc	a3,0x6
ffffffffc02014c8:	c1c68693          	addi	a3,a3,-996 # ffffffffc02070e0 <etext+0xb12>
ffffffffc02014cc:	00006617          	auipc	a2,0x6
ffffffffc02014d0:	a9c60613          	addi	a2,a2,-1380 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02014d4:	0eb00593          	li	a1,235
ffffffffc02014d8:	00006517          	auipc	a0,0x6
ffffffffc02014dc:	aa850513          	addi	a0,a0,-1368 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02014e0:	f5ffe0ef          	jal	ffffffffc020043e <__panic>
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc02014e4:	00006697          	auipc	a3,0x6
ffffffffc02014e8:	bbc68693          	addi	a3,a3,-1092 # ffffffffc02070a0 <etext+0xad2>
ffffffffc02014ec:	00006617          	auipc	a2,0x6
ffffffffc02014f0:	a7c60613          	addi	a2,a2,-1412 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02014f4:	09200593          	li	a1,146
ffffffffc02014f8:	00006517          	auipc	a0,0x6
ffffffffc02014fc:	a8850513          	addi	a0,a0,-1400 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201500:	f3ffe0ef          	jal	ffffffffc020043e <__panic>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc0201504:	00006697          	auipc	a3,0x6
ffffffffc0201508:	d5c68693          	addi	a3,a3,-676 # ffffffffc0207260 <etext+0xc92>
ffffffffc020150c:	00006617          	auipc	a2,0x6
ffffffffc0201510:	a5c60613          	addi	a2,a2,-1444 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201514:	0e500593          	li	a1,229
ffffffffc0201518:	00006517          	auipc	a0,0x6
ffffffffc020151c:	a6850513          	addi	a0,a0,-1432 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201520:	f1ffe0ef          	jal	ffffffffc020043e <__panic>
    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc0201524:	00006697          	auipc	a3,0x6
ffffffffc0201528:	d1c68693          	addi	a3,a3,-740 # ffffffffc0207240 <etext+0xc72>
ffffffffc020152c:	00006617          	auipc	a2,0x6
ffffffffc0201530:	a3c60613          	addi	a2,a2,-1476 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201534:	0e300593          	li	a1,227
ffffffffc0201538:	00006517          	auipc	a0,0x6
ffffffffc020153c:	a4850513          	addi	a0,a0,-1464 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201540:	efffe0ef          	jal	ffffffffc020043e <__panic>
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc0201544:	00006697          	auipc	a3,0x6
ffffffffc0201548:	cd468693          	addi	a3,a3,-812 # ffffffffc0207218 <etext+0xc4a>
ffffffffc020154c:	00006617          	auipc	a2,0x6
ffffffffc0201550:	a1c60613          	addi	a2,a2,-1508 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201554:	0e100593          	li	a1,225
ffffffffc0201558:	00006517          	auipc	a0,0x6
ffffffffc020155c:	a2850513          	addi	a0,a0,-1496 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201560:	edffe0ef          	jal	ffffffffc020043e <__panic>
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc0201564:	00006697          	auipc	a3,0x6
ffffffffc0201568:	c8c68693          	addi	a3,a3,-884 # ffffffffc02071f0 <etext+0xc22>
ffffffffc020156c:	00006617          	auipc	a2,0x6
ffffffffc0201570:	9fc60613          	addi	a2,a2,-1540 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201574:	0e000593          	li	a1,224
ffffffffc0201578:	00006517          	auipc	a0,0x6
ffffffffc020157c:	a0850513          	addi	a0,a0,-1528 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201580:	ebffe0ef          	jal	ffffffffc020043e <__panic>
    assert(p0 + 2 == p1);
ffffffffc0201584:	00006697          	auipc	a3,0x6
ffffffffc0201588:	c5c68693          	addi	a3,a3,-932 # ffffffffc02071e0 <etext+0xc12>
ffffffffc020158c:	00006617          	auipc	a2,0x6
ffffffffc0201590:	9dc60613          	addi	a2,a2,-1572 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201594:	0db00593          	li	a1,219
ffffffffc0201598:	00006517          	auipc	a0,0x6
ffffffffc020159c:	9e850513          	addi	a0,a0,-1560 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02015a0:	e9ffe0ef          	jal	ffffffffc020043e <__panic>
    assert(alloc_page() == NULL);
ffffffffc02015a4:	00006697          	auipc	a3,0x6
ffffffffc02015a8:	b3c68693          	addi	a3,a3,-1220 # ffffffffc02070e0 <etext+0xb12>
ffffffffc02015ac:	00006617          	auipc	a2,0x6
ffffffffc02015b0:	9bc60613          	addi	a2,a2,-1604 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02015b4:	0da00593          	li	a1,218
ffffffffc02015b8:	00006517          	auipc	a0,0x6
ffffffffc02015bc:	9c850513          	addi	a0,a0,-1592 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02015c0:	e7ffe0ef          	jal	ffffffffc020043e <__panic>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc02015c4:	00006697          	auipc	a3,0x6
ffffffffc02015c8:	bfc68693          	addi	a3,a3,-1028 # ffffffffc02071c0 <etext+0xbf2>
ffffffffc02015cc:	00006617          	auipc	a2,0x6
ffffffffc02015d0:	99c60613          	addi	a2,a2,-1636 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02015d4:	0d900593          	li	a1,217
ffffffffc02015d8:	00006517          	auipc	a0,0x6
ffffffffc02015dc:	9a850513          	addi	a0,a0,-1624 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02015e0:	e5ffe0ef          	jal	ffffffffc020043e <__panic>
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc02015e4:	00006697          	auipc	a3,0x6
ffffffffc02015e8:	bac68693          	addi	a3,a3,-1108 # ffffffffc0207190 <etext+0xbc2>
ffffffffc02015ec:	00006617          	auipc	a2,0x6
ffffffffc02015f0:	97c60613          	addi	a2,a2,-1668 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02015f4:	0d800593          	li	a1,216
ffffffffc02015f8:	00006517          	auipc	a0,0x6
ffffffffc02015fc:	98850513          	addi	a0,a0,-1656 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201600:	e3ffe0ef          	jal	ffffffffc020043e <__panic>
    assert(alloc_pages(4) == NULL);
ffffffffc0201604:	00006697          	auipc	a3,0x6
ffffffffc0201608:	b7468693          	addi	a3,a3,-1164 # ffffffffc0207178 <etext+0xbaa>
ffffffffc020160c:	00006617          	auipc	a2,0x6
ffffffffc0201610:	95c60613          	addi	a2,a2,-1700 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201614:	0d700593          	li	a1,215
ffffffffc0201618:	00006517          	auipc	a0,0x6
ffffffffc020161c:	96850513          	addi	a0,a0,-1688 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201620:	e1ffe0ef          	jal	ffffffffc020043e <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201624:	00006697          	auipc	a3,0x6
ffffffffc0201628:	abc68693          	addi	a3,a3,-1348 # ffffffffc02070e0 <etext+0xb12>
ffffffffc020162c:	00006617          	auipc	a2,0x6
ffffffffc0201630:	93c60613          	addi	a2,a2,-1732 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201634:	0d100593          	li	a1,209
ffffffffc0201638:	00006517          	auipc	a0,0x6
ffffffffc020163c:	94850513          	addi	a0,a0,-1720 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201640:	dfffe0ef          	jal	ffffffffc020043e <__panic>
    assert(!PageProperty(p0));
ffffffffc0201644:	00006697          	auipc	a3,0x6
ffffffffc0201648:	b1c68693          	addi	a3,a3,-1252 # ffffffffc0207160 <etext+0xb92>
ffffffffc020164c:	00006617          	auipc	a2,0x6
ffffffffc0201650:	91c60613          	addi	a2,a2,-1764 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201654:	0cc00593          	li	a1,204
ffffffffc0201658:	00006517          	auipc	a0,0x6
ffffffffc020165c:	92850513          	addi	a0,a0,-1752 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201660:	ddffe0ef          	jal	ffffffffc020043e <__panic>
    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc0201664:	00006697          	auipc	a3,0x6
ffffffffc0201668:	c1c68693          	addi	a3,a3,-996 # ffffffffc0207280 <etext+0xcb2>
ffffffffc020166c:	00006617          	auipc	a2,0x6
ffffffffc0201670:	8fc60613          	addi	a2,a2,-1796 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201674:	0ea00593          	li	a1,234
ffffffffc0201678:	00006517          	auipc	a0,0x6
ffffffffc020167c:	90850513          	addi	a0,a0,-1784 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201680:	dbffe0ef          	jal	ffffffffc020043e <__panic>
    assert(total == 0);
ffffffffc0201684:	00006697          	auipc	a3,0x6
ffffffffc0201688:	c2c68693          	addi	a3,a3,-980 # ffffffffc02072b0 <etext+0xce2>
ffffffffc020168c:	00006617          	auipc	a2,0x6
ffffffffc0201690:	8dc60613          	addi	a2,a2,-1828 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201694:	0fa00593          	li	a1,250
ffffffffc0201698:	00006517          	auipc	a0,0x6
ffffffffc020169c:	8e850513          	addi	a0,a0,-1816 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02016a0:	d9ffe0ef          	jal	ffffffffc020043e <__panic>
    assert(total == nr_free_pages());
ffffffffc02016a4:	00006697          	auipc	a3,0x6
ffffffffc02016a8:	8f468693          	addi	a3,a3,-1804 # ffffffffc0206f98 <etext+0x9ca>
ffffffffc02016ac:	00006617          	auipc	a2,0x6
ffffffffc02016b0:	8bc60613          	addi	a2,a2,-1860 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02016b4:	0c600593          	li	a1,198
ffffffffc02016b8:	00006517          	auipc	a0,0x6
ffffffffc02016bc:	8c850513          	addi	a0,a0,-1848 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02016c0:	d7ffe0ef          	jal	ffffffffc020043e <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc02016c4:	00006697          	auipc	a3,0x6
ffffffffc02016c8:	91468693          	addi	a3,a3,-1772 # ffffffffc0206fd8 <etext+0xa0a>
ffffffffc02016cc:	00006617          	auipc	a2,0x6
ffffffffc02016d0:	89c60613          	addi	a2,a2,-1892 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02016d4:	08b00593          	li	a1,139
ffffffffc02016d8:	00006517          	auipc	a0,0x6
ffffffffc02016dc:	8a850513          	addi	a0,a0,-1880 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02016e0:	d5ffe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc02016e4 <default_free_pages>:
default_free_pages(struct Page *base, size_t n) {
ffffffffc02016e4:	1141                	addi	sp,sp,-16
ffffffffc02016e6:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02016e8:	14058163          	beqz	a1,ffffffffc020182a <default_free_pages+0x146>
    for (; p != base + n; p ++) {
ffffffffc02016ec:	00659713          	slli	a4,a1,0x6
ffffffffc02016f0:	00e506b3          	add	a3,a0,a4
    struct Page *p = base;
ffffffffc02016f4:	87aa                	mv	a5,a0
    for (; p != base + n; p ++) {
ffffffffc02016f6:	c30d                	beqz	a4,ffffffffc0201718 <default_free_pages+0x34>
ffffffffc02016f8:	6798                	ld	a4,8(a5)
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc02016fa:	8b05                	andi	a4,a4,1
ffffffffc02016fc:	10071763          	bnez	a4,ffffffffc020180a <default_free_pages+0x126>
ffffffffc0201700:	6798                	ld	a4,8(a5)
ffffffffc0201702:	8b09                	andi	a4,a4,2
ffffffffc0201704:	10071363          	bnez	a4,ffffffffc020180a <default_free_pages+0x126>
        p->flags = 0;
ffffffffc0201708:	0007b423          	sd	zero,8(a5)
}

static inline void
set_page_ref(struct Page *page, int val)
{
    page->ref = val;
ffffffffc020170c:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p ++) {
ffffffffc0201710:	04078793          	addi	a5,a5,64
ffffffffc0201714:	fed792e3          	bne	a5,a3,ffffffffc02016f8 <default_free_pages+0x14>
    base->property = n;
ffffffffc0201718:	2581                	sext.w	a1,a1
ffffffffc020171a:	c90c                	sw	a1,16(a0)
    SetPageProperty(base);
ffffffffc020171c:	00850813          	addi	a6,a0,8
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0201720:	4789                	li	a5,2
ffffffffc0201722:	40f8302f          	amoor.d	zero,a5,(a6)
    nr_free += n;
ffffffffc0201726:	000b5617          	auipc	a2,0xb5
ffffffffc020172a:	8ca60613          	addi	a2,a2,-1846 # ffffffffc02b5ff0 <free_area>
ffffffffc020172e:	4a18                	lw	a4,16(a2)
    return list->next == list;
ffffffffc0201730:	661c                	ld	a5,8(a2)
ffffffffc0201732:	9f2d                	addw	a4,a4,a1
ffffffffc0201734:	ca18                	sw	a4,16(a2)
    if (list_empty(&free_list)) {
ffffffffc0201736:	00c79763          	bne	a5,a2,ffffffffc0201744 <default_free_pages+0x60>
ffffffffc020173a:	a8b1                	j	ffffffffc0201796 <default_free_pages+0xb2>
    return listelm->next;
ffffffffc020173c:	6794                	ld	a3,8(a5)
            } else if (list_next(le) == &free_list) {
ffffffffc020173e:	06c68563          	beq	a3,a2,ffffffffc02017a8 <default_free_pages+0xc4>
ffffffffc0201742:	87b6                	mv	a5,a3
            struct Page* page = le2page(le, page_link);
ffffffffc0201744:	fe878713          	addi	a4,a5,-24
ffffffffc0201748:	86ba                	mv	a3,a4
            if (base < page) {
ffffffffc020174a:	fee579e3          	bgeu	a0,a4,ffffffffc020173c <default_free_pages+0x58>
    __list_add(elm, listelm->prev, listelm);
ffffffffc020174e:	638c                	ld	a1,0(a5)
                list_add_before(le, &(base->page_link));
ffffffffc0201750:	01850713          	addi	a4,a0,24
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_add(list_entry_t *elm, list_entry_t *prev, list_entry_t *next) {
    prev->next = next->prev = elm;
ffffffffc0201754:	e398                	sd	a4,0(a5)
ffffffffc0201756:	e598                	sd	a4,8(a1)
    elm->next = next;
ffffffffc0201758:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc020175a:	ed0c                	sd	a1,24(a0)
    if (le != &free_list) {
ffffffffc020175c:	02c58263          	beq	a1,a2,ffffffffc0201780 <default_free_pages+0x9c>
        if (p + p->property == base) {
ffffffffc0201760:	ff85a683          	lw	a3,-8(a1)
        p = le2page(le, page_link);
ffffffffc0201764:	fe858713          	addi	a4,a1,-24
        if (p + p->property == base) {
ffffffffc0201768:	02069893          	slli	a7,a3,0x20
ffffffffc020176c:	01a8d793          	srli	a5,a7,0x1a
ffffffffc0201770:	97ba                	add	a5,a5,a4
ffffffffc0201772:	04f50b63          	beq	a0,a5,ffffffffc02017c8 <default_free_pages+0xe4>
    return listelm->next;
ffffffffc0201776:	711c                	ld	a5,32(a0)
    if (le != &free_list) {
ffffffffc0201778:	fe878693          	addi	a3,a5,-24
ffffffffc020177c:	00c78a63          	beq	a5,a2,ffffffffc0201790 <default_free_pages+0xac>
        if (base + base->property == p) {
ffffffffc0201780:	4910                	lw	a2,16(a0)
ffffffffc0201782:	02061593          	slli	a1,a2,0x20
ffffffffc0201786:	01a5d713          	srli	a4,a1,0x1a
ffffffffc020178a:	972a                	add	a4,a4,a0
ffffffffc020178c:	04e68f63          	beq	a3,a4,ffffffffc02017ea <default_free_pages+0x106>
}
ffffffffc0201790:	60a2                	ld	ra,8(sp)
ffffffffc0201792:	0141                	addi	sp,sp,16
ffffffffc0201794:	8082                	ret
ffffffffc0201796:	60a2                	ld	ra,8(sp)
        list_add(&free_list, &(base->page_link));
ffffffffc0201798:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc020179c:	e398                	sd	a4,0(a5)
ffffffffc020179e:	e798                	sd	a4,8(a5)
    elm->next = next;
ffffffffc02017a0:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc02017a2:	ed1c                	sd	a5,24(a0)
}
ffffffffc02017a4:	0141                	addi	sp,sp,16
ffffffffc02017a6:	8082                	ret
                list_add(le, &(base->page_link));
ffffffffc02017a8:	01850693          	addi	a3,a0,24
    return listelm->prev;
ffffffffc02017ac:	85be                	mv	a1,a5
    prev->next = next->prev = elm;
ffffffffc02017ae:	e794                	sd	a3,8(a5)
ffffffffc02017b0:	e214                	sd	a3,0(a2)
        if (p + p->property == base) {
ffffffffc02017b2:	ff85a683          	lw	a3,-8(a1)
    elm->prev = prev;
ffffffffc02017b6:	ed1c                	sd	a5,24(a0)
    elm->next = next;
ffffffffc02017b8:	f110                	sd	a2,32(a0)
ffffffffc02017ba:	02069893          	slli	a7,a3,0x20
ffffffffc02017be:	01a8d793          	srli	a5,a7,0x1a
ffffffffc02017c2:	97ba                	add	a5,a5,a4
ffffffffc02017c4:	faf519e3          	bne	a0,a5,ffffffffc0201776 <default_free_pages+0x92>
            p->property += base->property;
ffffffffc02017c8:	491c                	lw	a5,16(a0)
ffffffffc02017ca:	9fb5                	addw	a5,a5,a3
ffffffffc02017cc:	fef5ac23          	sw	a5,-8(a1)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc02017d0:	57f5                	li	a5,-3
ffffffffc02017d2:	60f8302f          	amoand.d	zero,a5,(a6)
    __list_del(listelm->prev, listelm->next);
ffffffffc02017d6:	01853803          	ld	a6,24(a0)
ffffffffc02017da:	7114                	ld	a3,32(a0)
            base = p;
ffffffffc02017dc:	853a                	mv	a0,a4
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_del(list_entry_t *prev, list_entry_t *next) {
    prev->next = next;
ffffffffc02017de:	00d83423          	sd	a3,8(a6)
    return listelm->next;
ffffffffc02017e2:	659c                	ld	a5,8(a1)
    next->prev = prev;
ffffffffc02017e4:	0106b023          	sd	a6,0(a3)
ffffffffc02017e8:	bf41                	j	ffffffffc0201778 <default_free_pages+0x94>
            base->property += p->property;
ffffffffc02017ea:	ff87a703          	lw	a4,-8(a5)
ffffffffc02017ee:	ff078693          	addi	a3,a5,-16
ffffffffc02017f2:	9f31                	addw	a4,a4,a2
ffffffffc02017f4:	c918                	sw	a4,16(a0)
ffffffffc02017f6:	5775                	li	a4,-3
ffffffffc02017f8:	60e6b02f          	amoand.d	zero,a4,(a3)
    __list_del(listelm->prev, listelm->next);
ffffffffc02017fc:	6398                	ld	a4,0(a5)
ffffffffc02017fe:	679c                	ld	a5,8(a5)
}
ffffffffc0201800:	60a2                	ld	ra,8(sp)
    prev->next = next;
ffffffffc0201802:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc0201804:	e398                	sd	a4,0(a5)
ffffffffc0201806:	0141                	addi	sp,sp,16
ffffffffc0201808:	8082                	ret
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc020180a:	00006697          	auipc	a3,0x6
ffffffffc020180e:	abe68693          	addi	a3,a3,-1346 # ffffffffc02072c8 <etext+0xcfa>
ffffffffc0201812:	00005617          	auipc	a2,0x5
ffffffffc0201816:	75660613          	addi	a2,a2,1878 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020181a:	05200593          	li	a1,82
ffffffffc020181e:	00005517          	auipc	a0,0x5
ffffffffc0201822:	76250513          	addi	a0,a0,1890 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201826:	c19fe0ef          	jal	ffffffffc020043e <__panic>
    assert(n > 0);
ffffffffc020182a:	00006697          	auipc	a3,0x6
ffffffffc020182e:	a9668693          	addi	a3,a3,-1386 # ffffffffc02072c0 <etext+0xcf2>
ffffffffc0201832:	00005617          	auipc	a2,0x5
ffffffffc0201836:	73660613          	addi	a2,a2,1846 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020183a:	04f00593          	li	a1,79
ffffffffc020183e:	00005517          	auipc	a0,0x5
ffffffffc0201842:	74250513          	addi	a0,a0,1858 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc0201846:	bf9fe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc020184a <default_alloc_pages>:
    assert(n > 0);
ffffffffc020184a:	c949                	beqz	a0,ffffffffc02018dc <default_alloc_pages+0x92>
    if (n > nr_free) {
ffffffffc020184c:	000b4617          	auipc	a2,0xb4
ffffffffc0201850:	7a460613          	addi	a2,a2,1956 # ffffffffc02b5ff0 <free_area>
ffffffffc0201854:	4a0c                	lw	a1,16(a2)
ffffffffc0201856:	872a                	mv	a4,a0
ffffffffc0201858:	02059793          	slli	a5,a1,0x20
ffffffffc020185c:	9381                	srli	a5,a5,0x20
ffffffffc020185e:	00a7eb63          	bltu	a5,a0,ffffffffc0201874 <default_alloc_pages+0x2a>
    list_entry_t *le = &free_list;
ffffffffc0201862:	87b2                	mv	a5,a2
ffffffffc0201864:	a029                	j	ffffffffc020186e <default_alloc_pages+0x24>
        if (p->property >= n) {
ffffffffc0201866:	ff87e683          	lwu	a3,-8(a5)
ffffffffc020186a:	00e6f763          	bgeu	a3,a4,ffffffffc0201878 <default_alloc_pages+0x2e>
    return listelm->next;
ffffffffc020186e:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != &free_list) {
ffffffffc0201870:	fec79be3          	bne	a5,a2,ffffffffc0201866 <default_alloc_pages+0x1c>
        return NULL;
ffffffffc0201874:	4501                	li	a0,0
}
ffffffffc0201876:	8082                	ret
    __list_del(listelm->prev, listelm->next);
ffffffffc0201878:	0087b883          	ld	a7,8(a5)
        if (page->property > n) {
ffffffffc020187c:	ff87a803          	lw	a6,-8(a5)
    return listelm->prev;
ffffffffc0201880:	6394                	ld	a3,0(a5)
        struct Page *p = le2page(le, page_link);
ffffffffc0201882:	fe878513          	addi	a0,a5,-24
        if (page->property > n) {
ffffffffc0201886:	02081313          	slli	t1,a6,0x20
    prev->next = next;
ffffffffc020188a:	0116b423          	sd	a7,8(a3)
    next->prev = prev;
ffffffffc020188e:	00d8b023          	sd	a3,0(a7)
ffffffffc0201892:	02035313          	srli	t1,t1,0x20
            p->property = page->property - n;
ffffffffc0201896:	0007089b          	sext.w	a7,a4
        if (page->property > n) {
ffffffffc020189a:	02677963          	bgeu	a4,t1,ffffffffc02018cc <default_alloc_pages+0x82>
            struct Page *p = page + n;
ffffffffc020189e:	071a                	slli	a4,a4,0x6
ffffffffc02018a0:	972a                	add	a4,a4,a0
            p->property = page->property - n;
ffffffffc02018a2:	4118083b          	subw	a6,a6,a7
ffffffffc02018a6:	01072823          	sw	a6,16(a4)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc02018aa:	4589                	li	a1,2
ffffffffc02018ac:	00870813          	addi	a6,a4,8
ffffffffc02018b0:	40b8302f          	amoor.d	zero,a1,(a6)
    __list_add(elm, listelm, listelm->next);
ffffffffc02018b4:	0086b803          	ld	a6,8(a3)
            list_add(prev, &(p->page_link));
ffffffffc02018b8:	01870313          	addi	t1,a4,24
        nr_free -= n;
ffffffffc02018bc:	4a0c                	lw	a1,16(a2)
    prev->next = next->prev = elm;
ffffffffc02018be:	00683023          	sd	t1,0(a6)
ffffffffc02018c2:	0066b423          	sd	t1,8(a3)
    elm->next = next;
ffffffffc02018c6:	03073023          	sd	a6,32(a4)
    elm->prev = prev;
ffffffffc02018ca:	ef14                	sd	a3,24(a4)
ffffffffc02018cc:	411585bb          	subw	a1,a1,a7
ffffffffc02018d0:	ca0c                	sw	a1,16(a2)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc02018d2:	5775                	li	a4,-3
ffffffffc02018d4:	17c1                	addi	a5,a5,-16
ffffffffc02018d6:	60e7b02f          	amoand.d	zero,a4,(a5)
}
ffffffffc02018da:	8082                	ret
default_alloc_pages(size_t n) {
ffffffffc02018dc:	1141                	addi	sp,sp,-16
    assert(n > 0);
ffffffffc02018de:	00006697          	auipc	a3,0x6
ffffffffc02018e2:	9e268693          	addi	a3,a3,-1566 # ffffffffc02072c0 <etext+0xcf2>
ffffffffc02018e6:	00005617          	auipc	a2,0x5
ffffffffc02018ea:	68260613          	addi	a2,a2,1666 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02018ee:	03100593          	li	a1,49
ffffffffc02018f2:	00005517          	auipc	a0,0x5
ffffffffc02018f6:	68e50513          	addi	a0,a0,1678 # ffffffffc0206f80 <etext+0x9b2>
default_alloc_pages(size_t n) {
ffffffffc02018fa:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02018fc:	b43fe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0201900 <default_init_memmap>:
default_init_memmap(struct Page *base, size_t n) {
ffffffffc0201900:	1141                	addi	sp,sp,-16
ffffffffc0201902:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc0201904:	c9cd                	beqz	a1,ffffffffc02019b6 <default_init_memmap+0xb6>
    for (; p != base + n; p ++) {
ffffffffc0201906:	00659713          	slli	a4,a1,0x6
ffffffffc020190a:	00e506b3          	add	a3,a0,a4
    struct Page *p = base;
ffffffffc020190e:	87aa                	mv	a5,a0
    for (; p != base + n; p ++) {
ffffffffc0201910:	cf11                	beqz	a4,ffffffffc020192c <default_init_memmap+0x2c>
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc0201912:	6798                	ld	a4,8(a5)
        assert(PageReserved(p));
ffffffffc0201914:	8b05                	andi	a4,a4,1
ffffffffc0201916:	c349                	beqz	a4,ffffffffc0201998 <default_init_memmap+0x98>
        p->flags = p->property = 0;
ffffffffc0201918:	0007a823          	sw	zero,16(a5)
ffffffffc020191c:	0007b423          	sd	zero,8(a5)
ffffffffc0201920:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p ++) {
ffffffffc0201924:	04078793          	addi	a5,a5,64
ffffffffc0201928:	fed795e3          	bne	a5,a3,ffffffffc0201912 <default_init_memmap+0x12>
    base->property = n;
ffffffffc020192c:	2581                	sext.w	a1,a1
ffffffffc020192e:	c90c                	sw	a1,16(a0)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0201930:	4789                	li	a5,2
ffffffffc0201932:	00850713          	addi	a4,a0,8
ffffffffc0201936:	40f7302f          	amoor.d	zero,a5,(a4)
    nr_free += n;
ffffffffc020193a:	000b4697          	auipc	a3,0xb4
ffffffffc020193e:	6b668693          	addi	a3,a3,1718 # ffffffffc02b5ff0 <free_area>
ffffffffc0201942:	4a98                	lw	a4,16(a3)
    return list->next == list;
ffffffffc0201944:	669c                	ld	a5,8(a3)
ffffffffc0201946:	9f2d                	addw	a4,a4,a1
ffffffffc0201948:	ca98                	sw	a4,16(a3)
    if (list_empty(&free_list)) {
ffffffffc020194a:	00d79763          	bne	a5,a3,ffffffffc0201958 <default_init_memmap+0x58>
ffffffffc020194e:	a01d                	j	ffffffffc0201974 <default_init_memmap+0x74>
    return listelm->next;
ffffffffc0201950:	6798                	ld	a4,8(a5)
            } else if (list_next(le) == &free_list) {
ffffffffc0201952:	02d70a63          	beq	a4,a3,ffffffffc0201986 <default_init_memmap+0x86>
ffffffffc0201956:	87ba                	mv	a5,a4
            struct Page* page = le2page(le, page_link);
ffffffffc0201958:	fe878713          	addi	a4,a5,-24
            if (base < page) {
ffffffffc020195c:	fee57ae3          	bgeu	a0,a4,ffffffffc0201950 <default_init_memmap+0x50>
    __list_add(elm, listelm->prev, listelm);
ffffffffc0201960:	6398                	ld	a4,0(a5)
                list_add_before(le, &(base->page_link));
ffffffffc0201962:	01850693          	addi	a3,a0,24
    prev->next = next->prev = elm;
ffffffffc0201966:	e394                	sd	a3,0(a5)
}
ffffffffc0201968:	60a2                	ld	ra,8(sp)
ffffffffc020196a:	e714                	sd	a3,8(a4)
    elm->next = next;
ffffffffc020196c:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc020196e:	ed18                	sd	a4,24(a0)
ffffffffc0201970:	0141                	addi	sp,sp,16
ffffffffc0201972:	8082                	ret
ffffffffc0201974:	60a2                	ld	ra,8(sp)
        list_add(&free_list, &(base->page_link));
ffffffffc0201976:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc020197a:	e398                	sd	a4,0(a5)
ffffffffc020197c:	e798                	sd	a4,8(a5)
    elm->next = next;
ffffffffc020197e:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0201980:	ed1c                	sd	a5,24(a0)
}
ffffffffc0201982:	0141                	addi	sp,sp,16
ffffffffc0201984:	8082                	ret
ffffffffc0201986:	60a2                	ld	ra,8(sp)
                list_add(le, &(base->page_link));
ffffffffc0201988:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc020198c:	e798                	sd	a4,8(a5)
ffffffffc020198e:	e298                	sd	a4,0(a3)
    elm->next = next;
ffffffffc0201990:	f114                	sd	a3,32(a0)
    elm->prev = prev;
ffffffffc0201992:	ed1c                	sd	a5,24(a0)
}
ffffffffc0201994:	0141                	addi	sp,sp,16
ffffffffc0201996:	8082                	ret
        assert(PageReserved(p));
ffffffffc0201998:	00006697          	auipc	a3,0x6
ffffffffc020199c:	95868693          	addi	a3,a3,-1704 # ffffffffc02072f0 <etext+0xd22>
ffffffffc02019a0:	00005617          	auipc	a2,0x5
ffffffffc02019a4:	5c860613          	addi	a2,a2,1480 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02019a8:	45dd                	li	a1,23
ffffffffc02019aa:	00005517          	auipc	a0,0x5
ffffffffc02019ae:	5d650513          	addi	a0,a0,1494 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02019b2:	a8dfe0ef          	jal	ffffffffc020043e <__panic>
    assert(n > 0);
ffffffffc02019b6:	00006697          	auipc	a3,0x6
ffffffffc02019ba:	90a68693          	addi	a3,a3,-1782 # ffffffffc02072c0 <etext+0xcf2>
ffffffffc02019be:	00005617          	auipc	a2,0x5
ffffffffc02019c2:	5aa60613          	addi	a2,a2,1450 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02019c6:	45d1                	li	a1,20
ffffffffc02019c8:	00005517          	auipc	a0,0x5
ffffffffc02019cc:	5b850513          	addi	a0,a0,1464 # ffffffffc0206f80 <etext+0x9b2>
ffffffffc02019d0:	a6ffe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc02019d4 <slob_free>:
static void slob_free(void *block, int size)
{
	slob_t *cur, *b = (slob_t *)block;
	unsigned long flags;

	if (!block)
ffffffffc02019d4:	cd49                	beqz	a0,ffffffffc0201a6e <slob_free+0x9a>
{
ffffffffc02019d6:	1141                	addi	sp,sp,-16
ffffffffc02019d8:	e022                	sd	s0,0(sp)
ffffffffc02019da:	e406                	sd	ra,8(sp)
ffffffffc02019dc:	842a                	mv	s0,a0
		return;

	if (size)
ffffffffc02019de:	eda1                	bnez	a1,ffffffffc0201a36 <slob_free+0x62>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02019e0:	100027f3          	csrr	a5,sstatus
ffffffffc02019e4:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02019e6:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02019e8:	efb9                	bnez	a5,ffffffffc0201a46 <slob_free+0x72>
		b->units = SLOB_UNITS(size);

	/* Find reinsertion point */
	spin_lock_irqsave(&slob_lock, flags);
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc02019ea:	000b4617          	auipc	a2,0xb4
ffffffffc02019ee:	1f660613          	addi	a2,a2,502 # ffffffffc02b5be0 <slobfree>
ffffffffc02019f2:	621c                	ld	a5,0(a2)
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc02019f4:	6798                	ld	a4,8(a5)
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc02019f6:	0287fa63          	bgeu	a5,s0,ffffffffc0201a2a <slob_free+0x56>
ffffffffc02019fa:	00e46463          	bltu	s0,a4,ffffffffc0201a02 <slob_free+0x2e>
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc02019fe:	02e7ea63          	bltu	a5,a4,ffffffffc0201a32 <slob_free+0x5e>
			break;

	if (b + b->units == cur->next)
ffffffffc0201a02:	400c                	lw	a1,0(s0)
ffffffffc0201a04:	00459693          	slli	a3,a1,0x4
ffffffffc0201a08:	96a2                	add	a3,a3,s0
ffffffffc0201a0a:	04d70d63          	beq	a4,a3,ffffffffc0201a64 <slob_free+0x90>
		b->next = cur->next->next;
	}
	else
		b->next = cur->next;

	if (cur + cur->units == b)
ffffffffc0201a0e:	438c                	lw	a1,0(a5)
ffffffffc0201a10:	e418                	sd	a4,8(s0)
ffffffffc0201a12:	00459693          	slli	a3,a1,0x4
ffffffffc0201a16:	96be                	add	a3,a3,a5
ffffffffc0201a18:	04d40063          	beq	s0,a3,ffffffffc0201a58 <slob_free+0x84>
ffffffffc0201a1c:	e780                	sd	s0,8(a5)
		cur->next = b->next;
	}
	else
		cur->next = b;

	slobfree = cur;
ffffffffc0201a1e:	e21c                	sd	a5,0(a2)
    if (flag)
ffffffffc0201a20:	e51d                	bnez	a0,ffffffffc0201a4e <slob_free+0x7a>

	spin_unlock_irqrestore(&slob_lock, flags);
}
ffffffffc0201a22:	60a2                	ld	ra,8(sp)
ffffffffc0201a24:	6402                	ld	s0,0(sp)
ffffffffc0201a26:	0141                	addi	sp,sp,16
ffffffffc0201a28:	8082                	ret
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc0201a2a:	00e7e463          	bltu	a5,a4,ffffffffc0201a32 <slob_free+0x5e>
ffffffffc0201a2e:	fce46ae3          	bltu	s0,a4,ffffffffc0201a02 <slob_free+0x2e>
        return 1;
ffffffffc0201a32:	87ba                	mv	a5,a4
ffffffffc0201a34:	b7c1                	j	ffffffffc02019f4 <slob_free+0x20>
		b->units = SLOB_UNITS(size);
ffffffffc0201a36:	25bd                	addiw	a1,a1,15
ffffffffc0201a38:	8191                	srli	a1,a1,0x4
ffffffffc0201a3a:	c10c                	sw	a1,0(a0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201a3c:	100027f3          	csrr	a5,sstatus
ffffffffc0201a40:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0201a42:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201a44:	d3dd                	beqz	a5,ffffffffc02019ea <slob_free+0x16>
        intr_disable();
ffffffffc0201a46:	ee1fe0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc0201a4a:	4505                	li	a0,1
ffffffffc0201a4c:	bf79                	j	ffffffffc02019ea <slob_free+0x16>
}
ffffffffc0201a4e:	6402                	ld	s0,0(sp)
ffffffffc0201a50:	60a2                	ld	ra,8(sp)
ffffffffc0201a52:	0141                	addi	sp,sp,16
        intr_enable();
ffffffffc0201a54:	ecdfe06f          	j	ffffffffc0200920 <intr_enable>
		cur->units += b->units;
ffffffffc0201a58:	4014                	lw	a3,0(s0)
		cur->next = b->next;
ffffffffc0201a5a:	843a                	mv	s0,a4
		cur->units += b->units;
ffffffffc0201a5c:	00b6873b          	addw	a4,a3,a1
ffffffffc0201a60:	c398                	sw	a4,0(a5)
		cur->next = b->next;
ffffffffc0201a62:	bf6d                	j	ffffffffc0201a1c <slob_free+0x48>
		b->units += cur->next->units;
ffffffffc0201a64:	4314                	lw	a3,0(a4)
		b->next = cur->next->next;
ffffffffc0201a66:	6718                	ld	a4,8(a4)
		b->units += cur->next->units;
ffffffffc0201a68:	9ead                	addw	a3,a3,a1
ffffffffc0201a6a:	c014                	sw	a3,0(s0)
		b->next = cur->next->next;
ffffffffc0201a6c:	b74d                	j	ffffffffc0201a0e <slob_free+0x3a>
ffffffffc0201a6e:	8082                	ret

ffffffffc0201a70 <__slob_get_free_pages.constprop.0>:
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201a70:	4785                	li	a5,1
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0201a72:	1141                	addi	sp,sp,-16
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201a74:	00a7953b          	sllw	a0,a5,a0
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0201a78:	e406                	sd	ra,8(sp)
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201a7a:	44c000ef          	jal	ffffffffc0201ec6 <alloc_pages>
	if (!page)
ffffffffc0201a7e:	c91d                	beqz	a0,ffffffffc0201ab4 <__slob_get_free_pages.constprop.0+0x44>
    return page - pages + nbase;
ffffffffc0201a80:	000b8797          	auipc	a5,0xb8
ffffffffc0201a84:	6187b783          	ld	a5,1560(a5) # ffffffffc02ba098 <pages>
ffffffffc0201a88:	8d1d                	sub	a0,a0,a5
ffffffffc0201a8a:	8519                	srai	a0,a0,0x6
ffffffffc0201a8c:	00007797          	auipc	a5,0x7
ffffffffc0201a90:	3cc7b783          	ld	a5,972(a5) # ffffffffc0208e58 <nbase>
ffffffffc0201a94:	953e                	add	a0,a0,a5
    return KADDR(page2pa(page));
ffffffffc0201a96:	00c51793          	slli	a5,a0,0xc
ffffffffc0201a9a:	83b1                	srli	a5,a5,0xc
ffffffffc0201a9c:	000b8717          	auipc	a4,0xb8
ffffffffc0201aa0:	5f473703          	ld	a4,1524(a4) # ffffffffc02ba090 <npage>
    return page2ppn(page) << PGSHIFT;
ffffffffc0201aa4:	0532                	slli	a0,a0,0xc
    return KADDR(page2pa(page));
ffffffffc0201aa6:	00e7fa63          	bgeu	a5,a4,ffffffffc0201aba <__slob_get_free_pages.constprop.0+0x4a>
ffffffffc0201aaa:	000b8797          	auipc	a5,0xb8
ffffffffc0201aae:	5de7b783          	ld	a5,1502(a5) # ffffffffc02ba088 <va_pa_offset>
ffffffffc0201ab2:	953e                	add	a0,a0,a5
}
ffffffffc0201ab4:	60a2                	ld	ra,8(sp)
ffffffffc0201ab6:	0141                	addi	sp,sp,16
ffffffffc0201ab8:	8082                	ret
ffffffffc0201aba:	86aa                	mv	a3,a0
ffffffffc0201abc:	00006617          	auipc	a2,0x6
ffffffffc0201ac0:	85c60613          	addi	a2,a2,-1956 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0201ac4:	07400593          	li	a1,116
ffffffffc0201ac8:	00006517          	auipc	a0,0x6
ffffffffc0201acc:	87850513          	addi	a0,a0,-1928 # ffffffffc0207340 <etext+0xd72>
ffffffffc0201ad0:	96ffe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0201ad4 <slob_alloc.constprop.0>:
static void *slob_alloc(size_t size, gfp_t gfp, int align)
ffffffffc0201ad4:	711d                	addi	sp,sp,-96
ffffffffc0201ad6:	fc4e                	sd	s3,56(sp)
ffffffffc0201ad8:	f852                	sd	s4,48(sp)
ffffffffc0201ada:	ec86                	sd	ra,88(sp)
ffffffffc0201adc:	e8a2                	sd	s0,80(sp)
ffffffffc0201ade:	e4a6                	sd	s1,72(sp)
ffffffffc0201ae0:	e0ca                	sd	s2,64(sp)
ffffffffc0201ae2:	f456                	sd	s5,40(sp)
ffffffffc0201ae4:	f05a                	sd	s6,32(sp)
ffffffffc0201ae6:	ec5e                	sd	s7,24(sp)
ffffffffc0201ae8:	e862                	sd	s8,16(sp)
	assert((size + SLOB_UNIT) < PAGE_SIZE ||
ffffffffc0201aea:	01050713          	addi	a4,a0,16
ffffffffc0201aee:	6785                	lui	a5,0x1
static void *slob_alloc(size_t size, gfp_t gfp, int align)
ffffffffc0201af0:	8a2a                	mv	s4,a0
ffffffffc0201af2:	89ae                	mv	s3,a1
	assert((size + SLOB_UNIT) < PAGE_SIZE ||
ffffffffc0201af4:	00f76663          	bltu	a4,a5,ffffffffc0201b00 <slob_alloc.constprop.0+0x2c>
ffffffffc0201af8:	10f51163          	bne	a0,a5,ffffffffc0201bfa <slob_alloc.constprop.0+0x126>
ffffffffc0201afc:	0ea59f63          	bne	a1,a0,ffffffffc0201bfa <slob_alloc.constprop.0+0x126>
	int delta = 0, units = SLOB_UNITS(size);
ffffffffc0201b00:	00fa0913          	addi	s2,s4,15
ffffffffc0201b04:	00495913          	srli	s2,s2,0x4
ffffffffc0201b08:	2901                	sext.w	s2,s2
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201b0a:	100026f3          	csrr	a3,sstatus
ffffffffc0201b0e:	8a89                	andi	a3,a3,2
ffffffffc0201b10:	e2ed                	bnez	a3,ffffffffc0201bf2 <slob_alloc.constprop.0+0x11e>
	prev = slobfree;
ffffffffc0201b12:	000b4c17          	auipc	s8,0xb4
ffffffffc0201b16:	0cec0c13          	addi	s8,s8,206 # ffffffffc02b5be0 <slobfree>
ffffffffc0201b1a:	000c3603          	ld	a2,0(s8)
			aligned = (slob_t *)ALIGN((unsigned long)cur, align);
ffffffffc0201b1e:	6b85                	lui	s7,0x1
	int delta = 0, units = SLOB_UNITS(size);
ffffffffc0201b20:	4401                	li	s0,0
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201b22:	6608                	ld	a0,8(a2)
	slob_t *prev, *cur, *aligned = 0;
ffffffffc0201b24:	4481                	li	s1,0
			aligned = (slob_t *)ALIGN((unsigned long)cur, align);
ffffffffc0201b26:	fffb8b13          	addi	s6,s7,-1 # fff <_binary_obj___user_softint_out_size-0x83c9>
ffffffffc0201b2a:	7afd                	lui	s5,0xfffff
		if (align)
ffffffffc0201b2c:	00098a63          	beqz	s3,ffffffffc0201b40 <slob_alloc.constprop.0+0x6c>
			aligned = (slob_t *)ALIGN((unsigned long)cur, align);
ffffffffc0201b30:	016504b3          	add	s1,a0,s6
ffffffffc0201b34:	0154f4b3          	and	s1,s1,s5
			delta = aligned - cur;
ffffffffc0201b38:	40a48433          	sub	s0,s1,a0
ffffffffc0201b3c:	8411                	srai	s0,s0,0x4
ffffffffc0201b3e:	2401                	sext.w	s0,s0
		if (cur->units >= units + delta)
ffffffffc0201b40:	411c                	lw	a5,0(a0)
ffffffffc0201b42:	0089073b          	addw	a4,s2,s0
ffffffffc0201b46:	04e7d663          	bge	a5,a4,ffffffffc0201b92 <slob_alloc.constprop.0+0xbe>
		if (cur == slobfree)
ffffffffc0201b4a:	000c3783          	ld	a5,0(s8)
ffffffffc0201b4e:	00f50563          	beq	a0,a5,ffffffffc0201b58 <slob_alloc.constprop.0+0x84>
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201b52:	862a                	mv	a2,a0
ffffffffc0201b54:	6508                	ld	a0,8(a0)
		if (align)
ffffffffc0201b56:	bfd9                	j	ffffffffc0201b2c <slob_alloc.constprop.0+0x58>
    if (flag)
ffffffffc0201b58:	e28d                	bnez	a3,ffffffffc0201b7a <slob_alloc.constprop.0+0xa6>
			if (size == PAGE_SIZE) /* trying to shrink arena? */
ffffffffc0201b5a:	037a0463          	beq	s4,s7,ffffffffc0201b82 <slob_alloc.constprop.0+0xae>
			cur = (slob_t *)__slob_get_free_page(gfp);
ffffffffc0201b5e:	4501                	li	a0,0
ffffffffc0201b60:	f11ff0ef          	jal	ffffffffc0201a70 <__slob_get_free_pages.constprop.0>
			if (!cur)
ffffffffc0201b64:	cd19                	beqz	a0,ffffffffc0201b82 <slob_alloc.constprop.0+0xae>
			slob_free(cur, PAGE_SIZE);
ffffffffc0201b66:	6585                	lui	a1,0x1
ffffffffc0201b68:	e6dff0ef          	jal	ffffffffc02019d4 <slob_free>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201b6c:	100026f3          	csrr	a3,sstatus
ffffffffc0201b70:	8a89                	andi	a3,a3,2
ffffffffc0201b72:	ea91                	bnez	a3,ffffffffc0201b86 <slob_alloc.constprop.0+0xb2>
			cur = slobfree;
ffffffffc0201b74:	000c3503          	ld	a0,0(s8)
ffffffffc0201b78:	bfe9                	j	ffffffffc0201b52 <slob_alloc.constprop.0+0x7e>
        intr_enable();
ffffffffc0201b7a:	da7fe0ef          	jal	ffffffffc0200920 <intr_enable>
			if (size == PAGE_SIZE) /* trying to shrink arena? */
ffffffffc0201b7e:	ff7a10e3          	bne	s4,s7,ffffffffc0201b5e <slob_alloc.constprop.0+0x8a>
				return 0;
ffffffffc0201b82:	4501                	li	a0,0
ffffffffc0201b84:	a089                	j	ffffffffc0201bc6 <slob_alloc.constprop.0+0xf2>
        intr_disable();
ffffffffc0201b86:	da1fe0ef          	jal	ffffffffc0200926 <intr_disable>
			cur = slobfree;
ffffffffc0201b8a:	000c3503          	ld	a0,0(s8)
        return 1;
ffffffffc0201b8e:	4685                	li	a3,1
ffffffffc0201b90:	b7c9                	j	ffffffffc0201b52 <slob_alloc.constprop.0+0x7e>
			if (delta)
ffffffffc0201b92:	c811                	beqz	s0,ffffffffc0201ba6 <slob_alloc.constprop.0+0xd2>
				aligned->next = cur->next;
ffffffffc0201b94:	6518                	ld	a4,8(a0)
				aligned->units = cur->units - delta;
ffffffffc0201b96:	9f81                	subw	a5,a5,s0
ffffffffc0201b98:	c09c                	sw	a5,0(s1)
				aligned->next = cur->next;
ffffffffc0201b9a:	e498                	sd	a4,8(s1)
				cur->units = delta;
ffffffffc0201b9c:	c100                	sw	s0,0(a0)
			if (cur->units == units)	/* exact fit? */
ffffffffc0201b9e:	409c                	lw	a5,0(s1)
				prev = cur;
ffffffffc0201ba0:	862a                	mv	a2,a0
				cur->next = aligned;
ffffffffc0201ba2:	e504                	sd	s1,8(a0)
				cur = aligned;
ffffffffc0201ba4:	8526                	mv	a0,s1
			if (cur->units == units)	/* exact fit? */
ffffffffc0201ba6:	02f90c63          	beq	s2,a5,ffffffffc0201bde <slob_alloc.constprop.0+0x10a>
				prev->next = cur + units;
ffffffffc0201baa:	00491713          	slli	a4,s2,0x4
ffffffffc0201bae:	972a                	add	a4,a4,a0
ffffffffc0201bb0:	e618                	sd	a4,8(a2)
				prev->next->next = cur->next;
ffffffffc0201bb2:	650c                	ld	a1,8(a0)
				prev->next->units = cur->units - units;
ffffffffc0201bb4:	412787bb          	subw	a5,a5,s2
ffffffffc0201bb8:	c31c                	sw	a5,0(a4)
				prev->next->next = cur->next;
ffffffffc0201bba:	e70c                	sd	a1,8(a4)
				cur->units = units;
ffffffffc0201bbc:	01252023          	sw	s2,0(a0)
			slobfree = prev;
ffffffffc0201bc0:	00cc3023          	sd	a2,0(s8)
    if (flag)
ffffffffc0201bc4:	e295                	bnez	a3,ffffffffc0201be8 <slob_alloc.constprop.0+0x114>
}
ffffffffc0201bc6:	60e6                	ld	ra,88(sp)
ffffffffc0201bc8:	6446                	ld	s0,80(sp)
ffffffffc0201bca:	64a6                	ld	s1,72(sp)
ffffffffc0201bcc:	6906                	ld	s2,64(sp)
ffffffffc0201bce:	79e2                	ld	s3,56(sp)
ffffffffc0201bd0:	7a42                	ld	s4,48(sp)
ffffffffc0201bd2:	7aa2                	ld	s5,40(sp)
ffffffffc0201bd4:	7b02                	ld	s6,32(sp)
ffffffffc0201bd6:	6be2                	ld	s7,24(sp)
ffffffffc0201bd8:	6c42                	ld	s8,16(sp)
ffffffffc0201bda:	6125                	addi	sp,sp,96
ffffffffc0201bdc:	8082                	ret
				prev->next = cur->next; /* unlink */
ffffffffc0201bde:	651c                	ld	a5,8(a0)
			slobfree = prev;
ffffffffc0201be0:	00cc3023          	sd	a2,0(s8)
				prev->next = cur->next; /* unlink */
ffffffffc0201be4:	e61c                	sd	a5,8(a2)
ffffffffc0201be6:	d2e5                	beqz	a3,ffffffffc0201bc6 <slob_alloc.constprop.0+0xf2>
ffffffffc0201be8:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc0201bea:	d37fe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0201bee:	6522                	ld	a0,8(sp)
ffffffffc0201bf0:	bfd9                	j	ffffffffc0201bc6 <slob_alloc.constprop.0+0xf2>
        intr_disable();
ffffffffc0201bf2:	d35fe0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc0201bf6:	4685                	li	a3,1
ffffffffc0201bf8:	bf29                	j	ffffffffc0201b12 <slob_alloc.constprop.0+0x3e>
	assert((size + SLOB_UNIT) < PAGE_SIZE ||
ffffffffc0201bfa:	00005697          	auipc	a3,0x5
ffffffffc0201bfe:	75668693          	addi	a3,a3,1878 # ffffffffc0207350 <etext+0xd82>
ffffffffc0201c02:	00005617          	auipc	a2,0x5
ffffffffc0201c06:	36660613          	addi	a2,a2,870 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0201c0a:	06300593          	li	a1,99
ffffffffc0201c0e:	00005517          	auipc	a0,0x5
ffffffffc0201c12:	79250513          	addi	a0,a0,1938 # ffffffffc02073a0 <etext+0xdd2>
ffffffffc0201c16:	829fe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0201c1a <slob_trim>:
	return __kmalloc(size, 0);
}

// Return whole free pages without growing the SLOB arena.
static void slob_trim(void)
{
ffffffffc0201c1a:	7179                	addi	sp,sp,-48
ffffffffc0201c1c:	f022                	sd	s0,32(sp)
ffffffffc0201c1e:	ec26                	sd	s1,24(sp)
ffffffffc0201c20:	e84a                	sd	s2,16(sp)
ffffffffc0201c22:	e44e                	sd	s3,8(sp)
ffffffffc0201c24:	e052                	sd	s4,0(sp)
ffffffffc0201c26:	f406                	sd	ra,40(sp)
    return pa2page(PADDR(kva));
ffffffffc0201c28:	c0200437          	lui	s0,0xc0200
ffffffffc0201c2c:	000b8a17          	auipc	s4,0xb8
ffffffffc0201c30:	45ca0a13          	addi	s4,s4,1116 # ffffffffc02ba088 <va_pa_offset>
    if (PPN(pa) >= npage)
ffffffffc0201c34:	000b8997          	auipc	s3,0xb8
ffffffffc0201c38:	45c98993          	addi	s3,s3,1116 # ffffffffc02ba090 <npage>
    return &pages[PPN(pa) - nbase];
ffffffffc0201c3c:	000b8917          	auipc	s2,0xb8
ffffffffc0201c40:	45c90913          	addi	s2,s2,1116 # ffffffffc02ba098 <pages>
ffffffffc0201c44:	00007497          	auipc	s1,0x7
ffffffffc0201c48:	21448493          	addi	s1,s1,532 # ffffffffc0208e58 <nbase>
	void *page;

	while ((page = slob_alloc(PAGE_SIZE, 0, PAGE_SIZE)) != NULL) {
ffffffffc0201c4c:	a02d                	j	ffffffffc0201c76 <slob_trim+0x5c>
    return pa2page(PADDR(kva));
ffffffffc0201c4e:	04856163          	bltu	a0,s0,ffffffffc0201c90 <slob_trim+0x76>
ffffffffc0201c52:	000a3703          	ld	a4,0(s4)
    if (PPN(pa) >= npage)
ffffffffc0201c56:	0009b783          	ld	a5,0(s3)
    return pa2page(PADDR(kva));
ffffffffc0201c5a:	8d19                	sub	a0,a0,a4
    if (PPN(pa) >= npage)
ffffffffc0201c5c:	00c55693          	srli	a3,a0,0xc
ffffffffc0201c60:	04f6f563          	bgeu	a3,a5,ffffffffc0201caa <slob_trim+0x90>
    return &pages[PPN(pa) - nbase];
ffffffffc0201c64:	609c                	ld	a5,0(s1)
ffffffffc0201c66:	00093503          	ld	a0,0(s2)
	free_pages(kva2page((void *)kva), 1 << order);
ffffffffc0201c6a:	4585                	li	a1,1
ffffffffc0201c6c:	8e9d                	sub	a3,a3,a5
ffffffffc0201c6e:	069a                	slli	a3,a3,0x6
ffffffffc0201c70:	9536                	add	a0,a0,a3
ffffffffc0201c72:	292000ef          	jal	ffffffffc0201f04 <free_pages>
	while ((page = slob_alloc(PAGE_SIZE, 0, PAGE_SIZE)) != NULL) {
ffffffffc0201c76:	6585                	lui	a1,0x1
ffffffffc0201c78:	6505                	lui	a0,0x1
ffffffffc0201c7a:	e5bff0ef          	jal	ffffffffc0201ad4 <slob_alloc.constprop.0>
ffffffffc0201c7e:	f961                	bnez	a0,ffffffffc0201c4e <slob_trim+0x34>
		__slob_free_pages((unsigned long)page, 0);
	}
}
ffffffffc0201c80:	70a2                	ld	ra,40(sp)
ffffffffc0201c82:	7402                	ld	s0,32(sp)
ffffffffc0201c84:	64e2                	ld	s1,24(sp)
ffffffffc0201c86:	6942                	ld	s2,16(sp)
ffffffffc0201c88:	69a2                	ld	s3,8(sp)
ffffffffc0201c8a:	6a02                	ld	s4,0(sp)
ffffffffc0201c8c:	6145                	addi	sp,sp,48
ffffffffc0201c8e:	8082                	ret
    return pa2page(PADDR(kva));
ffffffffc0201c90:	86aa                	mv	a3,a0
ffffffffc0201c92:	00005617          	auipc	a2,0x5
ffffffffc0201c96:	72660613          	addi	a2,a2,1830 # ffffffffc02073b8 <etext+0xdea>
ffffffffc0201c9a:	07a00593          	li	a1,122
ffffffffc0201c9e:	00005517          	auipc	a0,0x5
ffffffffc0201ca2:	6a250513          	addi	a0,a0,1698 # ffffffffc0207340 <etext+0xd72>
ffffffffc0201ca6:	f98fe0ef          	jal	ffffffffc020043e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0201caa:	00005617          	auipc	a2,0x5
ffffffffc0201cae:	73660613          	addi	a2,a2,1846 # ffffffffc02073e0 <etext+0xe12>
ffffffffc0201cb2:	06c00593          	li	a1,108
ffffffffc0201cb6:	00005517          	auipc	a0,0x5
ffffffffc0201cba:	68a50513          	addi	a0,a0,1674 # ffffffffc0207340 <etext+0xd72>
ffffffffc0201cbe:	f80fe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0201cc2 <kmalloc_init>:
{
ffffffffc0201cc2:	1141                	addi	sp,sp,-16
	cprintf("use SLOB allocator\n");
ffffffffc0201cc4:	00005517          	auipc	a0,0x5
ffffffffc0201cc8:	73c50513          	addi	a0,a0,1852 # ffffffffc0207400 <etext+0xe32>
{
ffffffffc0201ccc:	e406                	sd	ra,8(sp)
	cprintf("use SLOB allocator\n");
ffffffffc0201cce:	ccafe0ef          	jal	ffffffffc0200198 <cprintf>
}
ffffffffc0201cd2:	60a2                	ld	ra,8(sp)
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0201cd4:	00005517          	auipc	a0,0x5
ffffffffc0201cd8:	74450513          	addi	a0,a0,1860 # ffffffffc0207418 <etext+0xe4a>
}
ffffffffc0201cdc:	0141                	addi	sp,sp,16
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0201cde:	cbafe06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0201ce2 <kmalloc>:
{
ffffffffc0201ce2:	1101                	addi	sp,sp,-32
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201ce4:	6785                	lui	a5,0x1
{
ffffffffc0201ce6:	e822                	sd	s0,16(sp)
ffffffffc0201ce8:	ec06                	sd	ra,24(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201cea:	17bd                	addi	a5,a5,-17 # fef <_binary_obj___user_softint_out_size-0x83d9>
{
ffffffffc0201cec:	842a                	mv	s0,a0
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201cee:	04a7fb63          	bgeu	a5,a0,ffffffffc0201d44 <kmalloc+0x62>
	bb = slob_alloc(sizeof(bigblock_t), gfp, 0);
ffffffffc0201cf2:	4581                	li	a1,0
ffffffffc0201cf4:	4561                	li	a0,24
ffffffffc0201cf6:	e426                	sd	s1,8(sp)
ffffffffc0201cf8:	dddff0ef          	jal	ffffffffc0201ad4 <slob_alloc.constprop.0>
ffffffffc0201cfc:	84aa                	mv	s1,a0
	if (!bb)
ffffffffc0201cfe:	c551                	beqz	a0,ffffffffc0201d8a <kmalloc+0xa8>
ffffffffc0201d00:	e04a                	sd	s2,0(sp)
	bb->order = find_order(size);
ffffffffc0201d02:	0004079b          	sext.w	a5,s0
ffffffffc0201d06:	6905                	lui	s2,0x1
	int order = 0;
ffffffffc0201d08:	4501                	li	a0,0
	for (; size > 4096; size >>= 1)
ffffffffc0201d0a:	00f95763          	bge	s2,a5,ffffffffc0201d18 <kmalloc+0x36>
ffffffffc0201d0e:	6705                	lui	a4,0x1
ffffffffc0201d10:	8785                	srai	a5,a5,0x1
		order++;
ffffffffc0201d12:	2505                	addiw	a0,a0,1
	for (; size > 4096; size >>= 1)
ffffffffc0201d14:	fef74ee3          	blt	a4,a5,ffffffffc0201d10 <kmalloc+0x2e>
	bb->order = find_order(size);
ffffffffc0201d18:	c088                	sw	a0,0(s1)
	bb->pages = (void *)__slob_get_free_pages(gfp, bb->order);
ffffffffc0201d1a:	d57ff0ef          	jal	ffffffffc0201a70 <__slob_get_free_pages.constprop.0>
ffffffffc0201d1e:	e488                	sd	a0,8(s1)
	if (bb->pages)
ffffffffc0201d20:	cd29                	beqz	a0,ffffffffc0201d7a <kmalloc+0x98>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201d22:	100027f3          	csrr	a5,sstatus
ffffffffc0201d26:	8b89                	andi	a5,a5,2
ffffffffc0201d28:	e79d                	bnez	a5,ffffffffc0201d56 <kmalloc+0x74>
		bb->next = bigblocks;
ffffffffc0201d2a:	000b8797          	auipc	a5,0xb8
ffffffffc0201d2e:	33e78793          	addi	a5,a5,830 # ffffffffc02ba068 <bigblocks>
ffffffffc0201d32:	6398                	ld	a4,0(a5)
ffffffffc0201d34:	6902                	ld	s2,0(sp)
		bigblocks = bb;
ffffffffc0201d36:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0201d38:	e898                	sd	a4,16(s1)
    if (flag)
ffffffffc0201d3a:	64a2                	ld	s1,8(sp)
}
ffffffffc0201d3c:	60e2                	ld	ra,24(sp)
ffffffffc0201d3e:	6442                	ld	s0,16(sp)
ffffffffc0201d40:	6105                	addi	sp,sp,32
ffffffffc0201d42:	8082                	ret
		m = slob_alloc(size + SLOB_UNIT, gfp, 0);
ffffffffc0201d44:	4581                	li	a1,0
ffffffffc0201d46:	0541                	addi	a0,a0,16
ffffffffc0201d48:	d8dff0ef          	jal	ffffffffc0201ad4 <slob_alloc.constprop.0>
ffffffffc0201d4c:	87aa                	mv	a5,a0
		return m ? (void *)(m + 1) : 0;
ffffffffc0201d4e:	0541                	addi	a0,a0,16
ffffffffc0201d50:	f7f5                	bnez	a5,ffffffffc0201d3c <kmalloc+0x5a>
		return 0;
ffffffffc0201d52:	4501                	li	a0,0
	return __kmalloc(size, 0);
ffffffffc0201d54:	b7e5                	j	ffffffffc0201d3c <kmalloc+0x5a>
        intr_disable();
ffffffffc0201d56:	bd1fe0ef          	jal	ffffffffc0200926 <intr_disable>
		bb->next = bigblocks;
ffffffffc0201d5a:	000b8797          	auipc	a5,0xb8
ffffffffc0201d5e:	30e78793          	addi	a5,a5,782 # ffffffffc02ba068 <bigblocks>
ffffffffc0201d62:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0201d64:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0201d66:	e898                	sd	a4,16(s1)
        intr_enable();
ffffffffc0201d68:	bb9fe0ef          	jal	ffffffffc0200920 <intr_enable>
}
ffffffffc0201d6c:	60e2                	ld	ra,24(sp)
ffffffffc0201d6e:	6442                	ld	s0,16(sp)
		return bb->pages;
ffffffffc0201d70:	6488                	ld	a0,8(s1)
ffffffffc0201d72:	6902                	ld	s2,0(sp)
ffffffffc0201d74:	64a2                	ld	s1,8(sp)
}
ffffffffc0201d76:	6105                	addi	sp,sp,32
ffffffffc0201d78:	8082                	ret
	slob_free(bb, sizeof(bigblock_t));
ffffffffc0201d7a:	8526                	mv	a0,s1
ffffffffc0201d7c:	45e1                	li	a1,24
ffffffffc0201d7e:	c57ff0ef          	jal	ffffffffc02019d4 <slob_free>
		return 0;
ffffffffc0201d82:	4501                	li	a0,0
	slob_free(bb, sizeof(bigblock_t));
ffffffffc0201d84:	64a2                	ld	s1,8(sp)
ffffffffc0201d86:	6902                	ld	s2,0(sp)
ffffffffc0201d88:	bf55                	j	ffffffffc0201d3c <kmalloc+0x5a>
ffffffffc0201d8a:	64a2                	ld	s1,8(sp)
		return 0;
ffffffffc0201d8c:	4501                	li	a0,0
ffffffffc0201d8e:	b77d                	j	ffffffffc0201d3c <kmalloc+0x5a>

ffffffffc0201d90 <kfree>:
void kfree(void *block)
{
	bigblock_t *bb, **last = &bigblocks;
	unsigned long flags;

	if (!block)
ffffffffc0201d90:	c569                	beqz	a0,ffffffffc0201e5a <kfree+0xca>
{
ffffffffc0201d92:	1101                	addi	sp,sp,-32
ffffffffc0201d94:	e822                	sd	s0,16(sp)
ffffffffc0201d96:	ec06                	sd	ra,24(sp)
		return;

	if (!((unsigned long)block & (PAGE_SIZE - 1)))
ffffffffc0201d98:	03451793          	slli	a5,a0,0x34
ffffffffc0201d9c:	842a                	mv	s0,a0
ffffffffc0201d9e:	e7d9                	bnez	a5,ffffffffc0201e2c <kfree+0x9c>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201da0:	100027f3          	csrr	a5,sstatus
ffffffffc0201da4:	8b89                	andi	a5,a5,2
ffffffffc0201da6:	efc1                	bnez	a5,ffffffffc0201e3e <kfree+0xae>
	{
		/* might be on the big block list */
		spin_lock_irqsave(&block_lock, flags);
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201da8:	000b8797          	auipc	a5,0xb8
ffffffffc0201dac:	2c07b783          	ld	a5,704(a5) # ffffffffc02ba068 <bigblocks>
    return 0;
ffffffffc0201db0:	4601                	li	a2,0
ffffffffc0201db2:	cfad                	beqz	a5,ffffffffc0201e2c <kfree+0x9c>
ffffffffc0201db4:	e426                	sd	s1,8(sp)
	bigblock_t *bb, **last = &bigblocks;
ffffffffc0201db6:	000b8697          	auipc	a3,0xb8
ffffffffc0201dba:	2b268693          	addi	a3,a3,690 # ffffffffc02ba068 <bigblocks>
ffffffffc0201dbe:	a021                	j	ffffffffc0201dc6 <kfree+0x36>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201dc0:	01048693          	addi	a3,s1,16
ffffffffc0201dc4:	c3b5                	beqz	a5,ffffffffc0201e28 <kfree+0x98>
		{
			if (bb->pages == block)
ffffffffc0201dc6:	6798                	ld	a4,8(a5)
ffffffffc0201dc8:	84be                	mv	s1,a5
			{
				*last = bb->next;
ffffffffc0201dca:	6b9c                	ld	a5,16(a5)
			if (bb->pages == block)
ffffffffc0201dcc:	fe871ae3          	bne	a4,s0,ffffffffc0201dc0 <kfree+0x30>
				*last = bb->next;
ffffffffc0201dd0:	e29c                	sd	a5,0(a3)
    if (flag)
ffffffffc0201dd2:	e249                	bnez	a2,ffffffffc0201e54 <kfree+0xc4>
    return pa2page(PADDR(kva));
ffffffffc0201dd4:	c02007b7          	lui	a5,0xc0200
				spin_unlock_irqrestore(&block_lock, flags);
				__slob_free_pages((unsigned long)block, bb->order);
ffffffffc0201dd8:	4098                	lw	a4,0(s1)
ffffffffc0201dda:	08f46d63          	bltu	s0,a5,ffffffffc0201e74 <kfree+0xe4>
ffffffffc0201dde:	000b8797          	auipc	a5,0xb8
ffffffffc0201de2:	2aa7b783          	ld	a5,682(a5) # ffffffffc02ba088 <va_pa_offset>
ffffffffc0201de6:	8c1d                	sub	s0,s0,a5
    if (PPN(pa) >= npage)
ffffffffc0201de8:	8031                	srli	s0,s0,0xc
ffffffffc0201dea:	000b8797          	auipc	a5,0xb8
ffffffffc0201dee:	2a67b783          	ld	a5,678(a5) # ffffffffc02ba090 <npage>
ffffffffc0201df2:	06f47563          	bgeu	s0,a5,ffffffffc0201e5c <kfree+0xcc>
    return &pages[PPN(pa) - nbase];
ffffffffc0201df6:	00007797          	auipc	a5,0x7
ffffffffc0201dfa:	0627b783          	ld	a5,98(a5) # ffffffffc0208e58 <nbase>
ffffffffc0201dfe:	8c1d                	sub	s0,s0,a5
ffffffffc0201e00:	041a                	slli	s0,s0,0x6
	free_pages(kva2page((void *)kva), 1 << order);
ffffffffc0201e02:	000b8517          	auipc	a0,0xb8
ffffffffc0201e06:	29653503          	ld	a0,662(a0) # ffffffffc02ba098 <pages>
ffffffffc0201e0a:	4585                	li	a1,1
ffffffffc0201e0c:	00e595bb          	sllw	a1,a1,a4
ffffffffc0201e10:	9522                	add	a0,a0,s0
ffffffffc0201e12:	0f2000ef          	jal	ffffffffc0201f04 <free_pages>
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0201e16:	8526                	mv	a0,s1
ffffffffc0201e18:	45e1                	li	a1,24
ffffffffc0201e1a:	bbbff0ef          	jal	ffffffffc02019d4 <slob_free>
	}

	slob_free((slob_t *)block - 1, 0);
	slob_trim();
	return;
}
ffffffffc0201e1e:	6442                	ld	s0,16(sp)
				slob_trim();
ffffffffc0201e20:	64a2                	ld	s1,8(sp)
}
ffffffffc0201e22:	60e2                	ld	ra,24(sp)
ffffffffc0201e24:	6105                	addi	sp,sp,32
	slob_trim();
ffffffffc0201e26:	bbd5                	j	ffffffffc0201c1a <slob_trim>
ffffffffc0201e28:	64a2                	ld	s1,8(sp)
ffffffffc0201e2a:	e215                	bnez	a2,ffffffffc0201e4e <kfree+0xbe>
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201e2c:	ff040513          	addi	a0,s0,-16 # ffffffffc01ffff0 <_binary_obj___user_matrix_out_size+0xffffffffc01f4780>
ffffffffc0201e30:	4581                	li	a1,0
ffffffffc0201e32:	ba3ff0ef          	jal	ffffffffc02019d4 <slob_free>
}
ffffffffc0201e36:	6442                	ld	s0,16(sp)
ffffffffc0201e38:	60e2                	ld	ra,24(sp)
ffffffffc0201e3a:	6105                	addi	sp,sp,32
	slob_trim();
ffffffffc0201e3c:	bbf9                	j	ffffffffc0201c1a <slob_trim>
        intr_disable();
ffffffffc0201e3e:	ae9fe0ef          	jal	ffffffffc0200926 <intr_disable>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201e42:	000b8797          	auipc	a5,0xb8
ffffffffc0201e46:	2267b783          	ld	a5,550(a5) # ffffffffc02ba068 <bigblocks>
        return 1;
ffffffffc0201e4a:	4605                	li	a2,1
ffffffffc0201e4c:	f7a5                	bnez	a5,ffffffffc0201db4 <kfree+0x24>
        intr_enable();
ffffffffc0201e4e:	ad3fe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0201e52:	bfe9                	j	ffffffffc0201e2c <kfree+0x9c>
ffffffffc0201e54:	acdfe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0201e58:	bfb5                	j	ffffffffc0201dd4 <kfree+0x44>
ffffffffc0201e5a:	8082                	ret
        panic("pa2page called with invalid pa");
ffffffffc0201e5c:	00005617          	auipc	a2,0x5
ffffffffc0201e60:	58460613          	addi	a2,a2,1412 # ffffffffc02073e0 <etext+0xe12>
ffffffffc0201e64:	06c00593          	li	a1,108
ffffffffc0201e68:	00005517          	auipc	a0,0x5
ffffffffc0201e6c:	4d850513          	addi	a0,a0,1240 # ffffffffc0207340 <etext+0xd72>
ffffffffc0201e70:	dcefe0ef          	jal	ffffffffc020043e <__panic>
    return pa2page(PADDR(kva));
ffffffffc0201e74:	86a2                	mv	a3,s0
ffffffffc0201e76:	00005617          	auipc	a2,0x5
ffffffffc0201e7a:	54260613          	addi	a2,a2,1346 # ffffffffc02073b8 <etext+0xdea>
ffffffffc0201e7e:	07a00593          	li	a1,122
ffffffffc0201e82:	00005517          	auipc	a0,0x5
ffffffffc0201e86:	4be50513          	addi	a0,a0,1214 # ffffffffc0207340 <etext+0xd72>
ffffffffc0201e8a:	db4fe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0201e8e <pa2page.part.0>:
    }

    // 当前框架的 nbase 和启动映射均以 DRAM_BASE 为起点
    if (mem_base != DRAM_BASE) {
        panic("page_init: memory base does not match the boot layout");
    }
ffffffffc0201e8e:	1141                	addi	sp,sp,-16

    uint64_t mem_end = mem_base + mem_size;
    cprintf("physical memory: [0x%016lx, 0x%016lx), %lu bytes\n",
            (unsigned long)mem_base, (unsigned long)mem_end,
ffffffffc0201e90:	00005617          	auipc	a2,0x5
ffffffffc0201e94:	55060613          	addi	a2,a2,1360 # ffffffffc02073e0 <etext+0xe12>
ffffffffc0201e98:	06c00593          	li	a1,108
ffffffffc0201e9c:	00005517          	auipc	a0,0x5
ffffffffc0201ea0:	4a450513          	addi	a0,a0,1188 # ffffffffc0207340 <etext+0xd72>
    }
ffffffffc0201ea4:	e406                	sd	ra,8(sp)
            (unsigned long)mem_base, (unsigned long)mem_end,
ffffffffc0201ea6:	d98fe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0201eaa <pte2page.part.0>:
        panic("page_init: no manageable memory for the kernel");
    }

    // npage 是物理页号的排他上界
    npage = PPN(maxpa);

ffffffffc0201eaa:	1141                	addi	sp,sp,-16
    uintptr_t kernel_end = (uintptr_t)end;
    if (kernel_end < KERNBASE || kernel_end > KERNTOP) {
        panic("page_init: kernel end is outside the mapped memory");
    }
ffffffffc0201eac:	00005617          	auipc	a2,0x5
ffffffffc0201eb0:	58c60613          	addi	a2,a2,1420 # ffffffffc0207438 <etext+0xe6a>
ffffffffc0201eb4:	08200593          	li	a1,130
ffffffffc0201eb8:	00005517          	auipc	a0,0x5
ffffffffc0201ebc:	48850513          	addi	a0,a0,1160 # ffffffffc0207340 <etext+0xd72>

ffffffffc0201ec0:	e406                	sd	ra,8(sp)
    }
ffffffffc0201ec2:	d7cfe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0201ec6 <alloc_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201ec6:	100027f3          	csrr	a5,sstatus
ffffffffc0201eca:	8b89                	andi	a5,a5,2
ffffffffc0201ecc:	e799                	bnez	a5,ffffffffc0201eda <alloc_pages+0x14>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201ece:	000b8797          	auipc	a5,0xb8
ffffffffc0201ed2:	1a27b783          	ld	a5,418(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0201ed6:	6f9c                	ld	a5,24(a5)
ffffffffc0201ed8:	8782                	jr	a5
{
ffffffffc0201eda:	1141                	addi	sp,sp,-16
ffffffffc0201edc:	e406                	sd	ra,8(sp)
ffffffffc0201ede:	e022                	sd	s0,0(sp)
ffffffffc0201ee0:	842a                	mv	s0,a0
        intr_disable();
ffffffffc0201ee2:	a45fe0ef          	jal	ffffffffc0200926 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201ee6:	000b8797          	auipc	a5,0xb8
ffffffffc0201eea:	18a7b783          	ld	a5,394(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0201eee:	6f9c                	ld	a5,24(a5)
ffffffffc0201ef0:	8522                	mv	a0,s0
ffffffffc0201ef2:	9782                	jalr	a5
ffffffffc0201ef4:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201ef6:	a2bfe0ef          	jal	ffffffffc0200920 <intr_enable>
}
ffffffffc0201efa:	60a2                	ld	ra,8(sp)
ffffffffc0201efc:	8522                	mv	a0,s0
ffffffffc0201efe:	6402                	ld	s0,0(sp)
ffffffffc0201f00:	0141                	addi	sp,sp,16
ffffffffc0201f02:	8082                	ret

ffffffffc0201f04 <free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201f04:	100027f3          	csrr	a5,sstatus
ffffffffc0201f08:	8b89                	andi	a5,a5,2
ffffffffc0201f0a:	e799                	bnez	a5,ffffffffc0201f18 <free_pages+0x14>
        pmm_manager->free_pages(base, n);
ffffffffc0201f0c:	000b8797          	auipc	a5,0xb8
ffffffffc0201f10:	1647b783          	ld	a5,356(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0201f14:	739c                	ld	a5,32(a5)
ffffffffc0201f16:	8782                	jr	a5
{
ffffffffc0201f18:	1101                	addi	sp,sp,-32
ffffffffc0201f1a:	ec06                	sd	ra,24(sp)
ffffffffc0201f1c:	e822                	sd	s0,16(sp)
ffffffffc0201f1e:	e426                	sd	s1,8(sp)
ffffffffc0201f20:	842a                	mv	s0,a0
ffffffffc0201f22:	84ae                	mv	s1,a1
        intr_disable();
ffffffffc0201f24:	a03fe0ef          	jal	ffffffffc0200926 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0201f28:	000b8797          	auipc	a5,0xb8
ffffffffc0201f2c:	1487b783          	ld	a5,328(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0201f30:	739c                	ld	a5,32(a5)
ffffffffc0201f32:	85a6                	mv	a1,s1
ffffffffc0201f34:	8522                	mv	a0,s0
ffffffffc0201f36:	9782                	jalr	a5
}
ffffffffc0201f38:	6442                	ld	s0,16(sp)
ffffffffc0201f3a:	60e2                	ld	ra,24(sp)
ffffffffc0201f3c:	64a2                	ld	s1,8(sp)
ffffffffc0201f3e:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc0201f40:	9e1fe06f          	j	ffffffffc0200920 <intr_enable>

ffffffffc0201f44 <nr_free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201f44:	100027f3          	csrr	a5,sstatus
ffffffffc0201f48:	8b89                	andi	a5,a5,2
ffffffffc0201f4a:	e799                	bnez	a5,ffffffffc0201f58 <nr_free_pages+0x14>
        ret = pmm_manager->nr_free_pages();
ffffffffc0201f4c:	000b8797          	auipc	a5,0xb8
ffffffffc0201f50:	1247b783          	ld	a5,292(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0201f54:	779c                	ld	a5,40(a5)
ffffffffc0201f56:	8782                	jr	a5
{
ffffffffc0201f58:	1141                	addi	sp,sp,-16
ffffffffc0201f5a:	e406                	sd	ra,8(sp)
ffffffffc0201f5c:	e022                	sd	s0,0(sp)
        intr_disable();
ffffffffc0201f5e:	9c9fe0ef          	jal	ffffffffc0200926 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0201f62:	000b8797          	auipc	a5,0xb8
ffffffffc0201f66:	10e7b783          	ld	a5,270(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0201f6a:	779c                	ld	a5,40(a5)
ffffffffc0201f6c:	9782                	jalr	a5
ffffffffc0201f6e:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201f70:	9b1fe0ef          	jal	ffffffffc0200920 <intr_enable>
}
ffffffffc0201f74:	60a2                	ld	ra,8(sp)
ffffffffc0201f76:	8522                	mv	a0,s0
ffffffffc0201f78:	6402                	ld	s0,0(sp)
ffffffffc0201f7a:	0141                	addi	sp,sp,16
ffffffffc0201f7c:	8082                	ret

ffffffffc0201f7e <get_pte>:
//  la:     the linear address need to map
//  create: a logical value to decide if alloc a page for PT
// return vaule: the kernel virtual address of this pte
pte_t *get_pte(pde_t *pgdir, uintptr_t la, bool create)
{
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201f7e:	01e5d793          	srli	a5,a1,0x1e
ffffffffc0201f82:	1ff7f793          	andi	a5,a5,511
{
ffffffffc0201f86:	7139                	addi	sp,sp,-64
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201f88:	078e                	slli	a5,a5,0x3
{
ffffffffc0201f8a:	f426                	sd	s1,40(sp)
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201f8c:	00f504b3          	add	s1,a0,a5
    if (!(*pdep1 & PTE_V))
ffffffffc0201f90:	6094                	ld	a3,0(s1)
{
ffffffffc0201f92:	f04a                	sd	s2,32(sp)
ffffffffc0201f94:	ec4e                	sd	s3,24(sp)
ffffffffc0201f96:	e852                	sd	s4,16(sp)
ffffffffc0201f98:	fc06                	sd	ra,56(sp)
ffffffffc0201f9a:	f822                	sd	s0,48(sp)
ffffffffc0201f9c:	e456                	sd	s5,8(sp)
    if (!(*pdep1 & PTE_V))
ffffffffc0201f9e:	0016f793          	andi	a5,a3,1
{
ffffffffc0201fa2:	892e                	mv	s2,a1
ffffffffc0201fa4:	8a32                	mv	s4,a2
ffffffffc0201fa6:	000b8997          	auipc	s3,0xb8
ffffffffc0201faa:	0ea98993          	addi	s3,s3,234 # ffffffffc02ba090 <npage>
    if (!(*pdep1 & PTE_V))
ffffffffc0201fae:	e3c9                	bnez	a5,ffffffffc0202030 <get_pte+0xb2>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201fb0:	14060f63          	beqz	a2,ffffffffc020210e <get_pte+0x190>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201fb4:	100027f3          	csrr	a5,sstatus
ffffffffc0201fb8:	8b89                	andi	a5,a5,2
ffffffffc0201fba:	14079c63          	bnez	a5,ffffffffc0202112 <get_pte+0x194>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201fbe:	000b8797          	auipc	a5,0xb8
ffffffffc0201fc2:	0b27b783          	ld	a5,178(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0201fc6:	6f9c                	ld	a5,24(a5)
ffffffffc0201fc8:	4505                	li	a0,1
ffffffffc0201fca:	9782                	jalr	a5
ffffffffc0201fcc:	842a                	mv	s0,a0
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201fce:	14040063          	beqz	s0,ffffffffc020210e <get_pte+0x190>
    page->ref = val;
ffffffffc0201fd2:	e05a                	sd	s6,0(sp)
    return page - pages + nbase;
ffffffffc0201fd4:	000b8b17          	auipc	s6,0xb8
ffffffffc0201fd8:	0c4b0b13          	addi	s6,s6,196 # ffffffffc02ba098 <pages>
ffffffffc0201fdc:	000b3503          	ld	a0,0(s6)
ffffffffc0201fe0:	00080ab7          	lui	s5,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201fe4:	000b8997          	auipc	s3,0xb8
ffffffffc0201fe8:	0ac98993          	addi	s3,s3,172 # ffffffffc02ba090 <npage>
ffffffffc0201fec:	40a40533          	sub	a0,s0,a0
ffffffffc0201ff0:	8519                	srai	a0,a0,0x6
ffffffffc0201ff2:	9556                	add	a0,a0,s5
ffffffffc0201ff4:	0009b703          	ld	a4,0(s3)
ffffffffc0201ff8:	00c51793          	slli	a5,a0,0xc
    page->ref = val;
ffffffffc0201ffc:	4685                	li	a3,1
ffffffffc0201ffe:	c014                	sw	a3,0(s0)
ffffffffc0202000:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0202002:	0532                	slli	a0,a0,0xc
ffffffffc0202004:	16e7fb63          	bgeu	a5,a4,ffffffffc020217a <get_pte+0x1fc>
ffffffffc0202008:	000b8797          	auipc	a5,0xb8
ffffffffc020200c:	0807b783          	ld	a5,128(a5) # ffffffffc02ba088 <va_pa_offset>
ffffffffc0202010:	953e                	add	a0,a0,a5
ffffffffc0202012:	6605                	lui	a2,0x1
ffffffffc0202014:	4581                	li	a1,0
ffffffffc0202016:	58e040ef          	jal	ffffffffc02065a4 <memset>
    return page - pages + nbase;
ffffffffc020201a:	000b3783          	ld	a5,0(s6)
        *pdep1 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc020201e:	6b02                	ld	s6,0(sp)
ffffffffc0202020:	40f406b3          	sub	a3,s0,a5
ffffffffc0202024:	8699                	srai	a3,a3,0x6
ffffffffc0202026:	96d6                	add	a3,a3,s5
}

// construct PTE from a page and permission bits
static inline pte_t pte_create(uintptr_t ppn, int type)
{
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0202028:	06aa                	slli	a3,a3,0xa
ffffffffc020202a:	0116e693          	ori	a3,a3,17
ffffffffc020202e:	e094                	sd	a3,0(s1)
    }

    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0202030:	77fd                	lui	a5,0xfffff
ffffffffc0202032:	068a                	slli	a3,a3,0x2
ffffffffc0202034:	0009b703          	ld	a4,0(s3)
ffffffffc0202038:	8efd                	and	a3,a3,a5
ffffffffc020203a:	00c6d793          	srli	a5,a3,0xc
ffffffffc020203e:	12e7f163          	bgeu	a5,a4,ffffffffc0202160 <get_pte+0x1e2>
ffffffffc0202042:	000b8a97          	auipc	s5,0xb8
ffffffffc0202046:	046a8a93          	addi	s5,s5,70 # ffffffffc02ba088 <va_pa_offset>
ffffffffc020204a:	000ab603          	ld	a2,0(s5)
ffffffffc020204e:	01595793          	srli	a5,s2,0x15
ffffffffc0202052:	1ff7f793          	andi	a5,a5,511
ffffffffc0202056:	96b2                	add	a3,a3,a2
ffffffffc0202058:	078e                	slli	a5,a5,0x3
ffffffffc020205a:	00f68433          	add	s0,a3,a5
    if (!(*pdep0 & PTE_V))
ffffffffc020205e:	6014                	ld	a3,0(s0)
ffffffffc0202060:	0016f793          	andi	a5,a3,1
ffffffffc0202064:	ebbd                	bnez	a5,ffffffffc02020da <get_pte+0x15c>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0202066:	0a0a0463          	beqz	s4,ffffffffc020210e <get_pte+0x190>
ffffffffc020206a:	100027f3          	csrr	a5,sstatus
ffffffffc020206e:	8b89                	andi	a5,a5,2
ffffffffc0202070:	efd5                	bnez	a5,ffffffffc020212c <get_pte+0x1ae>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202072:	000b8797          	auipc	a5,0xb8
ffffffffc0202076:	ffe7b783          	ld	a5,-2(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc020207a:	6f9c                	ld	a5,24(a5)
ffffffffc020207c:	4505                	li	a0,1
ffffffffc020207e:	9782                	jalr	a5
ffffffffc0202080:	84aa                	mv	s1,a0
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0202082:	c4d1                	beqz	s1,ffffffffc020210e <get_pte+0x190>
    page->ref = val;
ffffffffc0202084:	e05a                	sd	s6,0(sp)
    return page - pages + nbase;
ffffffffc0202086:	000b8b17          	auipc	s6,0xb8
ffffffffc020208a:	012b0b13          	addi	s6,s6,18 # ffffffffc02ba098 <pages>
ffffffffc020208e:	000b3683          	ld	a3,0(s6)
ffffffffc0202092:	00080a37          	lui	s4,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0202096:	0009b703          	ld	a4,0(s3)
ffffffffc020209a:	40d486b3          	sub	a3,s1,a3
ffffffffc020209e:	8699                	srai	a3,a3,0x6
ffffffffc02020a0:	96d2                	add	a3,a3,s4
ffffffffc02020a2:	00c69793          	slli	a5,a3,0xc
    page->ref = val;
ffffffffc02020a6:	4605                	li	a2,1
ffffffffc02020a8:	c090                	sw	a2,0(s1)
ffffffffc02020aa:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc02020ac:	06b2                	slli	a3,a3,0xc
ffffffffc02020ae:	0ee7f363          	bgeu	a5,a4,ffffffffc0202194 <get_pte+0x216>
ffffffffc02020b2:	000ab503          	ld	a0,0(s5)
ffffffffc02020b6:	6605                	lui	a2,0x1
ffffffffc02020b8:	4581                	li	a1,0
ffffffffc02020ba:	9536                	add	a0,a0,a3
ffffffffc02020bc:	4e8040ef          	jal	ffffffffc02065a4 <memset>
    return page - pages + nbase;
ffffffffc02020c0:	000b3783          	ld	a5,0(s6)
        *pdep0 = pte_create(page2ppn(page), PTE_U | PTE_V);
    }
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc02020c4:	6b02                	ld	s6,0(sp)
ffffffffc02020c6:	40f486b3          	sub	a3,s1,a5
ffffffffc02020ca:	8699                	srai	a3,a3,0x6
ffffffffc02020cc:	96d2                	add	a3,a3,s4
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc02020ce:	06aa                	slli	a3,a3,0xa
ffffffffc02020d0:	0116e693          	ori	a3,a3,17
        *pdep0 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc02020d4:	e014                	sd	a3,0(s0)
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc02020d6:	0009b703          	ld	a4,0(s3)
ffffffffc02020da:	77fd                	lui	a5,0xfffff
ffffffffc02020dc:	068a                	slli	a3,a3,0x2
ffffffffc02020de:	8efd                	and	a3,a3,a5
ffffffffc02020e0:	00c6d793          	srli	a5,a3,0xc
ffffffffc02020e4:	06e7f163          	bgeu	a5,a4,ffffffffc0202146 <get_pte+0x1c8>
ffffffffc02020e8:	000ab783          	ld	a5,0(s5)
ffffffffc02020ec:	00c95913          	srli	s2,s2,0xc
ffffffffc02020f0:	1ff97913          	andi	s2,s2,511
ffffffffc02020f4:	96be                	add	a3,a3,a5
ffffffffc02020f6:	090e                	slli	s2,s2,0x3
ffffffffc02020f8:	01268533          	add	a0,a3,s2
}
ffffffffc02020fc:	70e2                	ld	ra,56(sp)
ffffffffc02020fe:	7442                	ld	s0,48(sp)
ffffffffc0202100:	74a2                	ld	s1,40(sp)
ffffffffc0202102:	7902                	ld	s2,32(sp)
ffffffffc0202104:	69e2                	ld	s3,24(sp)
ffffffffc0202106:	6a42                	ld	s4,16(sp)
ffffffffc0202108:	6aa2                	ld	s5,8(sp)
ffffffffc020210a:	6121                	addi	sp,sp,64
ffffffffc020210c:	8082                	ret
            return NULL;
ffffffffc020210e:	4501                	li	a0,0
ffffffffc0202110:	b7f5                	j	ffffffffc02020fc <get_pte+0x17e>
        intr_disable();
ffffffffc0202112:	815fe0ef          	jal	ffffffffc0200926 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202116:	000b8797          	auipc	a5,0xb8
ffffffffc020211a:	f5a7b783          	ld	a5,-166(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc020211e:	6f9c                	ld	a5,24(a5)
ffffffffc0202120:	4505                	li	a0,1
ffffffffc0202122:	9782                	jalr	a5
ffffffffc0202124:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202126:	ffafe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc020212a:	b555                	j	ffffffffc0201fce <get_pte+0x50>
        intr_disable();
ffffffffc020212c:	ffafe0ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc0202130:	000b8797          	auipc	a5,0xb8
ffffffffc0202134:	f407b783          	ld	a5,-192(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0202138:	6f9c                	ld	a5,24(a5)
ffffffffc020213a:	4505                	li	a0,1
ffffffffc020213c:	9782                	jalr	a5
ffffffffc020213e:	84aa                	mv	s1,a0
        intr_enable();
ffffffffc0202140:	fe0fe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202144:	bf3d                	j	ffffffffc0202082 <get_pte+0x104>
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc0202146:	00005617          	auipc	a2,0x5
ffffffffc020214a:	1d260613          	addi	a2,a2,466 # ffffffffc0207318 <etext+0xd4a>
ffffffffc020214e:	11c00593          	li	a1,284
ffffffffc0202152:	00005517          	auipc	a0,0x5
ffffffffc0202156:	30e50513          	addi	a0,a0,782 # ffffffffc0207460 <etext+0xe92>
ffffffffc020215a:	e05a                	sd	s6,0(sp)
ffffffffc020215c:	ae2fe0ef          	jal	ffffffffc020043e <__panic>
    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0202160:	00005617          	auipc	a2,0x5
ffffffffc0202164:	1b860613          	addi	a2,a2,440 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0202168:	10f00593          	li	a1,271
ffffffffc020216c:	00005517          	auipc	a0,0x5
ffffffffc0202170:	2f450513          	addi	a0,a0,756 # ffffffffc0207460 <etext+0xe92>
ffffffffc0202174:	e05a                	sd	s6,0(sp)
ffffffffc0202176:	ac8fe0ef          	jal	ffffffffc020043e <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc020217a:	86aa                	mv	a3,a0
ffffffffc020217c:	00005617          	auipc	a2,0x5
ffffffffc0202180:	19c60613          	addi	a2,a2,412 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0202184:	10b00593          	li	a1,267
ffffffffc0202188:	00005517          	auipc	a0,0x5
ffffffffc020218c:	2d850513          	addi	a0,a0,728 # ffffffffc0207460 <etext+0xe92>
ffffffffc0202190:	aaefe0ef          	jal	ffffffffc020043e <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0202194:	00005617          	auipc	a2,0x5
ffffffffc0202198:	18460613          	addi	a2,a2,388 # ffffffffc0207318 <etext+0xd4a>
ffffffffc020219c:	11900593          	li	a1,281
ffffffffc02021a0:	00005517          	auipc	a0,0x5
ffffffffc02021a4:	2c050513          	addi	a0,a0,704 # ffffffffc0207460 <etext+0xe92>
ffffffffc02021a8:	a96fe0ef          	jal	ffffffffc020043e <__panic>

ffffffffc02021ac <get_page>:

// get_page - get related Page struct for linear address la using PDT pgdir
struct Page *get_page(pde_t *pgdir, uintptr_t la, pte_t **ptep_store)
{
ffffffffc02021ac:	1141                	addi	sp,sp,-16
ffffffffc02021ae:	e022                	sd	s0,0(sp)
ffffffffc02021b0:	8432                	mv	s0,a2
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc02021b2:	4601                	li	a2,0
{
ffffffffc02021b4:	e406                	sd	ra,8(sp)
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc02021b6:	dc9ff0ef          	jal	ffffffffc0201f7e <get_pte>
    if (ptep_store != NULL)
ffffffffc02021ba:	c011                	beqz	s0,ffffffffc02021be <get_page+0x12>
    {
        *ptep_store = ptep;
ffffffffc02021bc:	e008                	sd	a0,0(s0)
    }
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc02021be:	c511                	beqz	a0,ffffffffc02021ca <get_page+0x1e>
ffffffffc02021c0:	611c                	ld	a5,0(a0)
    {
        return pte2page(*ptep);
    }
    return NULL;
ffffffffc02021c2:	4501                	li	a0,0
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc02021c4:	0017f713          	andi	a4,a5,1
ffffffffc02021c8:	e709                	bnez	a4,ffffffffc02021d2 <get_page+0x26>
}
ffffffffc02021ca:	60a2                	ld	ra,8(sp)
ffffffffc02021cc:	6402                	ld	s0,0(sp)
ffffffffc02021ce:	0141                	addi	sp,sp,16
ffffffffc02021d0:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc02021d2:	078a                	slli	a5,a5,0x2
ffffffffc02021d4:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02021d6:	000b8717          	auipc	a4,0xb8
ffffffffc02021da:	eba73703          	ld	a4,-326(a4) # ffffffffc02ba090 <npage>
ffffffffc02021de:	00e7ff63          	bgeu	a5,a4,ffffffffc02021fc <get_page+0x50>
ffffffffc02021e2:	60a2                	ld	ra,8(sp)
ffffffffc02021e4:	6402                	ld	s0,0(sp)
    return &pages[PPN(pa) - nbase];
ffffffffc02021e6:	fff80737          	lui	a4,0xfff80
ffffffffc02021ea:	97ba                	add	a5,a5,a4
ffffffffc02021ec:	000b8517          	auipc	a0,0xb8
ffffffffc02021f0:	eac53503          	ld	a0,-340(a0) # ffffffffc02ba098 <pages>
ffffffffc02021f4:	079a                	slli	a5,a5,0x6
ffffffffc02021f6:	953e                	add	a0,a0,a5
ffffffffc02021f8:	0141                	addi	sp,sp,16
ffffffffc02021fa:	8082                	ret
ffffffffc02021fc:	c93ff0ef          	jal	ffffffffc0201e8e <pa2page.part.0>

ffffffffc0202200 <unmap_range>:
        }
    }
}

void unmap_range(pde_t *pgdir, uintptr_t start, uintptr_t end)
{
ffffffffc0202200:	715d                	addi	sp,sp,-80
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202202:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc0202206:	e486                	sd	ra,72(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202208:	17d2                	slli	a5,a5,0x34
ffffffffc020220a:	e0a2                	sd	s0,64(sp)
ffffffffc020220c:	10079563          	bnez	a5,ffffffffc0202316 <unmap_range+0x116>
    assert(USER_ACCESS(start, end));
ffffffffc0202210:	002007b7          	lui	a5,0x200
ffffffffc0202214:	fc26                	sd	s1,56(sp)
ffffffffc0202216:	842e                	mv	s0,a1
ffffffffc0202218:	12f5e663          	bltu	a1,a5,ffffffffc0202344 <unmap_range+0x144>
ffffffffc020221c:	84b2                	mv	s1,a2
ffffffffc020221e:	12c5f363          	bgeu	a1,a2,ffffffffc0202344 <unmap_range+0x144>
ffffffffc0202222:	4785                	li	a5,1
ffffffffc0202224:	07fe                	slli	a5,a5,0x1f
ffffffffc0202226:	10c7ef63          	bltu	a5,a2,ffffffffc0202344 <unmap_range+0x144>
ffffffffc020222a:	f84a                	sd	s2,48(sp)
ffffffffc020222c:	f44e                	sd	s3,40(sp)
ffffffffc020222e:	f052                	sd	s4,32(sp)
ffffffffc0202230:	ec56                	sd	s5,24(sp)
ffffffffc0202232:	e85a                	sd	s6,16(sp)
ffffffffc0202234:	892a                	mv	s2,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202236:	100027f3          	csrr	a5,sstatus
ffffffffc020223a:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc020223c:	4b01                	li	s6,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020223e:	ebcd                	bnez	a5,ffffffffc02022f0 <unmap_range+0xf0>
        }
        if (*ptep != 0)
        {
            page_remove_pte(pgdir, start, ptep);
        }
        start += PGSIZE;
ffffffffc0202240:	6985                	lui	s3,0x1
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc0202242:	00200ab7          	lui	s5,0x200
ffffffffc0202246:	ffe00a37          	lui	s4,0xffe00
        pte_t *ptep = get_pte(pgdir, start, 0);
ffffffffc020224a:	4601                	li	a2,0
ffffffffc020224c:	85a2                	mv	a1,s0
ffffffffc020224e:	854a                	mv	a0,s2
ffffffffc0202250:	d2fff0ef          	jal	ffffffffc0201f7e <get_pte>
        if (ptep == NULL)
ffffffffc0202254:	c535                	beqz	a0,ffffffffc02022c0 <unmap_range+0xc0>
        if (*ptep != 0)
ffffffffc0202256:	611c                	ld	a5,0(a0)
ffffffffc0202258:	e38d                	bnez	a5,ffffffffc020227a <unmap_range+0x7a>
        start += PGSIZE;
ffffffffc020225a:	944e                	add	s0,s0,s3
    } while (start != 0 && start < end);
ffffffffc020225c:	c019                	beqz	s0,ffffffffc0202262 <unmap_range+0x62>
ffffffffc020225e:	fe9466e3          	bltu	s0,s1,ffffffffc020224a <unmap_range+0x4a>
        intr_enable();
ffffffffc0202262:	6406                	ld	s0,64(sp)
ffffffffc0202264:	74e2                	ld	s1,56(sp)
ffffffffc0202266:	7942                	ld	s2,48(sp)
ffffffffc0202268:	79a2                	ld	s3,40(sp)
ffffffffc020226a:	7a02                	ld	s4,32(sp)
ffffffffc020226c:	6ae2                	ld	s5,24(sp)
    if (flag)
ffffffffc020226e:	040b1d63          	bnez	s6,ffffffffc02022c8 <unmap_range+0xc8>
    local_intr_restore(intr_flag);
}
ffffffffc0202272:	60a6                	ld	ra,72(sp)
ffffffffc0202274:	6b42                	ld	s6,16(sp)
ffffffffc0202276:	6161                	addi	sp,sp,80
ffffffffc0202278:	8082                	ret
    if (*ptep & PTE_V)
ffffffffc020227a:	0017f713          	andi	a4,a5,1
ffffffffc020227e:	df71                	beqz	a4,ffffffffc020225a <unmap_range+0x5a>
    return pa2page(PTE_ADDR(pte));
ffffffffc0202280:	078a                	slli	a5,a5,0x2
ffffffffc0202282:	e45e                	sd	s7,8(sp)
ffffffffc0202284:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202286:	000b8717          	auipc	a4,0xb8
ffffffffc020228a:	e0a73703          	ld	a4,-502(a4) # ffffffffc02ba090 <npage>
ffffffffc020228e:	0ee7f163          	bgeu	a5,a4,ffffffffc0202370 <unmap_range+0x170>
    return &pages[PPN(pa) - nbase];
ffffffffc0202292:	fff80737          	lui	a4,0xfff80
ffffffffc0202296:	97ba                	add	a5,a5,a4
ffffffffc0202298:	000b8b97          	auipc	s7,0xb8
ffffffffc020229c:	e00bbb83          	ld	s7,-512(s7) # ffffffffc02ba098 <pages>
ffffffffc02022a0:	079a                	slli	a5,a5,0x6
ffffffffc02022a2:	9bbe                	add	s7,s7,a5
        *ptep = 0;
ffffffffc02022a4:	00053023          	sd	zero,0(a0)

// invalidate a TLB entry, but only if the page tables being
// edited are the ones currently in use by the processor.
void tlb_invalidate(pde_t *pgdir, uintptr_t la)
{
    asm volatile("sfence.vma %0" : : "r"(la) : "memory");
ffffffffc02022a8:	12040073          	sfence.vma	s0
    page->ref -= 1;
ffffffffc02022ac:	000ba783          	lw	a5,0(s7)
ffffffffc02022b0:	fff7871b          	addiw	a4,a5,-1 # 1fffff <_binary_obj___user_matrix_out_size+0x1f478f>
ffffffffc02022b4:	00eba023          	sw	a4,0(s7)
        if (page_ref(page) == 0)
ffffffffc02022b8:	cf09                	beqz	a4,ffffffffc02022d2 <unmap_range+0xd2>
ffffffffc02022ba:	6ba2                	ld	s7,8(sp)
        start += PGSIZE;
ffffffffc02022bc:	944e                	add	s0,s0,s3
ffffffffc02022be:	bf79                	j	ffffffffc020225c <unmap_range+0x5c>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc02022c0:	9456                	add	s0,s0,s5
ffffffffc02022c2:	01447433          	and	s0,s0,s4
            continue;
ffffffffc02022c6:	bf59                	j	ffffffffc020225c <unmap_range+0x5c>
        intr_enable();
ffffffffc02022c8:	6b42                	ld	s6,16(sp)
}
ffffffffc02022ca:	60a6                	ld	ra,72(sp)
ffffffffc02022cc:	6161                	addi	sp,sp,80
ffffffffc02022ce:	e52fe06f          	j	ffffffffc0200920 <intr_enable>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02022d2:	100027f3          	csrr	a5,sstatus
ffffffffc02022d6:	8b89                	andi	a5,a5,2
ffffffffc02022d8:	e385                	bnez	a5,ffffffffc02022f8 <unmap_range+0xf8>
        pmm_manager->free_pages(base, n);
ffffffffc02022da:	000b8797          	auipc	a5,0xb8
ffffffffc02022de:	d967b783          	ld	a5,-618(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc02022e2:	739c                	ld	a5,32(a5)
ffffffffc02022e4:	855e                	mv	a0,s7
ffffffffc02022e6:	4585                	li	a1,1
ffffffffc02022e8:	9782                	jalr	a5
        start += PGSIZE;
ffffffffc02022ea:	944e                	add	s0,s0,s3
ffffffffc02022ec:	6ba2                	ld	s7,8(sp)
ffffffffc02022ee:	b7bd                	j	ffffffffc020225c <unmap_range+0x5c>
        intr_disable();
ffffffffc02022f0:	e36fe0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc02022f4:	4b05                	li	s6,1
ffffffffc02022f6:	b7a9                	j	ffffffffc0202240 <unmap_range+0x40>
        intr_disable();
ffffffffc02022f8:	e2efe0ef          	jal	ffffffffc0200926 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc02022fc:	000b8797          	auipc	a5,0xb8
ffffffffc0202300:	d747b783          	ld	a5,-652(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0202304:	739c                	ld	a5,32(a5)
ffffffffc0202306:	855e                	mv	a0,s7
ffffffffc0202308:	4585                	li	a1,1
ffffffffc020230a:	9782                	jalr	a5
        start += PGSIZE;
ffffffffc020230c:	944e                	add	s0,s0,s3
        intr_enable();
ffffffffc020230e:	e12fe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202312:	6ba2                	ld	s7,8(sp)
ffffffffc0202314:	b7a1                	j	ffffffffc020225c <unmap_range+0x5c>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202316:	00005697          	auipc	a3,0x5
ffffffffc020231a:	15a68693          	addi	a3,a3,346 # ffffffffc0207470 <etext+0xea2>
ffffffffc020231e:	00005617          	auipc	a2,0x5
ffffffffc0202322:	c4a60613          	addi	a2,a2,-950 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0202326:	14300593          	li	a1,323
ffffffffc020232a:	00005517          	auipc	a0,0x5
ffffffffc020232e:	13650513          	addi	a0,a0,310 # ffffffffc0207460 <etext+0xe92>
ffffffffc0202332:	fc26                	sd	s1,56(sp)
ffffffffc0202334:	f84a                	sd	s2,48(sp)
ffffffffc0202336:	f44e                	sd	s3,40(sp)
ffffffffc0202338:	f052                	sd	s4,32(sp)
ffffffffc020233a:	ec56                	sd	s5,24(sp)
ffffffffc020233c:	e85a                	sd	s6,16(sp)
ffffffffc020233e:	e45e                	sd	s7,8(sp)
ffffffffc0202340:	8fefe0ef          	jal	ffffffffc020043e <__panic>
    assert(USER_ACCESS(start, end));
ffffffffc0202344:	00005697          	auipc	a3,0x5
ffffffffc0202348:	15c68693          	addi	a3,a3,348 # ffffffffc02074a0 <etext+0xed2>
ffffffffc020234c:	00005617          	auipc	a2,0x5
ffffffffc0202350:	c1c60613          	addi	a2,a2,-996 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0202354:	14400593          	li	a1,324
ffffffffc0202358:	00005517          	auipc	a0,0x5
ffffffffc020235c:	10850513          	addi	a0,a0,264 # ffffffffc0207460 <etext+0xe92>
ffffffffc0202360:	f84a                	sd	s2,48(sp)
ffffffffc0202362:	f44e                	sd	s3,40(sp)
ffffffffc0202364:	f052                	sd	s4,32(sp)
ffffffffc0202366:	ec56                	sd	s5,24(sp)
ffffffffc0202368:	e85a                	sd	s6,16(sp)
ffffffffc020236a:	e45e                	sd	s7,8(sp)
ffffffffc020236c:	8d2fe0ef          	jal	ffffffffc020043e <__panic>
ffffffffc0202370:	b1fff0ef          	jal	ffffffffc0201e8e <pa2page.part.0>

ffffffffc0202374 <exit_range>:
{
ffffffffc0202374:	7175                	addi	sp,sp,-144
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202376:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc020237a:	e506                	sd	ra,136(sp)
ffffffffc020237c:	e122                	sd	s0,128(sp)
ffffffffc020237e:	fca6                	sd	s1,120(sp)
ffffffffc0202380:	f8ca                	sd	s2,112(sp)
ffffffffc0202382:	f4ce                	sd	s3,104(sp)
ffffffffc0202384:	f0d2                	sd	s4,96(sp)
ffffffffc0202386:	ecd6                	sd	s5,88(sp)
ffffffffc0202388:	e8da                	sd	s6,80(sp)
ffffffffc020238a:	e4de                	sd	s7,72(sp)
ffffffffc020238c:	e0e2                	sd	s8,64(sp)
ffffffffc020238e:	fc66                	sd	s9,56(sp)
ffffffffc0202390:	f86a                	sd	s10,48(sp)
ffffffffc0202392:	f46e                	sd	s11,40(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202394:	17d2                	slli	a5,a5,0x34
ffffffffc0202396:	24079863          	bnez	a5,ffffffffc02025e6 <exit_range+0x272>
    assert(USER_ACCESS(start, end));
ffffffffc020239a:	002007b7          	lui	a5,0x200
ffffffffc020239e:	892e                	mv	s2,a1
ffffffffc02023a0:	26f5e363          	bltu	a1,a5,ffffffffc0202606 <exit_range+0x292>
ffffffffc02023a4:	8ab2                	mv	s5,a2
ffffffffc02023a6:	26c5f063          	bgeu	a1,a2,ffffffffc0202606 <exit_range+0x292>
ffffffffc02023aa:	4785                	li	a5,1
ffffffffc02023ac:	07fe                	slli	a5,a5,0x1f
ffffffffc02023ae:	24c7ec63          	bltu	a5,a2,ffffffffc0202606 <exit_range+0x292>
ffffffffc02023b2:	8baa                	mv	s7,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02023b4:	100027f3          	csrr	a5,sstatus
ffffffffc02023b8:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02023ba:	4401                	li	s0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02023bc:	1e079463          	bnez	a5,ffffffffc02025a4 <exit_range+0x230>
    d1start = ROUNDDOWN(start, PDSIZE);
ffffffffc02023c0:	c0000a37          	lui	s4,0xc0000
    d0start = ROUNDDOWN(start, PTSIZE);
ffffffffc02023c4:	ffe007b7          	lui	a5,0xffe00
    d1start = ROUNDDOWN(start, PDSIZE);
ffffffffc02023c8:	01497a33          	and	s4,s2,s4
    if (PPN(pa) >= npage)
ffffffffc02023cc:	000b8c97          	auipc	s9,0xb8
ffffffffc02023d0:	cc4c8c93          	addi	s9,s9,-828 # ffffffffc02ba090 <npage>
    d0start = ROUNDDOWN(start, PTSIZE);
ffffffffc02023d4:	00f97933          	and	s2,s2,a5
    return &pages[PPN(pa) - nbase];
ffffffffc02023d8:	fff80db7          	lui	s11,0xfff80
    return KADDR(page2pa(page));
ffffffffc02023dc:	000b8d17          	auipc	s10,0xb8
ffffffffc02023e0:	cacd0d13          	addi	s10,s10,-852 # ffffffffc02ba088 <va_pa_offset>
                d0start += PTSIZE;
ffffffffc02023e4:	00200b37          	lui	s6,0x200
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc02023e8:	40000c37          	lui	s8,0x40000
ffffffffc02023ec:	a819                	j	ffffffffc0202402 <exit_range+0x8e>
        d1start += PDSIZE;
ffffffffc02023ee:	018a07b3          	add	a5,s4,s8
    } while (d1start != 0 && d1start < end);
ffffffffc02023f2:	14078263          	beqz	a5,ffffffffc0202536 <exit_range+0x1c2>
        d1start += PDSIZE;
ffffffffc02023f6:	40000a37          	lui	s4,0x40000
        d0start = d1start;
ffffffffc02023fa:	40000937          	lui	s2,0x40000
    } while (d1start != 0 && d1start < end);
ffffffffc02023fe:	1357fc63          	bgeu	a5,s5,ffffffffc0202536 <exit_range+0x1c2>
        pde1 = pgdir[PDX1(d1start)];
ffffffffc0202402:	01ea5993          	srli	s3,s4,0x1e
ffffffffc0202406:	1ff9f993          	andi	s3,s3,511
ffffffffc020240a:	098e                	slli	s3,s3,0x3
ffffffffc020240c:	99de                	add	s3,s3,s7
ffffffffc020240e:	0009b603          	ld	a2,0(s3) # 1000 <_binary_obj___user_softint_out_size-0x83c8>
        if (pde1 & PTE_V)
ffffffffc0202412:	00167793          	andi	a5,a2,1
ffffffffc0202416:	dfe1                	beqz	a5,ffffffffc02023ee <exit_range+0x7a>
    if (PPN(pa) >= npage)
ffffffffc0202418:	000cb703          	ld	a4,0(s9)
    return pa2page(PDE_ADDR(pde));
ffffffffc020241c:	060a                	slli	a2,a2,0x2
ffffffffc020241e:	8231                	srli	a2,a2,0xc
    if (PPN(pa) >= npage)
ffffffffc0202420:	1ae67463          	bgeu	a2,a4,ffffffffc02025c8 <exit_range+0x254>
    return &pages[PPN(pa) - nbase];
ffffffffc0202424:	01b60833          	add	a6,a2,s11
    return page - pages + nbase;
ffffffffc0202428:	000807b7          	lui	a5,0x80
ffffffffc020242c:	97c2                	add	a5,a5,a6
    return page2ppn(page) << PGSHIFT;
ffffffffc020242e:	00c79493          	slli	s1,a5,0xc
    return &pages[PPN(pa) - nbase];
ffffffffc0202432:	081a                	slli	a6,a6,0x6
    return KADDR(page2pa(page));
ffffffffc0202434:	18e7fc63          	bgeu	a5,a4,ffffffffc02025cc <exit_range+0x258>
ffffffffc0202438:	000d3783          	ld	a5,0(s10)
    return page - pages + nbase;
ffffffffc020243c:	00080337          	lui	t1,0x80
ffffffffc0202440:	6885                	lui	a7,0x1
    return KADDR(page2pa(page));
ffffffffc0202442:	94be                	add	s1,s1,a5
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc0202444:	018a0e33          	add	t3,s4,s8
ffffffffc0202448:	a801                	j	ffffffffc0202458 <exit_range+0xe4>
                d0start += PTSIZE;
ffffffffc020244a:	995a                	add	s2,s2,s6
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc020244c:	0a090063          	beqz	s2,ffffffffc02024ec <exit_range+0x178>
ffffffffc0202450:	09c97e63          	bgeu	s2,t3,ffffffffc02024ec <exit_range+0x178>
ffffffffc0202454:	09597c63          	bgeu	s2,s5,ffffffffc02024ec <exit_range+0x178>
                pde0 = pd0[PDX0(d0start)];
ffffffffc0202458:	01595713          	srli	a4,s2,0x15
ffffffffc020245c:	1ff77713          	andi	a4,a4,511
ffffffffc0202460:	070e                	slli	a4,a4,0x3
ffffffffc0202462:	9726                	add	a4,a4,s1
ffffffffc0202464:	631c                	ld	a5,0(a4)
                if (pde0 & PTE_V)
ffffffffc0202466:	0017f693          	andi	a3,a5,1
ffffffffc020246a:	d2e5                	beqz	a3,ffffffffc020244a <exit_range+0xd6>
    if (PPN(pa) >= npage)
ffffffffc020246c:	000cbe83          	ld	t4,0(s9)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202470:	078a                	slli	a5,a5,0x2
ffffffffc0202472:	00c7d593          	srli	a1,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202476:	15d5f963          	bgeu	a1,t4,ffffffffc02025c8 <exit_range+0x254>
    return &pages[PPN(pa) - nbase];
ffffffffc020247a:	01b586b3          	add	a3,a1,s11
    return page - pages + nbase;
ffffffffc020247e:	006687b3          	add	a5,a3,t1
    return &pages[PPN(pa) - nbase];
ffffffffc0202482:	00669f13          	slli	t5,a3,0x6
    return page2ppn(page) << PGSHIFT;
ffffffffc0202486:	00c79693          	slli	a3,a5,0xc
    return KADDR(page2pa(page));
ffffffffc020248a:	19d7fe63          	bgeu	a5,t4,ffffffffc0202626 <exit_range+0x2b2>
ffffffffc020248e:	000d3783          	ld	a5,0(s10)
ffffffffc0202492:	96be                	add	a3,a3,a5
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc0202494:	01168eb3          	add	t4,a3,a7
                        if (pt[i] & PTE_V)
ffffffffc0202498:	629c                	ld	a5,0(a3)
ffffffffc020249a:	8b85                	andi	a5,a5,1
ffffffffc020249c:	f7dd                	bnez	a5,ffffffffc020244a <exit_range+0xd6>
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc020249e:	06a1                	addi	a3,a3,8
ffffffffc02024a0:	fede9ce3          	bne	t4,a3,ffffffffc0202498 <exit_range+0x124>
                        pd0[PDX0(d0start)] = 0;
ffffffffc02024a4:	00073023          	sd	zero,0(a4) # fffffffffff80000 <end+0x3fcc5f30>
    asm volatile("sfence.vma" ::: "memory");
ffffffffc02024a8:	12000073          	sfence.vma
    if (PPN(pa) >= npage)
ffffffffc02024ac:	000cb783          	ld	a5,0(s9)
ffffffffc02024b0:	10f5fc63          	bgeu	a1,a5,ffffffffc02025c8 <exit_range+0x254>
    return &pages[PPN(pa) - nbase];
ffffffffc02024b4:	000b8517          	auipc	a0,0xb8
ffffffffc02024b8:	be453503          	ld	a0,-1052(a0) # ffffffffc02ba098 <pages>
ffffffffc02024bc:	957a                	add	a0,a0,t5
ffffffffc02024be:	100027f3          	csrr	a5,sstatus
ffffffffc02024c2:	8b89                	andi	a5,a5,2
ffffffffc02024c4:	ebcd                	bnez	a5,ffffffffc0202576 <exit_range+0x202>
        pmm_manager->free_pages(base, n);
ffffffffc02024c6:	000b8797          	auipc	a5,0xb8
ffffffffc02024ca:	baa7b783          	ld	a5,-1110(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc02024ce:	739c                	ld	a5,32(a5)
ffffffffc02024d0:	4585                	li	a1,1
ffffffffc02024d2:	e872                	sd	t3,16(sp)
ffffffffc02024d4:	e432                	sd	a2,8(sp)
ffffffffc02024d6:	e042                	sd	a6,0(sp)
                d0start += PTSIZE;
ffffffffc02024d8:	995a                	add	s2,s2,s6
        pmm_manager->free_pages(base, n);
ffffffffc02024da:	9782                	jalr	a5
    if (flag)
ffffffffc02024dc:	6802                	ld	a6,0(sp)
ffffffffc02024de:	6622                	ld	a2,8(sp)
ffffffffc02024e0:	6e42                	ld	t3,16(sp)
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc02024e2:	00080337          	lui	t1,0x80
ffffffffc02024e6:	6885                	lui	a7,0x1
ffffffffc02024e8:	f60914e3          	bnez	s2,ffffffffc0202450 <exit_range+0xdc>
ffffffffc02024ec:	6705                	lui	a4,0x1
ffffffffc02024ee:	9726                	add	a4,a4,s1
                if (pd0[i] & PTE_V) {
ffffffffc02024f0:	609c                	ld	a5,0(s1)
ffffffffc02024f2:	8b85                	andi	a5,a5,1
ffffffffc02024f4:	ee079de3          	bnez	a5,ffffffffc02023ee <exit_range+0x7a>
            for (int i = 0; i < NPDEENTRY; i++) {
ffffffffc02024f8:	04a1                	addi	s1,s1,8
ffffffffc02024fa:	fee49be3          	bne	s1,a4,ffffffffc02024f0 <exit_range+0x17c>
                pgdir[PDX1(d1start)] = 0;
ffffffffc02024fe:	0009b023          	sd	zero,0(s3)
    asm volatile("sfence.vma" ::: "memory");
ffffffffc0202502:	12000073          	sfence.vma
    if (PPN(pa) >= npage)
ffffffffc0202506:	000cb783          	ld	a5,0(s9)
ffffffffc020250a:	0af67f63          	bgeu	a2,a5,ffffffffc02025c8 <exit_range+0x254>
    return &pages[PPN(pa) - nbase];
ffffffffc020250e:	000b8517          	auipc	a0,0xb8
ffffffffc0202512:	b8a53503          	ld	a0,-1142(a0) # ffffffffc02ba098 <pages>
ffffffffc0202516:	9542                	add	a0,a0,a6
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202518:	100027f3          	csrr	a5,sstatus
ffffffffc020251c:	8b89                	andi	a5,a5,2
ffffffffc020251e:	e7d9                	bnez	a5,ffffffffc02025ac <exit_range+0x238>
        pmm_manager->free_pages(base, n);
ffffffffc0202520:	000b8797          	auipc	a5,0xb8
ffffffffc0202524:	b507b783          	ld	a5,-1200(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0202528:	739c                	ld	a5,32(a5)
ffffffffc020252a:	4585                	li	a1,1
ffffffffc020252c:	9782                	jalr	a5
        d1start += PDSIZE;
ffffffffc020252e:	018a07b3          	add	a5,s4,s8
    } while (d1start != 0 && d1start < end);
ffffffffc0202532:	ec0792e3          	bnez	a5,ffffffffc02023f6 <exit_range+0x82>
    if (flag)
ffffffffc0202536:	e005                	bnez	s0,ffffffffc0202556 <exit_range+0x1e2>
}
ffffffffc0202538:	60aa                	ld	ra,136(sp)
ffffffffc020253a:	640a                	ld	s0,128(sp)
ffffffffc020253c:	74e6                	ld	s1,120(sp)
ffffffffc020253e:	7946                	ld	s2,112(sp)
ffffffffc0202540:	79a6                	ld	s3,104(sp)
ffffffffc0202542:	7a06                	ld	s4,96(sp)
ffffffffc0202544:	6ae6                	ld	s5,88(sp)
ffffffffc0202546:	6b46                	ld	s6,80(sp)
ffffffffc0202548:	6ba6                	ld	s7,72(sp)
ffffffffc020254a:	6c06                	ld	s8,64(sp)
ffffffffc020254c:	7ce2                	ld	s9,56(sp)
ffffffffc020254e:	7d42                	ld	s10,48(sp)
ffffffffc0202550:	7da2                	ld	s11,40(sp)
ffffffffc0202552:	6149                	addi	sp,sp,144
ffffffffc0202554:	8082                	ret
ffffffffc0202556:	640a                	ld	s0,128(sp)
ffffffffc0202558:	60aa                	ld	ra,136(sp)
ffffffffc020255a:	74e6                	ld	s1,120(sp)
ffffffffc020255c:	7946                	ld	s2,112(sp)
ffffffffc020255e:	79a6                	ld	s3,104(sp)
ffffffffc0202560:	7a06                	ld	s4,96(sp)
ffffffffc0202562:	6ae6                	ld	s5,88(sp)
ffffffffc0202564:	6b46                	ld	s6,80(sp)
ffffffffc0202566:	6ba6                	ld	s7,72(sp)
ffffffffc0202568:	6c06                	ld	s8,64(sp)
ffffffffc020256a:	7ce2                	ld	s9,56(sp)
ffffffffc020256c:	7d42                	ld	s10,48(sp)
ffffffffc020256e:	7da2                	ld	s11,40(sp)
ffffffffc0202570:	6149                	addi	sp,sp,144
        intr_enable();
ffffffffc0202572:	baefe06f          	j	ffffffffc0200920 <intr_enable>
        intr_disable();
ffffffffc0202576:	ec72                	sd	t3,24(sp)
ffffffffc0202578:	e832                	sd	a2,16(sp)
ffffffffc020257a:	e042                	sd	a6,0(sp)
ffffffffc020257c:	e42a                	sd	a0,8(sp)
ffffffffc020257e:	ba8fe0ef          	jal	ffffffffc0200926 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202582:	000b8797          	auipc	a5,0xb8
ffffffffc0202586:	aee7b783          	ld	a5,-1298(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc020258a:	739c                	ld	a5,32(a5)
ffffffffc020258c:	6522                	ld	a0,8(sp)
ffffffffc020258e:	4585                	li	a1,1
ffffffffc0202590:	9782                	jalr	a5
        intr_enable();
ffffffffc0202592:	b8efe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202596:	6e62                	ld	t3,24(sp)
ffffffffc0202598:	6642                	ld	a2,16(sp)
ffffffffc020259a:	6802                	ld	a6,0(sp)
ffffffffc020259c:	6885                	lui	a7,0x1
ffffffffc020259e:	00080337          	lui	t1,0x80
ffffffffc02025a2:	b565                	j	ffffffffc020244a <exit_range+0xd6>
        intr_disable();
ffffffffc02025a4:	b82fe0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc02025a8:	4405                	li	s0,1
ffffffffc02025aa:	bd19                	j	ffffffffc02023c0 <exit_range+0x4c>
        intr_disable();
ffffffffc02025ac:	e02a                	sd	a0,0(sp)
ffffffffc02025ae:	b78fe0ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc02025b2:	000b8797          	auipc	a5,0xb8
ffffffffc02025b6:	abe7b783          	ld	a5,-1346(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc02025ba:	739c                	ld	a5,32(a5)
ffffffffc02025bc:	6502                	ld	a0,0(sp)
ffffffffc02025be:	4585                	li	a1,1
ffffffffc02025c0:	9782                	jalr	a5
        intr_enable();
ffffffffc02025c2:	b5efe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc02025c6:	b525                	j	ffffffffc02023ee <exit_range+0x7a>
ffffffffc02025c8:	8c7ff0ef          	jal	ffffffffc0201e8e <pa2page.part.0>
    return KADDR(page2pa(page));
ffffffffc02025cc:	86a6                	mv	a3,s1
ffffffffc02025ce:	00005617          	auipc	a2,0x5
ffffffffc02025d2:	d4a60613          	addi	a2,a2,-694 # ffffffffc0207318 <etext+0xd4a>
ffffffffc02025d6:	07400593          	li	a1,116
ffffffffc02025da:	00005517          	auipc	a0,0x5
ffffffffc02025de:	d6650513          	addi	a0,a0,-666 # ffffffffc0207340 <etext+0xd72>
ffffffffc02025e2:	e5dfd0ef          	jal	ffffffffc020043e <__panic>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02025e6:	00005697          	auipc	a3,0x5
ffffffffc02025ea:	e8a68693          	addi	a3,a3,-374 # ffffffffc0207470 <etext+0xea2>
ffffffffc02025ee:	00005617          	auipc	a2,0x5
ffffffffc02025f2:	97a60613          	addi	a2,a2,-1670 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02025f6:	15b00593          	li	a1,347
ffffffffc02025fa:	00005517          	auipc	a0,0x5
ffffffffc02025fe:	e6650513          	addi	a0,a0,-410 # ffffffffc0207460 <etext+0xe92>
ffffffffc0202602:	e3dfd0ef          	jal	ffffffffc020043e <__panic>
    assert(USER_ACCESS(start, end));
ffffffffc0202606:	00005697          	auipc	a3,0x5
ffffffffc020260a:	e9a68693          	addi	a3,a3,-358 # ffffffffc02074a0 <etext+0xed2>
ffffffffc020260e:	00005617          	auipc	a2,0x5
ffffffffc0202612:	95a60613          	addi	a2,a2,-1702 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0202616:	15c00593          	li	a1,348
ffffffffc020261a:	00005517          	auipc	a0,0x5
ffffffffc020261e:	e4650513          	addi	a0,a0,-442 # ffffffffc0207460 <etext+0xe92>
ffffffffc0202622:	e1dfd0ef          	jal	ffffffffc020043e <__panic>
ffffffffc0202626:	00005617          	auipc	a2,0x5
ffffffffc020262a:	cf260613          	addi	a2,a2,-782 # ffffffffc0207318 <etext+0xd4a>
ffffffffc020262e:	07400593          	li	a1,116
ffffffffc0202632:	00005517          	auipc	a0,0x5
ffffffffc0202636:	d0e50513          	addi	a0,a0,-754 # ffffffffc0207340 <etext+0xd72>
ffffffffc020263a:	e05fd0ef          	jal	ffffffffc020043e <__panic>

ffffffffc020263e <page_remove>:
{
ffffffffc020263e:	1101                	addi	sp,sp,-32
ffffffffc0202640:	e426                	sd	s1,8(sp)
ffffffffc0202642:	ec06                	sd	ra,24(sp)
ffffffffc0202644:	84ae                	mv	s1,a1
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202646:	100027f3          	csrr	a5,sstatus
ffffffffc020264a:	8b89                	andi	a5,a5,2
ffffffffc020264c:	ef89                	bnez	a5,ffffffffc0202666 <page_remove+0x28>
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc020264e:	4601                	li	a2,0
ffffffffc0202650:	92fff0ef          	jal	ffffffffc0201f7e <get_pte>
    if (ptep != NULL) {
ffffffffc0202654:	c509                	beqz	a0,ffffffffc020265e <page_remove+0x20>
    if (*ptep & PTE_V)
ffffffffc0202656:	611c                	ld	a5,0(a0)
ffffffffc0202658:	0017f713          	andi	a4,a5,1
ffffffffc020265c:	eb0d                	bnez	a4,ffffffffc020268e <page_remove+0x50>
}
ffffffffc020265e:	60e2                	ld	ra,24(sp)
ffffffffc0202660:	64a2                	ld	s1,8(sp)
ffffffffc0202662:	6105                	addi	sp,sp,32
ffffffffc0202664:	8082                	ret
ffffffffc0202666:	e822                	sd	s0,16(sp)
ffffffffc0202668:	842a                	mv	s0,a0
        intr_disable();
ffffffffc020266a:	abcfe0ef          	jal	ffffffffc0200926 <intr_disable>
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc020266e:	4601                	li	a2,0
ffffffffc0202670:	85a6                	mv	a1,s1
ffffffffc0202672:	8522                	mv	a0,s0
ffffffffc0202674:	90bff0ef          	jal	ffffffffc0201f7e <get_pte>
    if (ptep != NULL) {
ffffffffc0202678:	c509                	beqz	a0,ffffffffc0202682 <page_remove+0x44>
    if (*ptep & PTE_V)
ffffffffc020267a:	611c                	ld	a5,0(a0)
ffffffffc020267c:	0017f713          	andi	a4,a5,1
ffffffffc0202680:	eb35                	bnez	a4,ffffffffc02026f4 <page_remove+0xb6>
        intr_enable();
ffffffffc0202682:	6442                	ld	s0,16(sp)
}
ffffffffc0202684:	60e2                	ld	ra,24(sp)
ffffffffc0202686:	64a2                	ld	s1,8(sp)
ffffffffc0202688:	6105                	addi	sp,sp,32
ffffffffc020268a:	a96fe06f          	j	ffffffffc0200920 <intr_enable>
ffffffffc020268e:	e04a                	sd	s2,0(sp)
ffffffffc0202690:	e822                	sd	s0,16(sp)
    return 0;
ffffffffc0202692:	4901                	li	s2,0
    return pa2page(PTE_ADDR(pte));
ffffffffc0202694:	078a                	slli	a5,a5,0x2
ffffffffc0202696:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202698:	000b8717          	auipc	a4,0xb8
ffffffffc020269c:	9f873703          	ld	a4,-1544(a4) # ffffffffc02ba090 <npage>
ffffffffc02026a0:	06e7fd63          	bgeu	a5,a4,ffffffffc020271a <page_remove+0xdc>
    return &pages[PPN(pa) - nbase];
ffffffffc02026a4:	fff80737          	lui	a4,0xfff80
ffffffffc02026a8:	97ba                	add	a5,a5,a4
ffffffffc02026aa:	000b8417          	auipc	s0,0xb8
ffffffffc02026ae:	9ee43403          	ld	s0,-1554(s0) # ffffffffc02ba098 <pages>
ffffffffc02026b2:	079a                	slli	a5,a5,0x6
ffffffffc02026b4:	943e                	add	s0,s0,a5
        *ptep = 0;
ffffffffc02026b6:	00053023          	sd	zero,0(a0)
    asm volatile("sfence.vma %0" : : "r"(la) : "memory");
ffffffffc02026ba:	12048073          	sfence.vma	s1
    page->ref -= 1;
ffffffffc02026be:	401c                	lw	a5,0(s0)
ffffffffc02026c0:	fff7871b          	addiw	a4,a5,-1
ffffffffc02026c4:	c018                	sw	a4,0(s0)
        if (page_ref(page) == 0)
ffffffffc02026c6:	cb11                	beqz	a4,ffffffffc02026da <page_remove+0x9c>
    if (flag)
ffffffffc02026c8:	04090663          	beqz	s2,ffffffffc0202714 <page_remove+0xd6>
        intr_enable();
ffffffffc02026cc:	6442                	ld	s0,16(sp)
ffffffffc02026ce:	6902                	ld	s2,0(sp)
}
ffffffffc02026d0:	60e2                	ld	ra,24(sp)
ffffffffc02026d2:	64a2                	ld	s1,8(sp)
ffffffffc02026d4:	6105                	addi	sp,sp,32
ffffffffc02026d6:	a4afe06f          	j	ffffffffc0200920 <intr_enable>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02026da:	100027f3          	csrr	a5,sstatus
ffffffffc02026de:	8b89                	andi	a5,a5,2
ffffffffc02026e0:	ef89                	bnez	a5,ffffffffc02026fa <page_remove+0xbc>
        pmm_manager->free_pages(base, n);
ffffffffc02026e2:	000b8797          	auipc	a5,0xb8
ffffffffc02026e6:	98e7b783          	ld	a5,-1650(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc02026ea:	739c                	ld	a5,32(a5)
ffffffffc02026ec:	4585                	li	a1,1
ffffffffc02026ee:	8522                	mv	a0,s0
ffffffffc02026f0:	9782                	jalr	a5
    if (flag)
ffffffffc02026f2:	bfd9                	j	ffffffffc02026c8 <page_remove+0x8a>
ffffffffc02026f4:	e04a                	sd	s2,0(sp)
        return 1;
ffffffffc02026f6:	4905                	li	s2,1
ffffffffc02026f8:	bf71                	j	ffffffffc0202694 <page_remove+0x56>
        intr_disable();
ffffffffc02026fa:	a2cfe0ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc02026fe:	000b8797          	auipc	a5,0xb8
ffffffffc0202702:	9727b783          	ld	a5,-1678(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0202706:	739c                	ld	a5,32(a5)
ffffffffc0202708:	4585                	li	a1,1
ffffffffc020270a:	8522                	mv	a0,s0
ffffffffc020270c:	9782                	jalr	a5
        intr_enable();
ffffffffc020270e:	a12fe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202712:	bf5d                	j	ffffffffc02026c8 <page_remove+0x8a>
ffffffffc0202714:	6442                	ld	s0,16(sp)
ffffffffc0202716:	6902                	ld	s2,0(sp)
ffffffffc0202718:	b799                	j	ffffffffc020265e <page_remove+0x20>
ffffffffc020271a:	f74ff0ef          	jal	ffffffffc0201e8e <pa2page.part.0>

ffffffffc020271e <page_insert>:
{
ffffffffc020271e:	7139                	addi	sp,sp,-64
ffffffffc0202720:	f822                	sd	s0,48(sp)
ffffffffc0202722:	f04a                	sd	s2,32(sp)
ffffffffc0202724:	e852                	sd	s4,16(sp)
ffffffffc0202726:	fc06                	sd	ra,56(sp)
ffffffffc0202728:	ec4e                	sd	s3,24(sp)
ffffffffc020272a:	e456                	sd	s5,8(sp)
ffffffffc020272c:	842e                	mv	s0,a1
ffffffffc020272e:	8a32                	mv	s4,a2
ffffffffc0202730:	8936                	mv	s2,a3
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202732:	100027f3          	csrr	a5,sstatus
ffffffffc0202736:	8b89                	andi	a5,a5,2
ffffffffc0202738:	ebcd                	bnez	a5,ffffffffc02027ea <page_insert+0xcc>
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc020273a:	4605                	li	a2,1
ffffffffc020273c:	85d2                	mv	a1,s4
ffffffffc020273e:	841ff0ef          	jal	ffffffffc0201f7e <get_pte>
ffffffffc0202742:	89aa                	mv	s3,a0
    if (ptep == NULL) {
ffffffffc0202744:	10050663          	beqz	a0,ffffffffc0202850 <page_insert+0x132>
    return 0;
ffffffffc0202748:	4a81                	li	s5,0
    page->ref += 1;
ffffffffc020274a:	4014                	lw	a3,0(s0)
    if (*ptep & PTE_V) {
ffffffffc020274c:	0009b783          	ld	a5,0(s3)
ffffffffc0202750:	0016871b          	addiw	a4,a3,1
ffffffffc0202754:	c018                	sw	a4,0(s0)
ffffffffc0202756:	0017f713          	andi	a4,a5,1
ffffffffc020275a:	e331                	bnez	a4,ffffffffc020279e <page_insert+0x80>
    return &pages[PPN(pa) - nbase];
ffffffffc020275c:	000b8717          	auipc	a4,0xb8
ffffffffc0202760:	93c73703          	ld	a4,-1732(a4) # ffffffffc02ba098 <pages>
    return page - pages + nbase;
ffffffffc0202764:	8c19                	sub	s0,s0,a4
ffffffffc0202766:	40645693          	srai	a3,s0,0x6
ffffffffc020276a:	000807b7          	lui	a5,0x80
ffffffffc020276e:	96be                	add	a3,a3,a5
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0202770:	06aa                	slli	a3,a3,0xa
ffffffffc0202772:	0126e6b3          	or	a3,a3,s2
ffffffffc0202776:	0016e693          	ori	a3,a3,1
    *ptep = pte_create(page2ppn(page), perm);
ffffffffc020277a:	00d9b023          	sd	a3,0(s3)
    asm volatile("sfence.vma %0" : : "r"(la) : "memory");
ffffffffc020277e:	120a0073          	sfence.vma	s4
    if (flag)
ffffffffc0202782:	000a9b63          	bnez	s5,ffffffffc0202798 <page_insert+0x7a>
    return 0;
ffffffffc0202786:	4501                	li	a0,0
}
ffffffffc0202788:	70e2                	ld	ra,56(sp)
ffffffffc020278a:	7442                	ld	s0,48(sp)
ffffffffc020278c:	7902                	ld	s2,32(sp)
ffffffffc020278e:	69e2                	ld	s3,24(sp)
ffffffffc0202790:	6a42                	ld	s4,16(sp)
ffffffffc0202792:	6aa2                	ld	s5,8(sp)
ffffffffc0202794:	6121                	addi	sp,sp,64
ffffffffc0202796:	8082                	ret
        intr_enable();
ffffffffc0202798:	988fe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc020279c:	b7ed                	j	ffffffffc0202786 <page_insert+0x68>
    return pa2page(PTE_ADDR(pte));
ffffffffc020279e:	078a                	slli	a5,a5,0x2
ffffffffc02027a0:	f426                	sd	s1,40(sp)
ffffffffc02027a2:	e05a                	sd	s6,0(sp)
ffffffffc02027a4:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02027a6:	000b8717          	auipc	a4,0xb8
ffffffffc02027aa:	8ea73703          	ld	a4,-1814(a4) # ffffffffc02ba090 <npage>
ffffffffc02027ae:	0ae7f363          	bgeu	a5,a4,ffffffffc0202854 <page_insert+0x136>
    return &pages[PPN(pa) - nbase];
ffffffffc02027b2:	000b8b17          	auipc	s6,0xb8
ffffffffc02027b6:	8e6b0b13          	addi	s6,s6,-1818 # ffffffffc02ba098 <pages>
ffffffffc02027ba:	000b3703          	ld	a4,0(s6)
ffffffffc02027be:	fff80637          	lui	a2,0xfff80
ffffffffc02027c2:	00c784b3          	add	s1,a5,a2
ffffffffc02027c6:	049a                	slli	s1,s1,0x6
ffffffffc02027c8:	94ba                	add	s1,s1,a4
        if (pte2page(*ptep) == page) {
ffffffffc02027ca:	02940e63          	beq	s0,s1,ffffffffc0202806 <page_insert+0xe8>
        *ptep = 0;
ffffffffc02027ce:	0009b023          	sd	zero,0(s3)
    asm volatile("sfence.vma %0" : : "r"(la) : "memory");
ffffffffc02027d2:	120a0073          	sfence.vma	s4
    page->ref -= 1;
ffffffffc02027d6:	409c                	lw	a5,0(s1)
ffffffffc02027d8:	fff7871b          	addiw	a4,a5,-1 # 7ffff <_binary_obj___user_matrix_out_size+0x7478f>
ffffffffc02027dc:	c098                	sw	a4,0(s1)
        if (page_ref(page) == 0)
ffffffffc02027de:	cb05                	beqz	a4,ffffffffc020280e <page_insert+0xf0>
    return page - pages + nbase;
ffffffffc02027e0:	000b3703          	ld	a4,0(s6)
ffffffffc02027e4:	74a2                	ld	s1,40(sp)
ffffffffc02027e6:	6b02                	ld	s6,0(sp)
ffffffffc02027e8:	bfb5                	j	ffffffffc0202764 <page_insert+0x46>
ffffffffc02027ea:	f426                	sd	s1,40(sp)
ffffffffc02027ec:	84aa                	mv	s1,a0
        intr_disable();
ffffffffc02027ee:	938fe0ef          	jal	ffffffffc0200926 <intr_disable>
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02027f2:	4605                	li	a2,1
ffffffffc02027f4:	85d2                	mv	a1,s4
ffffffffc02027f6:	8526                	mv	a0,s1
ffffffffc02027f8:	f86ff0ef          	jal	ffffffffc0201f7e <get_pte>
ffffffffc02027fc:	89aa                	mv	s3,a0
        return 1;
ffffffffc02027fe:	4a85                	li	s5,1
    if (ptep == NULL) {
ffffffffc0202800:	c529                	beqz	a0,ffffffffc020284a <page_insert+0x12c>
ffffffffc0202802:	74a2                	ld	s1,40(sp)
ffffffffc0202804:	b799                	j	ffffffffc020274a <page_insert+0x2c>
    return page->ref;
ffffffffc0202806:	74a2                	ld	s1,40(sp)
ffffffffc0202808:	6b02                	ld	s6,0(sp)
    page->ref -= 1;
ffffffffc020280a:	c014                	sw	a3,0(s0)
    return page->ref;
ffffffffc020280c:	bfa1                	j	ffffffffc0202764 <page_insert+0x46>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020280e:	100027f3          	csrr	a5,sstatus
ffffffffc0202812:	8b89                	andi	a5,a5,2
ffffffffc0202814:	eb91                	bnez	a5,ffffffffc0202828 <page_insert+0x10a>
        pmm_manager->free_pages(base, n);
ffffffffc0202816:	000b8797          	auipc	a5,0xb8
ffffffffc020281a:	85a7b783          	ld	a5,-1958(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc020281e:	739c                	ld	a5,32(a5)
ffffffffc0202820:	4585                	li	a1,1
ffffffffc0202822:	8526                	mv	a0,s1
ffffffffc0202824:	9782                	jalr	a5
ffffffffc0202826:	bf6d                	j	ffffffffc02027e0 <page_insert+0xc2>
        intr_disable();
ffffffffc0202828:	8fefe0ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc020282c:	000b8797          	auipc	a5,0xb8
ffffffffc0202830:	8447b783          	ld	a5,-1980(a5) # ffffffffc02ba070 <pmm_manager>
ffffffffc0202834:	739c                	ld	a5,32(a5)
ffffffffc0202836:	8526                	mv	a0,s1
ffffffffc0202838:	4585                	li	a1,1
ffffffffc020283a:	9782                	jalr	a5
        intr_enable();
ffffffffc020283c:	8e4fe0ef          	jal	ffffffffc0200920 <intr_enable>
    return page - pages + nbase;
ffffffffc0202840:	000b3703          	ld	a4,0(s6)
ffffffffc0202844:	74a2                	ld	s1,40(sp)
ffffffffc0202846:	6b02                	ld	s6,0(sp)
ffffffffc0202848:	bf31                	j	ffffffffc0202764 <page_insert+0x46>
ffffffffc020284a:	8d6fe0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc020284e:	74a2                	ld	s1,40(sp)
        return -E_NO_MEM;
ffffffffc0202850:	5571                	li	a0,-4
ffffffffc0202852:	bf1d                	j	ffffffffc0202788 <page_insert+0x6a>
ffffffffc0202854:	e3aff0ef          	jal	ffffffffc0201e8e <pa2page.part.0>

ffffffffc0202858 <pmm_init>:
    pmm_manager = &default_pmm_manager;
ffffffffc0202858:	00006797          	auipc	a5,0x6
ffffffffc020285c:	ba878793          	addi	a5,a5,-1112 # ffffffffc0208400 <default_pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0202860:	638c                	ld	a1,0(a5)
{
ffffffffc0202862:	7159                	addi	sp,sp,-112
ffffffffc0202864:	f486                	sd	ra,104(sp)
ffffffffc0202866:	eca6                	sd	s1,88(sp)
ffffffffc0202868:	f85a                	sd	s6,48(sp)
ffffffffc020286a:	f0a2                	sd	s0,96(sp)
ffffffffc020286c:	e8ca                	sd	s2,80(sp)
ffffffffc020286e:	e4ce                	sd	s3,72(sp)
ffffffffc0202870:	e0d2                	sd	s4,64(sp)
ffffffffc0202872:	fc56                	sd	s5,56(sp)
ffffffffc0202874:	f45e                	sd	s7,40(sp)
ffffffffc0202876:	f062                	sd	s8,32(sp)
ffffffffc0202878:	ec66                	sd	s9,24(sp)
    pmm_manager = &default_pmm_manager;
ffffffffc020287a:	000b7b17          	auipc	s6,0xb7
ffffffffc020287e:	7f6b0b13          	addi	s6,s6,2038 # ffffffffc02ba070 <pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0202882:	00005517          	auipc	a0,0x5
ffffffffc0202886:	c3650513          	addi	a0,a0,-970 # ffffffffc02074b8 <etext+0xeea>
    pmm_manager = &default_pmm_manager;
ffffffffc020288a:	00fb3023          	sd	a5,0(s6)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc020288e:	90bfd0ef          	jal	ffffffffc0200198 <cprintf>
    pmm_manager->init();
ffffffffc0202892:	000b3783          	ld	a5,0(s6)
ffffffffc0202896:	679c                	ld	a5,8(a5)
ffffffffc0202898:	9782                	jalr	a5
    uint64_t mem_base = get_memory_base();
ffffffffc020289a:	872fe0ef          	jal	ffffffffc020090c <get_memory_base>
ffffffffc020289e:	84aa                	mv	s1,a0
    uint64_t mem_size = get_memory_size();
ffffffffc02028a0:	876fe0ef          	jal	ffffffffc0200916 <get_memory_size>
    if (mem_base == 0 || mem_size == 0 ||
ffffffffc02028a4:	7e048263          	beqz	s1,ffffffffc0203088 <pmm_init+0x830>
ffffffffc02028a8:	86aa                	mv	a3,a0
ffffffffc02028aa:	7c050f63          	beqz	a0,ffffffffc0203088 <pmm_init+0x830>
ffffffffc02028ae:	00a48433          	add	s0,s1,a0
ffffffffc02028b2:	7c946b63          	bltu	s0,s1,ffffffffc0203088 <pmm_init+0x830>
    if (mem_base != DRAM_BASE) {
ffffffffc02028b6:	4785                	li	a5,1
ffffffffc02028b8:	07fe                	slli	a5,a5,0x1f
ffffffffc02028ba:	7af49b63          	bne	s1,a5,ffffffffc0203070 <pmm_init+0x818>
    cprintf("physical memory: [0x%016lx, 0x%016lx), %lu bytes\n",
ffffffffc02028be:	8622                	mv	a2,s0
ffffffffc02028c0:	85a6                	mv	a1,s1
ffffffffc02028c2:	00005517          	auipc	a0,0x5
ffffffffc02028c6:	c7650513          	addi	a0,a0,-906 # ffffffffc0207538 <etext+0xf6a>
ffffffffc02028ca:	8cffd0ef          	jal	ffffffffc0200198 <cprintf>
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc02028ce:	5775                	li	a4,-3
ffffffffc02028d0:	000b7997          	auipc	s3,0xb7
ffffffffc02028d4:	7b898993          	addi	s3,s3,1976 # ffffffffc02ba088 <va_pa_offset>
ffffffffc02028d8:	077a                	slli	a4,a4,0x1e
    if (mem_end < maxpa) {
ffffffffc02028da:	47c5                	li	a5,17
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc02028dc:	00e9b023          	sd	a4,0(s3)
    if (mem_end < maxpa) {
ffffffffc02028e0:	07ee                	slli	a5,a5,0x1b
ffffffffc02028e2:	5e87e163          	bltu	a5,s0,ffffffffc0202ec4 <pmm_init+0x66c>
    maxpa = ROUNDDOWN(maxpa, PGSIZE);
ffffffffc02028e6:	777d                	lui	a4,0xfffff
    if (maxpa <= PADDR(KERNBASE)) {
ffffffffc02028e8:	40100793          	li	a5,1025
    maxpa = ROUNDDOWN(maxpa, PGSIZE);
ffffffffc02028ec:	8c79                	and	s0,s0,a4
    if (maxpa <= PADDR(KERNBASE)) {
ffffffffc02028ee:	07d6                	slli	a5,a5,0x15
ffffffffc02028f0:	1087f4e3          	bgeu	a5,s0,ffffffffc02031f8 <pmm_init+0x9a0>
    npage = PPN(maxpa);
ffffffffc02028f4:	00c45613          	srli	a2,s0,0xc
ffffffffc02028f8:	000b7917          	auipc	s2,0xb7
ffffffffc02028fc:	79890913          	addi	s2,s2,1944 # ffffffffc02ba090 <npage>
ffffffffc0202900:	00c93023          	sd	a2,0(s2)
    if (kernel_end < KERNBASE || kernel_end > KERNTOP) {
ffffffffc0202904:	3feb7697          	auipc	a3,0x3feb7
ffffffffc0202908:	7cc68693          	addi	a3,a3,1996 # ba0d0 <_binary_obj___user_matrix_out_size+0xae860>
ffffffffc020290c:	07e007b7          	lui	a5,0x7e00
ffffffffc0202910:	74d7e463          	bltu	a5,a3,ffffffffc0203058 <pmm_init+0x800>
    uintptr_t pages_pa = PADDR(pages_va);
ffffffffc0202914:	478d                	li	a5,3
ffffffffc0202916:	000b8597          	auipc	a1,0xb8
ffffffffc020291a:	7b958593          	addi	a1,a1,1977 # ffffffffc02bb0cf <end+0xfff>
ffffffffc020291e:	8df9                	and	a1,a1,a4
ffffffffc0202920:	07fa                	slli	a5,a5,0x1e
    size_t page_count = npage - nbase;
ffffffffc0202922:	fff80537          	lui	a0,0xfff80
    uintptr_t pages_pa = PADDR(pages_va);
ffffffffc0202926:	97ae                	add	a5,a5,a1
    size_t page_count = npage - nbase;
ffffffffc0202928:	9532                	add	a0,a0,a2
    if (pages_pa > maxpa ||
ffffffffc020292a:	70f46b63          	bltu	s0,a5,ffffffffc0203040 <pmm_init+0x7e8>
        page_count > (maxpa - pages_pa) / sizeof(struct Page)) {
ffffffffc020292e:	57f5                	li	a5,-3
ffffffffc0202930:	07fa                	slli	a5,a5,0x1e
ffffffffc0202932:	8f8d                	sub	a5,a5,a1
ffffffffc0202934:	97a2                	add	a5,a5,s0
ffffffffc0202936:	8399                	srli	a5,a5,0x6
    if (pages_pa > maxpa ||
ffffffffc0202938:	70a7e463          	bltu	a5,a0,ffffffffc0203040 <pmm_init+0x7e8>
    pages = (struct Page *)pages_va;
ffffffffc020293c:	000b7b97          	auipc	s7,0xb7
ffffffffc0202940:	75cb8b93          	addi	s7,s7,1884 # ffffffffc02ba098 <pages>
        list_init(&p->page_link);
ffffffffc0202944:	01858793          	addi	a5,a1,24
    pages = (struct Page *)pages_va;
ffffffffc0202948:	00bbb023          	sd	a1,0(s7)
    elm->prev = elm->next = elm;
ffffffffc020294c:	f19c                	sd	a5,32(a1)
ffffffffc020294e:	ed9c                	sd	a5,24(a1)
        p->flags = 0;
ffffffffc0202950:	0005b423          	sd	zero,8(a1)
        p->property = 0;
ffffffffc0202954:	0005a823          	sw	zero,16(a1)
    page->ref = val;
ffffffffc0202958:	0005a023          	sw	zero,0(a1)
ffffffffc020295c:	4785                	li	a5,1
ffffffffc020295e:	00858713          	addi	a4,a1,8
ffffffffc0202962:	40f7302f          	amoor.d	zero,a5,(a4)
    for (size_t i = 0; i < page_count; i++) {
ffffffffc0202966:	fe0007b7          	lui	a5,0xfe000
ffffffffc020296a:	061a                	slli	a2,a2,0x6
ffffffffc020296c:	963e                	add	a2,a2,a5
ffffffffc020296e:	04000713          	li	a4,64
ffffffffc0202972:	4805                	li	a6,1
        struct Page *p = &pages[i];
ffffffffc0202974:	000bb783          	ld	a5,0(s7)
ffffffffc0202978:	97ba                	add	a5,a5,a4
        list_init(&p->page_link);
ffffffffc020297a:	01878693          	addi	a3,a5,24 # fffffffffe000018 <end+0x3dd45f48>
        p->flags = 0;
ffffffffc020297e:	0007b423          	sd	zero,8(a5)
        p->property = 0;
ffffffffc0202982:	0007a823          	sw	zero,16(a5)
ffffffffc0202986:	0007a023          	sw	zero,0(a5)
ffffffffc020298a:	f394                	sd	a3,32(a5)
ffffffffc020298c:	ef94                	sd	a3,24(a5)
ffffffffc020298e:	07a1                	addi	a5,a5,8
ffffffffc0202990:	4107b02f          	amoor.d	zero,a6,(a5)
    for (size_t i = 0; i < page_count; i++) {
ffffffffc0202994:	04070713          	addi	a4,a4,64 # fffffffffffff040 <end+0x3fd44f70>
ffffffffc0202998:	fce61ee3          	bne	a2,a4,ffffffffc0202974 <pmm_init+0x11c>
    uintptr_t free_begin = ROUNDUP(
ffffffffc020299c:	000c07b7          	lui	a5,0xc0
ffffffffc02029a0:	0785                	addi	a5,a5,1 # c0001 <_binary_obj___user_matrix_out_size+0xb4791>
ffffffffc02029a2:	07b2                	slli	a5,a5,0xc
ffffffffc02029a4:	17fd                	addi	a5,a5,-1
ffffffffc02029a6:	97ae                	add	a5,a5,a1
ffffffffc02029a8:	00651493          	slli	s1,a0,0x6
ffffffffc02029ac:	94be                	add	s1,s1,a5
    cprintf("managed memory: [0x%016lx, 0x%016lx)\n",
ffffffffc02029ae:	4585                	li	a1,1
ffffffffc02029b0:	77fd                	lui	a5,0xfffff
ffffffffc02029b2:	8cfd                	and	s1,s1,a5
ffffffffc02029b4:	8622                	mv	a2,s0
ffffffffc02029b6:	05fe                	slli	a1,a1,0x1f
ffffffffc02029b8:	00005517          	auipc	a0,0x5
ffffffffc02029bc:	c5850513          	addi	a0,a0,-936 # ffffffffc0207610 <etext+0x1042>
ffffffffc02029c0:	fd8fd0ef          	jal	ffffffffc0200198 <cprintf>
    if (free_begin < maxpa) {
ffffffffc02029c4:	4c84e063          	bltu	s1,s0,ffffffffc0202e84 <pmm_init+0x62c>
        cprintf("free memory: no complete pages available\n");
ffffffffc02029c8:	00005517          	auipc	a0,0x5
ffffffffc02029cc:	ca050513          	addi	a0,a0,-864 # ffffffffc0207668 <etext+0x109a>
ffffffffc02029d0:	fc8fd0ef          	jal	ffffffffc0200198 <cprintf>
    return page;
}

static void check_alloc_page(void)
{
    pmm_manager->check();
ffffffffc02029d4:	000b3783          	ld	a5,0(s6)
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc02029d8:	000b7497          	auipc	s1,0xb7
ffffffffc02029dc:	6a848493          	addi	s1,s1,1704 # ffffffffc02ba080 <boot_pgdir_va>
    pmm_manager->check();
ffffffffc02029e0:	7b9c                	ld	a5,48(a5)
ffffffffc02029e2:	9782                	jalr	a5
    cprintf("check_alloc_page() succeeded!\n");
ffffffffc02029e4:	00005517          	auipc	a0,0x5
ffffffffc02029e8:	cb450513          	addi	a0,a0,-844 # ffffffffc0207698 <etext+0x10ca>
ffffffffc02029ec:	facfd0ef          	jal	ffffffffc0200198 <cprintf>
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc02029f0:	00008697          	auipc	a3,0x8
ffffffffc02029f4:	61068693          	addi	a3,a3,1552 # ffffffffc020b000 <boot_page_table_sv39>
ffffffffc02029f8:	e094                	sd	a3,0(s1)
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc02029fa:	c02007b7          	lui	a5,0xc0200
ffffffffc02029fe:	6af6e163          	bltu	a3,a5,ffffffffc02030a0 <pmm_init+0x848>
ffffffffc0202a02:	0009b783          	ld	a5,0(s3)
ffffffffc0202a06:	8e9d                	sub	a3,a3,a5
ffffffffc0202a08:	000b7797          	auipc	a5,0xb7
ffffffffc0202a0c:	66d7b823          	sd	a3,1648(a5) # ffffffffc02ba078 <boot_pgdir_pa>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202a10:	100027f3          	csrr	a5,sstatus
ffffffffc0202a14:	8b89                	andi	a5,a5,2
ffffffffc0202a16:	4a079963          	bnez	a5,ffffffffc0202ec8 <pmm_init+0x670>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202a1a:	000b3783          	ld	a5,0(s6)
ffffffffc0202a1e:	779c                	ld	a5,40(a5)
ffffffffc0202a20:	9782                	jalr	a5
ffffffffc0202a22:	842a                	mv	s0,a0
    // so npage is always larger than KMEMSIZE / PGSIZE
    size_t nr_free_store;

    nr_free_store = nr_free_pages();

    assert(npage <= KERNTOP / PGSIZE);
ffffffffc0202a24:	00093703          	ld	a4,0(s2)
ffffffffc0202a28:	c80007b7          	lui	a5,0xc8000
ffffffffc0202a2c:	83b1                	srli	a5,a5,0xc
ffffffffc0202a2e:	26e7e6e3          	bltu	a5,a4,ffffffffc020349a <pmm_init+0xc42>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc0202a32:	6088                	ld	a0,0(s1)
ffffffffc0202a34:	280503e3          	beqz	a0,ffffffffc02034ba <pmm_init+0xc62>
ffffffffc0202a38:	03451793          	slli	a5,a0,0x34
ffffffffc0202a3c:	26079fe3          	bnez	a5,ffffffffc02034ba <pmm_init+0xc62>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc0202a40:	4601                	li	a2,0
ffffffffc0202a42:	4581                	li	a1,0
ffffffffc0202a44:	f68ff0ef          	jal	ffffffffc02021ac <get_page>
ffffffffc0202a48:	280519e3          	bnez	a0,ffffffffc02034da <pmm_init+0xc82>
ffffffffc0202a4c:	100027f3          	csrr	a5,sstatus
ffffffffc0202a50:	8b89                	andi	a5,a5,2
ffffffffc0202a52:	4a079063          	bnez	a5,ffffffffc0202ef2 <pmm_init+0x69a>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202a56:	000b3783          	ld	a5,0(s6)
ffffffffc0202a5a:	4505                	li	a0,1
ffffffffc0202a5c:	6f9c                	ld	a5,24(a5)
ffffffffc0202a5e:	9782                	jalr	a5
ffffffffc0202a60:	8a2a                	mv	s4,a0

    struct Page *p1, *p2;
    p1 = alloc_page();
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc0202a62:	6088                	ld	a0,0(s1)
ffffffffc0202a64:	4681                	li	a3,0
ffffffffc0202a66:	4601                	li	a2,0
ffffffffc0202a68:	85d2                	mv	a1,s4
ffffffffc0202a6a:	cb5ff0ef          	jal	ffffffffc020271e <page_insert>
ffffffffc0202a6e:	280516e3          	bnez	a0,ffffffffc02034fa <pmm_init+0xca2>

    pte_t *ptep;
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc0202a72:	6088                	ld	a0,0(s1)
ffffffffc0202a74:	4601                	li	a2,0
ffffffffc0202a76:	4581                	li	a1,0
ffffffffc0202a78:	d06ff0ef          	jal	ffffffffc0201f7e <get_pte>
ffffffffc0202a7c:	28050fe3          	beqz	a0,ffffffffc020351a <pmm_init+0xcc2>
    assert(pte2page(*ptep) == p1);
ffffffffc0202a80:	611c                	ld	a5,0(a0)
    if (!(pte & PTE_V))
ffffffffc0202a82:	0017f713          	andi	a4,a5,1
ffffffffc0202a86:	2a070ae3          	beqz	a4,ffffffffc020353a <pmm_init+0xce2>
    if (PPN(pa) >= npage)
ffffffffc0202a8a:	00093703          	ld	a4,0(s2)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202a8e:	078a                	slli	a5,a5,0x2
ffffffffc0202a90:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202a92:	5ae7f563          	bgeu	a5,a4,ffffffffc020303c <pmm_init+0x7e4>
    return &pages[PPN(pa) - nbase];
ffffffffc0202a96:	000bb683          	ld	a3,0(s7)
ffffffffc0202a9a:	fff80637          	lui	a2,0xfff80
ffffffffc0202a9e:	97b2                	add	a5,a5,a2
ffffffffc0202aa0:	079a                	slli	a5,a5,0x6
ffffffffc0202aa2:	97b6                	add	a5,a5,a3
ffffffffc0202aa4:	28fa1de3          	bne	s4,a5,ffffffffc020353e <pmm_init+0xce6>
    assert(page_ref(p1) == 1);
ffffffffc0202aa8:	000a2683          	lw	a3,0(s4) # 40000000 <_binary_obj___user_matrix_out_size+0x3fff4790>
ffffffffc0202aac:	4785                	li	a5,1
ffffffffc0202aae:	0ef69de3          	bne	a3,a5,ffffffffc02033a8 <pmm_init+0xb50>

    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc0202ab2:	6088                	ld	a0,0(s1)
ffffffffc0202ab4:	77fd                	lui	a5,0xfffff
ffffffffc0202ab6:	6114                	ld	a3,0(a0)
ffffffffc0202ab8:	068a                	slli	a3,a3,0x2
ffffffffc0202aba:	8efd                	and	a3,a3,a5
ffffffffc0202abc:	00c6d613          	srli	a2,a3,0xc
ffffffffc0202ac0:	10e674e3          	bgeu	a2,a4,ffffffffc02033c8 <pmm_init+0xb70>
ffffffffc0202ac4:	0009bc03          	ld	s8,0(s3)
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0202ac8:	96e2                	add	a3,a3,s8
ffffffffc0202aca:	0006ba83          	ld	s5,0(a3)
ffffffffc0202ace:	0a8a                	slli	s5,s5,0x2
ffffffffc0202ad0:	00fafab3          	and	s5,s5,a5
ffffffffc0202ad4:	00cad793          	srli	a5,s5,0xc
ffffffffc0202ad8:	10e7f4e3          	bgeu	a5,a4,ffffffffc02033e0 <pmm_init+0xb88>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202adc:	4601                	li	a2,0
ffffffffc0202ade:	6585                	lui	a1,0x1
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0202ae0:	9c56                	add	s8,s8,s5
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202ae2:	c9cff0ef          	jal	ffffffffc0201f7e <get_pte>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0202ae6:	0c21                	addi	s8,s8,8 # 40000008 <_binary_obj___user_matrix_out_size+0x3fff4798>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202ae8:	118519e3          	bne	a0,s8,ffffffffc02033fa <pmm_init+0xba2>
ffffffffc0202aec:	100027f3          	csrr	a5,sstatus
ffffffffc0202af0:	8b89                	andi	a5,a5,2
ffffffffc0202af2:	3e079563          	bnez	a5,ffffffffc0202edc <pmm_init+0x684>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202af6:	000b3783          	ld	a5,0(s6)
ffffffffc0202afa:	4505                	li	a0,1
ffffffffc0202afc:	6f9c                	ld	a5,24(a5)
ffffffffc0202afe:	9782                	jalr	a5
ffffffffc0202b00:	8c2a                	mv	s8,a0

    p2 = alloc_page();
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc0202b02:	6088                	ld	a0,0(s1)
ffffffffc0202b04:	46d1                	li	a3,20
ffffffffc0202b06:	6605                	lui	a2,0x1
ffffffffc0202b08:	85e2                	mv	a1,s8
ffffffffc0202b0a:	c15ff0ef          	jal	ffffffffc020271e <page_insert>
ffffffffc0202b0e:	100516e3          	bnez	a0,ffffffffc020341a <pmm_init+0xbc2>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0202b12:	6088                	ld	a0,0(s1)
ffffffffc0202b14:	4601                	li	a2,0
ffffffffc0202b16:	6585                	lui	a1,0x1
ffffffffc0202b18:	c66ff0ef          	jal	ffffffffc0201f7e <get_pte>
ffffffffc0202b1c:	10050fe3          	beqz	a0,ffffffffc020343a <pmm_init+0xbe2>
    assert(*ptep & PTE_U);
ffffffffc0202b20:	611c                	ld	a5,0(a0)
ffffffffc0202b22:	0107f713          	andi	a4,a5,16
ffffffffc0202b26:	12070ae3          	beqz	a4,ffffffffc020345a <pmm_init+0xc02>
    assert(*ptep & PTE_W);
ffffffffc0202b2a:	8b91                	andi	a5,a5,4
ffffffffc0202b2c:	140787e3          	beqz	a5,ffffffffc020347a <pmm_init+0xc22>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc0202b30:	6088                	ld	a0,0(s1)
ffffffffc0202b32:	611c                	ld	a5,0(a0)
ffffffffc0202b34:	8bc1                	andi	a5,a5,16
ffffffffc0202b36:	76078d63          	beqz	a5,ffffffffc02032b0 <pmm_init+0xa58>
    assert(page_ref(p2) == 1);
ffffffffc0202b3a:	000c2703          	lw	a4,0(s8)
ffffffffc0202b3e:	4785                	li	a5,1
ffffffffc0202b40:	78f71863          	bne	a4,a5,ffffffffc02032d0 <pmm_init+0xa78>

    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc0202b44:	4681                	li	a3,0
ffffffffc0202b46:	6605                	lui	a2,0x1
ffffffffc0202b48:	85d2                	mv	a1,s4
ffffffffc0202b4a:	bd5ff0ef          	jal	ffffffffc020271e <page_insert>
ffffffffc0202b4e:	7a051163          	bnez	a0,ffffffffc02032f0 <pmm_init+0xa98>
    assert(page_ref(p1) == 2);
ffffffffc0202b52:	000a2703          	lw	a4,0(s4)
ffffffffc0202b56:	4789                	li	a5,2
ffffffffc0202b58:	7af71c63          	bne	a4,a5,ffffffffc0203310 <pmm_init+0xab8>
    assert(page_ref(p2) == 0);
ffffffffc0202b5c:	000c2783          	lw	a5,0(s8)
ffffffffc0202b60:	7c079863          	bnez	a5,ffffffffc0203330 <pmm_init+0xad8>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0202b64:	6088                	ld	a0,0(s1)
ffffffffc0202b66:	4601                	li	a2,0
ffffffffc0202b68:	6585                	lui	a1,0x1
ffffffffc0202b6a:	c14ff0ef          	jal	ffffffffc0201f7e <get_pte>
ffffffffc0202b6e:	7e050163          	beqz	a0,ffffffffc0203350 <pmm_init+0xaf8>
    assert(pte2page(*ptep) == p1);
ffffffffc0202b72:	6118                	ld	a4,0(a0)
    if (!(pte & PTE_V))
ffffffffc0202b74:	00177793          	andi	a5,a4,1
ffffffffc0202b78:	1c0781e3          	beqz	a5,ffffffffc020353a <pmm_init+0xce2>
    if (PPN(pa) >= npage)
ffffffffc0202b7c:	00093683          	ld	a3,0(s2)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202b80:	00271793          	slli	a5,a4,0x2
ffffffffc0202b84:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202b86:	4ad7fb63          	bgeu	a5,a3,ffffffffc020303c <pmm_init+0x7e4>
    return &pages[PPN(pa) - nbase];
ffffffffc0202b8a:	000bb683          	ld	a3,0(s7)
ffffffffc0202b8e:	fff80ab7          	lui	s5,0xfff80
ffffffffc0202b92:	97d6                	add	a5,a5,s5
ffffffffc0202b94:	079a                	slli	a5,a5,0x6
ffffffffc0202b96:	97b6                	add	a5,a5,a3
ffffffffc0202b98:	7cfa1c63          	bne	s4,a5,ffffffffc0203370 <pmm_init+0xb18>
    assert((*ptep & PTE_U) == 0);
ffffffffc0202b9c:	8b41                	andi	a4,a4,16
ffffffffc0202b9e:	66071963          	bnez	a4,ffffffffc0203210 <pmm_init+0x9b8>

    page_remove(boot_pgdir_va, 0x0);
ffffffffc0202ba2:	6088                	ld	a0,0(s1)
ffffffffc0202ba4:	4581                	li	a1,0
ffffffffc0202ba6:	a99ff0ef          	jal	ffffffffc020263e <page_remove>
    assert(page_ref(p1) == 1);
ffffffffc0202baa:	000a2c83          	lw	s9,0(s4)
ffffffffc0202bae:	4785                	li	a5,1
ffffffffc0202bb0:	68fc9063          	bne	s9,a5,ffffffffc0203230 <pmm_init+0x9d8>
    assert(page_ref(p2) == 0);
ffffffffc0202bb4:	000c2783          	lw	a5,0(s8)
ffffffffc0202bb8:	68079c63          	bnez	a5,ffffffffc0203250 <pmm_init+0x9f8>

    page_remove(boot_pgdir_va, PGSIZE);
ffffffffc0202bbc:	6088                	ld	a0,0(s1)
ffffffffc0202bbe:	6585                	lui	a1,0x1
ffffffffc0202bc0:	a7fff0ef          	jal	ffffffffc020263e <page_remove>
    assert(page_ref(p1) == 0);
ffffffffc0202bc4:	000a2783          	lw	a5,0(s4)
ffffffffc0202bc8:	6a079463          	bnez	a5,ffffffffc0203270 <pmm_init+0xa18>
    assert(page_ref(p2) == 0);
ffffffffc0202bcc:	000c2783          	lw	a5,0(s8)
ffffffffc0202bd0:	5e079463          	bnez	a5,ffffffffc02031b8 <pmm_init+0x960>

    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc0202bd4:	0004ba03          	ld	s4,0(s1)
    if (PPN(pa) >= npage)
ffffffffc0202bd8:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202bdc:	000a3783          	ld	a5,0(s4)
ffffffffc0202be0:	078a                	slli	a5,a5,0x2
ffffffffc0202be2:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202be4:	44e7fc63          	bgeu	a5,a4,ffffffffc020303c <pmm_init+0x7e4>
    return &pages[PPN(pa) - nbase];
ffffffffc0202be8:	000bb503          	ld	a0,0(s7)
ffffffffc0202bec:	97d6                	add	a5,a5,s5
ffffffffc0202bee:	079a                	slli	a5,a5,0x6
    return page->ref;
ffffffffc0202bf0:	00f506b3          	add	a3,a0,a5
ffffffffc0202bf4:	4294                	lw	a3,0(a3)
ffffffffc0202bf6:	59969163          	bne	a3,s9,ffffffffc0203178 <pmm_init+0x920>
    return page - pages + nbase;
ffffffffc0202bfa:	8799                	srai	a5,a5,0x6
ffffffffc0202bfc:	00080637          	lui	a2,0x80
ffffffffc0202c00:	97b2                	add	a5,a5,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc0202c02:	00c79693          	slli	a3,a5,0xc
    return KADDR(page2pa(page));
ffffffffc0202c06:	78e7f563          	bgeu	a5,a4,ffffffffc0203390 <pmm_init+0xb38>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
    free_page(pde2page(pd0[0]));
ffffffffc0202c0a:	0009b783          	ld	a5,0(s3)
ffffffffc0202c0e:	97b6                	add	a5,a5,a3
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c10:	639c                	ld	a5,0(a5)
ffffffffc0202c12:	078a                	slli	a5,a5,0x2
ffffffffc0202c14:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202c16:	42e7f363          	bgeu	a5,a4,ffffffffc020303c <pmm_init+0x7e4>
    return &pages[PPN(pa) - nbase];
ffffffffc0202c1a:	8f91                	sub	a5,a5,a2
ffffffffc0202c1c:	079a                	slli	a5,a5,0x6
ffffffffc0202c1e:	953e                	add	a0,a0,a5
ffffffffc0202c20:	100027f3          	csrr	a5,sstatus
ffffffffc0202c24:	8b89                	andi	a5,a5,2
ffffffffc0202c26:	32079063          	bnez	a5,ffffffffc0202f46 <pmm_init+0x6ee>
        pmm_manager->free_pages(base, n);
ffffffffc0202c2a:	000b3783          	ld	a5,0(s6)
ffffffffc0202c2e:	4585                	li	a1,1
ffffffffc0202c30:	739c                	ld	a5,32(a5)
ffffffffc0202c32:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c34:	000a3783          	ld	a5,0(s4)
    if (PPN(pa) >= npage)
ffffffffc0202c38:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c3c:	078a                	slli	a5,a5,0x2
ffffffffc0202c3e:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202c40:	3ee7fe63          	bgeu	a5,a4,ffffffffc020303c <pmm_init+0x7e4>
    return &pages[PPN(pa) - nbase];
ffffffffc0202c44:	000bb503          	ld	a0,0(s7)
ffffffffc0202c48:	fff80737          	lui	a4,0xfff80
ffffffffc0202c4c:	97ba                	add	a5,a5,a4
ffffffffc0202c4e:	079a                	slli	a5,a5,0x6
ffffffffc0202c50:	953e                	add	a0,a0,a5
ffffffffc0202c52:	100027f3          	csrr	a5,sstatus
ffffffffc0202c56:	8b89                	andi	a5,a5,2
ffffffffc0202c58:	2a079863          	bnez	a5,ffffffffc0202f08 <pmm_init+0x6b0>
ffffffffc0202c5c:	000b3783          	ld	a5,0(s6)
ffffffffc0202c60:	4585                	li	a1,1
ffffffffc0202c62:	739c                	ld	a5,32(a5)
ffffffffc0202c64:	9782                	jalr	a5
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
ffffffffc0202c66:	609c                	ld	a5,0(s1)
ffffffffc0202c68:	0007b023          	sd	zero,0(a5) # fffffffffffff000 <end+0x3fd44f30>
    asm volatile("sfence.vma" ::: "memory");
ffffffffc0202c6c:	12000073          	sfence.vma
ffffffffc0202c70:	100027f3          	csrr	a5,sstatus
ffffffffc0202c74:	8b89                	andi	a5,a5,2
ffffffffc0202c76:	2a079e63          	bnez	a5,ffffffffc0202f32 <pmm_init+0x6da>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202c7a:	000b3783          	ld	a5,0(s6)
ffffffffc0202c7e:	779c                	ld	a5,40(a5)
ffffffffc0202c80:	9782                	jalr	a5
ffffffffc0202c82:	8a2a                	mv	s4,a0
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0202c84:	61441663          	bne	s0,s4,ffffffffc0203290 <pmm_init+0xa38>

    cprintf("check_pgdir() succeeded!\n");
ffffffffc0202c88:	00005517          	auipc	a0,0x5
ffffffffc0202c8c:	d3850513          	addi	a0,a0,-712 # ffffffffc02079c0 <etext+0x13f2>
ffffffffc0202c90:	d08fd0ef          	jal	ffffffffc0200198 <cprintf>
ffffffffc0202c94:	100027f3          	csrr	a5,sstatus
ffffffffc0202c98:	8b89                	andi	a5,a5,2
ffffffffc0202c9a:	2c079263          	bnez	a5,ffffffffc0202f5e <pmm_init+0x706>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202c9e:	000b3783          	ld	a5,0(s6)
ffffffffc0202ca2:	779c                	ld	a5,40(a5)
ffffffffc0202ca4:	9782                	jalr	a5
ffffffffc0202ca6:	8c2a                	mv	s8,a0
    pte_t *ptep;
    int i;

    nr_free_store = nr_free_pages();

    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202ca8:	00093703          	ld	a4,0(s2)
ffffffffc0202cac:	c0200437          	lui	s0,0xc0200
    {
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0202cb0:	7afd                	lui	s5,0xfffff
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202cb2:	00c71793          	slli	a5,a4,0xc
ffffffffc0202cb6:	6a05                	lui	s4,0x1
ffffffffc0202cb8:	02f47c63          	bgeu	s0,a5,ffffffffc0202cf0 <pmm_init+0x498>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0202cbc:	00c45793          	srli	a5,s0,0xc
ffffffffc0202cc0:	6088                	ld	a0,0(s1)
ffffffffc0202cc2:	32e7f063          	bgeu	a5,a4,ffffffffc0202fe2 <pmm_init+0x78a>
ffffffffc0202cc6:	0009b583          	ld	a1,0(s3)
ffffffffc0202cca:	4601                	li	a2,0
ffffffffc0202ccc:	95a2                	add	a1,a1,s0
ffffffffc0202cce:	ab0ff0ef          	jal	ffffffffc0201f7e <get_pte>
ffffffffc0202cd2:	32050563          	beqz	a0,ffffffffc0202ffc <pmm_init+0x7a4>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0202cd6:	611c                	ld	a5,0(a0)
ffffffffc0202cd8:	078a                	slli	a5,a5,0x2
ffffffffc0202cda:	0157f7b3          	and	a5,a5,s5
ffffffffc0202cde:	32879f63          	bne	a5,s0,ffffffffc020301c <pmm_init+0x7c4>
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202ce2:	00093703          	ld	a4,0(s2)
ffffffffc0202ce6:	9452                	add	s0,s0,s4
ffffffffc0202ce8:	00c71793          	slli	a5,a4,0xc
ffffffffc0202cec:	fcf468e3          	bltu	s0,a5,ffffffffc0202cbc <pmm_init+0x464>
    }

    assert(boot_pgdir_va[0] == 0);
ffffffffc0202cf0:	609c                	ld	a5,0(s1)
ffffffffc0202cf2:	639c                	ld	a5,0(a5)
ffffffffc0202cf4:	44079263          	bnez	a5,ffffffffc0203138 <pmm_init+0x8e0>
ffffffffc0202cf8:	100027f3          	csrr	a5,sstatus
ffffffffc0202cfc:	8b89                	andi	a5,a5,2
ffffffffc0202cfe:	26079a63          	bnez	a5,ffffffffc0202f72 <pmm_init+0x71a>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202d02:	000b3783          	ld	a5,0(s6)
ffffffffc0202d06:	4505                	li	a0,1
ffffffffc0202d08:	6f9c                	ld	a5,24(a5)
ffffffffc0202d0a:	9782                	jalr	a5
ffffffffc0202d0c:	842a                	mv	s0,a0

    struct Page *p;
    p = alloc_page();
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc0202d0e:	6088                	ld	a0,0(s1)
ffffffffc0202d10:	4699                	li	a3,6
ffffffffc0202d12:	10000613          	li	a2,256
ffffffffc0202d16:	85a2                	mv	a1,s0
ffffffffc0202d18:	a07ff0ef          	jal	ffffffffc020271e <page_insert>
ffffffffc0202d1c:	42051e63          	bnez	a0,ffffffffc0203158 <pmm_init+0x900>
    assert(page_ref(p) == 1);
ffffffffc0202d20:	4018                	lw	a4,0(s0)
ffffffffc0202d22:	4785                	li	a5,1
ffffffffc0202d24:	38f71a63          	bne	a4,a5,ffffffffc02030b8 <pmm_init+0x860>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc0202d28:	6088                	ld	a0,0(s1)
ffffffffc0202d2a:	6605                	lui	a2,0x1
ffffffffc0202d2c:	4699                	li	a3,6
ffffffffc0202d2e:	10060613          	addi	a2,a2,256 # 1100 <_binary_obj___user_softint_out_size-0x82c8>
ffffffffc0202d32:	85a2                	mv	a1,s0
ffffffffc0202d34:	9ebff0ef          	jal	ffffffffc020271e <page_insert>
ffffffffc0202d38:	3a051063          	bnez	a0,ffffffffc02030d8 <pmm_init+0x880>
    assert(page_ref(p) == 2);
ffffffffc0202d3c:	4018                	lw	a4,0(s0)
ffffffffc0202d3e:	4789                	li	a5,2
ffffffffc0202d40:	3af71c63          	bne	a4,a5,ffffffffc02030f8 <pmm_init+0x8a0>

    const char *str = "ucore: Hello world!!";
    strcpy((void *)0x100, str);
ffffffffc0202d44:	00005597          	auipc	a1,0x5
ffffffffc0202d48:	dc458593          	addi	a1,a1,-572 # ffffffffc0207b08 <etext+0x153a>
ffffffffc0202d4c:	10000513          	li	a0,256
ffffffffc0202d50:	7cc030ef          	jal	ffffffffc020651c <strcpy>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc0202d54:	6585                	lui	a1,0x1
ffffffffc0202d56:	10058593          	addi	a1,a1,256 # 1100 <_binary_obj___user_softint_out_size-0x82c8>
ffffffffc0202d5a:	10000513          	li	a0,256
ffffffffc0202d5e:	7d0030ef          	jal	ffffffffc020652e <strcmp>
ffffffffc0202d62:	3a051b63          	bnez	a0,ffffffffc0203118 <pmm_init+0x8c0>
    return page - pages + nbase;
ffffffffc0202d66:	000bb683          	ld	a3,0(s7)
ffffffffc0202d6a:	000807b7          	lui	a5,0x80
    return KADDR(page2pa(page));
ffffffffc0202d6e:	00093703          	ld	a4,0(s2)
    return page - pages + nbase;
ffffffffc0202d72:	40d406b3          	sub	a3,s0,a3
ffffffffc0202d76:	8699                	srai	a3,a3,0x6
ffffffffc0202d78:	96be                	add	a3,a3,a5
    return KADDR(page2pa(page));
ffffffffc0202d7a:	00c69793          	slli	a5,a3,0xc
ffffffffc0202d7e:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0202d80:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202d82:	60e7f763          	bgeu	a5,a4,ffffffffc0203390 <pmm_init+0xb38>

    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0202d86:	0009b783          	ld	a5,0(s3)
    assert(strlen((const char *)0x100) == 0);
ffffffffc0202d8a:	10000513          	li	a0,256
    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0202d8e:	97b6                	add	a5,a5,a3
ffffffffc0202d90:	10078023          	sb	zero,256(a5) # 80100 <_binary_obj___user_matrix_out_size+0x74890>
    assert(strlen((const char *)0x100) == 0);
ffffffffc0202d94:	752030ef          	jal	ffffffffc02064e6 <strlen>
ffffffffc0202d98:	40051063          	bnez	a0,ffffffffc0203198 <pmm_init+0x940>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
ffffffffc0202d9c:	0004ba03          	ld	s4,0(s1)
    if (PPN(pa) >= npage)
ffffffffc0202da0:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202da4:	000a3783          	ld	a5,0(s4) # 1000 <_binary_obj___user_softint_out_size-0x83c8>
ffffffffc0202da8:	078a                	slli	a5,a5,0x2
ffffffffc0202daa:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202dac:	28e7f863          	bgeu	a5,a4,ffffffffc020303c <pmm_init+0x7e4>
    return page2ppn(page) << PGSHIFT;
ffffffffc0202db0:	00c79693          	slli	a3,a5,0xc
    return KADDR(page2pa(page));
ffffffffc0202db4:	5ce7fe63          	bgeu	a5,a4,ffffffffc0203390 <pmm_init+0xb38>
ffffffffc0202db8:	0009b783          	ld	a5,0(s3)
ffffffffc0202dbc:	00f689b3          	add	s3,a3,a5
ffffffffc0202dc0:	100027f3          	csrr	a5,sstatus
ffffffffc0202dc4:	8b89                	andi	a5,a5,2
ffffffffc0202dc6:	1c079163          	bnez	a5,ffffffffc0202f88 <pmm_init+0x730>
        pmm_manager->free_pages(base, n);
ffffffffc0202dca:	000b3783          	ld	a5,0(s6)
ffffffffc0202dce:	4585                	li	a1,1
ffffffffc0202dd0:	8522                	mv	a0,s0
ffffffffc0202dd2:	739c                	ld	a5,32(a5)
ffffffffc0202dd4:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202dd6:	0009b783          	ld	a5,0(s3)
    if (PPN(pa) >= npage)
ffffffffc0202dda:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202dde:	078a                	slli	a5,a5,0x2
ffffffffc0202de0:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202de2:	24e7fd63          	bgeu	a5,a4,ffffffffc020303c <pmm_init+0x7e4>
    return &pages[PPN(pa) - nbase];
ffffffffc0202de6:	000bb503          	ld	a0,0(s7)
ffffffffc0202dea:	fff80737          	lui	a4,0xfff80
ffffffffc0202dee:	97ba                	add	a5,a5,a4
ffffffffc0202df0:	079a                	slli	a5,a5,0x6
ffffffffc0202df2:	953e                	add	a0,a0,a5
ffffffffc0202df4:	100027f3          	csrr	a5,sstatus
ffffffffc0202df8:	8b89                	andi	a5,a5,2
ffffffffc0202dfa:	1c079863          	bnez	a5,ffffffffc0202fca <pmm_init+0x772>
ffffffffc0202dfe:	000b3783          	ld	a5,0(s6)
ffffffffc0202e02:	4585                	li	a1,1
ffffffffc0202e04:	739c                	ld	a5,32(a5)
ffffffffc0202e06:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202e08:	000a3783          	ld	a5,0(s4)
    if (PPN(pa) >= npage)
ffffffffc0202e0c:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202e10:	078a                	slli	a5,a5,0x2
ffffffffc0202e12:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202e14:	22e7f463          	bgeu	a5,a4,ffffffffc020303c <pmm_init+0x7e4>
    return &pages[PPN(pa) - nbase];
ffffffffc0202e18:	000bb503          	ld	a0,0(s7)
ffffffffc0202e1c:	fff80737          	lui	a4,0xfff80
ffffffffc0202e20:	97ba                	add	a5,a5,a4
ffffffffc0202e22:	079a                	slli	a5,a5,0x6
ffffffffc0202e24:	953e                	add	a0,a0,a5
ffffffffc0202e26:	100027f3          	csrr	a5,sstatus
ffffffffc0202e2a:	8b89                	andi	a5,a5,2
ffffffffc0202e2c:	18079363          	bnez	a5,ffffffffc0202fb2 <pmm_init+0x75a>
ffffffffc0202e30:	000b3783          	ld	a5,0(s6)
ffffffffc0202e34:	4585                	li	a1,1
ffffffffc0202e36:	739c                	ld	a5,32(a5)
ffffffffc0202e38:	9782                	jalr	a5
    free_page(p);
    free_page(pde2page(pd0[0]));
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
ffffffffc0202e3a:	609c                	ld	a5,0(s1)
ffffffffc0202e3c:	0007b023          	sd	zero,0(a5)
    asm volatile("sfence.vma" ::: "memory");
ffffffffc0202e40:	12000073          	sfence.vma
ffffffffc0202e44:	100027f3          	csrr	a5,sstatus
ffffffffc0202e48:	8b89                	andi	a5,a5,2
ffffffffc0202e4a:	14079a63          	bnez	a5,ffffffffc0202f9e <pmm_init+0x746>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202e4e:	000b3783          	ld	a5,0(s6)
ffffffffc0202e52:	779c                	ld	a5,40(a5)
ffffffffc0202e54:	9782                	jalr	a5
ffffffffc0202e56:	842a                	mv	s0,a0
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0202e58:	388c1063          	bne	s8,s0,ffffffffc02031d8 <pmm_init+0x980>

    cprintf("check_boot_pgdir() succeeded!\n");
ffffffffc0202e5c:	00005517          	auipc	a0,0x5
ffffffffc0202e60:	d2450513          	addi	a0,a0,-732 # ffffffffc0207b80 <etext+0x15b2>
ffffffffc0202e64:	b34fd0ef          	jal	ffffffffc0200198 <cprintf>
}
ffffffffc0202e68:	7406                	ld	s0,96(sp)
ffffffffc0202e6a:	70a6                	ld	ra,104(sp)
ffffffffc0202e6c:	64e6                	ld	s1,88(sp)
ffffffffc0202e6e:	6946                	ld	s2,80(sp)
ffffffffc0202e70:	69a6                	ld	s3,72(sp)
ffffffffc0202e72:	6a06                	ld	s4,64(sp)
ffffffffc0202e74:	7ae2                	ld	s5,56(sp)
ffffffffc0202e76:	7b42                	ld	s6,48(sp)
ffffffffc0202e78:	7ba2                	ld	s7,40(sp)
ffffffffc0202e7a:	7c02                	ld	s8,32(sp)
ffffffffc0202e7c:	6ce2                	ld	s9,24(sp)
ffffffffc0202e7e:	6165                	addi	sp,sp,112
    kmalloc_init();
ffffffffc0202e80:	e43fe06f          	j	ffffffffc0201cc2 <kmalloc_init>
    if (PPN(pa) >= npage)
ffffffffc0202e84:	00093703          	ld	a4,0(s2)
        size_t free_count = (maxpa - free_begin) / PGSIZE;
ffffffffc0202e88:	40940a33          	sub	s4,s0,s1
ffffffffc0202e8c:	00c4d793          	srli	a5,s1,0xc
ffffffffc0202e90:	00ca5a13          	srli	s4,s4,0xc
ffffffffc0202e94:	1ae7f463          	bgeu	a5,a4,ffffffffc020303c <pmm_init+0x7e4>
    pmm_manager->init_memmap(base, n);
ffffffffc0202e98:	000b3703          	ld	a4,0(s6)
    return &pages[PPN(pa) - nbase];
ffffffffc0202e9c:	000bb503          	ld	a0,0(s7)
ffffffffc0202ea0:	fff806b7          	lui	a3,0xfff80
ffffffffc0202ea4:	97b6                	add	a5,a5,a3
ffffffffc0202ea6:	6b18                	ld	a4,16(a4)
ffffffffc0202ea8:	079a                	slli	a5,a5,0x6
ffffffffc0202eaa:	85d2                	mv	a1,s4
ffffffffc0202eac:	953e                	add	a0,a0,a5
ffffffffc0202eae:	9702                	jalr	a4
        cprintf("free memory: [0x%016lx, 0x%016lx), %lu pages\n",
ffffffffc0202eb0:	86d2                	mv	a3,s4
ffffffffc0202eb2:	8622                	mv	a2,s0
ffffffffc0202eb4:	85a6                	mv	a1,s1
ffffffffc0202eb6:	00004517          	auipc	a0,0x4
ffffffffc0202eba:	78250513          	addi	a0,a0,1922 # ffffffffc0207638 <etext+0x106a>
ffffffffc0202ebe:	adafd0ef          	jal	ffffffffc0200198 <cprintf>
ffffffffc0202ec2:	be09                	j	ffffffffc02029d4 <pmm_init+0x17c>
    if (mem_end < maxpa) {
ffffffffc0202ec4:	843e                	mv	s0,a5
ffffffffc0202ec6:	b405                	j	ffffffffc02028e6 <pmm_init+0x8e>
        intr_disable();
ffffffffc0202ec8:	a5ffd0ef          	jal	ffffffffc0200926 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202ecc:	000b3783          	ld	a5,0(s6)
ffffffffc0202ed0:	779c                	ld	a5,40(a5)
ffffffffc0202ed2:	9782                	jalr	a5
ffffffffc0202ed4:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202ed6:	a4bfd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202eda:	b6a9                	j	ffffffffc0202a24 <pmm_init+0x1cc>
        intr_disable();
ffffffffc0202edc:	a4bfd0ef          	jal	ffffffffc0200926 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202ee0:	000b3783          	ld	a5,0(s6)
ffffffffc0202ee4:	4505                	li	a0,1
ffffffffc0202ee6:	6f9c                	ld	a5,24(a5)
ffffffffc0202ee8:	9782                	jalr	a5
ffffffffc0202eea:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0202eec:	a35fd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202ef0:	b909                	j	ffffffffc0202b02 <pmm_init+0x2aa>
        intr_disable();
ffffffffc0202ef2:	a35fd0ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc0202ef6:	000b3783          	ld	a5,0(s6)
ffffffffc0202efa:	4505                	li	a0,1
ffffffffc0202efc:	6f9c                	ld	a5,24(a5)
ffffffffc0202efe:	9782                	jalr	a5
ffffffffc0202f00:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202f02:	a1ffd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202f06:	beb1                	j	ffffffffc0202a62 <pmm_init+0x20a>
ffffffffc0202f08:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202f0a:	a1dfd0ef          	jal	ffffffffc0200926 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202f0e:	000b3783          	ld	a5,0(s6)
ffffffffc0202f12:	6522                	ld	a0,8(sp)
ffffffffc0202f14:	4585                	li	a1,1
ffffffffc0202f16:	739c                	ld	a5,32(a5)
ffffffffc0202f18:	9782                	jalr	a5
        intr_enable();
ffffffffc0202f1a:	a07fd0ef          	jal	ffffffffc0200920 <intr_enable>
    boot_pgdir_va[0] = 0;
ffffffffc0202f1e:	609c                	ld	a5,0(s1)
ffffffffc0202f20:	0007b023          	sd	zero,0(a5)
    asm volatile("sfence.vma" ::: "memory");
ffffffffc0202f24:	12000073          	sfence.vma
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202f28:	100027f3          	csrr	a5,sstatus
ffffffffc0202f2c:	8b89                	andi	a5,a5,2
ffffffffc0202f2e:	d40786e3          	beqz	a5,ffffffffc0202c7a <pmm_init+0x422>
        intr_disable();
ffffffffc0202f32:	9f5fd0ef          	jal	ffffffffc0200926 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202f36:	000b3783          	ld	a5,0(s6)
ffffffffc0202f3a:	779c                	ld	a5,40(a5)
ffffffffc0202f3c:	9782                	jalr	a5
ffffffffc0202f3e:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202f40:	9e1fd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202f44:	b381                	j	ffffffffc0202c84 <pmm_init+0x42c>
ffffffffc0202f46:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202f48:	9dffd0ef          	jal	ffffffffc0200926 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202f4c:	000b3783          	ld	a5,0(s6)
ffffffffc0202f50:	6522                	ld	a0,8(sp)
ffffffffc0202f52:	4585                	li	a1,1
ffffffffc0202f54:	739c                	ld	a5,32(a5)
ffffffffc0202f56:	9782                	jalr	a5
        intr_enable();
ffffffffc0202f58:	9c9fd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202f5c:	b9e1                	j	ffffffffc0202c34 <pmm_init+0x3dc>
        intr_disable();
ffffffffc0202f5e:	9c9fd0ef          	jal	ffffffffc0200926 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202f62:	000b3783          	ld	a5,0(s6)
ffffffffc0202f66:	779c                	ld	a5,40(a5)
ffffffffc0202f68:	9782                	jalr	a5
ffffffffc0202f6a:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0202f6c:	9b5fd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202f70:	bb25                	j	ffffffffc0202ca8 <pmm_init+0x450>
        intr_disable();
ffffffffc0202f72:	9b5fd0ef          	jal	ffffffffc0200926 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202f76:	000b3783          	ld	a5,0(s6)
ffffffffc0202f7a:	4505                	li	a0,1
ffffffffc0202f7c:	6f9c                	ld	a5,24(a5)
ffffffffc0202f7e:	9782                	jalr	a5
ffffffffc0202f80:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202f82:	99ffd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202f86:	b361                	j	ffffffffc0202d0e <pmm_init+0x4b6>
        intr_disable();
ffffffffc0202f88:	99ffd0ef          	jal	ffffffffc0200926 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202f8c:	000b3783          	ld	a5,0(s6)
ffffffffc0202f90:	4585                	li	a1,1
ffffffffc0202f92:	8522                	mv	a0,s0
ffffffffc0202f94:	739c                	ld	a5,32(a5)
ffffffffc0202f96:	9782                	jalr	a5
        intr_enable();
ffffffffc0202f98:	989fd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202f9c:	bd2d                	j	ffffffffc0202dd6 <pmm_init+0x57e>
        intr_disable();
ffffffffc0202f9e:	989fd0ef          	jal	ffffffffc0200926 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202fa2:	000b3783          	ld	a5,0(s6)
ffffffffc0202fa6:	779c                	ld	a5,40(a5)
ffffffffc0202fa8:	9782                	jalr	a5
ffffffffc0202faa:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202fac:	975fd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202fb0:	b565                	j	ffffffffc0202e58 <pmm_init+0x600>
ffffffffc0202fb2:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202fb4:	973fd0ef          	jal	ffffffffc0200926 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202fb8:	000b3783          	ld	a5,0(s6)
ffffffffc0202fbc:	6522                	ld	a0,8(sp)
ffffffffc0202fbe:	4585                	li	a1,1
ffffffffc0202fc0:	739c                	ld	a5,32(a5)
ffffffffc0202fc2:	9782                	jalr	a5
        intr_enable();
ffffffffc0202fc4:	95dfd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202fc8:	bd8d                	j	ffffffffc0202e3a <pmm_init+0x5e2>
ffffffffc0202fca:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202fcc:	95bfd0ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc0202fd0:	000b3783          	ld	a5,0(s6)
ffffffffc0202fd4:	6522                	ld	a0,8(sp)
ffffffffc0202fd6:	4585                	li	a1,1
ffffffffc0202fd8:	739c                	ld	a5,32(a5)
ffffffffc0202fda:	9782                	jalr	a5
        intr_enable();
ffffffffc0202fdc:	945fd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0202fe0:	b525                	j	ffffffffc0202e08 <pmm_init+0x5b0>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0202fe2:	86a2                	mv	a3,s0
ffffffffc0202fe4:	00004617          	auipc	a2,0x4
ffffffffc0202fe8:	33460613          	addi	a2,a2,820 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0202fec:	27500593          	li	a1,629
ffffffffc0202ff0:	00004517          	auipc	a0,0x4
ffffffffc0202ff4:	47050513          	addi	a0,a0,1136 # ffffffffc0207460 <etext+0xe92>
ffffffffc0202ff8:	c46fd0ef          	jal	ffffffffc020043e <__panic>
ffffffffc0202ffc:	00005697          	auipc	a3,0x5
ffffffffc0203000:	9e468693          	addi	a3,a3,-1564 # ffffffffc02079e0 <etext+0x1412>
ffffffffc0203004:	00004617          	auipc	a2,0x4
ffffffffc0203008:	f6460613          	addi	a2,a2,-156 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020300c:	27500593          	li	a1,629
ffffffffc0203010:	00004517          	auipc	a0,0x4
ffffffffc0203014:	45050513          	addi	a0,a0,1104 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203018:	c26fd0ef          	jal	ffffffffc020043e <__panic>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc020301c:	00005697          	auipc	a3,0x5
ffffffffc0203020:	a0468693          	addi	a3,a3,-1532 # ffffffffc0207a20 <etext+0x1452>
ffffffffc0203024:	00004617          	auipc	a2,0x4
ffffffffc0203028:	f4460613          	addi	a2,a2,-188 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020302c:	27600593          	li	a1,630
ffffffffc0203030:	00004517          	auipc	a0,0x4
ffffffffc0203034:	43050513          	addi	a0,a0,1072 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203038:	c06fd0ef          	jal	ffffffffc020043e <__panic>
ffffffffc020303c:	e53fe0ef          	jal	ffffffffc0201e8e <pa2page.part.0>
        panic("page_init: insufficient memory for Page descriptors");
ffffffffc0203040:	00004617          	auipc	a2,0x4
ffffffffc0203044:	59860613          	addi	a2,a2,1432 # ffffffffc02075d8 <etext+0x100a>
ffffffffc0203048:	08c00593          	li	a1,140
ffffffffc020304c:	00004517          	auipc	a0,0x4
ffffffffc0203050:	41450513          	addi	a0,a0,1044 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203054:	beafd0ef          	jal	ffffffffc020043e <__panic>
        panic("page_init: kernel end is outside the mapped memory");
ffffffffc0203058:	00004617          	auipc	a2,0x4
ffffffffc020305c:	54860613          	addi	a2,a2,1352 # ffffffffc02075a0 <etext+0xfd2>
ffffffffc0203060:	08100593          	li	a1,129
ffffffffc0203064:	00004517          	auipc	a0,0x4
ffffffffc0203068:	3fc50513          	addi	a0,a0,1020 # ffffffffc0207460 <etext+0xe92>
ffffffffc020306c:	bd2fd0ef          	jal	ffffffffc020043e <__panic>
        panic("page_init: memory base does not match the boot layout");
ffffffffc0203070:	00004617          	auipc	a2,0x4
ffffffffc0203074:	49060613          	addi	a2,a2,1168 # ffffffffc0207500 <etext+0xf32>
ffffffffc0203078:	06700593          	li	a1,103
ffffffffc020307c:	00004517          	auipc	a0,0x4
ffffffffc0203080:	3e450513          	addi	a0,a0,996 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203084:	bbafd0ef          	jal	ffffffffc020043e <__panic>
        panic("page_init: invalid physical memory information");
ffffffffc0203088:	00004617          	auipc	a2,0x4
ffffffffc020308c:	44860613          	addi	a2,a2,1096 # ffffffffc02074d0 <etext+0xf02>
ffffffffc0203090:	06200593          	li	a1,98
ffffffffc0203094:	00004517          	auipc	a0,0x4
ffffffffc0203098:	3cc50513          	addi	a0,a0,972 # ffffffffc0207460 <etext+0xe92>
ffffffffc020309c:	ba2fd0ef          	jal	ffffffffc020043e <__panic>
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc02030a0:	00004617          	auipc	a2,0x4
ffffffffc02030a4:	31860613          	addi	a2,a2,792 # ffffffffc02073b8 <etext+0xdea>
ffffffffc02030a8:	0eb00593          	li	a1,235
ffffffffc02030ac:	00004517          	auipc	a0,0x4
ffffffffc02030b0:	3b450513          	addi	a0,a0,948 # ffffffffc0207460 <etext+0xe92>
ffffffffc02030b4:	b8afd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p) == 1);
ffffffffc02030b8:	00005697          	auipc	a3,0x5
ffffffffc02030bc:	9d868693          	addi	a3,a3,-1576 # ffffffffc0207a90 <etext+0x14c2>
ffffffffc02030c0:	00004617          	auipc	a2,0x4
ffffffffc02030c4:	ea860613          	addi	a2,a2,-344 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02030c8:	27e00593          	li	a1,638
ffffffffc02030cc:	00004517          	auipc	a0,0x4
ffffffffc02030d0:	39450513          	addi	a0,a0,916 # ffffffffc0207460 <etext+0xe92>
ffffffffc02030d4:	b6afd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc02030d8:	00005697          	auipc	a3,0x5
ffffffffc02030dc:	9d068693          	addi	a3,a3,-1584 # ffffffffc0207aa8 <etext+0x14da>
ffffffffc02030e0:	00004617          	auipc	a2,0x4
ffffffffc02030e4:	e8860613          	addi	a2,a2,-376 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02030e8:	27f00593          	li	a1,639
ffffffffc02030ec:	00004517          	auipc	a0,0x4
ffffffffc02030f0:	37450513          	addi	a0,a0,884 # ffffffffc0207460 <etext+0xe92>
ffffffffc02030f4:	b4afd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p) == 2);
ffffffffc02030f8:	00005697          	auipc	a3,0x5
ffffffffc02030fc:	9f868693          	addi	a3,a3,-1544 # ffffffffc0207af0 <etext+0x1522>
ffffffffc0203100:	00004617          	auipc	a2,0x4
ffffffffc0203104:	e6860613          	addi	a2,a2,-408 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203108:	28000593          	li	a1,640
ffffffffc020310c:	00004517          	auipc	a0,0x4
ffffffffc0203110:	35450513          	addi	a0,a0,852 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203114:	b2afd0ef          	jal	ffffffffc020043e <__panic>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc0203118:	00005697          	auipc	a3,0x5
ffffffffc020311c:	a0868693          	addi	a3,a3,-1528 # ffffffffc0207b20 <etext+0x1552>
ffffffffc0203120:	00004617          	auipc	a2,0x4
ffffffffc0203124:	e4860613          	addi	a2,a2,-440 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203128:	28400593          	li	a1,644
ffffffffc020312c:	00004517          	auipc	a0,0x4
ffffffffc0203130:	33450513          	addi	a0,a0,820 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203134:	b0afd0ef          	jal	ffffffffc020043e <__panic>
    assert(boot_pgdir_va[0] == 0);
ffffffffc0203138:	00005697          	auipc	a3,0x5
ffffffffc020313c:	90068693          	addi	a3,a3,-1792 # ffffffffc0207a38 <etext+0x146a>
ffffffffc0203140:	00004617          	auipc	a2,0x4
ffffffffc0203144:	e2860613          	addi	a2,a2,-472 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203148:	27900593          	li	a1,633
ffffffffc020314c:	00004517          	auipc	a0,0x4
ffffffffc0203150:	31450513          	addi	a0,a0,788 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203154:	aeafd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc0203158:	00005697          	auipc	a3,0x5
ffffffffc020315c:	8f868693          	addi	a3,a3,-1800 # ffffffffc0207a50 <etext+0x1482>
ffffffffc0203160:	00004617          	auipc	a2,0x4
ffffffffc0203164:	e0860613          	addi	a2,a2,-504 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203168:	27d00593          	li	a1,637
ffffffffc020316c:	00004517          	auipc	a0,0x4
ffffffffc0203170:	2f450513          	addi	a0,a0,756 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203174:	acafd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc0203178:	00004697          	auipc	a3,0x4
ffffffffc020317c:	7f068693          	addi	a3,a3,2032 # ffffffffc0207968 <etext+0x139a>
ffffffffc0203180:	00004617          	auipc	a2,0x4
ffffffffc0203184:	de860613          	addi	a2,a2,-536 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203188:	25e00593          	li	a1,606
ffffffffc020318c:	00004517          	auipc	a0,0x4
ffffffffc0203190:	2d450513          	addi	a0,a0,724 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203194:	aaafd0ef          	jal	ffffffffc020043e <__panic>
    assert(strlen((const char *)0x100) == 0);
ffffffffc0203198:	00005697          	auipc	a3,0x5
ffffffffc020319c:	9c068693          	addi	a3,a3,-1600 # ffffffffc0207b58 <etext+0x158a>
ffffffffc02031a0:	00004617          	auipc	a2,0x4
ffffffffc02031a4:	dc860613          	addi	a2,a2,-568 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02031a8:	28700593          	li	a1,647
ffffffffc02031ac:	00004517          	auipc	a0,0x4
ffffffffc02031b0:	2b450513          	addi	a0,a0,692 # ffffffffc0207460 <etext+0xe92>
ffffffffc02031b4:	a8afd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p2) == 0);
ffffffffc02031b8:	00004697          	auipc	a3,0x4
ffffffffc02031bc:	76868693          	addi	a3,a3,1896 # ffffffffc0207920 <etext+0x1352>
ffffffffc02031c0:	00004617          	auipc	a2,0x4
ffffffffc02031c4:	da860613          	addi	a2,a2,-600 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02031c8:	25c00593          	li	a1,604
ffffffffc02031cc:	00004517          	auipc	a0,0x4
ffffffffc02031d0:	29450513          	addi	a0,a0,660 # ffffffffc0207460 <etext+0xe92>
ffffffffc02031d4:	a6afd0ef          	jal	ffffffffc020043e <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc02031d8:	00004697          	auipc	a3,0x4
ffffffffc02031dc:	7c068693          	addi	a3,a3,1984 # ffffffffc0207998 <etext+0x13ca>
ffffffffc02031e0:	00004617          	auipc	a2,0x4
ffffffffc02031e4:	d8860613          	addi	a2,a2,-632 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02031e8:	29000593          	li	a1,656
ffffffffc02031ec:	00004517          	auipc	a0,0x4
ffffffffc02031f0:	27450513          	addi	a0,a0,628 # ffffffffc0207460 <etext+0xe92>
ffffffffc02031f4:	a4afd0ef          	jal	ffffffffc020043e <__panic>
        panic("page_init: no manageable memory for the kernel");
ffffffffc02031f8:	00004617          	auipc	a2,0x4
ffffffffc02031fc:	37860613          	addi	a2,a2,888 # ffffffffc0207570 <etext+0xfa2>
ffffffffc0203200:	07900593          	li	a1,121
ffffffffc0203204:	00004517          	auipc	a0,0x4
ffffffffc0203208:	25c50513          	addi	a0,a0,604 # ffffffffc0207460 <etext+0xe92>
ffffffffc020320c:	a32fd0ef          	jal	ffffffffc020043e <__panic>
    assert((*ptep & PTE_U) == 0);
ffffffffc0203210:	00004697          	auipc	a3,0x4
ffffffffc0203214:	72868693          	addi	a3,a3,1832 # ffffffffc0207938 <etext+0x136a>
ffffffffc0203218:	00004617          	auipc	a2,0x4
ffffffffc020321c:	d5060613          	addi	a2,a2,-688 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203220:	25400593          	li	a1,596
ffffffffc0203224:	00004517          	auipc	a0,0x4
ffffffffc0203228:	23c50513          	addi	a0,a0,572 # ffffffffc0207460 <etext+0xe92>
ffffffffc020322c:	a12fd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p1) == 1);
ffffffffc0203230:	00004697          	auipc	a3,0x4
ffffffffc0203234:	59068693          	addi	a3,a3,1424 # ffffffffc02077c0 <etext+0x11f2>
ffffffffc0203238:	00004617          	auipc	a2,0x4
ffffffffc020323c:	d3060613          	addi	a2,a2,-720 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203240:	25700593          	li	a1,599
ffffffffc0203244:	00004517          	auipc	a0,0x4
ffffffffc0203248:	21c50513          	addi	a0,a0,540 # ffffffffc0207460 <etext+0xe92>
ffffffffc020324c:	9f2fd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p2) == 0);
ffffffffc0203250:	00004697          	auipc	a3,0x4
ffffffffc0203254:	6d068693          	addi	a3,a3,1744 # ffffffffc0207920 <etext+0x1352>
ffffffffc0203258:	00004617          	auipc	a2,0x4
ffffffffc020325c:	d1060613          	addi	a2,a2,-752 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203260:	25800593          	li	a1,600
ffffffffc0203264:	00004517          	auipc	a0,0x4
ffffffffc0203268:	1fc50513          	addi	a0,a0,508 # ffffffffc0207460 <etext+0xe92>
ffffffffc020326c:	9d2fd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p1) == 0);
ffffffffc0203270:	00004697          	auipc	a3,0x4
ffffffffc0203274:	6e068693          	addi	a3,a3,1760 # ffffffffc0207950 <etext+0x1382>
ffffffffc0203278:	00004617          	auipc	a2,0x4
ffffffffc020327c:	cf060613          	addi	a2,a2,-784 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203280:	25b00593          	li	a1,603
ffffffffc0203284:	00004517          	auipc	a0,0x4
ffffffffc0203288:	1dc50513          	addi	a0,a0,476 # ffffffffc0207460 <etext+0xe92>
ffffffffc020328c:	9b2fd0ef          	jal	ffffffffc020043e <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc0203290:	00004697          	auipc	a3,0x4
ffffffffc0203294:	70868693          	addi	a3,a3,1800 # ffffffffc0207998 <etext+0x13ca>
ffffffffc0203298:	00004617          	auipc	a2,0x4
ffffffffc020329c:	cd060613          	addi	a2,a2,-816 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02032a0:	26600593          	li	a1,614
ffffffffc02032a4:	00004517          	auipc	a0,0x4
ffffffffc02032a8:	1bc50513          	addi	a0,a0,444 # ffffffffc0207460 <etext+0xe92>
ffffffffc02032ac:	992fd0ef          	jal	ffffffffc020043e <__panic>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc02032b0:	00004697          	auipc	a3,0x4
ffffffffc02032b4:	5f068693          	addi	a3,a3,1520 # ffffffffc02078a0 <etext+0x12d2>
ffffffffc02032b8:	00004617          	auipc	a2,0x4
ffffffffc02032bc:	cb060613          	addi	a2,a2,-848 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02032c0:	24c00593          	li	a1,588
ffffffffc02032c4:	00004517          	auipc	a0,0x4
ffffffffc02032c8:	19c50513          	addi	a0,a0,412 # ffffffffc0207460 <etext+0xe92>
ffffffffc02032cc:	972fd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p2) == 1);
ffffffffc02032d0:	00004697          	auipc	a3,0x4
ffffffffc02032d4:	5f068693          	addi	a3,a3,1520 # ffffffffc02078c0 <etext+0x12f2>
ffffffffc02032d8:	00004617          	auipc	a2,0x4
ffffffffc02032dc:	c9060613          	addi	a2,a2,-880 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02032e0:	24d00593          	li	a1,589
ffffffffc02032e4:	00004517          	auipc	a0,0x4
ffffffffc02032e8:	17c50513          	addi	a0,a0,380 # ffffffffc0207460 <etext+0xe92>
ffffffffc02032ec:	952fd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc02032f0:	00004697          	auipc	a3,0x4
ffffffffc02032f4:	5e868693          	addi	a3,a3,1512 # ffffffffc02078d8 <etext+0x130a>
ffffffffc02032f8:	00004617          	auipc	a2,0x4
ffffffffc02032fc:	c7060613          	addi	a2,a2,-912 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203300:	24f00593          	li	a1,591
ffffffffc0203304:	00004517          	auipc	a0,0x4
ffffffffc0203308:	15c50513          	addi	a0,a0,348 # ffffffffc0207460 <etext+0xe92>
ffffffffc020330c:	932fd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p1) == 2);
ffffffffc0203310:	00004697          	auipc	a3,0x4
ffffffffc0203314:	5f868693          	addi	a3,a3,1528 # ffffffffc0207908 <etext+0x133a>
ffffffffc0203318:	00004617          	auipc	a2,0x4
ffffffffc020331c:	c5060613          	addi	a2,a2,-944 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203320:	25000593          	li	a1,592
ffffffffc0203324:	00004517          	auipc	a0,0x4
ffffffffc0203328:	13c50513          	addi	a0,a0,316 # ffffffffc0207460 <etext+0xe92>
ffffffffc020332c:	912fd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p2) == 0);
ffffffffc0203330:	00004697          	auipc	a3,0x4
ffffffffc0203334:	5f068693          	addi	a3,a3,1520 # ffffffffc0207920 <etext+0x1352>
ffffffffc0203338:	00004617          	auipc	a2,0x4
ffffffffc020333c:	c3060613          	addi	a2,a2,-976 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203340:	25100593          	li	a1,593
ffffffffc0203344:	00004517          	auipc	a0,0x4
ffffffffc0203348:	11c50513          	addi	a0,a0,284 # ffffffffc0207460 <etext+0xe92>
ffffffffc020334c:	8f2fd0ef          	jal	ffffffffc020043e <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0203350:	00004697          	auipc	a3,0x4
ffffffffc0203354:	4f868693          	addi	a3,a3,1272 # ffffffffc0207848 <etext+0x127a>
ffffffffc0203358:	00004617          	auipc	a2,0x4
ffffffffc020335c:	c1060613          	addi	a2,a2,-1008 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203360:	25200593          	li	a1,594
ffffffffc0203364:	00004517          	auipc	a0,0x4
ffffffffc0203368:	0fc50513          	addi	a0,a0,252 # ffffffffc0207460 <etext+0xe92>
ffffffffc020336c:	8d2fd0ef          	jal	ffffffffc020043e <__panic>
    assert(pte2page(*ptep) == p1);
ffffffffc0203370:	00004697          	auipc	a3,0x4
ffffffffc0203374:	43868693          	addi	a3,a3,1080 # ffffffffc02077a8 <etext+0x11da>
ffffffffc0203378:	00004617          	auipc	a2,0x4
ffffffffc020337c:	bf060613          	addi	a2,a2,-1040 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203380:	25300593          	li	a1,595
ffffffffc0203384:	00004517          	auipc	a0,0x4
ffffffffc0203388:	0dc50513          	addi	a0,a0,220 # ffffffffc0207460 <etext+0xe92>
ffffffffc020338c:	8b2fd0ef          	jal	ffffffffc020043e <__panic>
    return KADDR(page2pa(page));
ffffffffc0203390:	00004617          	auipc	a2,0x4
ffffffffc0203394:	f8860613          	addi	a2,a2,-120 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0203398:	07400593          	li	a1,116
ffffffffc020339c:	00004517          	auipc	a0,0x4
ffffffffc02033a0:	fa450513          	addi	a0,a0,-92 # ffffffffc0207340 <etext+0xd72>
ffffffffc02033a4:	89afd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_ref(p1) == 1);
ffffffffc02033a8:	00004697          	auipc	a3,0x4
ffffffffc02033ac:	41868693          	addi	a3,a3,1048 # ffffffffc02077c0 <etext+0x11f2>
ffffffffc02033b0:	00004617          	auipc	a2,0x4
ffffffffc02033b4:	bb860613          	addi	a2,a2,-1096 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02033b8:	24100593          	li	a1,577
ffffffffc02033bc:	00004517          	auipc	a0,0x4
ffffffffc02033c0:	0a450513          	addi	a0,a0,164 # ffffffffc0207460 <etext+0xe92>
ffffffffc02033c4:	87afd0ef          	jal	ffffffffc020043e <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc02033c8:	00004617          	auipc	a2,0x4
ffffffffc02033cc:	f5060613          	addi	a2,a2,-176 # ffffffffc0207318 <etext+0xd4a>
ffffffffc02033d0:	24300593          	li	a1,579
ffffffffc02033d4:	00004517          	auipc	a0,0x4
ffffffffc02033d8:	08c50513          	addi	a0,a0,140 # ffffffffc0207460 <etext+0xe92>
ffffffffc02033dc:	862fd0ef          	jal	ffffffffc020043e <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc02033e0:	86d6                	mv	a3,s5
ffffffffc02033e2:	00004617          	auipc	a2,0x4
ffffffffc02033e6:	f3660613          	addi	a2,a2,-202 # ffffffffc0207318 <etext+0xd4a>
ffffffffc02033ea:	24400593          	li	a1,580
ffffffffc02033ee:	00004517          	auipc	a0,0x4
ffffffffc02033f2:	07250513          	addi	a0,a0,114 # ffffffffc0207460 <etext+0xe92>
ffffffffc02033f6:	848fd0ef          	jal	ffffffffc020043e <__panic>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc02033fa:	00004697          	auipc	a3,0x4
ffffffffc02033fe:	3de68693          	addi	a3,a3,990 # ffffffffc02077d8 <etext+0x120a>
ffffffffc0203402:	00004617          	auipc	a2,0x4
ffffffffc0203406:	b6660613          	addi	a2,a2,-1178 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020340a:	24500593          	li	a1,581
ffffffffc020340e:	00004517          	auipc	a0,0x4
ffffffffc0203412:	05250513          	addi	a0,a0,82 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203416:	828fd0ef          	jal	ffffffffc020043e <__panic>
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc020341a:	00004697          	auipc	a3,0x4
ffffffffc020341e:	3ee68693          	addi	a3,a3,1006 # ffffffffc0207808 <etext+0x123a>
ffffffffc0203422:	00004617          	auipc	a2,0x4
ffffffffc0203426:	b4660613          	addi	a2,a2,-1210 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020342a:	24800593          	li	a1,584
ffffffffc020342e:	00004517          	auipc	a0,0x4
ffffffffc0203432:	03250513          	addi	a0,a0,50 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203436:	808fd0ef          	jal	ffffffffc020043e <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc020343a:	00004697          	auipc	a3,0x4
ffffffffc020343e:	40e68693          	addi	a3,a3,1038 # ffffffffc0207848 <etext+0x127a>
ffffffffc0203442:	00004617          	auipc	a2,0x4
ffffffffc0203446:	b2660613          	addi	a2,a2,-1242 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020344a:	24900593          	li	a1,585
ffffffffc020344e:	00004517          	auipc	a0,0x4
ffffffffc0203452:	01250513          	addi	a0,a0,18 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203456:	fe9fc0ef          	jal	ffffffffc020043e <__panic>
    assert(*ptep & PTE_U);
ffffffffc020345a:	00004697          	auipc	a3,0x4
ffffffffc020345e:	42668693          	addi	a3,a3,1062 # ffffffffc0207880 <etext+0x12b2>
ffffffffc0203462:	00004617          	auipc	a2,0x4
ffffffffc0203466:	b0660613          	addi	a2,a2,-1274 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020346a:	24a00593          	li	a1,586
ffffffffc020346e:	00004517          	auipc	a0,0x4
ffffffffc0203472:	ff250513          	addi	a0,a0,-14 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203476:	fc9fc0ef          	jal	ffffffffc020043e <__panic>
    assert(*ptep & PTE_W);
ffffffffc020347a:	00004697          	auipc	a3,0x4
ffffffffc020347e:	41668693          	addi	a3,a3,1046 # ffffffffc0207890 <etext+0x12c2>
ffffffffc0203482:	00004617          	auipc	a2,0x4
ffffffffc0203486:	ae660613          	addi	a2,a2,-1306 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020348a:	24b00593          	li	a1,587
ffffffffc020348e:	00004517          	auipc	a0,0x4
ffffffffc0203492:	fd250513          	addi	a0,a0,-46 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203496:	fa9fc0ef          	jal	ffffffffc020043e <__panic>
    assert(npage <= KERNTOP / PGSIZE);
ffffffffc020349a:	00004697          	auipc	a3,0x4
ffffffffc020349e:	21e68693          	addi	a3,a3,542 # ffffffffc02076b8 <etext+0x10ea>
ffffffffc02034a2:	00004617          	auipc	a2,0x4
ffffffffc02034a6:	ac660613          	addi	a2,a2,-1338 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02034aa:	23600593          	li	a1,566
ffffffffc02034ae:	00004517          	auipc	a0,0x4
ffffffffc02034b2:	fb250513          	addi	a0,a0,-78 # ffffffffc0207460 <etext+0xe92>
ffffffffc02034b6:	f89fc0ef          	jal	ffffffffc020043e <__panic>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc02034ba:	00004697          	auipc	a3,0x4
ffffffffc02034be:	21e68693          	addi	a3,a3,542 # ffffffffc02076d8 <etext+0x110a>
ffffffffc02034c2:	00004617          	auipc	a2,0x4
ffffffffc02034c6:	aa660613          	addi	a2,a2,-1370 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02034ca:	23700593          	li	a1,567
ffffffffc02034ce:	00004517          	auipc	a0,0x4
ffffffffc02034d2:	f9250513          	addi	a0,a0,-110 # ffffffffc0207460 <etext+0xe92>
ffffffffc02034d6:	f69fc0ef          	jal	ffffffffc020043e <__panic>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc02034da:	00004697          	auipc	a3,0x4
ffffffffc02034de:	23e68693          	addi	a3,a3,574 # ffffffffc0207718 <etext+0x114a>
ffffffffc02034e2:	00004617          	auipc	a2,0x4
ffffffffc02034e6:	a8660613          	addi	a2,a2,-1402 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02034ea:	23800593          	li	a1,568
ffffffffc02034ee:	00004517          	auipc	a0,0x4
ffffffffc02034f2:	f7250513          	addi	a0,a0,-142 # ffffffffc0207460 <etext+0xe92>
ffffffffc02034f6:	f49fc0ef          	jal	ffffffffc020043e <__panic>
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc02034fa:	00004697          	auipc	a3,0x4
ffffffffc02034fe:	24e68693          	addi	a3,a3,590 # ffffffffc0207748 <etext+0x117a>
ffffffffc0203502:	00004617          	auipc	a2,0x4
ffffffffc0203506:	a6660613          	addi	a2,a2,-1434 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020350a:	23c00593          	li	a1,572
ffffffffc020350e:	00004517          	auipc	a0,0x4
ffffffffc0203512:	f5250513          	addi	a0,a0,-174 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203516:	f29fc0ef          	jal	ffffffffc020043e <__panic>
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc020351a:	00004697          	auipc	a3,0x4
ffffffffc020351e:	25e68693          	addi	a3,a3,606 # ffffffffc0207778 <etext+0x11aa>
ffffffffc0203522:	00004617          	auipc	a2,0x4
ffffffffc0203526:	a4660613          	addi	a2,a2,-1466 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020352a:	23f00593          	li	a1,575
ffffffffc020352e:	00004517          	auipc	a0,0x4
ffffffffc0203532:	f3250513          	addi	a0,a0,-206 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203536:	f09fc0ef          	jal	ffffffffc020043e <__panic>
ffffffffc020353a:	971fe0ef          	jal	ffffffffc0201eaa <pte2page.part.0>
    assert(pte2page(*ptep) == p1);
ffffffffc020353e:	00004697          	auipc	a3,0x4
ffffffffc0203542:	26a68693          	addi	a3,a3,618 # ffffffffc02077a8 <etext+0x11da>
ffffffffc0203546:	00004617          	auipc	a2,0x4
ffffffffc020354a:	a2260613          	addi	a2,a2,-1502 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020354e:	24000593          	li	a1,576
ffffffffc0203552:	00004517          	auipc	a0,0x4
ffffffffc0203556:	f0e50513          	addi	a0,a0,-242 # ffffffffc0207460 <etext+0xe92>
ffffffffc020355a:	ee5fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc020355e <copy_range>:
    for (uintptr_t la = start; la < end; la += PGSIZE) {
ffffffffc020355e:	1ed67e63          	bgeu	a2,a3,ffffffffc020375a <copy_range+0x1fc>
ffffffffc0203562:	57fd                	li	a5,-1
{
ffffffffc0203564:	7119                	addi	sp,sp,-128
ffffffffc0203566:	83b1                	srli	a5,a5,0xc
ffffffffc0203568:	f8a2                	sd	s0,112(sp)
ffffffffc020356a:	f0ca                	sd	s2,96(sp)
ffffffffc020356c:	ecce                	sd	s3,88(sp)
ffffffffc020356e:	e8d2                	sd	s4,80(sp)
ffffffffc0203570:	e4d6                	sd	s5,72(sp)
ffffffffc0203572:	e0da                	sd	s6,64(sp)
ffffffffc0203574:	fc5e                	sd	s7,56(sp)
ffffffffc0203576:	f862                	sd	s8,48(sp)
ffffffffc0203578:	fc86                	sd	ra,120(sp)
ffffffffc020357a:	f4a6                	sd	s1,104(sp)
ffffffffc020357c:	f466                	sd	s9,40(sp)
ffffffffc020357e:	f06a                	sd	s10,32(sp)
ffffffffc0203580:	ec6e                	sd	s11,24(sp)
ffffffffc0203582:	8432                	mv	s0,a2
ffffffffc0203584:	8936                	mv	s2,a3
ffffffffc0203586:	8aaa                	mv	s5,a0
ffffffffc0203588:	89ae                	mv	s3,a1
ffffffffc020358a:	8a3a                	mv	s4,a4
    return page - pages + nbase;
ffffffffc020358c:	000b7b97          	auipc	s7,0xb7
ffffffffc0203590:	b0cb8b93          	addi	s7,s7,-1268 # ffffffffc02ba098 <pages>
    return KADDR(page2pa(page));
ffffffffc0203594:	000b7b17          	auipc	s6,0xb7
ffffffffc0203598:	afcb0b13          	addi	s6,s6,-1284 # ffffffffc02ba090 <npage>
ffffffffc020359c:	e43e                	sd	a5,8(sp)
        page = pmm_manager->alloc_pages(n);
ffffffffc020359e:	000b7c17          	auipc	s8,0xb7
ffffffffc02035a2:	ad2c0c13          	addi	s8,s8,-1326 # ffffffffc02ba070 <pmm_manager>
        pte_t *ptep = get_pte(from, la, 0);
ffffffffc02035a6:	4601                	li	a2,0
ffffffffc02035a8:	85a2                	mv	a1,s0
ffffffffc02035aa:	854e                	mv	a0,s3
ffffffffc02035ac:	9d3fe0ef          	jal	ffffffffc0201f7e <get_pte>
ffffffffc02035b0:	84aa                	mv	s1,a0
        if (ptep == NULL || (*ptep & PTE_V) == 0) {
ffffffffc02035b2:	10050863          	beqz	a0,ffffffffc02036c2 <copy_range+0x164>
ffffffffc02035b6:	00053c83          	ld	s9,0(a0)
ffffffffc02035ba:	001cf713          	andi	a4,s9,1
ffffffffc02035be:	10070263          	beqz	a4,ffffffffc02036c2 <copy_range+0x164>
        if (share) {
ffffffffc02035c2:	080a0063          	beqz	s4,ffffffffc0203642 <copy_range+0xe4>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02035c6:	100026f3          	csrr	a3,sstatus
ffffffffc02035ca:	8a89                	andi	a3,a3,2
    return 0;
ffffffffc02035cc:	4d01                	li	s10,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02035ce:	14069363          	bnez	a3,ffffffffc0203714 <copy_range+0x1b6>
            if ((pte & PTE_COW) != 0 ||
ffffffffc02035d2:	100cf693          	andi	a3,s9,256
ffffffffc02035d6:	e2ad                	bnez	a3,ffffffffc0203638 <copy_range+0xda>
                (pte & (PTE_U | PTE_W)) == (PTE_U | PTE_W)) {
ffffffffc02035d8:	014cf693          	andi	a3,s9,20
            if ((pte & PTE_COW) != 0 ||
ffffffffc02035dc:	4651                	li	a2,20
            pte_t shared_pte = pte;
ffffffffc02035de:	8de6                	mv	s11,s9
            if ((pte & PTE_COW) != 0 ||
ffffffffc02035e0:	04c68c63          	beq	a3,a2,ffffffffc0203638 <copy_range+0xda>
    if (!(pte & PTE_V))
ffffffffc02035e4:	18070063          	beqz	a4,ffffffffc0203764 <copy_range+0x206>
    if (PPN(pa) >= npage)
ffffffffc02035e8:	000b3683          	ld	a3,0(s6)
    return pa2page(PTE_ADDR(pte));
ffffffffc02035ec:	002c9713          	slli	a4,s9,0x2
ffffffffc02035f0:	8331                	srli	a4,a4,0xc
    if (PPN(pa) >= npage)
ffffffffc02035f2:	16d77763          	bgeu	a4,a3,ffffffffc0203760 <copy_range+0x202>
    return &pages[PPN(pa) - nbase];
ffffffffc02035f6:	000bb583          	ld	a1,0(s7)
ffffffffc02035fa:	fff807b7          	lui	a5,0xfff80
ffffffffc02035fe:	973e                	add	a4,a4,a5
ffffffffc0203600:	071a                	slli	a4,a4,0x6
            int ret = page_insert(to, pte2page(pte), la,
ffffffffc0203602:	95ba                	add	a1,a1,a4
ffffffffc0203604:	3ffdf693          	andi	a3,s11,1023
ffffffffc0203608:	8622                	mv	a2,s0
ffffffffc020360a:	8556                	mv	a0,s5
ffffffffc020360c:	912ff0ef          	jal	ffffffffc020271e <page_insert>
ffffffffc0203610:	872a                	mv	a4,a0
            if (ret == 0 && shared_pte != pte) {
ffffffffc0203612:	cd55                	beqz	a0,ffffffffc02036ce <copy_range+0x170>
    if (flag)
ffffffffc0203614:	0c0d1c63          	bnez	s10,ffffffffc02036ec <copy_range+0x18e>
}
ffffffffc0203618:	70e6                	ld	ra,120(sp)
ffffffffc020361a:	7446                	ld	s0,112(sp)
ffffffffc020361c:	74a6                	ld	s1,104(sp)
ffffffffc020361e:	7906                	ld	s2,96(sp)
ffffffffc0203620:	69e6                	ld	s3,88(sp)
ffffffffc0203622:	6a46                	ld	s4,80(sp)
ffffffffc0203624:	6aa6                	ld	s5,72(sp)
ffffffffc0203626:	6b06                	ld	s6,64(sp)
ffffffffc0203628:	7be2                	ld	s7,56(sp)
ffffffffc020362a:	7c42                	ld	s8,48(sp)
ffffffffc020362c:	7ca2                	ld	s9,40(sp)
ffffffffc020362e:	7d02                	ld	s10,32(sp)
ffffffffc0203630:	6de2                	ld	s11,24(sp)
ffffffffc0203632:	853a                	mv	a0,a4
ffffffffc0203634:	6109                	addi	sp,sp,128
ffffffffc0203636:	8082                	ret
                shared_pte = (pte & ~(pte_t)PTE_W) | PTE_COW;
ffffffffc0203638:	efbcfd93          	andi	s11,s9,-261
ffffffffc020363c:	100ded93          	ori	s11,s11,256
ffffffffc0203640:	b755                	j	ffffffffc02035e4 <copy_range+0x86>
        if ((perm & PTE_COW) != 0) {
ffffffffc0203642:	100cf713          	andi	a4,s9,256
        pte_t perm = pte & perm_mask;
ffffffffc0203646:	3ffcfd13          	andi	s10,s9,1023
        if ((perm & PTE_COW) != 0) {
ffffffffc020364a:	c709                	beqz	a4,ffffffffc0203654 <copy_range+0xf6>
            perm = (perm & ~(pte_t)PTE_COW) | PTE_W;
ffffffffc020364c:	2fbcf713          	andi	a4,s9,763
ffffffffc0203650:	00476d13          	ori	s10,a4,4
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203654:	10002773          	csrr	a4,sstatus
ffffffffc0203658:	8b09                	andi	a4,a4,2
ffffffffc020365a:	ef51                	bnez	a4,ffffffffc02036f6 <copy_range+0x198>
        page = pmm_manager->alloc_pages(n);
ffffffffc020365c:	000c3703          	ld	a4,0(s8)
ffffffffc0203660:	4505                	li	a0,1
ffffffffc0203662:	8de2                	mv	s11,s8
ffffffffc0203664:	6f18                	ld	a4,24(a4)
ffffffffc0203666:	9702                	jalr	a4
ffffffffc0203668:	84aa                	mv	s1,a0
        if (dst == NULL) {
ffffffffc020366a:	c8f1                	beqz	s1,ffffffffc020373e <copy_range+0x1e0>
    return page - pages + nbase;
ffffffffc020366c:	000bb683          	ld	a3,0(s7)
ffffffffc0203670:	000807b7          	lui	a5,0x80
    return KADDR(page2pa(page));
ffffffffc0203674:	000b3703          	ld	a4,0(s6)
    return page - pages + nbase;
ffffffffc0203678:	40d486b3          	sub	a3,s1,a3
ffffffffc020367c:	8699                	srai	a3,a3,0x6
ffffffffc020367e:	96be                	add	a3,a3,a5
    return KADDR(page2pa(page));
ffffffffc0203680:	67a2                	ld	a5,8(sp)
ffffffffc0203682:	00f6f633          	and	a2,a3,a5
    return page2ppn(page) << PGSHIFT;
ffffffffc0203686:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0203688:	0ee67063          	bgeu	a2,a4,ffffffffc0203768 <copy_range+0x20a>
ffffffffc020368c:	000b7797          	auipc	a5,0xb7
ffffffffc0203690:	9fc78793          	addi	a5,a5,-1540 # ffffffffc02ba088 <va_pa_offset>
ffffffffc0203694:	638c                	ld	a1,0(a5)
    return pa2page(PTE_ADDR(pte));
ffffffffc0203696:	002c9793          	slli	a5,s9,0x2
ffffffffc020369a:	83b1                	srli	a5,a5,0xc
    return KADDR(page2pa(page));
ffffffffc020369c:	00b68533          	add	a0,a3,a1
    if (PPN(pa) >= npage)
ffffffffc02036a0:	0ce7f063          	bgeu	a5,a4,ffffffffc0203760 <copy_range+0x202>
    return page2ppn(page) << PGSHIFT;
ffffffffc02036a4:	00c79693          	slli	a3,a5,0xc
    return KADDR(page2pa(page));
ffffffffc02036a8:	0ce7fc63          	bgeu	a5,a4,ffffffffc0203780 <copy_range+0x222>
        memcpy(page2kva(dst), page2kva(pte2page(pte)), PGSIZE);
ffffffffc02036ac:	95b6                	add	a1,a1,a3
ffffffffc02036ae:	6605                	lui	a2,0x1
ffffffffc02036b0:	707020ef          	jal	ffffffffc02065b6 <memcpy>
        int ret = page_insert(to, dst, la, perm);
ffffffffc02036b4:	86ea                	mv	a3,s10
ffffffffc02036b6:	8622                	mv	a2,s0
ffffffffc02036b8:	85a6                	mv	a1,s1
ffffffffc02036ba:	8556                	mv	a0,s5
ffffffffc02036bc:	862ff0ef          	jal	ffffffffc020271e <page_insert>
        if (ret != 0) {
ffffffffc02036c0:	e135                	bnez	a0,ffffffffc0203724 <copy_range+0x1c6>
    for (uintptr_t la = start; la < end; la += PGSIZE) {
ffffffffc02036c2:	6785                	lui	a5,0x1
ffffffffc02036c4:	943e                	add	s0,s0,a5
ffffffffc02036c6:	ef2460e3          	bltu	s0,s2,ffffffffc02035a6 <copy_range+0x48>
    return 0;
ffffffffc02036ca:	4701                	li	a4,0
ffffffffc02036cc:	b7b1                	j	ffffffffc0203618 <copy_range+0xba>
            if (ret == 0 && shared_pte != pte) {
ffffffffc02036ce:	019d8663          	beq	s11,s9,ffffffffc02036da <copy_range+0x17c>
                *ptep = shared_pte;
ffffffffc02036d2:	01b4b023          	sd	s11,0(s1)
    asm volatile("sfence.vma %0" : : "r"(la) : "memory");
ffffffffc02036d6:	12040073          	sfence.vma	s0
    if (flag)
ffffffffc02036da:	fe0d04e3          	beqz	s10,ffffffffc02036c2 <copy_range+0x164>
        intr_enable();
ffffffffc02036de:	a42fd0ef          	jal	ffffffffc0200920 <intr_enable>
    for (uintptr_t la = start; la < end; la += PGSIZE) {
ffffffffc02036e2:	6785                	lui	a5,0x1
ffffffffc02036e4:	943e                	add	s0,s0,a5
ffffffffc02036e6:	ed2460e3          	bltu	s0,s2,ffffffffc02035a6 <copy_range+0x48>
ffffffffc02036ea:	b7c5                	j	ffffffffc02036ca <copy_range+0x16c>
ffffffffc02036ec:	e42a                	sd	a0,8(sp)
ffffffffc02036ee:	a32fd0ef          	jal	ffffffffc0200920 <intr_enable>
            if (ret != 0) {
ffffffffc02036f2:	6722                	ld	a4,8(sp)
ffffffffc02036f4:	b715                	j	ffffffffc0203618 <copy_range+0xba>
        intr_disable();
ffffffffc02036f6:	a30fd0ef          	jal	ffffffffc0200926 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc02036fa:	000b7d97          	auipc	s11,0xb7
ffffffffc02036fe:	976d8d93          	addi	s11,s11,-1674 # ffffffffc02ba070 <pmm_manager>
ffffffffc0203702:	000db703          	ld	a4,0(s11)
ffffffffc0203706:	4505                	li	a0,1
ffffffffc0203708:	6f18                	ld	a4,24(a4)
ffffffffc020370a:	9702                	jalr	a4
ffffffffc020370c:	84aa                	mv	s1,a0
        intr_enable();
ffffffffc020370e:	a12fd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0203712:	bfa1                	j	ffffffffc020366a <copy_range+0x10c>
        intr_disable();
ffffffffc0203714:	a12fd0ef          	jal	ffffffffc0200926 <intr_disable>
            pte_t pte = *ptep;
ffffffffc0203718:	0004bc83          	ld	s9,0(s1)
        return 1;
ffffffffc020371c:	4d05                	li	s10,1
    if (!(pte & PTE_V))
ffffffffc020371e:	001cf713          	andi	a4,s9,1
ffffffffc0203722:	bd45                	j	ffffffffc02035d2 <copy_range+0x74>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203724:	100027f3          	csrr	a5,sstatus
ffffffffc0203728:	8b89                	andi	a5,a5,2
ffffffffc020372a:	e42a                	sd	a0,8(sp)
ffffffffc020372c:	eb99                	bnez	a5,ffffffffc0203742 <copy_range+0x1e4>
        pmm_manager->free_pages(base, n);
ffffffffc020372e:	000db783          	ld	a5,0(s11)
ffffffffc0203732:	4585                	li	a1,1
ffffffffc0203734:	8526                	mv	a0,s1
ffffffffc0203736:	739c                	ld	a5,32(a5)
ffffffffc0203738:	9782                	jalr	a5
    if (flag)
ffffffffc020373a:	6722                	ld	a4,8(sp)
ffffffffc020373c:	bdf1                	j	ffffffffc0203618 <copy_range+0xba>
            return -E_NO_MEM;
ffffffffc020373e:	5771                	li	a4,-4
ffffffffc0203740:	bde1                	j	ffffffffc0203618 <copy_range+0xba>
        intr_disable();
ffffffffc0203742:	9e4fd0ef          	jal	ffffffffc0200926 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0203746:	000db783          	ld	a5,0(s11)
ffffffffc020374a:	4585                	li	a1,1
ffffffffc020374c:	8526                	mv	a0,s1
ffffffffc020374e:	739c                	ld	a5,32(a5)
ffffffffc0203750:	9782                	jalr	a5
        intr_enable();
ffffffffc0203752:	9cefd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0203756:	6722                	ld	a4,8(sp)
ffffffffc0203758:	b5c1                	j	ffffffffc0203618 <copy_range+0xba>
    return 0;
ffffffffc020375a:	4701                	li	a4,0
}
ffffffffc020375c:	853a                	mv	a0,a4
ffffffffc020375e:	8082                	ret
ffffffffc0203760:	f2efe0ef          	jal	ffffffffc0201e8e <pa2page.part.0>
ffffffffc0203764:	f46fe0ef          	jal	ffffffffc0201eaa <pte2page.part.0>
    return KADDR(page2pa(page));
ffffffffc0203768:	00004617          	auipc	a2,0x4
ffffffffc020376c:	bb060613          	addi	a2,a2,-1104 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0203770:	07400593          	li	a1,116
ffffffffc0203774:	00004517          	auipc	a0,0x4
ffffffffc0203778:	bcc50513          	addi	a0,a0,-1076 # ffffffffc0207340 <etext+0xd72>
ffffffffc020377c:	cc3fc0ef          	jal	ffffffffc020043e <__panic>
ffffffffc0203780:	00004617          	auipc	a2,0x4
ffffffffc0203784:	b9860613          	addi	a2,a2,-1128 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0203788:	07400593          	li	a1,116
ffffffffc020378c:	00004517          	auipc	a0,0x4
ffffffffc0203790:	bb450513          	addi	a0,a0,-1100 # ffffffffc0207340 <etext+0xd72>
ffffffffc0203794:	cabfc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0203798 <tlb_invalidate>:
    asm volatile("sfence.vma %0" : : "r"(la) : "memory");
ffffffffc0203798:	12058073          	sfence.vma	a1
}
ffffffffc020379c:	8082                	ret

ffffffffc020379e <pgdir_alloc_page>:
{
ffffffffc020379e:	7179                	addi	sp,sp,-48
ffffffffc02037a0:	ec26                	sd	s1,24(sp)
ffffffffc02037a2:	e44e                	sd	s3,8(sp)
ffffffffc02037a4:	e052                	sd	s4,0(sp)
ffffffffc02037a6:	f406                	sd	ra,40(sp)
ffffffffc02037a8:	f022                	sd	s0,32(sp)
ffffffffc02037aa:	e84a                	sd	s2,16(sp)
ffffffffc02037ac:	8a2a                	mv	s4,a0
ffffffffc02037ae:	84ae                	mv	s1,a1
ffffffffc02037b0:	89b2                	mv	s3,a2
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02037b2:	100027f3          	csrr	a5,sstatus
ffffffffc02037b6:	8b89                	andi	a5,a5,2
ffffffffc02037b8:	e3a9                	bnez	a5,ffffffffc02037fa <pgdir_alloc_page+0x5c>
        page = pmm_manager->alloc_pages(n);
ffffffffc02037ba:	000b7917          	auipc	s2,0xb7
ffffffffc02037be:	8b690913          	addi	s2,s2,-1866 # ffffffffc02ba070 <pmm_manager>
ffffffffc02037c2:	00093783          	ld	a5,0(s2)
ffffffffc02037c6:	4505                	li	a0,1
ffffffffc02037c8:	6f9c                	ld	a5,24(a5)
ffffffffc02037ca:	9782                	jalr	a5
ffffffffc02037cc:	842a                	mv	s0,a0
    if (page != NULL)
ffffffffc02037ce:	c429                	beqz	s0,ffffffffc0203818 <pgdir_alloc_page+0x7a>
        if (page_insert(pgdir, page, la, perm) != 0)
ffffffffc02037d0:	86ce                	mv	a3,s3
ffffffffc02037d2:	8626                	mv	a2,s1
ffffffffc02037d4:	85a2                	mv	a1,s0
ffffffffc02037d6:	8552                	mv	a0,s4
ffffffffc02037d8:	f47fe0ef          	jal	ffffffffc020271e <page_insert>
ffffffffc02037dc:	e121                	bnez	a0,ffffffffc020381c <pgdir_alloc_page+0x7e>
        assert(page_ref(page) == 1);
ffffffffc02037de:	4018                	lw	a4,0(s0)
        page->pra_vaddr = la;
ffffffffc02037e0:	fc04                	sd	s1,56(s0)
        assert(page_ref(page) == 1);
ffffffffc02037e2:	4785                	li	a5,1
ffffffffc02037e4:	06f71463          	bne	a4,a5,ffffffffc020384c <pgdir_alloc_page+0xae>
}
ffffffffc02037e8:	70a2                	ld	ra,40(sp)
ffffffffc02037ea:	8522                	mv	a0,s0
ffffffffc02037ec:	7402                	ld	s0,32(sp)
ffffffffc02037ee:	64e2                	ld	s1,24(sp)
ffffffffc02037f0:	6942                	ld	s2,16(sp)
ffffffffc02037f2:	69a2                	ld	s3,8(sp)
ffffffffc02037f4:	6a02                	ld	s4,0(sp)
ffffffffc02037f6:	6145                	addi	sp,sp,48
ffffffffc02037f8:	8082                	ret
        intr_disable();
ffffffffc02037fa:	92cfd0ef          	jal	ffffffffc0200926 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc02037fe:	000b7917          	auipc	s2,0xb7
ffffffffc0203802:	87290913          	addi	s2,s2,-1934 # ffffffffc02ba070 <pmm_manager>
ffffffffc0203806:	00093783          	ld	a5,0(s2)
ffffffffc020380a:	4505                	li	a0,1
ffffffffc020380c:	6f9c                	ld	a5,24(a5)
ffffffffc020380e:	9782                	jalr	a5
ffffffffc0203810:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0203812:	90efd0ef          	jal	ffffffffc0200920 <intr_enable>
    if (page != NULL)
ffffffffc0203816:	fc4d                	bnez	s0,ffffffffc02037d0 <pgdir_alloc_page+0x32>
            return NULL;
ffffffffc0203818:	4401                	li	s0,0
ffffffffc020381a:	b7f9                	j	ffffffffc02037e8 <pgdir_alloc_page+0x4a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020381c:	100027f3          	csrr	a5,sstatus
ffffffffc0203820:	8b89                	andi	a5,a5,2
ffffffffc0203822:	eb89                	bnez	a5,ffffffffc0203834 <pgdir_alloc_page+0x96>
        pmm_manager->free_pages(base, n);
ffffffffc0203824:	00093783          	ld	a5,0(s2)
ffffffffc0203828:	8522                	mv	a0,s0
ffffffffc020382a:	4585                	li	a1,1
ffffffffc020382c:	739c                	ld	a5,32(a5)
            return NULL;
ffffffffc020382e:	4401                	li	s0,0
        pmm_manager->free_pages(base, n);
ffffffffc0203830:	9782                	jalr	a5
    if (flag)
ffffffffc0203832:	bf5d                	j	ffffffffc02037e8 <pgdir_alloc_page+0x4a>
        intr_disable();
ffffffffc0203834:	8f2fd0ef          	jal	ffffffffc0200926 <intr_disable>
ffffffffc0203838:	00093783          	ld	a5,0(s2)
ffffffffc020383c:	8522                	mv	a0,s0
ffffffffc020383e:	4585                	li	a1,1
ffffffffc0203840:	739c                	ld	a5,32(a5)
            return NULL;
ffffffffc0203842:	4401                	li	s0,0
        pmm_manager->free_pages(base, n);
ffffffffc0203844:	9782                	jalr	a5
        intr_enable();
ffffffffc0203846:	8dafd0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc020384a:	bf79                	j	ffffffffc02037e8 <pgdir_alloc_page+0x4a>
        assert(page_ref(page) == 1);
ffffffffc020384c:	00004697          	auipc	a3,0x4
ffffffffc0203850:	35468693          	addi	a3,a3,852 # ffffffffc0207ba0 <etext+0x15d2>
ffffffffc0203854:	00003617          	auipc	a2,0x3
ffffffffc0203858:	71460613          	addi	a2,a2,1812 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020385c:	21d00593          	li	a1,541
ffffffffc0203860:	00004517          	auipc	a0,0x4
ffffffffc0203864:	c0050513          	addi	a0,a0,-1024 # ffffffffc0207460 <etext+0xe92>
ffffffffc0203868:	bd7fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc020386c <check_vma_overlap.part.0>:
    return vma;
}

// check_vma_overlap - check if vma1 overlaps vma2 ?
static inline void
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc020386c:	1141                	addi	sp,sp,-16
{
    assert(prev->vm_start < prev->vm_end);
    assert(prev->vm_end <= next->vm_start);
    assert(next->vm_start < next->vm_end);
ffffffffc020386e:	00004697          	auipc	a3,0x4
ffffffffc0203872:	34a68693          	addi	a3,a3,842 # ffffffffc0207bb8 <etext+0x15ea>
ffffffffc0203876:	00003617          	auipc	a2,0x3
ffffffffc020387a:	6f260613          	addi	a2,a2,1778 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020387e:	07400593          	li	a1,116
ffffffffc0203882:	00004517          	auipc	a0,0x4
ffffffffc0203886:	35650513          	addi	a0,a0,854 # ffffffffc0207bd8 <etext+0x160a>
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc020388a:	e406                	sd	ra,8(sp)
    assert(next->vm_start < next->vm_end);
ffffffffc020388c:	bb3fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0203890 <mm_create>:
{
ffffffffc0203890:	1141                	addi	sp,sp,-16
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203892:	04000513          	li	a0,64
{
ffffffffc0203896:	e406                	sd	ra,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203898:	c4afe0ef          	jal	ffffffffc0201ce2 <kmalloc>
    if (mm != NULL)
ffffffffc020389c:	cd19                	beqz	a0,ffffffffc02038ba <mm_create+0x2a>
ffffffffc020389e:	e508                	sd	a0,8(a0)
ffffffffc02038a0:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc02038a2:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc02038a6:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc02038aa:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc02038ae:	02053423          	sd	zero,40(a0)
}

static inline void
set_mm_count(struct mm_struct *mm, int val)
{
    mm->mm_count = val;
ffffffffc02038b2:	02052823          	sw	zero,48(a0)
typedef volatile bool lock_t;

static inline void
lock_init(lock_t *lock)
{
    *lock = 0;
ffffffffc02038b6:	02053c23          	sd	zero,56(a0)
}
ffffffffc02038ba:	60a2                	ld	ra,8(sp)
ffffffffc02038bc:	0141                	addi	sp,sp,16
ffffffffc02038be:	8082                	ret

ffffffffc02038c0 <find_vma>:
{
ffffffffc02038c0:	86aa                	mv	a3,a0
    if (mm != NULL)
ffffffffc02038c2:	c505                	beqz	a0,ffffffffc02038ea <find_vma+0x2a>
        vma = mm->mmap_cache;
ffffffffc02038c4:	6908                	ld	a0,16(a0)
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc02038c6:	c501                	beqz	a0,ffffffffc02038ce <find_vma+0xe>
ffffffffc02038c8:	651c                	ld	a5,8(a0)
ffffffffc02038ca:	02f5f663          	bgeu	a1,a5,ffffffffc02038f6 <find_vma+0x36>
    return listelm->next;
ffffffffc02038ce:	669c                	ld	a5,8(a3)
            while ((le = list_next(le)) != list)
ffffffffc02038d0:	00f68d63          	beq	a3,a5,ffffffffc02038ea <find_vma+0x2a>
                if (vma->vm_start <= addr && addr < vma->vm_end)
ffffffffc02038d4:	fe87b703          	ld	a4,-24(a5) # fe8 <_binary_obj___user_softint_out_size-0x83e0>
ffffffffc02038d8:	00e5e663          	bltu	a1,a4,ffffffffc02038e4 <find_vma+0x24>
ffffffffc02038dc:	ff07b703          	ld	a4,-16(a5)
ffffffffc02038e0:	00e5e763          	bltu	a1,a4,ffffffffc02038ee <find_vma+0x2e>
ffffffffc02038e4:	679c                	ld	a5,8(a5)
            while ((le = list_next(le)) != list)
ffffffffc02038e6:	fef697e3          	bne	a3,a5,ffffffffc02038d4 <find_vma+0x14>
    struct vma_struct *vma = NULL;
ffffffffc02038ea:	4501                	li	a0,0
}
ffffffffc02038ec:	8082                	ret
                vma = le2vma(le, list_link);
ffffffffc02038ee:	fe078513          	addi	a0,a5,-32
            mm->mmap_cache = vma;
ffffffffc02038f2:	ea88                	sd	a0,16(a3)
ffffffffc02038f4:	8082                	ret
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc02038f6:	691c                	ld	a5,16(a0)
ffffffffc02038f8:	fcf5fbe3          	bgeu	a1,a5,ffffffffc02038ce <find_vma+0xe>
            mm->mmap_cache = vma;
ffffffffc02038fc:	ea88                	sd	a0,16(a3)
ffffffffc02038fe:	8082                	ret

ffffffffc0203900 <insert_vma_struct>:
}

// insert_vma_struct -insert vma in mm's list link
void insert_vma_struct(struct mm_struct *mm, struct vma_struct *vma)
{
    assert(vma->vm_start < vma->vm_end);
ffffffffc0203900:	6590                	ld	a2,8(a1)
ffffffffc0203902:	0105b803          	ld	a6,16(a1)
{
ffffffffc0203906:	1141                	addi	sp,sp,-16
ffffffffc0203908:	e406                	sd	ra,8(sp)
ffffffffc020390a:	87aa                	mv	a5,a0
    assert(vma->vm_start < vma->vm_end);
ffffffffc020390c:	01066763          	bltu	a2,a6,ffffffffc020391a <insert_vma_struct+0x1a>
ffffffffc0203910:	a085                	j	ffffffffc0203970 <insert_vma_struct+0x70>

    list_entry_t *le = list;
    while ((le = list_next(le)) != list)
    {
        struct vma_struct *mmap_prev = le2vma(le, list_link);
        if (mmap_prev->vm_start > vma->vm_start)
ffffffffc0203912:	fe87b703          	ld	a4,-24(a5)
ffffffffc0203916:	04e66863          	bltu	a2,a4,ffffffffc0203966 <insert_vma_struct+0x66>
ffffffffc020391a:	86be                	mv	a3,a5
ffffffffc020391c:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != list)
ffffffffc020391e:	fef51ae3          	bne	a0,a5,ffffffffc0203912 <insert_vma_struct+0x12>
    }

    le_next = list_next(le_prev);

    /* check overlap */
    if (le_prev != list)
ffffffffc0203922:	02a68463          	beq	a3,a0,ffffffffc020394a <insert_vma_struct+0x4a>
    {
        check_vma_overlap(le2vma(le_prev, list_link), vma);
ffffffffc0203926:	ff06b703          	ld	a4,-16(a3)
    assert(prev->vm_start < prev->vm_end);
ffffffffc020392a:	fe86b883          	ld	a7,-24(a3)
ffffffffc020392e:	08e8f163          	bgeu	a7,a4,ffffffffc02039b0 <insert_vma_struct+0xb0>
    assert(prev->vm_end <= next->vm_start);
ffffffffc0203932:	04e66f63          	bltu	a2,a4,ffffffffc0203990 <insert_vma_struct+0x90>
    }
    if (le_next != list)
ffffffffc0203936:	00f50a63          	beq	a0,a5,ffffffffc020394a <insert_vma_struct+0x4a>
ffffffffc020393a:	fe87b703          	ld	a4,-24(a5)
    assert(prev->vm_end <= next->vm_start);
ffffffffc020393e:	05076963          	bltu	a4,a6,ffffffffc0203990 <insert_vma_struct+0x90>
    assert(next->vm_start < next->vm_end);
ffffffffc0203942:	ff07b603          	ld	a2,-16(a5)
ffffffffc0203946:	02c77363          	bgeu	a4,a2,ffffffffc020396c <insert_vma_struct+0x6c>
    }

    vma->vm_mm = mm;
    list_add_after(le_prev, &(vma->list_link));

    mm->map_count++;
ffffffffc020394a:	5118                	lw	a4,32(a0)
    vma->vm_mm = mm;
ffffffffc020394c:	e188                	sd	a0,0(a1)
    list_add_after(le_prev, &(vma->list_link));
ffffffffc020394e:	02058613          	addi	a2,a1,32
    prev->next = next->prev = elm;
ffffffffc0203952:	e390                	sd	a2,0(a5)
ffffffffc0203954:	e690                	sd	a2,8(a3)
}
ffffffffc0203956:	60a2                	ld	ra,8(sp)
    elm->next = next;
ffffffffc0203958:	f59c                	sd	a5,40(a1)
    elm->prev = prev;
ffffffffc020395a:	f194                	sd	a3,32(a1)
    mm->map_count++;
ffffffffc020395c:	0017079b          	addiw	a5,a4,1 # fffffffffff80001 <end+0x3fcc5f31>
ffffffffc0203960:	d11c                	sw	a5,32(a0)
}
ffffffffc0203962:	0141                	addi	sp,sp,16
ffffffffc0203964:	8082                	ret
    if (le_prev != list)
ffffffffc0203966:	fca690e3          	bne	a3,a0,ffffffffc0203926 <insert_vma_struct+0x26>
ffffffffc020396a:	bfd1                	j	ffffffffc020393e <insert_vma_struct+0x3e>
ffffffffc020396c:	f01ff0ef          	jal	ffffffffc020386c <check_vma_overlap.part.0>
    assert(vma->vm_start < vma->vm_end);
ffffffffc0203970:	00004697          	auipc	a3,0x4
ffffffffc0203974:	27868693          	addi	a3,a3,632 # ffffffffc0207be8 <etext+0x161a>
ffffffffc0203978:	00003617          	auipc	a2,0x3
ffffffffc020397c:	5f060613          	addi	a2,a2,1520 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203980:	07a00593          	li	a1,122
ffffffffc0203984:	00004517          	auipc	a0,0x4
ffffffffc0203988:	25450513          	addi	a0,a0,596 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc020398c:	ab3fc0ef          	jal	ffffffffc020043e <__panic>
    assert(prev->vm_end <= next->vm_start);
ffffffffc0203990:	00004697          	auipc	a3,0x4
ffffffffc0203994:	29868693          	addi	a3,a3,664 # ffffffffc0207c28 <etext+0x165a>
ffffffffc0203998:	00003617          	auipc	a2,0x3
ffffffffc020399c:	5d060613          	addi	a2,a2,1488 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02039a0:	07300593          	li	a1,115
ffffffffc02039a4:	00004517          	auipc	a0,0x4
ffffffffc02039a8:	23450513          	addi	a0,a0,564 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc02039ac:	a93fc0ef          	jal	ffffffffc020043e <__panic>
    assert(prev->vm_start < prev->vm_end);
ffffffffc02039b0:	00004697          	auipc	a3,0x4
ffffffffc02039b4:	25868693          	addi	a3,a3,600 # ffffffffc0207c08 <etext+0x163a>
ffffffffc02039b8:	00003617          	auipc	a2,0x3
ffffffffc02039bc:	5b060613          	addi	a2,a2,1456 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02039c0:	07200593          	li	a1,114
ffffffffc02039c4:	00004517          	auipc	a0,0x4
ffffffffc02039c8:	21450513          	addi	a0,a0,532 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc02039cc:	a73fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc02039d0 <mm_destroy>:

// mm_destroy - free mm and mm internal fields
void mm_destroy(struct mm_struct *mm)
{
    assert(mm_count(mm) == 0);
ffffffffc02039d0:	591c                	lw	a5,48(a0)
{
ffffffffc02039d2:	1141                	addi	sp,sp,-16
ffffffffc02039d4:	e406                	sd	ra,8(sp)
ffffffffc02039d6:	e022                	sd	s0,0(sp)
    assert(mm_count(mm) == 0);
ffffffffc02039d8:	e78d                	bnez	a5,ffffffffc0203a02 <mm_destroy+0x32>
ffffffffc02039da:	842a                	mv	s0,a0
    return listelm->next;
ffffffffc02039dc:	6508                	ld	a0,8(a0)

    list_entry_t *list = &(mm->mmap_list), *le;
    while ((le = list_next(list)) != list)
ffffffffc02039de:	00a40c63          	beq	s0,a0,ffffffffc02039f6 <mm_destroy+0x26>
    __list_del(listelm->prev, listelm->next);
ffffffffc02039e2:	6118                	ld	a4,0(a0)
ffffffffc02039e4:	651c                	ld	a5,8(a0)
    {
        list_del(le);
        kfree(le2vma(le, list_link)); // kfree vma
ffffffffc02039e6:	1501                	addi	a0,a0,-32
    prev->next = next;
ffffffffc02039e8:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc02039ea:	e398                	sd	a4,0(a5)
ffffffffc02039ec:	ba4fe0ef          	jal	ffffffffc0201d90 <kfree>
    return listelm->next;
ffffffffc02039f0:	6408                	ld	a0,8(s0)
    while ((le = list_next(list)) != list)
ffffffffc02039f2:	fea418e3          	bne	s0,a0,ffffffffc02039e2 <mm_destroy+0x12>
    }
    kfree(mm); // kfree mm
ffffffffc02039f6:	8522                	mv	a0,s0
    mm = NULL;
}
ffffffffc02039f8:	6402                	ld	s0,0(sp)
ffffffffc02039fa:	60a2                	ld	ra,8(sp)
ffffffffc02039fc:	0141                	addi	sp,sp,16
    kfree(mm); // kfree mm
ffffffffc02039fe:	b92fe06f          	j	ffffffffc0201d90 <kfree>
    assert(mm_count(mm) == 0);
ffffffffc0203a02:	00004697          	auipc	a3,0x4
ffffffffc0203a06:	24668693          	addi	a3,a3,582 # ffffffffc0207c48 <etext+0x167a>
ffffffffc0203a0a:	00003617          	auipc	a2,0x3
ffffffffc0203a0e:	55e60613          	addi	a2,a2,1374 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203a12:	09e00593          	li	a1,158
ffffffffc0203a16:	00004517          	auipc	a0,0x4
ffffffffc0203a1a:	1c250513          	addi	a0,a0,450 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203a1e:	a21fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0203a22 <mm_map>:

int mm_map(struct mm_struct *mm, uintptr_t addr, size_t len, uint32_t vm_flags,
           struct vma_struct **vma_store)
{
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc0203a22:	6785                	lui	a5,0x1
ffffffffc0203a24:	17fd                	addi	a5,a5,-1 # fff <_binary_obj___user_softint_out_size-0x83c9>
{
ffffffffc0203a26:	7139                	addi	sp,sp,-64
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc0203a28:	787d                	lui	a6,0xfffff
ffffffffc0203a2a:	963e                	add	a2,a2,a5
{
ffffffffc0203a2c:	f822                	sd	s0,48(sp)
ffffffffc0203a2e:	f426                	sd	s1,40(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc0203a30:	962e                	add	a2,a2,a1
{
ffffffffc0203a32:	fc06                	sd	ra,56(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc0203a34:	0105f4b3          	and	s1,a1,a6
    if (!USER_ACCESS(start, end))
ffffffffc0203a38:	002007b7          	lui	a5,0x200
ffffffffc0203a3c:	01067433          	and	s0,a2,a6
ffffffffc0203a40:	08f4e363          	bltu	s1,a5,ffffffffc0203ac6 <mm_map+0xa4>
ffffffffc0203a44:	0884f163          	bgeu	s1,s0,ffffffffc0203ac6 <mm_map+0xa4>
ffffffffc0203a48:	4785                	li	a5,1
ffffffffc0203a4a:	07fe                	slli	a5,a5,0x1f
ffffffffc0203a4c:	0687ed63          	bltu	a5,s0,ffffffffc0203ac6 <mm_map+0xa4>
ffffffffc0203a50:	ec4e                	sd	s3,24(sp)
ffffffffc0203a52:	89aa                	mv	s3,a0
    {
        return -E_INVAL;
    }

    assert(mm != NULL);
ffffffffc0203a54:	c93d                	beqz	a0,ffffffffc0203aca <mm_map+0xa8>

    int ret = -E_INVAL;

    struct vma_struct *vma;
    if ((vma = find_vma(mm, start)) != NULL && end > vma->vm_start)
ffffffffc0203a56:	85a6                	mv	a1,s1
ffffffffc0203a58:	e852                	sd	s4,16(sp)
ffffffffc0203a5a:	e456                	sd	s5,8(sp)
ffffffffc0203a5c:	8a3a                	mv	s4,a4
ffffffffc0203a5e:	8ab6                	mv	s5,a3
ffffffffc0203a60:	e61ff0ef          	jal	ffffffffc02038c0 <find_vma>
ffffffffc0203a64:	c501                	beqz	a0,ffffffffc0203a6c <mm_map+0x4a>
ffffffffc0203a66:	651c                	ld	a5,8(a0)
ffffffffc0203a68:	0487ec63          	bltu	a5,s0,ffffffffc0203ac0 <mm_map+0x9e>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203a6c:	03000513          	li	a0,48
ffffffffc0203a70:	f04a                	sd	s2,32(sp)
ffffffffc0203a72:	a70fe0ef          	jal	ffffffffc0201ce2 <kmalloc>
ffffffffc0203a76:	892a                	mv	s2,a0
    {
        goto out;
    }
    ret = -E_NO_MEM;
ffffffffc0203a78:	5571                	li	a0,-4
    if (vma != NULL)
ffffffffc0203a7a:	02090a63          	beqz	s2,ffffffffc0203aae <mm_map+0x8c>
        vma->vm_start = vm_start;
ffffffffc0203a7e:	00993423          	sd	s1,8(s2)
        vma->vm_end = vm_end;
ffffffffc0203a82:	00893823          	sd	s0,16(s2)
        vma->vm_flags = vm_flags;
ffffffffc0203a86:	01592c23          	sw	s5,24(s2)

    if ((vma = vma_create(start, end, vm_flags)) == NULL)
    {
        goto out;
    }
    insert_vma_struct(mm, vma);
ffffffffc0203a8a:	85ca                	mv	a1,s2
ffffffffc0203a8c:	854e                	mv	a0,s3
ffffffffc0203a8e:	e73ff0ef          	jal	ffffffffc0203900 <insert_vma_struct>
    if (vma_store != NULL)
ffffffffc0203a92:	000a0463          	beqz	s4,ffffffffc0203a9a <mm_map+0x78>
    {
        *vma_store = vma;
ffffffffc0203a96:	012a3023          	sd	s2,0(s4)
ffffffffc0203a9a:	7902                	ld	s2,32(sp)
ffffffffc0203a9c:	69e2                	ld	s3,24(sp)
ffffffffc0203a9e:	6a42                	ld	s4,16(sp)
ffffffffc0203aa0:	6aa2                	ld	s5,8(sp)
    }
    ret = 0;
ffffffffc0203aa2:	4501                	li	a0,0

out:
    return ret;
}
ffffffffc0203aa4:	70e2                	ld	ra,56(sp)
ffffffffc0203aa6:	7442                	ld	s0,48(sp)
ffffffffc0203aa8:	74a2                	ld	s1,40(sp)
ffffffffc0203aaa:	6121                	addi	sp,sp,64
ffffffffc0203aac:	8082                	ret
ffffffffc0203aae:	70e2                	ld	ra,56(sp)
ffffffffc0203ab0:	7442                	ld	s0,48(sp)
ffffffffc0203ab2:	7902                	ld	s2,32(sp)
ffffffffc0203ab4:	69e2                	ld	s3,24(sp)
ffffffffc0203ab6:	6a42                	ld	s4,16(sp)
ffffffffc0203ab8:	6aa2                	ld	s5,8(sp)
ffffffffc0203aba:	74a2                	ld	s1,40(sp)
ffffffffc0203abc:	6121                	addi	sp,sp,64
ffffffffc0203abe:	8082                	ret
ffffffffc0203ac0:	69e2                	ld	s3,24(sp)
ffffffffc0203ac2:	6a42                	ld	s4,16(sp)
ffffffffc0203ac4:	6aa2                	ld	s5,8(sp)
        return -E_INVAL;
ffffffffc0203ac6:	5575                	li	a0,-3
ffffffffc0203ac8:	bff1                	j	ffffffffc0203aa4 <mm_map+0x82>
    assert(mm != NULL);
ffffffffc0203aca:	00004697          	auipc	a3,0x4
ffffffffc0203ace:	19668693          	addi	a3,a3,406 # ffffffffc0207c60 <etext+0x1692>
ffffffffc0203ad2:	00003617          	auipc	a2,0x3
ffffffffc0203ad6:	49660613          	addi	a2,a2,1174 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203ada:	0b300593          	li	a1,179
ffffffffc0203ade:	00004517          	auipc	a0,0x4
ffffffffc0203ae2:	0fa50513          	addi	a0,a0,250 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203ae6:	f04a                	sd	s2,32(sp)
ffffffffc0203ae8:	e852                	sd	s4,16(sp)
ffffffffc0203aea:	e456                	sd	s5,8(sp)
ffffffffc0203aec:	953fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0203af0 <dup_mmap>:

//lab5 function3 2512621

int dup_mmap(struct mm_struct *to, struct mm_struct *from)
{
ffffffffc0203af0:	7139                	addi	sp,sp,-64
ffffffffc0203af2:	f822                	sd	s0,48(sp)
ffffffffc0203af4:	6580                	ld	s0,8(a1)
ffffffffc0203af6:	fc06                	sd	ra,56(sp)
    list_entry_t *head = &from->mmap_list;

    for (list_entry_t *le = list_next(head); le != head; le = list_next(le)) {
ffffffffc0203af8:	06858063          	beq	a1,s0,ffffffffc0203b58 <dup_mmap+0x68>
ffffffffc0203afc:	f426                	sd	s1,40(sp)
ffffffffc0203afe:	f04a                	sd	s2,32(sp)
ffffffffc0203b00:	ec4e                	sd	s3,24(sp)
ffffffffc0203b02:	e852                	sd	s4,16(sp)
ffffffffc0203b04:	e456                	sd	s5,8(sp)
ffffffffc0203b06:	84ae                	mv	s1,a1
ffffffffc0203b08:	892a                	mv	s2,a0
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203b0a:	03000513          	li	a0,48
        struct vma_struct *src = le2vma(le, list_link);
        struct vma_struct *dst = vma_create(src->vm_start, src->vm_end,
ffffffffc0203b0e:	fe843983          	ld	s3,-24(s0) # ffffffffc01fffe8 <_binary_obj___user_matrix_out_size+0xffffffffc01f4778>
ffffffffc0203b12:	ff043a03          	ld	s4,-16(s0)
ffffffffc0203b16:	ff842a83          	lw	s5,-8(s0)
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203b1a:	9c8fe0ef          	jal	ffffffffc0201ce2 <kmalloc>
ffffffffc0203b1e:	87aa                	mv	a5,a0
        if (dst == NULL) {
            return -E_NO_MEM;
        }

        // 先插入子 VMA，确保复制失败时调用者能找到并清理已映射的页面。
        insert_vma_struct(to, dst);
ffffffffc0203b20:	85be                	mv	a1,a5
ffffffffc0203b22:	854a                	mv	a0,s2
    if (vma != NULL)
ffffffffc0203b24:	cf9d                	beqz	a5,ffffffffc0203b62 <dup_mmap+0x72>
        vma->vm_start = vm_start;
ffffffffc0203b26:	0137b423          	sd	s3,8(a5) # 200008 <_binary_obj___user_matrix_out_size+0x1f4798>
        vma->vm_end = vm_end;
ffffffffc0203b2a:	0147b823          	sd	s4,16(a5)
        vma->vm_flags = vm_flags;
ffffffffc0203b2e:	0157ac23          	sw	s5,24(a5)
        insert_vma_struct(to, dst);
ffffffffc0203b32:	dcfff0ef          	jal	ffffffffc0203900 <insert_vma_struct>

        int ret = copy_range(to->pgdir, from->pgdir,
ffffffffc0203b36:	6c8c                	ld	a1,24(s1)
ffffffffc0203b38:	01893503          	ld	a0,24(s2)
ffffffffc0203b3c:	4705                	li	a4,1
ffffffffc0203b3e:	86d2                	mv	a3,s4
ffffffffc0203b40:	864e                	mv	a2,s3
ffffffffc0203b42:	a1dff0ef          	jal	ffffffffc020355e <copy_range>
                             dst->vm_start, dst->vm_end, 1);
        if (ret != 0) {
ffffffffc0203b46:	ed19                	bnez	a0,ffffffffc0203b64 <dup_mmap+0x74>
ffffffffc0203b48:	6400                	ld	s0,8(s0)
    for (list_entry_t *le = list_next(head); le != head; le = list_next(le)) {
ffffffffc0203b4a:	fc8490e3          	bne	s1,s0,ffffffffc0203b0a <dup_mmap+0x1a>
ffffffffc0203b4e:	74a2                	ld	s1,40(sp)
ffffffffc0203b50:	7902                	ld	s2,32(sp)
ffffffffc0203b52:	69e2                	ld	s3,24(sp)
ffffffffc0203b54:	6a42                	ld	s4,16(sp)
ffffffffc0203b56:	6aa2                	ld	s5,8(sp)
            return ret;
        }
    }

    return 0;
}
ffffffffc0203b58:	70e2                	ld	ra,56(sp)
ffffffffc0203b5a:	7442                	ld	s0,48(sp)
    return 0;
ffffffffc0203b5c:	4501                	li	a0,0
}
ffffffffc0203b5e:	6121                	addi	sp,sp,64
ffffffffc0203b60:	8082                	ret
            return -E_NO_MEM;
ffffffffc0203b62:	5571                	li	a0,-4
}
ffffffffc0203b64:	70e2                	ld	ra,56(sp)
ffffffffc0203b66:	7442                	ld	s0,48(sp)
ffffffffc0203b68:	74a2                	ld	s1,40(sp)
ffffffffc0203b6a:	7902                	ld	s2,32(sp)
ffffffffc0203b6c:	69e2                	ld	s3,24(sp)
ffffffffc0203b6e:	6a42                	ld	s4,16(sp)
ffffffffc0203b70:	6aa2                	ld	s5,8(sp)
ffffffffc0203b72:	6121                	addi	sp,sp,64
ffffffffc0203b74:	8082                	ret

ffffffffc0203b76 <exit_mmap>:


void exit_mmap(struct mm_struct *mm)
{
ffffffffc0203b76:	1101                	addi	sp,sp,-32
ffffffffc0203b78:	ec06                	sd	ra,24(sp)
ffffffffc0203b7a:	e822                	sd	s0,16(sp)
ffffffffc0203b7c:	e426                	sd	s1,8(sp)
ffffffffc0203b7e:	e04a                	sd	s2,0(sp)
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc0203b80:	c531                	beqz	a0,ffffffffc0203bcc <exit_mmap+0x56>
ffffffffc0203b82:	591c                	lw	a5,48(a0)
ffffffffc0203b84:	84aa                	mv	s1,a0
ffffffffc0203b86:	e3b9                	bnez	a5,ffffffffc0203bcc <exit_mmap+0x56>
ffffffffc0203b88:	6500                	ld	s0,8(a0)
    pde_t *pgdir = mm->pgdir;
ffffffffc0203b8a:	01853903          	ld	s2,24(a0)
    list_entry_t *list = &(mm->mmap_list), *le = list;
    while ((le = list_next(le)) != list)
ffffffffc0203b8e:	02850663          	beq	a0,s0,ffffffffc0203bba <exit_mmap+0x44>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        unmap_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0203b92:	ff043603          	ld	a2,-16(s0)
ffffffffc0203b96:	fe843583          	ld	a1,-24(s0)
ffffffffc0203b9a:	854a                	mv	a0,s2
ffffffffc0203b9c:	e64fe0ef          	jal	ffffffffc0202200 <unmap_range>
ffffffffc0203ba0:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0203ba2:	fe8498e3          	bne	s1,s0,ffffffffc0203b92 <exit_mmap+0x1c>
ffffffffc0203ba6:	6400                	ld	s0,8(s0)
    }
    while ((le = list_next(le)) != list)
ffffffffc0203ba8:	00848c63          	beq	s1,s0,ffffffffc0203bc0 <exit_mmap+0x4a>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        exit_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0203bac:	ff043603          	ld	a2,-16(s0)
ffffffffc0203bb0:	fe843583          	ld	a1,-24(s0)
ffffffffc0203bb4:	854a                	mv	a0,s2
ffffffffc0203bb6:	fbefe0ef          	jal	ffffffffc0202374 <exit_range>
ffffffffc0203bba:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0203bbc:	fe8498e3          	bne	s1,s0,ffffffffc0203bac <exit_mmap+0x36>
    }
}
ffffffffc0203bc0:	60e2                	ld	ra,24(sp)
ffffffffc0203bc2:	6442                	ld	s0,16(sp)
ffffffffc0203bc4:	64a2                	ld	s1,8(sp)
ffffffffc0203bc6:	6902                	ld	s2,0(sp)
ffffffffc0203bc8:	6105                	addi	sp,sp,32
ffffffffc0203bca:	8082                	ret
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc0203bcc:	00004697          	auipc	a3,0x4
ffffffffc0203bd0:	0a468693          	addi	a3,a3,164 # ffffffffc0207c70 <etext+0x16a2>
ffffffffc0203bd4:	00003617          	auipc	a2,0x3
ffffffffc0203bd8:	39460613          	addi	a2,a2,916 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203bdc:	0eb00593          	li	a1,235
ffffffffc0203be0:	00004517          	auipc	a0,0x4
ffffffffc0203be4:	ff850513          	addi	a0,a0,-8 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203be8:	857fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0203bec <vmm_init>:
}

// vmm_init - initialize virtual memory management
//          - now just call check_vmm to check correctness of vmm
void vmm_init(void)
{
ffffffffc0203bec:	7139                	addi	sp,sp,-64
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203bee:	04000513          	li	a0,64
{
ffffffffc0203bf2:	fc06                	sd	ra,56(sp)
ffffffffc0203bf4:	f822                	sd	s0,48(sp)
ffffffffc0203bf6:	f426                	sd	s1,40(sp)
ffffffffc0203bf8:	f04a                	sd	s2,32(sp)
ffffffffc0203bfa:	ec4e                	sd	s3,24(sp)
ffffffffc0203bfc:	e852                	sd	s4,16(sp)
ffffffffc0203bfe:	e456                	sd	s5,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203c00:	8e2fe0ef          	jal	ffffffffc0201ce2 <kmalloc>
    if (mm != NULL)
ffffffffc0203c04:	18050163          	beqz	a0,ffffffffc0203d86 <vmm_init+0x19a>
ffffffffc0203c08:	842a                	mv	s0,a0
    elm->prev = elm->next = elm;
ffffffffc0203c0a:	e508                	sd	a0,8(a0)
ffffffffc0203c0c:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc0203c0e:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc0203c12:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc0203c16:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc0203c1a:	02053423          	sd	zero,40(a0)
ffffffffc0203c1e:	02052823          	sw	zero,48(a0)
ffffffffc0203c22:	02053c23          	sd	zero,56(a0)
ffffffffc0203c26:	03200493          	li	s1,50
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203c2a:	03000513          	li	a0,48
ffffffffc0203c2e:	8b4fe0ef          	jal	ffffffffc0201ce2 <kmalloc>
ffffffffc0203c32:	00248913          	addi	s2,s1,2
ffffffffc0203c36:	85aa                	mv	a1,a0
    if (vma != NULL)
ffffffffc0203c38:	12050763          	beqz	a0,ffffffffc0203d66 <vmm_init+0x17a>
        vma->vm_start = vm_start;
ffffffffc0203c3c:	e504                	sd	s1,8(a0)
        vma->vm_end = vm_end;
ffffffffc0203c3e:	01253823          	sd	s2,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc0203c42:	00052c23          	sw	zero,24(a0)
    assert(mm != NULL);

    int step1 = 10, step2 = step1 * 10;

    int i;
    for (i = step1; i >= 1; i--)
ffffffffc0203c46:	14ed                	addi	s1,s1,-5
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc0203c48:	8522                	mv	a0,s0
ffffffffc0203c4a:	cb7ff0ef          	jal	ffffffffc0203900 <insert_vma_struct>
    for (i = step1; i >= 1; i--)
ffffffffc0203c4e:	fcf1                	bnez	s1,ffffffffc0203c2a <vmm_init+0x3e>
ffffffffc0203c50:	03700493          	li	s1,55
    }

    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203c54:	1f900913          	li	s2,505
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203c58:	03000513          	li	a0,48
ffffffffc0203c5c:	886fe0ef          	jal	ffffffffc0201ce2 <kmalloc>
ffffffffc0203c60:	85aa                	mv	a1,a0
    if (vma != NULL)
ffffffffc0203c62:	14050263          	beqz	a0,ffffffffc0203da6 <vmm_init+0x1ba>
        vma->vm_end = vm_end;
ffffffffc0203c66:	00248793          	addi	a5,s1,2
        vma->vm_start = vm_start;
ffffffffc0203c6a:	e504                	sd	s1,8(a0)
        vma->vm_end = vm_end;
ffffffffc0203c6c:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc0203c6e:	00052c23          	sw	zero,24(a0)
    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203c72:	0495                	addi	s1,s1,5
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc0203c74:	8522                	mv	a0,s0
ffffffffc0203c76:	c8bff0ef          	jal	ffffffffc0203900 <insert_vma_struct>
    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203c7a:	fd249fe3          	bne	s1,s2,ffffffffc0203c58 <vmm_init+0x6c>
    return listelm->next;
ffffffffc0203c7e:	641c                	ld	a5,8(s0)

    list_entry_t *le = list_next(&(mm->mmap_list));

    for (i = 1; i <= step2; i++)
    {
        assert(le != &(mm->mmap_list));
ffffffffc0203c80:	1a878363          	beq	a5,s0,ffffffffc0203e26 <vmm_init+0x23a>
ffffffffc0203c84:	4715                	li	a4,5
    for (i = 1; i <= step2; i++)
ffffffffc0203c86:	1f400593          	li	a1,500
ffffffffc0203c8a:	a021                	j	ffffffffc0203c92 <vmm_init+0xa6>
        assert(le != &(mm->mmap_list));
ffffffffc0203c8c:	0715                	addi	a4,a4,5
ffffffffc0203c8e:	18878c63          	beq	a5,s0,ffffffffc0203e26 <vmm_init+0x23a>
        struct vma_struct *mmap = le2vma(le, list_link);
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0203c92:	fe87b683          	ld	a3,-24(a5)
ffffffffc0203c96:	16e69863          	bne	a3,a4,ffffffffc0203e06 <vmm_init+0x21a>
ffffffffc0203c9a:	ff07b603          	ld	a2,-16(a5)
ffffffffc0203c9e:	00270693          	addi	a3,a4,2
ffffffffc0203ca2:	16d61263          	bne	a2,a3,ffffffffc0203e06 <vmm_init+0x21a>
ffffffffc0203ca6:	679c                	ld	a5,8(a5)
    for (i = 1; i <= step2; i++)
ffffffffc0203ca8:	feb712e3          	bne	a4,a1,ffffffffc0203c8c <vmm_init+0xa0>
ffffffffc0203cac:	4a1d                	li	s4,7
ffffffffc0203cae:	4495                	li	s1,5
        le = list_next(le);
    }

    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc0203cb0:	1f900a93          	li	s5,505
    {
        struct vma_struct *vma1 = find_vma(mm, i);
ffffffffc0203cb4:	85a6                	mv	a1,s1
ffffffffc0203cb6:	8522                	mv	a0,s0
ffffffffc0203cb8:	c09ff0ef          	jal	ffffffffc02038c0 <find_vma>
ffffffffc0203cbc:	89aa                	mv	s3,a0
        assert(vma1 != NULL);
ffffffffc0203cbe:	1a050463          	beqz	a0,ffffffffc0203e66 <vmm_init+0x27a>
        struct vma_struct *vma2 = find_vma(mm, i + 1);
ffffffffc0203cc2:	00148593          	addi	a1,s1,1
ffffffffc0203cc6:	8522                	mv	a0,s0
ffffffffc0203cc8:	bf9ff0ef          	jal	ffffffffc02038c0 <find_vma>
ffffffffc0203ccc:	892a                	mv	s2,a0
        assert(vma2 != NULL);
ffffffffc0203cce:	16050c63          	beqz	a0,ffffffffc0203e46 <vmm_init+0x25a>
        struct vma_struct *vma3 = find_vma(mm, i + 2);
ffffffffc0203cd2:	85d2                	mv	a1,s4
ffffffffc0203cd4:	8522                	mv	a0,s0
ffffffffc0203cd6:	bebff0ef          	jal	ffffffffc02038c0 <find_vma>
        assert(vma3 == NULL);
ffffffffc0203cda:	1e051663          	bnez	a0,ffffffffc0203ec6 <vmm_init+0x2da>
        struct vma_struct *vma4 = find_vma(mm, i + 3);
ffffffffc0203cde:	00348593          	addi	a1,s1,3
ffffffffc0203ce2:	8522                	mv	a0,s0
ffffffffc0203ce4:	bddff0ef          	jal	ffffffffc02038c0 <find_vma>
        assert(vma4 == NULL);
ffffffffc0203ce8:	1a051f63          	bnez	a0,ffffffffc0203ea6 <vmm_init+0x2ba>
        struct vma_struct *vma5 = find_vma(mm, i + 4);
ffffffffc0203cec:	00448593          	addi	a1,s1,4
ffffffffc0203cf0:	8522                	mv	a0,s0
ffffffffc0203cf2:	bcfff0ef          	jal	ffffffffc02038c0 <find_vma>
        assert(vma5 == NULL);
ffffffffc0203cf6:	18051863          	bnez	a0,ffffffffc0203e86 <vmm_init+0x29a>

        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0203cfa:	0089b783          	ld	a5,8(s3)
ffffffffc0203cfe:	0e979463          	bne	a5,s1,ffffffffc0203de6 <vmm_init+0x1fa>
ffffffffc0203d02:	0109b783          	ld	a5,16(s3)
ffffffffc0203d06:	0f479063          	bne	a5,s4,ffffffffc0203de6 <vmm_init+0x1fa>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0203d0a:	00893783          	ld	a5,8(s2)
ffffffffc0203d0e:	0a979c63          	bne	a5,s1,ffffffffc0203dc6 <vmm_init+0x1da>
ffffffffc0203d12:	01093783          	ld	a5,16(s2)
ffffffffc0203d16:	0b479863          	bne	a5,s4,ffffffffc0203dc6 <vmm_init+0x1da>
    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc0203d1a:	0495                	addi	s1,s1,5
ffffffffc0203d1c:	0a15                	addi	s4,s4,5
ffffffffc0203d1e:	f9549be3          	bne	s1,s5,ffffffffc0203cb4 <vmm_init+0xc8>
ffffffffc0203d22:	4491                	li	s1,4
    }

    for (i = 4; i >= 0; i--)
ffffffffc0203d24:	597d                	li	s2,-1
    {
        struct vma_struct *vma_below_5 = find_vma(mm, i);
ffffffffc0203d26:	85a6                	mv	a1,s1
ffffffffc0203d28:	8522                	mv	a0,s0
ffffffffc0203d2a:	b97ff0ef          	jal	ffffffffc02038c0 <find_vma>
        if (vma_below_5 != NULL)
ffffffffc0203d2e:	1a051c63          	bnez	a0,ffffffffc0203ee6 <vmm_init+0x2fa>
    for (i = 4; i >= 0; i--)
ffffffffc0203d32:	14fd                	addi	s1,s1,-1
ffffffffc0203d34:	ff2499e3          	bne	s1,s2,ffffffffc0203d26 <vmm_init+0x13a>
            cprintf("vma_below_5: i %x, start %x, end %x\n", i, vma_below_5->vm_start, vma_below_5->vm_end);
        }
        assert(vma_below_5 == NULL);
    }

    mm_destroy(mm);
ffffffffc0203d38:	8522                	mv	a0,s0
ffffffffc0203d3a:	c97ff0ef          	jal	ffffffffc02039d0 <mm_destroy>

    cprintf("check_vma_struct() succeeded!\n");
ffffffffc0203d3e:	00004517          	auipc	a0,0x4
ffffffffc0203d42:	0a250513          	addi	a0,a0,162 # ffffffffc0207de0 <etext+0x1812>
ffffffffc0203d46:	c52fc0ef          	jal	ffffffffc0200198 <cprintf>
}
ffffffffc0203d4a:	7442                	ld	s0,48(sp)
ffffffffc0203d4c:	70e2                	ld	ra,56(sp)
ffffffffc0203d4e:	74a2                	ld	s1,40(sp)
ffffffffc0203d50:	7902                	ld	s2,32(sp)
ffffffffc0203d52:	69e2                	ld	s3,24(sp)
ffffffffc0203d54:	6a42                	ld	s4,16(sp)
ffffffffc0203d56:	6aa2                	ld	s5,8(sp)
    cprintf("check_vmm() succeeded.\n");
ffffffffc0203d58:	00004517          	auipc	a0,0x4
ffffffffc0203d5c:	0a850513          	addi	a0,a0,168 # ffffffffc0207e00 <etext+0x1832>
}
ffffffffc0203d60:	6121                	addi	sp,sp,64
    cprintf("check_vmm() succeeded.\n");
ffffffffc0203d62:	c36fc06f          	j	ffffffffc0200198 <cprintf>
        assert(vma != NULL);
ffffffffc0203d66:	00004697          	auipc	a3,0x4
ffffffffc0203d6a:	f2a68693          	addi	a3,a3,-214 # ffffffffc0207c90 <etext+0x16c2>
ffffffffc0203d6e:	00003617          	auipc	a2,0x3
ffffffffc0203d72:	1fa60613          	addi	a2,a2,506 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203d76:	1cd00593          	li	a1,461
ffffffffc0203d7a:	00004517          	auipc	a0,0x4
ffffffffc0203d7e:	e5e50513          	addi	a0,a0,-418 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203d82:	ebcfc0ef          	jal	ffffffffc020043e <__panic>
    assert(mm != NULL);
ffffffffc0203d86:	00004697          	auipc	a3,0x4
ffffffffc0203d8a:	eda68693          	addi	a3,a3,-294 # ffffffffc0207c60 <etext+0x1692>
ffffffffc0203d8e:	00003617          	auipc	a2,0x3
ffffffffc0203d92:	1da60613          	addi	a2,a2,474 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203d96:	1c500593          	li	a1,453
ffffffffc0203d9a:	00004517          	auipc	a0,0x4
ffffffffc0203d9e:	e3e50513          	addi	a0,a0,-450 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203da2:	e9cfc0ef          	jal	ffffffffc020043e <__panic>
        assert(vma != NULL);
ffffffffc0203da6:	00004697          	auipc	a3,0x4
ffffffffc0203daa:	eea68693          	addi	a3,a3,-278 # ffffffffc0207c90 <etext+0x16c2>
ffffffffc0203dae:	00003617          	auipc	a2,0x3
ffffffffc0203db2:	1ba60613          	addi	a2,a2,442 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203db6:	1d400593          	li	a1,468
ffffffffc0203dba:	00004517          	auipc	a0,0x4
ffffffffc0203dbe:	e1e50513          	addi	a0,a0,-482 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203dc2:	e7cfc0ef          	jal	ffffffffc020043e <__panic>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0203dc6:	00004697          	auipc	a3,0x4
ffffffffc0203dca:	faa68693          	addi	a3,a3,-86 # ffffffffc0207d70 <etext+0x17a2>
ffffffffc0203dce:	00003617          	auipc	a2,0x3
ffffffffc0203dd2:	19a60613          	addi	a2,a2,410 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203dd6:	1f000593          	li	a1,496
ffffffffc0203dda:	00004517          	auipc	a0,0x4
ffffffffc0203dde:	dfe50513          	addi	a0,a0,-514 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203de2:	e5cfc0ef          	jal	ffffffffc020043e <__panic>
        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0203de6:	00004697          	auipc	a3,0x4
ffffffffc0203dea:	f5a68693          	addi	a3,a3,-166 # ffffffffc0207d40 <etext+0x1772>
ffffffffc0203dee:	00003617          	auipc	a2,0x3
ffffffffc0203df2:	17a60613          	addi	a2,a2,378 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203df6:	1ef00593          	li	a1,495
ffffffffc0203dfa:	00004517          	auipc	a0,0x4
ffffffffc0203dfe:	dde50513          	addi	a0,a0,-546 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203e02:	e3cfc0ef          	jal	ffffffffc020043e <__panic>
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0203e06:	00004697          	auipc	a3,0x4
ffffffffc0203e0a:	eb268693          	addi	a3,a3,-334 # ffffffffc0207cb8 <etext+0x16ea>
ffffffffc0203e0e:	00003617          	auipc	a2,0x3
ffffffffc0203e12:	15a60613          	addi	a2,a2,346 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203e16:	1de00593          	li	a1,478
ffffffffc0203e1a:	00004517          	auipc	a0,0x4
ffffffffc0203e1e:	dbe50513          	addi	a0,a0,-578 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203e22:	e1cfc0ef          	jal	ffffffffc020043e <__panic>
        assert(le != &(mm->mmap_list));
ffffffffc0203e26:	00004697          	auipc	a3,0x4
ffffffffc0203e2a:	e7a68693          	addi	a3,a3,-390 # ffffffffc0207ca0 <etext+0x16d2>
ffffffffc0203e2e:	00003617          	auipc	a2,0x3
ffffffffc0203e32:	13a60613          	addi	a2,a2,314 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203e36:	1dc00593          	li	a1,476
ffffffffc0203e3a:	00004517          	auipc	a0,0x4
ffffffffc0203e3e:	d9e50513          	addi	a0,a0,-610 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203e42:	dfcfc0ef          	jal	ffffffffc020043e <__panic>
        assert(vma2 != NULL);
ffffffffc0203e46:	00004697          	auipc	a3,0x4
ffffffffc0203e4a:	eba68693          	addi	a3,a3,-326 # ffffffffc0207d00 <etext+0x1732>
ffffffffc0203e4e:	00003617          	auipc	a2,0x3
ffffffffc0203e52:	11a60613          	addi	a2,a2,282 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203e56:	1e700593          	li	a1,487
ffffffffc0203e5a:	00004517          	auipc	a0,0x4
ffffffffc0203e5e:	d7e50513          	addi	a0,a0,-642 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203e62:	ddcfc0ef          	jal	ffffffffc020043e <__panic>
        assert(vma1 != NULL);
ffffffffc0203e66:	00004697          	auipc	a3,0x4
ffffffffc0203e6a:	e8a68693          	addi	a3,a3,-374 # ffffffffc0207cf0 <etext+0x1722>
ffffffffc0203e6e:	00003617          	auipc	a2,0x3
ffffffffc0203e72:	0fa60613          	addi	a2,a2,250 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203e76:	1e500593          	li	a1,485
ffffffffc0203e7a:	00004517          	auipc	a0,0x4
ffffffffc0203e7e:	d5e50513          	addi	a0,a0,-674 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203e82:	dbcfc0ef          	jal	ffffffffc020043e <__panic>
        assert(vma5 == NULL);
ffffffffc0203e86:	00004697          	auipc	a3,0x4
ffffffffc0203e8a:	eaa68693          	addi	a3,a3,-342 # ffffffffc0207d30 <etext+0x1762>
ffffffffc0203e8e:	00003617          	auipc	a2,0x3
ffffffffc0203e92:	0da60613          	addi	a2,a2,218 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203e96:	1ed00593          	li	a1,493
ffffffffc0203e9a:	00004517          	auipc	a0,0x4
ffffffffc0203e9e:	d3e50513          	addi	a0,a0,-706 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203ea2:	d9cfc0ef          	jal	ffffffffc020043e <__panic>
        assert(vma4 == NULL);
ffffffffc0203ea6:	00004697          	auipc	a3,0x4
ffffffffc0203eaa:	e7a68693          	addi	a3,a3,-390 # ffffffffc0207d20 <etext+0x1752>
ffffffffc0203eae:	00003617          	auipc	a2,0x3
ffffffffc0203eb2:	0ba60613          	addi	a2,a2,186 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203eb6:	1eb00593          	li	a1,491
ffffffffc0203eba:	00004517          	auipc	a0,0x4
ffffffffc0203ebe:	d1e50513          	addi	a0,a0,-738 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203ec2:	d7cfc0ef          	jal	ffffffffc020043e <__panic>
        assert(vma3 == NULL);
ffffffffc0203ec6:	00004697          	auipc	a3,0x4
ffffffffc0203eca:	e4a68693          	addi	a3,a3,-438 # ffffffffc0207d10 <etext+0x1742>
ffffffffc0203ece:	00003617          	auipc	a2,0x3
ffffffffc0203ed2:	09a60613          	addi	a2,a2,154 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203ed6:	1e900593          	li	a1,489
ffffffffc0203eda:	00004517          	auipc	a0,0x4
ffffffffc0203ede:	cfe50513          	addi	a0,a0,-770 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203ee2:	d5cfc0ef          	jal	ffffffffc020043e <__panic>
            cprintf("vma_below_5: i %x, start %x, end %x\n", i, vma_below_5->vm_start, vma_below_5->vm_end);
ffffffffc0203ee6:	6914                	ld	a3,16(a0)
ffffffffc0203ee8:	6510                	ld	a2,8(a0)
ffffffffc0203eea:	0004859b          	sext.w	a1,s1
ffffffffc0203eee:	00004517          	auipc	a0,0x4
ffffffffc0203ef2:	eb250513          	addi	a0,a0,-334 # ffffffffc0207da0 <etext+0x17d2>
ffffffffc0203ef6:	aa2fc0ef          	jal	ffffffffc0200198 <cprintf>
        assert(vma_below_5 == NULL);
ffffffffc0203efa:	00004697          	auipc	a3,0x4
ffffffffc0203efe:	ece68693          	addi	a3,a3,-306 # ffffffffc0207dc8 <etext+0x17fa>
ffffffffc0203f02:	00003617          	auipc	a2,0x3
ffffffffc0203f06:	06660613          	addi	a2,a2,102 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0203f0a:	1fa00593          	li	a1,506
ffffffffc0203f0e:	00004517          	auipc	a0,0x4
ffffffffc0203f12:	cca50513          	addi	a0,a0,-822 # ffffffffc0207bd8 <etext+0x160a>
ffffffffc0203f16:	d28fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0203f1a <user_mem_check>:
}
bool user_mem_check(struct mm_struct *mm, uintptr_t addr, size_t len, bool write)
{
    if (len == 0 || len > (uintptr_t)-1 - addr) {
ffffffffc0203f1a:	ce3d                	beqz	a2,ffffffffc0203f98 <user_mem_check+0x7e>
{
ffffffffc0203f1c:	7179                	addi	sp,sp,-48
ffffffffc0203f1e:	f022                	sd	s0,32(sp)
ffffffffc0203f20:	ec26                	sd	s1,24(sp)
ffffffffc0203f22:	f406                	sd	ra,40(sp)
ffffffffc0203f24:	00c584b3          	add	s1,a1,a2
ffffffffc0203f28:	842e                	mv	s0,a1
ffffffffc0203f2a:	04b4ef63          	bltu	s1,a1,ffffffffc0203f88 <user_mem_check+0x6e>
ffffffffc0203f2e:	e84a                	sd	s2,16(sp)
ffffffffc0203f30:	892a                	mv	s2,a0
        return 0;
    }
    if (mm != NULL)
ffffffffc0203f32:	c52d                	beqz	a0,ffffffffc0203f9c <user_mem_check+0x82>
    {
        if (!USER_ACCESS(addr, addr + len))
ffffffffc0203f34:	002007b7          	lui	a5,0x200
ffffffffc0203f38:	04f5ee63          	bltu	a1,a5,ffffffffc0203f94 <user_mem_check+0x7a>
ffffffffc0203f3c:	0495fc63          	bgeu	a1,s1,ffffffffc0203f94 <user_mem_check+0x7a>
ffffffffc0203f40:	4785                	li	a5,1
ffffffffc0203f42:	07fe                	slli	a5,a5,0x1f
ffffffffc0203f44:	0497e863          	bltu	a5,s1,ffffffffc0203f94 <user_mem_check+0x7a>
ffffffffc0203f48:	e44e                	sd	s3,8(sp)
ffffffffc0203f4a:	e052                	sd	s4,0(sp)
ffffffffc0203f4c:	89b6                	mv	s3,a3
            {
                return 0;
            }
            if (write && (vma->vm_flags & VM_STACK))
            {
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203f4e:	6a05                	lui	s4,0x1
ffffffffc0203f50:	a821                	j	ffffffffc0203f68 <user_mem_check+0x4e>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203f52:	0027f693          	andi	a3,a5,2
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203f56:	9752                	add	a4,a4,s4
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc0203f58:	8ba1                	andi	a5,a5,8
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203f5a:	c685                	beqz	a3,ffffffffc0203f82 <user_mem_check+0x68>
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc0203f5c:	c399                	beqz	a5,ffffffffc0203f62 <user_mem_check+0x48>
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203f5e:	02e46263          	bltu	s0,a4,ffffffffc0203f82 <user_mem_check+0x68>
                { // check stack start & size
                    return 0;
                }
            }
            start = vma->vm_end;
ffffffffc0203f62:	6900                	ld	s0,16(a0)
        while (start < end)
ffffffffc0203f64:	04947c63          	bgeu	s0,s1,ffffffffc0203fbc <user_mem_check+0xa2>
            if ((vma = find_vma(mm, start)) == NULL || start < vma->vm_start)
ffffffffc0203f68:	85a2                	mv	a1,s0
ffffffffc0203f6a:	854a                	mv	a0,s2
ffffffffc0203f6c:	955ff0ef          	jal	ffffffffc02038c0 <find_vma>
ffffffffc0203f70:	c909                	beqz	a0,ffffffffc0203f82 <user_mem_check+0x68>
ffffffffc0203f72:	6518                	ld	a4,8(a0)
ffffffffc0203f74:	00e46763          	bltu	s0,a4,ffffffffc0203f82 <user_mem_check+0x68>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203f78:	4d1c                	lw	a5,24(a0)
ffffffffc0203f7a:	fc099ce3          	bnez	s3,ffffffffc0203f52 <user_mem_check+0x38>
ffffffffc0203f7e:	8b85                	andi	a5,a5,1
ffffffffc0203f80:	f3ed                	bnez	a5,ffffffffc0203f62 <user_mem_check+0x48>
ffffffffc0203f82:	6942                	ld	s2,16(sp)
ffffffffc0203f84:	69a2                	ld	s3,8(sp)
ffffffffc0203f86:	6a02                	ld	s4,0(sp)
        return 0;
ffffffffc0203f88:	4501                	li	a0,0
        }
        return 1;
    }
    return KERN_ACCESS(addr, addr + len);
}
ffffffffc0203f8a:	70a2                	ld	ra,40(sp)
ffffffffc0203f8c:	7402                	ld	s0,32(sp)
ffffffffc0203f8e:	64e2                	ld	s1,24(sp)
ffffffffc0203f90:	6145                	addi	sp,sp,48
ffffffffc0203f92:	8082                	ret
ffffffffc0203f94:	6942                	ld	s2,16(sp)
ffffffffc0203f96:	bfcd                	j	ffffffffc0203f88 <user_mem_check+0x6e>
        return 0;
ffffffffc0203f98:	4501                	li	a0,0
}
ffffffffc0203f9a:	8082                	ret
    return KERN_ACCESS(addr, addr + len);
ffffffffc0203f9c:	c02007b7          	lui	a5,0xc0200
ffffffffc0203fa0:	4501                	li	a0,0
ffffffffc0203fa2:	00f5eb63          	bltu	a1,a5,ffffffffc0203fb8 <user_mem_check+0x9e>
ffffffffc0203fa6:	0095f963          	bgeu	a1,s1,ffffffffc0203fb8 <user_mem_check+0x9e>
ffffffffc0203faa:	c8000537          	lui	a0,0xc8000
ffffffffc0203fae:	0505                	addi	a0,a0,1 # ffffffffc8000001 <end+0x7d45f31>
ffffffffc0203fb0:	6942                	ld	s2,16(sp)
ffffffffc0203fb2:	00a4b533          	sltu	a0,s1,a0
ffffffffc0203fb6:	bfd1                	j	ffffffffc0203f8a <user_mem_check+0x70>
ffffffffc0203fb8:	6942                	ld	s2,16(sp)
ffffffffc0203fba:	bfc1                	j	ffffffffc0203f8a <user_mem_check+0x70>
ffffffffc0203fbc:	6942                	ld	s2,16(sp)
ffffffffc0203fbe:	69a2                	ld	s3,8(sp)
ffffffffc0203fc0:	6a02                	ld	s4,0(sp)
        return 1;
ffffffffc0203fc2:	4505                	li	a0,1
ffffffffc0203fc4:	b7d9                	j	ffffffffc0203f8a <user_mem_check+0x70>

ffffffffc0203fc6 <cow_resolve_locked>:
{
ffffffffc0203fc6:	715d                	addi	sp,sp,-80
ffffffffc0203fc8:	e0a2                	sd	s0,64(sp)
    if (mm->pgdir == NULL || !user_mem_check(mm, addr, 1, 1)) {
ffffffffc0203fca:	6d00                	ld	s0,24(a0)
{
ffffffffc0203fcc:	e486                	sd	ra,72(sp)
    if (mm->pgdir == NULL || !user_mem_check(mm, addr, 1, 1)) {
ffffffffc0203fce:	14040963          	beqz	s0,ffffffffc0204120 <cow_resolve_locked+0x15a>
ffffffffc0203fd2:	4685                	li	a3,1
ffffffffc0203fd4:	4605                	li	a2,1
ffffffffc0203fd6:	f84a                	sd	s2,48(sp)
ffffffffc0203fd8:	f44e                	sd	s3,40(sp)
ffffffffc0203fda:	892e                	mv	s2,a1
ffffffffc0203fdc:	89aa                	mv	s3,a0
ffffffffc0203fde:	f3dff0ef          	jal	ffffffffc0203f1a <user_mem_check>
ffffffffc0203fe2:	12050d63          	beqz	a0,ffffffffc020411c <cow_resolve_locked+0x156>
    uintptr_t la = ROUNDDOWN(addr, PGSIZE);
ffffffffc0203fe6:	77fd                	lui	a5,0xfffff
ffffffffc0203fe8:	00f97933          	and	s2,s2,a5
    pte_t *ptep = get_pte(mm->pgdir, la, 0);
ffffffffc0203fec:	4601                	li	a2,0
ffffffffc0203fee:	85ca                	mv	a1,s2
ffffffffc0203ff0:	8522                	mv	a0,s0
ffffffffc0203ff2:	f8dfd0ef          	jal	ffffffffc0201f7e <get_pte>
    if (ptep == NULL || (*ptep & required) != required) {
ffffffffc0203ff6:	12050363          	beqz	a0,ffffffffc020411c <cow_resolve_locked+0x156>
ffffffffc0203ffa:	6100                	ld	s0,0(a0)
ffffffffc0203ffc:	47cd                	li	a5,19
ffffffffc0203ffe:	01347713          	andi	a4,s0,19
ffffffffc0204002:	10f71d63          	bne	a4,a5,ffffffffc020411c <cow_resolve_locked+0x156>
    bool writable = (pte & (PTE_W | PTE_COW)) == PTE_W;
ffffffffc0204006:	10447713          	andi	a4,s0,260
    if (!writable && !cow_pte(pte)) {
ffffffffc020400a:	4791                	li	a5,4
ffffffffc020400c:	00f70863          	beq	a4,a5,ffffffffc020401c <cow_resolve_locked+0x56>
    return (pte & required) == required && !(pte & PTE_W);
ffffffffc0204010:	11747793          	andi	a5,s0,279
    if (!writable && !cow_pte(pte)) {
ffffffffc0204014:	11300693          	li	a3,275
ffffffffc0204018:	10d79263          	bne	a5,a3,ffffffffc020411c <cow_resolve_locked+0x156>
    if (!(pte & PTE_V))
ffffffffc020401c:	00147793          	andi	a5,s0,1
ffffffffc0204020:	fc26                	sd	s1,56(sp)
ffffffffc0204022:	10078b63          	beqz	a5,ffffffffc0204138 <cow_resolve_locked+0x172>
ffffffffc0204026:	e85a                	sd	s6,16(sp)
    if (PPN(pa) >= npage)
ffffffffc0204028:	000b6b17          	auipc	s6,0xb6
ffffffffc020402c:	068b0b13          	addi	s6,s6,104 # ffffffffc02ba090 <npage>
ffffffffc0204030:	000b3683          	ld	a3,0(s6)
    return pa2page(PTE_ADDR(pte));
ffffffffc0204034:	00241793          	slli	a5,s0,0x2
ffffffffc0204038:	ec56                	sd	s5,24(sp)
ffffffffc020403a:	e45e                	sd	s7,8(sp)
    if (PPN(pa) >= npage)
ffffffffc020403c:	83b1                	srli	a5,a5,0xc
ffffffffc020403e:	10d7fd63          	bgeu	a5,a3,ffffffffc0204158 <cow_resolve_locked+0x192>
    return &pages[PPN(pa) - nbase];
ffffffffc0204042:	000b6b97          	auipc	s7,0xb6
ffffffffc0204046:	056b8b93          	addi	s7,s7,86 # ffffffffc02ba098 <pages>
ffffffffc020404a:	000bb483          	ld	s1,0(s7)
ffffffffc020404e:	00005a97          	auipc	s5,0x5
ffffffffc0204052:	e0aaba83          	ld	s5,-502(s5) # ffffffffc0208e58 <nbase>
ffffffffc0204056:	415787b3          	sub	a5,a5,s5
ffffffffc020405a:	079a                	slli	a5,a5,0x6
ffffffffc020405c:	94be                	add	s1,s1,a5
    return page->ref;
ffffffffc020405e:	409c                	lw	a5,0(s1)
    if (page_ref(old_page) <= 0) {
ffffffffc0204060:	0cf05263          	blez	a5,ffffffffc0204124 <cow_resolve_locked+0x15e>
    if (writable) {
ffffffffc0204064:	4691                	li	a3,4
ffffffffc0204066:	00d70a63          	beq	a4,a3,ffffffffc020407a <cow_resolve_locked+0xb4>
    if (page_ref(old_page) == 1) {
ffffffffc020406a:	4705                	li	a4,1
ffffffffc020406c:	02e79863          	bne	a5,a4,ffffffffc020409c <cow_resolve_locked+0xd6>
        *ptep = (pte | PTE_W | PTE_A | PTE_D) & ~PTE_COW;
ffffffffc0204070:	e3b47413          	andi	s0,s0,-453
ffffffffc0204074:	0c446413          	ori	s0,s0,196
ffffffffc0204078:	e100                	sd	s0,0(a0)
        tlb_invalidate(mm->pgdir, la);
ffffffffc020407a:	0189b503          	ld	a0,24(s3)
ffffffffc020407e:	85ca                	mv	a1,s2
        return 0;
ffffffffc0204080:	4401                	li	s0,0
        tlb_invalidate(mm->pgdir, la);
ffffffffc0204082:	f16ff0ef          	jal	ffffffffc0203798 <tlb_invalidate>
        return 0;
ffffffffc0204086:	74e2                	ld	s1,56(sp)
ffffffffc0204088:	7942                	ld	s2,48(sp)
ffffffffc020408a:	79a2                	ld	s3,40(sp)
ffffffffc020408c:	6ae2                	ld	s5,24(sp)
ffffffffc020408e:	6b42                	ld	s6,16(sp)
ffffffffc0204090:	6ba2                	ld	s7,8(sp)
}
ffffffffc0204092:	60a6                	ld	ra,72(sp)
ffffffffc0204094:	8522                	mv	a0,s0
ffffffffc0204096:	6406                	ld	s0,64(sp)
ffffffffc0204098:	6161                	addi	sp,sp,80
ffffffffc020409a:	8082                	ret
        struct Page *new_page = alloc_page();
ffffffffc020409c:	4505                	li	a0,1
ffffffffc020409e:	f052                	sd	s4,32(sp)
ffffffffc02040a0:	e27fd0ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc02040a4:	8a2a                	mv	s4,a0
        if (new_page == NULL) {
ffffffffc02040a6:	c559                	beqz	a0,ffffffffc0204134 <cow_resolve_locked+0x16e>
    return page - pages + nbase;
ffffffffc02040a8:	000bb603          	ld	a2,0(s7)
    return KADDR(page2pa(page));
ffffffffc02040ac:	57fd                	li	a5,-1
ffffffffc02040ae:	000b3703          	ld	a4,0(s6)
    return page - pages + nbase;
ffffffffc02040b2:	40c506b3          	sub	a3,a0,a2
ffffffffc02040b6:	8699                	srai	a3,a3,0x6
ffffffffc02040b8:	96d6                	add	a3,a3,s5
    return KADDR(page2pa(page));
ffffffffc02040ba:	83b1                	srli	a5,a5,0xc
ffffffffc02040bc:	00f6f5b3          	and	a1,a3,a5
    return page2ppn(page) << PGSHIFT;
ffffffffc02040c0:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02040c2:	0ae5f963          	bgeu	a1,a4,ffffffffc0204174 <cow_resolve_locked+0x1ae>
    return page - pages + nbase;
ffffffffc02040c6:	8c91                	sub	s1,s1,a2
ffffffffc02040c8:	8499                	srai	s1,s1,0x6
ffffffffc02040ca:	94d6                	add	s1,s1,s5
    return KADDR(page2pa(page));
ffffffffc02040cc:	000b6597          	auipc	a1,0xb6
ffffffffc02040d0:	fbc5b583          	ld	a1,-68(a1) # ffffffffc02ba088 <va_pa_offset>
ffffffffc02040d4:	8fe5                	and	a5,a5,s1
ffffffffc02040d6:	00b68533          	add	a0,a3,a1
    return page2ppn(page) << PGSHIFT;
ffffffffc02040da:	04b2                	slli	s1,s1,0xc
    return KADDR(page2pa(page));
ffffffffc02040dc:	08e7fb63          	bgeu	a5,a4,ffffffffc0204172 <cow_resolve_locked+0x1ac>
        memcpy(page2kva(new_page), page2kva(old_page), PGSIZE);
ffffffffc02040e0:	6605                	lui	a2,0x1
ffffffffc02040e2:	95a6                	add	a1,a1,s1
ffffffffc02040e4:	4d2020ef          	jal	ffffffffc02065b6 <memcpy>
        int ret = page_insert(mm->pgdir, new_page, la, perm);
ffffffffc02040e8:	0189b503          	ld	a0,24(s3)
                     PTE_W | PTE_A | PTE_D) & ~PTE_COW;
ffffffffc02040ec:	23b47693          	andi	a3,s0,571
        int ret = page_insert(mm->pgdir, new_page, la, perm);
ffffffffc02040f0:	0c46e693          	ori	a3,a3,196
ffffffffc02040f4:	864a                	mv	a2,s2
ffffffffc02040f6:	85d2                	mv	a1,s4
ffffffffc02040f8:	e26fe0ef          	jal	ffffffffc020271e <page_insert>
ffffffffc02040fc:	842a                	mv	s0,a0
        if (ret != 0) {
ffffffffc02040fe:	e119                	bnez	a0,ffffffffc0204104 <cow_resolve_locked+0x13e>
ffffffffc0204100:	7a02                	ld	s4,32(sp)
ffffffffc0204102:	bfa5                	j	ffffffffc020407a <cow_resolve_locked+0xb4>
            free_page(new_page);
ffffffffc0204104:	4585                	li	a1,1
ffffffffc0204106:	8552                	mv	a0,s4
ffffffffc0204108:	dfdfd0ef          	jal	ffffffffc0201f04 <free_pages>
            return -E_NO_MEM;
ffffffffc020410c:	74e2                	ld	s1,56(sp)
ffffffffc020410e:	7942                	ld	s2,48(sp)
ffffffffc0204110:	79a2                	ld	s3,40(sp)
ffffffffc0204112:	7a02                	ld	s4,32(sp)
ffffffffc0204114:	6ae2                	ld	s5,24(sp)
ffffffffc0204116:	6b42                	ld	s6,16(sp)
ffffffffc0204118:	6ba2                	ld	s7,8(sp)
ffffffffc020411a:	bfa5                	j	ffffffffc0204092 <cow_resolve_locked+0xcc>
ffffffffc020411c:	7942                	ld	s2,48(sp)
ffffffffc020411e:	79a2                	ld	s3,40(sp)
        return -E_INVAL;
ffffffffc0204120:	5475                	li	s0,-3
ffffffffc0204122:	bf85                	j	ffffffffc0204092 <cow_resolve_locked+0xcc>
ffffffffc0204124:	74e2                	ld	s1,56(sp)
ffffffffc0204126:	7942                	ld	s2,48(sp)
ffffffffc0204128:	79a2                	ld	s3,40(sp)
ffffffffc020412a:	6ae2                	ld	s5,24(sp)
ffffffffc020412c:	6b42                	ld	s6,16(sp)
ffffffffc020412e:	6ba2                	ld	s7,8(sp)
ffffffffc0204130:	5475                	li	s0,-3
ffffffffc0204132:	b785                	j	ffffffffc0204092 <cow_resolve_locked+0xcc>
            return -E_NO_MEM;
ffffffffc0204134:	5471                	li	s0,-4
ffffffffc0204136:	bfd9                	j	ffffffffc020410c <cow_resolve_locked+0x146>
        panic("pte2page called with invalid pte");
ffffffffc0204138:	00003617          	auipc	a2,0x3
ffffffffc020413c:	30060613          	addi	a2,a2,768 # ffffffffc0207438 <etext+0xe6a>
ffffffffc0204140:	08200593          	li	a1,130
ffffffffc0204144:	00003517          	auipc	a0,0x3
ffffffffc0204148:	1fc50513          	addi	a0,a0,508 # ffffffffc0207340 <etext+0xd72>
ffffffffc020414c:	f052                	sd	s4,32(sp)
ffffffffc020414e:	ec56                	sd	s5,24(sp)
ffffffffc0204150:	e85a                	sd	s6,16(sp)
ffffffffc0204152:	e45e                	sd	s7,8(sp)
ffffffffc0204154:	aeafc0ef          	jal	ffffffffc020043e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0204158:	00003617          	auipc	a2,0x3
ffffffffc020415c:	28860613          	addi	a2,a2,648 # ffffffffc02073e0 <etext+0xe12>
ffffffffc0204160:	06c00593          	li	a1,108
ffffffffc0204164:	00003517          	auipc	a0,0x3
ffffffffc0204168:	1dc50513          	addi	a0,a0,476 # ffffffffc0207340 <etext+0xd72>
ffffffffc020416c:	f052                	sd	s4,32(sp)
ffffffffc020416e:	ad0fc0ef          	jal	ffffffffc020043e <__panic>
    return KADDR(page2pa(page));
ffffffffc0204172:	86a6                	mv	a3,s1
ffffffffc0204174:	00003617          	auipc	a2,0x3
ffffffffc0204178:	1a460613          	addi	a2,a2,420 # ffffffffc0207318 <etext+0xd4a>
ffffffffc020417c:	07400593          	li	a1,116
ffffffffc0204180:	00003517          	auipc	a0,0x3
ffffffffc0204184:	1c050513          	addi	a0,a0,448 # ffffffffc0207340 <etext+0xd72>
ffffffffc0204188:	ab6fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc020418c <cow_resolve>:
    if (mm == NULL || !USER_ACCESS(addr, addr + 1)) {
ffffffffc020418c:	10050b63          	beqz	a0,ffffffffc02042a2 <cow_resolve+0x116>
{
ffffffffc0204190:	7139                	addi	sp,sp,-64
    if (mm == NULL || !USER_ACCESS(addr, addr + 1)) {
ffffffffc0204192:	ffe007b7          	lui	a5,0xffe00
{
ffffffffc0204196:	ec4e                	sd	s3,24(sp)
ffffffffc0204198:	fc06                	sd	ra,56(sp)
    if (mm == NULL || !USER_ACCESS(addr, addr + 1)) {
ffffffffc020419a:	97ae                	add	a5,a5,a1
ffffffffc020419c:	7fe00737          	lui	a4,0x7fe00
ffffffffc02041a0:	89ae                	mv	s3,a1
ffffffffc02041a2:	08e7f863          	bgeu	a5,a4,ffffffffc0204232 <cow_resolve+0xa6>
ffffffffc02041a6:	f04a                	sd	s2,32(sp)
ffffffffc02041a8:	f822                	sd	s0,48(sp)
ffffffffc02041aa:	892a                	mv	s2,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02041ac:	100027f3          	csrr	a5,sstatus
ffffffffc02041b0:	8b89                	andi	a5,a5,2
ffffffffc02041b2:	e3c5                	bnez	a5,ffffffffc0204252 <cow_resolve+0xc6>
    if (mm->pgdir == NULL || !user_mem_check(mm, addr, 1, 1)) {
ffffffffc02041b4:	6d00                	ld	s0,24(a0)
ffffffffc02041b6:	cc25                	beqz	s0,ffffffffc020422e <cow_resolve+0xa2>
ffffffffc02041b8:	4685                	li	a3,1
ffffffffc02041ba:	4605                	li	a2,1
ffffffffc02041bc:	d5fff0ef          	jal	ffffffffc0203f1a <user_mem_check>
ffffffffc02041c0:	c53d                	beqz	a0,ffffffffc020422e <cow_resolve+0xa2>
    pte_t *ptep = get_pte(mm->pgdir, ROUNDDOWN(addr, PGSIZE), 0);
ffffffffc02041c2:	75fd                	lui	a1,0xfffff
ffffffffc02041c4:	4601                	li	a2,0
ffffffffc02041c6:	00b9f5b3          	and	a1,s3,a1
ffffffffc02041ca:	8522                	mv	a0,s0
ffffffffc02041cc:	db3fd0ef          	jal	ffffffffc0201f7e <get_pte>
    pte_t expected = ptep == NULL ? 0 : *ptep;
ffffffffc02041d0:	cd39                	beqz	a0,ffffffffc020422e <cow_resolve+0xa2>
ffffffffc02041d2:	6100                	ld	s0,0(a0)
    if (flag)
ffffffffc02041d4:	f426                	sd	s1,40(sp)
    return (pte & required) == required && !(pte & PTE_W);
ffffffffc02041d6:	11747793          	andi	a5,s0,279
    if (!cow_pte(expected)) {
ffffffffc02041da:	11300713          	li	a4,275
ffffffffc02041de:	0ae79d63          	bne	a5,a4,ffffffffc0204298 <cow_resolve+0x10c>
static inline void
lock_mm(struct mm_struct *mm)
{
    if (mm != NULL)
    {
        lock(&(mm->mm_lock));
ffffffffc02041e2:	03890413          	addi	s0,s2,56
 * test_and_set_bit - Atomically set a bit and return its old value
 * @nr:     the bit to set
 * @addr:   the address to count from
 * */
static inline bool test_and_set_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc02041e6:	4785                	li	a5,1
ffffffffc02041e8:	40f437af          	amoor.d	a5,a5,(s0)
}

static inline void
lock(lock_t *lock)
{
    while (!try_lock(lock))
ffffffffc02041ec:	8b85                	andi	a5,a5,1
ffffffffc02041ee:	cb81                	beqz	a5,ffffffffc02041fe <cow_resolve+0x72>
ffffffffc02041f0:	4485                	li	s1,1
    {
        schedule();
ffffffffc02041f2:	343010ef          	jal	ffffffffc0205d34 <schedule>
ffffffffc02041f6:	409437af          	amoor.d	a5,s1,(s0)
    while (!try_lock(lock))
ffffffffc02041fa:	8b85                	andi	a5,a5,1
ffffffffc02041fc:	fbfd                	bnez	a5,ffffffffc02041f2 <cow_resolve+0x66>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02041fe:	100027f3          	csrr	a5,sstatus
ffffffffc0204202:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204204:	4401                	li	s0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204206:	efbd                	bnez	a5,ffffffffc0204284 <cow_resolve+0xf8>
    int ret = cow_resolve_locked(mm, addr);
ffffffffc0204208:	85ce                	mv	a1,s3
ffffffffc020420a:	854a                	mv	a0,s2
ffffffffc020420c:	dbbff0ef          	jal	ffffffffc0203fc6 <cow_resolve_locked>
 * test_and_clear_bit - Atomically clear a bit and return its old value
 * @nr:     the bit to clear
 * @addr:   the address to count from
 * */
static inline bool test_and_clear_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0204210:	57f9                	li	a5,-2
ffffffffc0204212:	03890713          	addi	a4,s2,56
ffffffffc0204216:	60f737af          	amoand.d	a5,a5,(a4)
ffffffffc020421a:	8b85                	andi	a5,a5,1
}

static inline void
unlock(lock_t *lock)
{
    if (!test_and_clear_bit(0, lock))
ffffffffc020421c:	c7c9                	beqz	a5,ffffffffc02042a6 <cow_resolve+0x11a>
    if (flag)
ffffffffc020421e:	ec19                	bnez	s0,ffffffffc020423c <cow_resolve+0xb0>
ffffffffc0204220:	7442                	ld	s0,48(sp)
}
ffffffffc0204222:	70e2                	ld	ra,56(sp)
ffffffffc0204224:	74a2                	ld	s1,40(sp)
ffffffffc0204226:	7902                	ld	s2,32(sp)
ffffffffc0204228:	69e2                	ld	s3,24(sp)
ffffffffc020422a:	6121                	addi	sp,sp,64
ffffffffc020422c:	8082                	ret
ffffffffc020422e:	7442                	ld	s0,48(sp)
ffffffffc0204230:	7902                	ld	s2,32(sp)
        return -E_INVAL;
ffffffffc0204232:	5575                	li	a0,-3
}
ffffffffc0204234:	70e2                	ld	ra,56(sp)
ffffffffc0204236:	69e2                	ld	s3,24(sp)
ffffffffc0204238:	6121                	addi	sp,sp,64
ffffffffc020423a:	8082                	ret
ffffffffc020423c:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc020423e:	ee2fc0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0204242:	70e2                	ld	ra,56(sp)
ffffffffc0204244:	7442                	ld	s0,48(sp)
ffffffffc0204246:	6522                	ld	a0,8(sp)
ffffffffc0204248:	74a2                	ld	s1,40(sp)
ffffffffc020424a:	7902                	ld	s2,32(sp)
ffffffffc020424c:	69e2                	ld	s3,24(sp)
ffffffffc020424e:	6121                	addi	sp,sp,64
ffffffffc0204250:	8082                	ret
        intr_disable();
ffffffffc0204252:	ed4fc0ef          	jal	ffffffffc0200926 <intr_disable>
    if (mm->pgdir == NULL || !user_mem_check(mm, addr, 1, 1)) {
ffffffffc0204256:	01893403          	ld	s0,24(s2)
ffffffffc020425a:	c80d                	beqz	s0,ffffffffc020428c <cow_resolve+0x100>
ffffffffc020425c:	4685                	li	a3,1
ffffffffc020425e:	4605                	li	a2,1
ffffffffc0204260:	85ce                	mv	a1,s3
ffffffffc0204262:	854a                	mv	a0,s2
ffffffffc0204264:	cb7ff0ef          	jal	ffffffffc0203f1a <user_mem_check>
ffffffffc0204268:	c115                	beqz	a0,ffffffffc020428c <cow_resolve+0x100>
    pte_t *ptep = get_pte(mm->pgdir, ROUNDDOWN(addr, PGSIZE), 0);
ffffffffc020426a:	75fd                	lui	a1,0xfffff
ffffffffc020426c:	4601                	li	a2,0
ffffffffc020426e:	00b9f5b3          	and	a1,s3,a1
ffffffffc0204272:	8522                	mv	a0,s0
ffffffffc0204274:	d0bfd0ef          	jal	ffffffffc0201f7e <get_pte>
    pte_t expected = ptep == NULL ? 0 : *ptep;
ffffffffc0204278:	c911                	beqz	a0,ffffffffc020428c <cow_resolve+0x100>
ffffffffc020427a:	6100                	ld	s0,0(a0)
        intr_enable();
ffffffffc020427c:	f426                	sd	s1,40(sp)
ffffffffc020427e:	ea2fc0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0204282:	bf91                	j	ffffffffc02041d6 <cow_resolve+0x4a>
        intr_disable();
ffffffffc0204284:	ea2fc0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc0204288:	4405                	li	s0,1
ffffffffc020428a:	bfbd                	j	ffffffffc0204208 <cow_resolve+0x7c>
        intr_enable();
ffffffffc020428c:	e94fc0ef          	jal	ffffffffc0200920 <intr_enable>
        return -E_INVAL;
ffffffffc0204290:	5575                	li	a0,-3
ffffffffc0204292:	7442                	ld	s0,48(sp)
ffffffffc0204294:	7902                	ld	s2,32(sp)
ffffffffc0204296:	bf79                	j	ffffffffc0204234 <cow_resolve+0xa8>
ffffffffc0204298:	7442                	ld	s0,48(sp)
ffffffffc020429a:	74a2                	ld	s1,40(sp)
ffffffffc020429c:	7902                	ld	s2,32(sp)
ffffffffc020429e:	5575                	li	a0,-3
ffffffffc02042a0:	bf51                	j	ffffffffc0204234 <cow_resolve+0xa8>
ffffffffc02042a2:	5575                	li	a0,-3
}
ffffffffc02042a4:	8082                	ret
    {
        panic("Unlock failed.\n");
ffffffffc02042a6:	00004617          	auipc	a2,0x4
ffffffffc02042aa:	b7260613          	addi	a2,a2,-1166 # ffffffffc0207e18 <etext+0x184a>
ffffffffc02042ae:	04000593          	li	a1,64
ffffffffc02042b2:	00004517          	auipc	a0,0x4
ffffffffc02042b6:	b7650513          	addi	a0,a0,-1162 # ffffffffc0207e28 <etext+0x185a>
ffffffffc02042ba:	984fc0ef          	jal	ffffffffc020043e <__panic>

ffffffffc02042be <copy_to_user_checked>:
    if (len == 0 || len > (uintptr_t)-1 - start) {
ffffffffc02042be:	22068363          	beqz	a3,ffffffffc02044e4 <copy_to_user_checked+0x226>
{
ffffffffc02042c2:	7119                	addi	sp,sp,-128
ffffffffc02042c4:	f0ca                	sd	s2,96(sp)
ffffffffc02042c6:	ecce                	sd	s3,88(sp)
ffffffffc02042c8:	fc5e                	sd	s7,56(sp)
ffffffffc02042ca:	fc86                	sd	ra,120(sp)
ffffffffc02042cc:	00d589b3          	add	s3,a1,a3
ffffffffc02042d0:	892e                	mv	s2,a1
ffffffffc02042d2:	8bb6                	mv	s7,a3
ffffffffc02042d4:	20b9ea63          	bltu	s3,a1,ffffffffc02044e8 <copy_to_user_checked+0x22a>
ffffffffc02042d8:	f4a6                	sd	s1,104(sp)
ffffffffc02042da:	e8d2                	sd	s4,80(sp)
ffffffffc02042dc:	84aa                	mv	s1,a0
ffffffffc02042de:	8a32                	mv	s4,a2
    if (mm == NULL) {
ffffffffc02042e0:	cd69                	beqz	a0,ffffffffc02043ba <copy_to_user_checked+0xfc>
ffffffffc02042e2:	f8a2                	sd	s0,112(sp)
ffffffffc02042e4:	e4d6                	sd	s5,72(sp)
ffffffffc02042e6:	e0da                	sd	s6,64(sp)
ffffffffc02042e8:	f06a                	sd	s10,32(sp)
ffffffffc02042ea:	8aae                	mv	s5,a1
ffffffffc02042ec:	03850413          	addi	s0,a0,56
    return __test_and_op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc02042f0:	4785                	li	a5,1
ffffffffc02042f2:	40f437af          	amoor.d	a5,a5,(s0)
    while (!try_lock(lock))
ffffffffc02042f6:	8b85                	andi	a5,a5,1
ffffffffc02042f8:	4b05                	li	s6,1
ffffffffc02042fa:	c799                	beqz	a5,ffffffffc0204308 <copy_to_user_checked+0x4a>
        schedule();
ffffffffc02042fc:	239010ef          	jal	ffffffffc0205d34 <schedule>
ffffffffc0204300:	416437af          	amoor.d	a5,s6,(s0)
    while (!try_lock(lock))
ffffffffc0204304:	8b85                	andi	a5,a5,1
ffffffffc0204306:	fbfd                	bnez	a5,ffffffffc02042fc <copy_to_user_checked+0x3e>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204308:	100027f3          	csrr	a5,sstatus
ffffffffc020430c:	8b89                	andi	a5,a5,2
ffffffffc020430e:	e3d5                	bnez	a5,ffffffffc02043b2 <copy_to_user_checked+0xf4>
    return 0;
ffffffffc0204310:	4d01                	li	s10,0
    if (mm->pgdir == NULL || !user_mem_check(mm, start, len, 1)) {
ffffffffc0204312:	6c9c                	ld	a5,24(s1)
ffffffffc0204314:	c3bd                	beqz	a5,ffffffffc020437a <copy_to_user_checked+0xbc>
ffffffffc0204316:	4685                	li	a3,1
ffffffffc0204318:	865e                	mv	a2,s7
ffffffffc020431a:	85ca                	mv	a1,s2
ffffffffc020431c:	8526                	mv	a0,s1
ffffffffc020431e:	e03e                	sd	a5,0(sp)
ffffffffc0204320:	bfbff0ef          	jal	ffffffffc0203f1a <user_mem_check>
ffffffffc0204324:	c939                	beqz	a0,ffffffffc020437a <copy_to_user_checked+0xbc>
    for (uintptr_t la = ROUNDDOWN(start, PGSIZE); la < end; la += PGSIZE) {
ffffffffc0204326:	747d                	lui	s0,0xfffff
ffffffffc0204328:	ec6e                	sd	s11,24(sp)
ffffffffc020432a:	00897433          	and	s0,s2,s0
ffffffffc020432e:	f862                	sd	s8,48(sp)
ffffffffc0204330:	f466                	sd	s9,40(sp)
ffffffffc0204332:	8da2                	mv	s11,s0
ffffffffc0204334:	0f347e63          	bgeu	s0,s3,ffffffffc0204430 <copy_to_user_checked+0x172>
ffffffffc0204338:	6782                	ld	a5,0(sp)
        if (ptep == NULL || (*ptep & required) != required ||
ffffffffc020433a:	4b4d                	li	s6,19
ffffffffc020433c:	4b91                	li	s7,4
            !((*ptep & (PTE_W | PTE_COW)) == PTE_W || cow_pte(*ptep))) {
ffffffffc020433e:	11300c93          	li	s9,275
    for (uintptr_t la = ROUNDDOWN(start, PGSIZE); la < end; la += PGSIZE) {
ffffffffc0204342:	6c05                	lui	s8,0x1
ffffffffc0204344:	a015                	j	ffffffffc0204368 <copy_to_user_checked+0xaa>
        if (ptep == NULL || (*ptep & required) != required ||
ffffffffc0204346:	611c                	ld	a5,0(a0)
ffffffffc0204348:	0137f713          	andi	a4,a5,19
ffffffffc020434c:	03671463          	bne	a4,s6,ffffffffc0204374 <copy_to_user_checked+0xb6>
            !((*ptep & (PTE_W | PTE_COW)) == PTE_W || cow_pte(*ptep))) {
ffffffffc0204350:	1047f713          	andi	a4,a5,260
        if (ptep == NULL || (*ptep & required) != required ||
ffffffffc0204354:	01770663          	beq	a4,s7,ffffffffc0204360 <copy_to_user_checked+0xa2>
    return (pte & required) == required && !(pte & PTE_W);
ffffffffc0204358:	1177f793          	andi	a5,a5,279
            !((*ptep & (PTE_W | PTE_COW)) == PTE_W || cow_pte(*ptep))) {
ffffffffc020435c:	01979c63          	bne	a5,s9,ffffffffc0204374 <copy_to_user_checked+0xb6>
    for (uintptr_t la = ROUNDDOWN(start, PGSIZE); la < end; la += PGSIZE) {
ffffffffc0204360:	9de2                	add	s11,s11,s8
ffffffffc0204362:	093dfd63          	bgeu	s11,s3,ffffffffc02043fc <copy_to_user_checked+0x13e>
        pte_t pte = *get_pte(mm->pgdir, la, 0);
ffffffffc0204366:	6c9c                	ld	a5,24(s1)
        pte_t *ptep = get_pte(mm->pgdir, la, 0);
ffffffffc0204368:	4601                	li	a2,0
ffffffffc020436a:	85ee                	mv	a1,s11
ffffffffc020436c:	853e                	mv	a0,a5
ffffffffc020436e:	c11fd0ef          	jal	ffffffffc0201f7e <get_pte>
        if (ptep == NULL || (*ptep & required) != required ||
ffffffffc0204372:	f971                	bnez	a0,ffffffffc0204346 <copy_to_user_checked+0x88>
ffffffffc0204374:	7c42                	ld	s8,48(sp)
ffffffffc0204376:	7ca2                	ld	s9,40(sp)
ffffffffc0204378:	6de2                	ld	s11,24(sp)
    int ret = -E_INVAL;
ffffffffc020437a:	5575                	li	a0,-3
    return __test_and_op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc020437c:	57f9                	li	a5,-2
ffffffffc020437e:	03848713          	addi	a4,s1,56
ffffffffc0204382:	60f737af          	amoand.d	a5,a5,(a4)
ffffffffc0204386:	8b85                	andi	a5,a5,1
    if (!test_and_clear_bit(0, lock))
ffffffffc0204388:	16078263          	beqz	a5,ffffffffc02044ec <copy_to_user_checked+0x22e>
    if (flag)
ffffffffc020438c:	000d1e63          	bnez	s10,ffffffffc02043a8 <copy_to_user_checked+0xea>
ffffffffc0204390:	7446                	ld	s0,112(sp)
ffffffffc0204392:	74a6                	ld	s1,104(sp)
ffffffffc0204394:	6a46                	ld	s4,80(sp)
ffffffffc0204396:	6aa6                	ld	s5,72(sp)
ffffffffc0204398:	6b06                	ld	s6,64(sp)
ffffffffc020439a:	7d02                	ld	s10,32(sp)
}
ffffffffc020439c:	70e6                	ld	ra,120(sp)
ffffffffc020439e:	7906                	ld	s2,96(sp)
ffffffffc02043a0:	69e6                	ld	s3,88(sp)
ffffffffc02043a2:	7be2                	ld	s7,56(sp)
ffffffffc02043a4:	6109                	addi	sp,sp,128
ffffffffc02043a6:	8082                	ret
ffffffffc02043a8:	e02a                	sd	a0,0(sp)
        intr_enable();
ffffffffc02043aa:	d76fc0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc02043ae:	6502                	ld	a0,0(sp)
ffffffffc02043b0:	b7c5                	j	ffffffffc0204390 <copy_to_user_checked+0xd2>
        intr_disable();
ffffffffc02043b2:	d74fc0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc02043b6:	4d05                	li	s10,1
ffffffffc02043b8:	bfa9                	j	ffffffffc0204312 <copy_to_user_checked+0x54>
    return KERN_ACCESS(addr, addr + len);
ffffffffc02043ba:	c02007b7          	lui	a5,0xc0200
        return -E_INVAL;
ffffffffc02043be:	5575                	li	a0,-3
    return KERN_ACCESS(addr, addr + len);
ffffffffc02043c0:	02f5e663          	bltu	a1,a5,ffffffffc02043ec <copy_to_user_checked+0x12e>
ffffffffc02043c4:	0335f463          	bgeu	a1,s3,ffffffffc02043ec <copy_to_user_checked+0x12e>
ffffffffc02043c8:	c80007b7          	lui	a5,0xc8000
ffffffffc02043cc:	0337e063          	bltu	a5,s3,ffffffffc02043ec <copy_to_user_checked+0x12e>
        memcpy(dst, src, len);
ffffffffc02043d0:	85d2                	mv	a1,s4
ffffffffc02043d2:	854a                	mv	a0,s2
ffffffffc02043d4:	8636                	mv	a2,a3
ffffffffc02043d6:	1e0020ef          	jal	ffffffffc02065b6 <memcpy>
}
ffffffffc02043da:	70e6                	ld	ra,120(sp)
        return 0;
ffffffffc02043dc:	74a6                	ld	s1,104(sp)
ffffffffc02043de:	6a46                	ld	s4,80(sp)
}
ffffffffc02043e0:	7906                	ld	s2,96(sp)
ffffffffc02043e2:	69e6                	ld	s3,88(sp)
ffffffffc02043e4:	7be2                	ld	s7,56(sp)
        return 0;
ffffffffc02043e6:	4501                	li	a0,0
}
ffffffffc02043e8:	6109                	addi	sp,sp,128
ffffffffc02043ea:	8082                	ret
ffffffffc02043ec:	70e6                	ld	ra,120(sp)
ffffffffc02043ee:	74a6                	ld	s1,104(sp)
ffffffffc02043f0:	6a46                	ld	s4,80(sp)
ffffffffc02043f2:	7906                	ld	s2,96(sp)
ffffffffc02043f4:	69e6                	ld	s3,88(sp)
ffffffffc02043f6:	7be2                	ld	s7,56(sp)
ffffffffc02043f8:	6109                	addi	sp,sp,128
ffffffffc02043fa:	8082                	ret
    for (uintptr_t la = ROUNDDOWN(start, PGSIZE); la < end; la += PGSIZE) {
ffffffffc02043fc:	6b05                	lui	s6,0x1
ffffffffc02043fe:	a021                	j	ffffffffc0204406 <copy_to_user_checked+0x148>
ffffffffc0204400:	945a                	add	s0,s0,s6
ffffffffc0204402:	03347763          	bgeu	s0,s3,ffffffffc0204430 <copy_to_user_checked+0x172>
        pte_t pte = *get_pte(mm->pgdir, la, 0);
ffffffffc0204406:	6c88                	ld	a0,24(s1)
ffffffffc0204408:	4601                	li	a2,0
ffffffffc020440a:	85a2                	mv	a1,s0
ffffffffc020440c:	b73fd0ef          	jal	ffffffffc0201f7e <get_pte>
        if (pte & PTE_COW) {
ffffffffc0204410:	611c                	ld	a5,0(a0)
ffffffffc0204412:	1007f793          	andi	a5,a5,256
ffffffffc0204416:	d7ed                	beqz	a5,ffffffffc0204400 <copy_to_user_checked+0x142>
            ret = cow_resolve_locked(mm, la < start ? start : la);
ffffffffc0204418:	85ca                	mv	a1,s2
ffffffffc020441a:	00897363          	bgeu	s2,s0,ffffffffc0204420 <copy_to_user_checked+0x162>
ffffffffc020441e:	85a2                	mv	a1,s0
ffffffffc0204420:	8526                	mv	a0,s1
ffffffffc0204422:	ba5ff0ef          	jal	ffffffffc0203fc6 <cow_resolve_locked>
            if (ret != 0) {
ffffffffc0204426:	dd69                	beqz	a0,ffffffffc0204400 <copy_to_user_checked+0x142>
ffffffffc0204428:	7c42                	ld	s8,48(sp)
ffffffffc020442a:	7ca2                	ld	s9,40(sp)
ffffffffc020442c:	6de2                	ld	s11,24(sp)
ffffffffc020442e:	b7b9                	j	ffffffffc020437c <copy_to_user_checked+0xbe>
    while (start < end) {
ffffffffc0204430:	0b397863          	bgeu	s2,s3,ffffffffc02044e0 <copy_to_user_checked+0x222>
        size_t n = PGSIZE - PGOFF(start);
ffffffffc0204434:	6905                	lui	s2,0x1
ffffffffc0204436:	547d                	li	s0,-1
ffffffffc0204438:	fff90d93          	addi	s11,s2,-1 # fff <_binary_obj___user_softint_out_size-0x83c9>
        if ((*ptep & (PTE_A | PTE_D)) != (PTE_A | PTE_D)) {
ffffffffc020443c:	0c000c93          	li	s9,192
    return &pages[PPN(pa) - nbase];
ffffffffc0204440:	00005b97          	auipc	s7,0x5
ffffffffc0204444:	a18b8b93          	addi	s7,s7,-1512 # ffffffffc0208e58 <nbase>
    return KADDR(page2pa(page));
ffffffffc0204448:	8031                	srli	s0,s0,0xc
ffffffffc020444a:	000b6b17          	auipc	s6,0xb6
ffffffffc020444e:	c3eb0b13          	addi	s6,s6,-962 # ffffffffc02ba088 <va_pa_offset>
        pte_t *ptep = get_pte(mm->pgdir, start, 0);
ffffffffc0204452:	6c88                	ld	a0,24(s1)
ffffffffc0204454:	4601                	li	a2,0
ffffffffc0204456:	85d6                	mv	a1,s5
ffffffffc0204458:	b27fd0ef          	jal	ffffffffc0201f7e <get_pte>
        size_t n = PGSIZE - PGOFF(start);
ffffffffc020445c:	01baf733          	and	a4,s5,s11
ffffffffc0204460:	40e907b3          	sub	a5,s2,a4
        if (n > end - start) {
ffffffffc0204464:	41598c33          	sub	s8,s3,s5
        pte_t *ptep = get_pte(mm->pgdir, start, 0);
ffffffffc0204468:	86aa                	mv	a3,a0
        if (n > end - start) {
ffffffffc020446a:	0187f363          	bgeu	a5,s8,ffffffffc0204470 <copy_to_user_checked+0x1b2>
ffffffffc020446e:	8c3e                	mv	s8,a5
        if ((*ptep & (PTE_A | PTE_D)) != (PTE_A | PTE_D)) {
ffffffffc0204470:	629c                	ld	a5,0(a3)
ffffffffc0204472:	0c07f593          	andi	a1,a5,192
ffffffffc0204476:	03958063          	beq	a1,s9,ffffffffc0204496 <copy_to_user_checked+0x1d8>
            tlb_invalidate(mm->pgdir, ROUNDDOWN(start, PGSIZE));
ffffffffc020447a:	6c88                	ld	a0,24(s1)
            *ptep |= PTE_A | PTE_D;
ffffffffc020447c:	0c07e793          	ori	a5,a5,192
            tlb_invalidate(mm->pgdir, ROUNDDOWN(start, PGSIZE));
ffffffffc0204480:	75fd                	lui	a1,0xfffff
            *ptep |= PTE_A | PTE_D;
ffffffffc0204482:	e29c                	sd	a5,0(a3)
            tlb_invalidate(mm->pgdir, ROUNDDOWN(start, PGSIZE));
ffffffffc0204484:	00baf5b3          	and	a1,s5,a1
ffffffffc0204488:	e43a                	sd	a4,8(sp)
            *ptep |= PTE_A | PTE_D;
ffffffffc020448a:	e036                	sd	a3,0(sp)
            tlb_invalidate(mm->pgdir, ROUNDDOWN(start, PGSIZE));
ffffffffc020448c:	b0cff0ef          	jal	ffffffffc0203798 <tlb_invalidate>
        memcpy((char *)page2kva(pte2page(*ptep)) + PGOFF(start), source, n);
ffffffffc0204490:	6682                	ld	a3,0(sp)
ffffffffc0204492:	6722                	ld	a4,8(sp)
ffffffffc0204494:	629c                	ld	a5,0(a3)
    if (!(pte & PTE_V))
ffffffffc0204496:	0017f693          	andi	a3,a5,1
ffffffffc020449a:	c2c5                	beqz	a3,ffffffffc020453a <copy_to_user_checked+0x27c>
    if (PPN(pa) >= npage)
ffffffffc020449c:	000b6697          	auipc	a3,0xb6
ffffffffc02044a0:	bf468693          	addi	a3,a3,-1036 # ffffffffc02ba090 <npage>
ffffffffc02044a4:	628c                	ld	a1,0(a3)
    return pa2page(PTE_ADDR(pte));
ffffffffc02044a6:	078a                	slli	a5,a5,0x2
ffffffffc02044a8:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02044aa:	06b7fc63          	bgeu	a5,a1,ffffffffc0204522 <copy_to_user_checked+0x264>
    return &pages[PPN(pa) - nbase];
ffffffffc02044ae:	000bb503          	ld	a0,0(s7)
ffffffffc02044b2:	40a786b3          	sub	a3,a5,a0
ffffffffc02044b6:	069a                	slli	a3,a3,0x6
    return page - pages + nbase;
ffffffffc02044b8:	8699                	srai	a3,a3,0x6
ffffffffc02044ba:	96aa                	add	a3,a3,a0
    return KADDR(page2pa(page));
ffffffffc02044bc:	0086f7b3          	and	a5,a3,s0
    return page2ppn(page) << PGSHIFT;
ffffffffc02044c0:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02044c2:	04b7f463          	bgeu	a5,a1,ffffffffc020450a <copy_to_user_checked+0x24c>
ffffffffc02044c6:	000b3783          	ld	a5,0(s6)
ffffffffc02044ca:	85d2                	mv	a1,s4
ffffffffc02044cc:	8662                	mv	a2,s8
ffffffffc02044ce:	96be                	add	a3,a3,a5
ffffffffc02044d0:	00e68533          	add	a0,a3,a4
        start += n;
ffffffffc02044d4:	9ae2                	add	s5,s5,s8
        memcpy((char *)page2kva(pte2page(*ptep)) + PGOFF(start), source, n);
ffffffffc02044d6:	0e0020ef          	jal	ffffffffc02065b6 <memcpy>
        source += n;
ffffffffc02044da:	9a62                	add	s4,s4,s8
    while (start < end) {
ffffffffc02044dc:	f73aebe3          	bltu	s5,s3,ffffffffc0204452 <copy_to_user_checked+0x194>
    ret = 0;
ffffffffc02044e0:	4501                	li	a0,0
ffffffffc02044e2:	b799                	j	ffffffffc0204428 <copy_to_user_checked+0x16a>
        return -E_INVAL;
ffffffffc02044e4:	5575                	li	a0,-3
}
ffffffffc02044e6:	8082                	ret
        return -E_INVAL;
ffffffffc02044e8:	5575                	li	a0,-3
ffffffffc02044ea:	bd4d                	j	ffffffffc020439c <copy_to_user_checked+0xde>
        panic("Unlock failed.\n");
ffffffffc02044ec:	00004617          	auipc	a2,0x4
ffffffffc02044f0:	92c60613          	addi	a2,a2,-1748 # ffffffffc0207e18 <etext+0x184a>
ffffffffc02044f4:	04000593          	li	a1,64
ffffffffc02044f8:	00004517          	auipc	a0,0x4
ffffffffc02044fc:	93050513          	addi	a0,a0,-1744 # ffffffffc0207e28 <etext+0x185a>
ffffffffc0204500:	f862                	sd	s8,48(sp)
ffffffffc0204502:	f466                	sd	s9,40(sp)
ffffffffc0204504:	ec6e                	sd	s11,24(sp)
ffffffffc0204506:	f39fb0ef          	jal	ffffffffc020043e <__panic>
ffffffffc020450a:	00003617          	auipc	a2,0x3
ffffffffc020450e:	e0e60613          	addi	a2,a2,-498 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0204512:	07400593          	li	a1,116
ffffffffc0204516:	00003517          	auipc	a0,0x3
ffffffffc020451a:	e2a50513          	addi	a0,a0,-470 # ffffffffc0207340 <etext+0xd72>
ffffffffc020451e:	f21fb0ef          	jal	ffffffffc020043e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0204522:	00003617          	auipc	a2,0x3
ffffffffc0204526:	ebe60613          	addi	a2,a2,-322 # ffffffffc02073e0 <etext+0xe12>
ffffffffc020452a:	06c00593          	li	a1,108
ffffffffc020452e:	00003517          	auipc	a0,0x3
ffffffffc0204532:	e1250513          	addi	a0,a0,-494 # ffffffffc0207340 <etext+0xd72>
ffffffffc0204536:	f09fb0ef          	jal	ffffffffc020043e <__panic>
        panic("pte2page called with invalid pte");
ffffffffc020453a:	00003617          	auipc	a2,0x3
ffffffffc020453e:	efe60613          	addi	a2,a2,-258 # ffffffffc0207438 <etext+0xe6a>
ffffffffc0204542:	08200593          	li	a1,130
ffffffffc0204546:	00003517          	auipc	a0,0x3
ffffffffc020454a:	dfa50513          	addi	a0,a0,-518 # ffffffffc0207340 <etext+0xd72>
ffffffffc020454e:	ef1fb0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0204552 <kernel_thread_entry>:
.text
.globl kernel_thread_entry
kernel_thread_entry:        # void kernel_thread(void)
	move a0, s1
ffffffffc0204552:	8526                	mv	a0,s1
	jalr s0
ffffffffc0204554:	9402                	jalr	s0

	jal do_exit
ffffffffc0204556:	43b000ef          	jal	ffffffffc0205190 <do_exit>

ffffffffc020455a <alloc_proc>:
}

//lab5 function2 2512752 update alloc_proc
//lab6 function1-1 2512752 update alloc_proc
static struct proc_struct *alloc_proc(void)
{
ffffffffc020455a:	1141                	addi	sp,sp,-16
    struct proc_struct *proc = kmalloc(sizeof(*proc));
ffffffffc020455c:	15000513          	li	a0,336
{
ffffffffc0204560:	e022                	sd	s0,0(sp)
ffffffffc0204562:	e406                	sd	ra,8(sp)
    struct proc_struct *proc = kmalloc(sizeof(*proc));
ffffffffc0204564:	f7efd0ef          	jal	ffffffffc0201ce2 <kmalloc>
ffffffffc0204568:	842a                	mv	s0,a0

    if (proc == NULL) {
ffffffffc020456a:	cd29                	beqz	a0,ffffffffc02045c4 <alloc_proc+0x6a>
        return NULL;
    }

    memset(proc, 0, sizeof(*proc));
ffffffffc020456c:	15000613          	li	a2,336
ffffffffc0204570:	4581                	li	a1,0
ffffffffc0204572:	032020ef          	jal	ffffffffc02065a4 <memset>

    proc->state = PROC_UNINIT;
ffffffffc0204576:	55fd                	li	a1,-1
ffffffffc0204578:	02059793          	slli	a5,a1,0x20
ffffffffc020457c:	e01c                	sd	a5,0(s0)

    proc->rq = NULL;
    list_init(&proc->run_link);
    proc->time_slice = 0;
    skew_heap_init(&proc->lab6_run_pool);
    proc->lab6_stride = 0;
ffffffffc020457e:	4605                	li	a2,1
    list_init(&proc->list_link);
ffffffffc0204580:	0c840693          	addi	a3,s0,200 # fffffffffffff0c8 <end+0x3fd44ff8>
    list_init(&proc->hash_link);
ffffffffc0204584:	0d840713          	addi	a4,s0,216
    list_init(&proc->run_link);
ffffffffc0204588:	11040793          	addi	a5,s0,272
    proc->lab6_stride = 0;
ffffffffc020458c:	1602                	slli	a2,a2,0x20
    proc->pgdir = boot_pgdir_pa;
ffffffffc020458e:	000b6517          	auipc	a0,0xb6
ffffffffc0204592:	aea53503          	ld	a0,-1302(a0) # ffffffffc02ba078 <boot_pgdir_pa>
ffffffffc0204596:	f448                	sd	a0,168(s0)
    elm->prev = elm->next = elm;
ffffffffc0204598:	e874                	sd	a3,208(s0)
ffffffffc020459a:	e474                	sd	a3,200(s0)
ffffffffc020459c:	f078                	sd	a4,224(s0)
ffffffffc020459e:	ec78                	sd	a4,216(s0)
    proc->rq = NULL;
ffffffffc02045a0:	10043423          	sd	zero,264(s0)
ffffffffc02045a4:	10f43c23          	sd	a5,280(s0)
ffffffffc02045a8:	10f43823          	sd	a5,272(s0)
    proc->time_slice = 0;
ffffffffc02045ac:	12042023          	sw	zero,288(s0)
     compare_f comp) __attribute__((always_inline));

static inline void
skew_heap_init(skew_heap_entry_t *a)
{
     a->left = a->right = a->parent = NULL;
ffffffffc02045b0:	12043423          	sd	zero,296(s0)
ffffffffc02045b4:	12043c23          	sd	zero,312(s0)
ffffffffc02045b8:	12043823          	sd	zero,304(s0)
    proc->lab6_stride = 0;
ffffffffc02045bc:	14c43023          	sd	a2,320(s0)
    proc->lab6_priority = 1;
    proc->sjf_burst_ticks = (unsigned int)-1;
ffffffffc02045c0:	14b42423          	sw	a1,328(s0)

    return proc;
}
ffffffffc02045c4:	60a2                	ld	ra,8(sp)
ffffffffc02045c6:	8522                	mv	a0,s0
ffffffffc02045c8:	6402                	ld	s0,0(sp)
ffffffffc02045ca:	0141                	addi	sp,sp,16
ffffffffc02045cc:	8082                	ret

ffffffffc02045ce <forkret>:
// NOTE: the addr of forkret is setted in copy_thread function
//       after switch_to, the current proc will execute here.
static void
forkret(void)
{
    forkrets(current->tf);
ffffffffc02045ce:	000b6797          	auipc	a5,0xb6
ffffffffc02045d2:	ada7b783          	ld	a5,-1318(a5) # ffffffffc02ba0a8 <current>
ffffffffc02045d6:	73c8                	ld	a0,160(a5)
ffffffffc02045d8:	971fc06f          	j	ffffffffc0200f48 <forkrets>

ffffffffc02045dc <put_pgdir>:
    return pa2page(PADDR(kva));
ffffffffc02045dc:	6d14                	ld	a3,24(a0)
}

// put_pgdir - free the memory space of PDT
static void
put_pgdir(struct mm_struct *mm)
{
ffffffffc02045de:	1141                	addi	sp,sp,-16
ffffffffc02045e0:	e406                	sd	ra,8(sp)
ffffffffc02045e2:	c02007b7          	lui	a5,0xc0200
ffffffffc02045e6:	02f6ee63          	bltu	a3,a5,ffffffffc0204622 <put_pgdir+0x46>
ffffffffc02045ea:	000b6797          	auipc	a5,0xb6
ffffffffc02045ee:	a9e7b783          	ld	a5,-1378(a5) # ffffffffc02ba088 <va_pa_offset>
ffffffffc02045f2:	8e9d                	sub	a3,a3,a5
    if (PPN(pa) >= npage)
ffffffffc02045f4:	82b1                	srli	a3,a3,0xc
ffffffffc02045f6:	000b6797          	auipc	a5,0xb6
ffffffffc02045fa:	a9a7b783          	ld	a5,-1382(a5) # ffffffffc02ba090 <npage>
ffffffffc02045fe:	02f6fe63          	bgeu	a3,a5,ffffffffc020463a <put_pgdir+0x5e>
    return &pages[PPN(pa) - nbase];
ffffffffc0204602:	00005797          	auipc	a5,0x5
ffffffffc0204606:	8567b783          	ld	a5,-1962(a5) # ffffffffc0208e58 <nbase>
    free_page(kva2page(mm->pgdir));
}
ffffffffc020460a:	60a2                	ld	ra,8(sp)
ffffffffc020460c:	8e9d                	sub	a3,a3,a5
    free_page(kva2page(mm->pgdir));
ffffffffc020460e:	000b6517          	auipc	a0,0xb6
ffffffffc0204612:	a8a53503          	ld	a0,-1398(a0) # ffffffffc02ba098 <pages>
ffffffffc0204616:	069a                	slli	a3,a3,0x6
ffffffffc0204618:	4585                	li	a1,1
ffffffffc020461a:	9536                	add	a0,a0,a3
}
ffffffffc020461c:	0141                	addi	sp,sp,16
    free_page(kva2page(mm->pgdir));
ffffffffc020461e:	8e7fd06f          	j	ffffffffc0201f04 <free_pages>
    return pa2page(PADDR(kva));
ffffffffc0204622:	00003617          	auipc	a2,0x3
ffffffffc0204626:	d9660613          	addi	a2,a2,-618 # ffffffffc02073b8 <etext+0xdea>
ffffffffc020462a:	07a00593          	li	a1,122
ffffffffc020462e:	00003517          	auipc	a0,0x3
ffffffffc0204632:	d1250513          	addi	a0,a0,-750 # ffffffffc0207340 <etext+0xd72>
ffffffffc0204636:	e09fb0ef          	jal	ffffffffc020043e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc020463a:	00003617          	auipc	a2,0x3
ffffffffc020463e:	da660613          	addi	a2,a2,-602 # ffffffffc02073e0 <etext+0xe12>
ffffffffc0204642:	06c00593          	li	a1,108
ffffffffc0204646:	00003517          	auipc	a0,0x3
ffffffffc020464a:	cfa50513          	addi	a0,a0,-774 # ffffffffc0207340 <etext+0xd72>
ffffffffc020464e:	df1fb0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0204652 <cpu_idle>:
{
ffffffffc0204652:	1141                	addi	sp,sp,-16
ffffffffc0204654:	e022                	sd	s0,0(sp)
ffffffffc0204656:	e406                	sd	ra,8(sp)
ffffffffc0204658:	000b6417          	auipc	s0,0xb6
ffffffffc020465c:	a5040413          	addi	s0,s0,-1456 # ffffffffc02ba0a8 <current>
        if (current->need_resched) {
ffffffffc0204660:	6018                	ld	a4,0(s0)
ffffffffc0204662:	6f1c                	ld	a5,24(a4)
ffffffffc0204664:	dffd                	beqz	a5,ffffffffc0204662 <cpu_idle+0x10>
            schedule();
ffffffffc0204666:	6ce010ef          	jal	ffffffffc0205d34 <schedule>
ffffffffc020466a:	bfdd                	j	ffffffffc0204660 <cpu_idle+0xe>

ffffffffc020466c <proc_run>:
{
ffffffffc020466c:	7179                	addi	sp,sp,-48
ffffffffc020466e:	f026                	sd	s1,32(sp)
    if (proc == current) {
ffffffffc0204670:	000b6497          	auipc	s1,0xb6
ffffffffc0204674:	a3848493          	addi	s1,s1,-1480 # ffffffffc02ba0a8 <current>
ffffffffc0204678:	6094                	ld	a3,0(s1)
{
ffffffffc020467a:	f406                	sd	ra,40(sp)
    if (proc == current) {
ffffffffc020467c:	02a68e63          	beq	a3,a0,ffffffffc02046b8 <proc_run+0x4c>
ffffffffc0204680:	ec4a                	sd	s2,24(sp)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204682:	100027f3          	csrr	a5,sstatus
ffffffffc0204686:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204688:	4901                	li	s2,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020468a:	e3a9                	bnez	a5,ffffffffc02046cc <proc_run+0x60>
                            | ((proc->pgdir >> RISCV_PGSHIFT) & SATP64_PPN);
ffffffffc020468c:	755c                	ld	a5,168(a0)
ffffffffc020468e:	577d                	li	a4,-1
ffffffffc0204690:	01475613          	srli	a2,a4,0x14
ffffffffc0204694:	83b1                	srli	a5,a5,0xc
ffffffffc0204696:	8ff1                	and	a5,a5,a2
        uint64_t satp_value = ((uint64_t)SATP_MODE_SV39 << 60)
ffffffffc0204698:	177e                	slli	a4,a4,0x3f
        current = proc;
ffffffffc020469a:	e088                	sd	a0,0(s1)
        uint64_t satp_value = ((uint64_t)SATP_MODE_SV39 << 60)
ffffffffc020469c:	8fd9                	or	a5,a5,a4
        write_csr(satp, satp_value);
ffffffffc020469e:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma" ::: "memory");
ffffffffc02046a2:	12000073          	sfence.vma
        switch_to(&old->context, &proc->context);
ffffffffc02046a6:	03050593          	addi	a1,a0,48
ffffffffc02046aa:	03068513          	addi	a0,a3,48
ffffffffc02046ae:	202010ef          	jal	ffffffffc02058b0 <switch_to>
    if (flag)
ffffffffc02046b2:	00091763          	bnez	s2,ffffffffc02046c0 <proc_run+0x54>
ffffffffc02046b6:	6962                	ld	s2,24(sp)
}
ffffffffc02046b8:	70a2                	ld	ra,40(sp)
ffffffffc02046ba:	7482                	ld	s1,32(sp)
ffffffffc02046bc:	6145                	addi	sp,sp,48
ffffffffc02046be:	8082                	ret
        intr_enable();
ffffffffc02046c0:	6962                	ld	s2,24(sp)
ffffffffc02046c2:	70a2                	ld	ra,40(sp)
ffffffffc02046c4:	7482                	ld	s1,32(sp)
ffffffffc02046c6:	6145                	addi	sp,sp,48
ffffffffc02046c8:	a58fc06f          	j	ffffffffc0200920 <intr_enable>
ffffffffc02046cc:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc02046ce:	a58fc0ef          	jal	ffffffffc0200926 <intr_disable>
        struct proc_struct *old = current;
ffffffffc02046d2:	6094                	ld	a3,0(s1)
        return 1;
ffffffffc02046d4:	6522                	ld	a0,8(sp)
ffffffffc02046d6:	4905                	li	s2,1
ffffffffc02046d8:	bf55                	j	ffffffffc020468c <proc_run+0x20>

ffffffffc02046da <find_proc>:
    if (0 < pid && pid < MAX_PID)
ffffffffc02046da:	6789                	lui	a5,0x2
ffffffffc02046dc:	fff5071b          	addiw	a4,a0,-1
ffffffffc02046e0:	17f9                	addi	a5,a5,-2 # 1ffe <_binary_obj___user_softint_out_size-0x73ca>
ffffffffc02046e2:	04e7e163          	bltu	a5,a4,ffffffffc0204724 <find_proc+0x4a>
{
ffffffffc02046e6:	1141                	addi	sp,sp,-16
ffffffffc02046e8:	e022                	sd	s0,0(sp)
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc02046ea:	45a9                	li	a1,10
ffffffffc02046ec:	842a                	mv	s0,a0
ffffffffc02046ee:	2501                	sext.w	a0,a0
{
ffffffffc02046f0:	e406                	sd	ra,8(sp)
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc02046f2:	1f7010ef          	jal	ffffffffc02060e8 <hash32>
ffffffffc02046f6:	02051793          	slli	a5,a0,0x20
ffffffffc02046fa:	01c7d513          	srli	a0,a5,0x1c
ffffffffc02046fe:	000b2797          	auipc	a5,0xb2
ffffffffc0204702:	90a78793          	addi	a5,a5,-1782 # ffffffffc02b6008 <hash_list>
ffffffffc0204706:	953e                	add	a0,a0,a5
ffffffffc0204708:	87aa                	mv	a5,a0
        while ((le = list_next(le)) != list)
ffffffffc020470a:	a029                	j	ffffffffc0204714 <find_proc+0x3a>
            if (proc->pid == pid)
ffffffffc020470c:	f2c7a703          	lw	a4,-212(a5)
ffffffffc0204710:	00870c63          	beq	a4,s0,ffffffffc0204728 <find_proc+0x4e>
    return listelm->next;
ffffffffc0204714:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204716:	fef51be3          	bne	a0,a5,ffffffffc020470c <find_proc+0x32>
}
ffffffffc020471a:	60a2                	ld	ra,8(sp)
ffffffffc020471c:	6402                	ld	s0,0(sp)
    return NULL;
ffffffffc020471e:	4501                	li	a0,0
}
ffffffffc0204720:	0141                	addi	sp,sp,16
ffffffffc0204722:	8082                	ret
    return NULL;
ffffffffc0204724:	4501                	li	a0,0
}
ffffffffc0204726:	8082                	ret
ffffffffc0204728:	60a2                	ld	ra,8(sp)
ffffffffc020472a:	6402                	ld	s0,0(sp)
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc020472c:	f2878513          	addi	a0,a5,-216
}
ffffffffc0204730:	0141                	addi	sp,sp,16
ffffffffc0204732:	8082                	ret

ffffffffc0204734 <do_execve>:
}

int do_execve(const char *name, size_t len,
              unsigned char *binary, size_t size)
{
    struct mm_struct *old_mm = current->mm;
ffffffffc0204734:	000b6797          	auipc	a5,0xb6
ffffffffc0204738:	97478793          	addi	a5,a5,-1676 # ffffffffc02ba0a8 <current>
ffffffffc020473c:	639c                	ld	a5,0(a5)
{
ffffffffc020473e:	7131                	addi	sp,sp,-192
ffffffffc0204740:	f14a                	sd	s2,160(sp)
ffffffffc0204742:	fd06                	sd	ra,184(sp)
ffffffffc0204744:	f922                	sd	s0,176(sp)
    struct mm_struct *old_mm = current->mm;
ffffffffc0204746:	0287b903          	ld	s2,40(a5)
    char local_name[PROC_NAME_LEN + 1];

    if (len == 0 || size == 0) {
ffffffffc020474a:	c5c5                	beqz	a1,ffffffffc02047f2 <do_execve+0xbe>
ffffffffc020474c:	e556                	sd	s5,136(sp)
ffffffffc020474e:	8ab6                	mv	s5,a3
ffffffffc0204750:	3a068b63          	beqz	a3,ffffffffc0204b06 <do_execve+0x3d2>
ffffffffc0204754:	ed4e                	sd	s3,152(sp)
ffffffffc0204756:	fcde                	sd	s7,120(sp)
        return -E_INVAL;
    }

    if (len > PROC_NAME_LEN) {
ffffffffc0204758:	47bd                	li	a5,15
ffffffffc020475a:	842e                	mv	s0,a1
ffffffffc020475c:	8baa                	mv	s7,a0
ffffffffc020475e:	89b2                	mv	s3,a2
ffffffffc0204760:	0ab7e063          	bltu	a5,a1,ffffffffc0204800 <do_execve+0xcc>
        len = PROC_NAME_LEN;
    }

    if (!user_mem_check(old_mm, (uintptr_t)name, len, 0) ||
ffffffffc0204764:	4681                	li	a3,0
ffffffffc0204766:	8622                	mv	a2,s0
ffffffffc0204768:	85de                	mv	a1,s7
ffffffffc020476a:	854a                	mv	a0,s2
ffffffffc020476c:	faeff0ef          	jal	ffffffffc0203f1a <user_mem_check>
ffffffffc0204770:	38050763          	beqz	a0,ffffffffc0204afe <do_execve+0x3ca>
        !user_mem_check(old_mm, (uintptr_t)binary, size, 0)) {
ffffffffc0204774:	4681                	li	a3,0
ffffffffc0204776:	8656                	mv	a2,s5
ffffffffc0204778:	85ce                	mv	a1,s3
ffffffffc020477a:	854a                	mv	a0,s2
ffffffffc020477c:	f9eff0ef          	jal	ffffffffc0203f1a <user_mem_check>
    if (!user_mem_check(old_mm, (uintptr_t)name, len, 0) ||
ffffffffc0204780:	36050f63          	beqz	a0,ffffffffc0204afe <do_execve+0x3ca>
ffffffffc0204784:	f526                	sd	s1,168(sp)
ffffffffc0204786:	e952                	sd	s4,144(sp)
ffffffffc0204788:	e15a                	sd	s6,128(sp)
ffffffffc020478a:	f8e2                	sd	s8,112(sp)
ffffffffc020478c:	f4e6                	sd	s9,104(sp)
ffffffffc020478e:	f0ea                	sd	s10,96(sp)
ffffffffc0204790:	ecee                	sd	s11,88(sp)
        return -E_INVAL;
    }

    if (old_mm != NULL) {
ffffffffc0204792:	34090a63          	beqz	s2,ffffffffc0204ae6 <do_execve+0x3b2>
        uintptr_t starts[2] = {
ffffffffc0204796:	04010c13          	addi	s8,sp,64
ffffffffc020479a:	f85e                	sd	s7,48(sp)
ffffffffc020479c:	fc4e                	sd	s3,56(sp)
            (uintptr_t)name,
            (uintptr_t)binary
        };

        size_t lengths[2] = {len, size};
ffffffffc020479e:	e0a2                	sd	s0,64(sp)
ffffffffc02047a0:	e4d6                	sd	s5,72(sp)

        for (int i = 0; i < 2; i++) {
ffffffffc02047a2:	03010c93          	addi	s9,sp,48
ffffffffc02047a6:	f462                	sd	s8,40(sp)
            uintptr_t end = starts[i] + lengths[i];

            for (uintptr_t va = ROUNDDOWN(starts[i], PGSIZE);
ffffffffc02047a8:	7d7d                	lui	s10,0xfffff
            uintptr_t end = starts[i] + lengths[i];
ffffffffc02047aa:	000cb483          	ld	s1,0(s9)
ffffffffc02047ae:	000c3783          	ld	a5,0(s8) # 1000 <_binary_obj___user_softint_out_size-0x83c8>
                 va < end; va += PGSIZE) {

                pte_t *ptep = get_pte(old_mm->pgdir, va, 0);

                if (ptep == NULL ||
ffffffffc02047b2:	4a4d                	li	s4,19
            for (uintptr_t va = ROUNDDOWN(starts[i], PGSIZE);
ffffffffc02047b4:	01a4fdb3          	and	s11,s1,s10
            uintptr_t end = starts[i] + lengths[i];
ffffffffc02047b8:	94be                	add	s1,s1,a5
                 va < end; va += PGSIZE) {
ffffffffc02047ba:	6b05                	lui	s6,0x1
ffffffffc02047bc:	009dea63          	bltu	s11,s1,ffffffffc02047d0 <do_execve+0x9c>
ffffffffc02047c0:	a091                	j	ffffffffc0204804 <do_execve+0xd0>
                    (*ptep & (PTE_V | PTE_U | PTE_R)) !=
ffffffffc02047c2:	611c                	ld	a5,0(a0)
ffffffffc02047c4:	8bcd                	andi	a5,a5,19
                if (ptep == NULL ||
ffffffffc02047c6:	01479c63          	bne	a5,s4,ffffffffc02047de <do_execve+0xaa>
                 va < end; va += PGSIZE) {
ffffffffc02047ca:	9dda                	add	s11,s11,s6
ffffffffc02047cc:	029dfc63          	bgeu	s11,s1,ffffffffc0204804 <do_execve+0xd0>
                pte_t *ptep = get_pte(old_mm->pgdir, va, 0);
ffffffffc02047d0:	01893503          	ld	a0,24(s2)
ffffffffc02047d4:	4601                	li	a2,0
ffffffffc02047d6:	85ee                	mv	a1,s11
ffffffffc02047d8:	fa6fd0ef          	jal	ffffffffc0201f7e <get_pte>
                if (ptep == NULL ||
ffffffffc02047dc:	f17d                	bnez	a0,ffffffffc02047c2 <do_execve+0x8e>
ffffffffc02047de:	74aa                	ld	s1,168(sp)
ffffffffc02047e0:	69ea                	ld	s3,152(sp)
ffffffffc02047e2:	6a4a                	ld	s4,144(sp)
ffffffffc02047e4:	6aaa                	ld	s5,136(sp)
ffffffffc02047e6:	6b0a                	ld	s6,128(sp)
ffffffffc02047e8:	7be6                	ld	s7,120(sp)
ffffffffc02047ea:	7c46                	ld	s8,112(sp)
ffffffffc02047ec:	7ca6                	ld	s9,104(sp)
ffffffffc02047ee:	7d06                	ld	s10,96(sp)
ffffffffc02047f0:	6de6                	ld	s11,88(sp)
        return -E_INVAL;
ffffffffc02047f2:	5475                	li	s0,-3
    }

    set_proc_name(current, local_name);

    return 0;
}
ffffffffc02047f4:	70ea                	ld	ra,184(sp)
ffffffffc02047f6:	8522                	mv	a0,s0
ffffffffc02047f8:	744a                	ld	s0,176(sp)
ffffffffc02047fa:	790a                	ld	s2,160(sp)
ffffffffc02047fc:	6129                	addi	sp,sp,192
ffffffffc02047fe:	8082                	ret
    if (len > PROC_NAME_LEN) {
ffffffffc0204800:	443d                	li	s0,15
ffffffffc0204802:	b78d                	j	ffffffffc0204764 <do_execve+0x30>
        for (int i = 0; i < 2; i++) {
ffffffffc0204804:	0ca1                	addi	s9,s9,8
ffffffffc0204806:	009c                	addi	a5,sp,64
ffffffffc0204808:	0c21                	addi	s8,s8,8
ffffffffc020480a:	fb9790e3          	bne	a5,s9,ffffffffc02047aa <do_execve+0x76>
    memset(local_name, 0, sizeof(local_name));
ffffffffc020480e:	74a2                	ld	s1,40(sp)
ffffffffc0204810:	4641                	li	a2,16
ffffffffc0204812:	4581                	li	a1,0
ffffffffc0204814:	8526                	mv	a0,s1
ffffffffc0204816:	58f010ef          	jal	ffffffffc02065a4 <memset>
    memcpy(local_name, name, len);
ffffffffc020481a:	8622                	mv	a2,s0
ffffffffc020481c:	85de                	mv	a1,s7
ffffffffc020481e:	8526                	mv	a0,s1
ffffffffc0204820:	597010ef          	jal	ffffffffc02065b6 <memcpy>
    if (size < sizeof(struct elfhdr)) {
ffffffffc0204824:	03f00793          	li	a5,63
ffffffffc0204828:	2d57f963          	bgeu	a5,s5,ffffffffc0204afa <do_execve+0x3c6>
    if (elf->e_magic != ELF_MAGIC ||
ffffffffc020482c:	0009a703          	lw	a4,0(s3)
ffffffffc0204830:	464c47b7          	lui	a5,0x464c4
ffffffffc0204834:	57f78793          	addi	a5,a5,1407 # 464c457f <_binary_obj___user_matrix_out_size+0x464b8d0f>
ffffffffc0204838:	2cf71163          	bne	a4,a5,ffffffffc0204afa <do_execve+0x3c6>
ffffffffc020483c:	0369d703          	lhu	a4,54(s3)
ffffffffc0204840:	03800793          	li	a5,56
ffffffffc0204844:	2af71b63          	bne	a4,a5,ffffffffc0204afa <do_execve+0x3c6>
        elf->e_phoff > size ||
ffffffffc0204848:	0209b783          	ld	a5,32(s3)
        elf->e_phentsize != sizeof(struct proghdr) ||
ffffffffc020484c:	2afae763          	bltu	s5,a5,ffffffffc0204afa <do_execve+0x3c6>
        (size - elf->e_phoff) / sizeof(struct proghdr)) {
ffffffffc0204850:	40fa87b3          	sub	a5,s5,a5
ffffffffc0204854:	02e7d7b3          	divu	a5,a5,a4
        elf->e_phnum >
ffffffffc0204858:	0389d703          	lhu	a4,56(s3)
        elf->e_phoff > size ||
ffffffffc020485c:	28e7ef63          	bltu	a5,a4,ffffffffc0204afa <do_execve+0x3c6>
    struct mm_struct *mm = mm_create();
ffffffffc0204860:	830ff0ef          	jal	ffffffffc0203890 <mm_create>
ffffffffc0204864:	8b2a                	mv	s6,a0
    if (mm == NULL) {
ffffffffc0204866:	2a050463          	beqz	a0,ffffffffc0204b0e <do_execve+0x3da>
    if ((page = alloc_page()) == NULL)
ffffffffc020486a:	4505                	li	a0,1
ffffffffc020486c:	e5afd0ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0204870:	28050d63          	beqz	a0,ffffffffc0204b0a <do_execve+0x3d6>
    return page - pages + nbase;
ffffffffc0204874:	000b6d17          	auipc	s10,0xb6
ffffffffc0204878:	824d0d13          	addi	s10,s10,-2012 # ffffffffc02ba098 <pages>
ffffffffc020487c:	000d3783          	ld	a5,0(s10)
ffffffffc0204880:	00004717          	auipc	a4,0x4
ffffffffc0204884:	5d873703          	ld	a4,1496(a4) # ffffffffc0208e58 <nbase>
    return KADDR(page2pa(page));
ffffffffc0204888:	000b6d97          	auipc	s11,0xb6
ffffffffc020488c:	808d8d93          	addi	s11,s11,-2040 # ffffffffc02ba090 <npage>
    return page - pages + nbase;
ffffffffc0204890:	40f506b3          	sub	a3,a0,a5
ffffffffc0204894:	8699                	srai	a3,a3,0x6
ffffffffc0204896:	96ba                	add	a3,a3,a4
ffffffffc0204898:	e43a                	sd	a4,8(sp)
    return KADDR(page2pa(page));
ffffffffc020489a:	000db703          	ld	a4,0(s11)
ffffffffc020489e:	00c69793          	slli	a5,a3,0xc
ffffffffc02048a2:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc02048a4:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02048a6:	26e7f663          	bgeu	a5,a4,ffffffffc0204b12 <do_execve+0x3de>
ffffffffc02048aa:	000b5c17          	auipc	s8,0xb5
ffffffffc02048ae:	7dec0c13          	addi	s8,s8,2014 # ffffffffc02ba088 <va_pa_offset>
ffffffffc02048b2:	000c3783          	ld	a5,0(s8)
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
ffffffffc02048b6:	6605                	lui	a2,0x1
ffffffffc02048b8:	000b5597          	auipc	a1,0xb5
ffffffffc02048bc:	7c85b583          	ld	a1,1992(a1) # ffffffffc02ba080 <boot_pgdir_va>
ffffffffc02048c0:	00f68433          	add	s0,a3,a5
ffffffffc02048c4:	8522                	mv	a0,s0
ffffffffc02048c6:	4f1010ef          	jal	ffffffffc02065b6 <memcpy>
    for (int i = 0; i < elf->e_phnum; i++, ph++) {
ffffffffc02048ca:	0389d783          	lhu	a5,56(s3)
    struct proghdr *ph =
ffffffffc02048ce:	0209b483          	ld	s1,32(s3)
    for (int i = 0; i < elf->e_phnum; i++, ph++) {
ffffffffc02048d2:	ec02                	sd	zero,24(sp)
    mm->pgdir = pgdir;
ffffffffc02048d4:	008b3c23          	sd	s0,24(s6) # 1018 <_binary_obj___user_softint_out_size-0x83b0>
    for (int i = 0; i < elf->e_phnum; i++, ph++) {
ffffffffc02048d8:	873e                	mv	a4,a5
    struct proghdr *ph =
ffffffffc02048da:	94ce                	add	s1,s1,s3
    for (int i = 0; i < elf->e_phnum; i++, ph++) {
ffffffffc02048dc:	cbbd                	beqz	a5,ffffffffc0204952 <do_execve+0x21e>
        if (ph->p_type != ELF_PT_LOAD) {
ffffffffc02048de:	4094                	lw	a3,0(s1)
ffffffffc02048e0:	4785                	li	a5,1
ffffffffc02048e2:	04f69e63          	bne	a3,a5,ffffffffc020493e <do_execve+0x20a>
        if (ph->p_filesz > ph->p_memsz ||
ffffffffc02048e6:	708c                	ld	a1,32(s1)
ffffffffc02048e8:	7490                	ld	a2,40(s1)
ffffffffc02048ea:	20b66163          	bltu	a2,a1,ffffffffc0204aec <do_execve+0x3b8>
            ph->p_offset > size ||
ffffffffc02048ee:	649c                	ld	a5,8(s1)
        if (ph->p_filesz > ph->p_memsz ||
ffffffffc02048f0:	1efaee63          	bltu	s5,a5,ffffffffc0204aec <do_execve+0x3b8>
            ph->p_filesz > size - ph->p_offset) {
ffffffffc02048f4:	40fa87b3          	sub	a5,s5,a5
            ph->p_offset > size ||
ffffffffc02048f8:	1eb7ea63          	bltu	a5,a1,ffffffffc0204aec <do_execve+0x3b8>
        if (ph->p_memsz == 0) {
ffffffffc02048fc:	c229                	beqz	a2,ffffffffc020493e <do_execve+0x20a>
        if (ph->p_va < USERBASE ||
ffffffffc02048fe:	688c                	ld	a1,16(s1)
ffffffffc0204900:	ffe007b7          	lui	a5,0xffe00
ffffffffc0204904:	7fd00737          	lui	a4,0x7fd00
ffffffffc0204908:	97ae                	add	a5,a5,a1
ffffffffc020490a:	1ee7f163          	bgeu	a5,a4,ffffffffc0204aec <do_execve+0x3b8>
            USTACKTOP - USTACKSIZE - ph->p_va) {
ffffffffc020490e:	7ff007b7          	lui	a5,0x7ff00
ffffffffc0204912:	8f8d                	sub	a5,a5,a1
            ph->p_va >= USTACKTOP - USTACKSIZE ||
ffffffffc0204914:	1cc7ec63          	bltu	a5,a2,ffffffffc0204aec <do_execve+0x3b8>
        if (ph->p_flags & ELF_PF_R) {
ffffffffc0204918:	40dc                	lw	a5,4(s1)
ffffffffc020491a:	0047f713          	andi	a4,a5,4
        if (ph->p_flags & ELF_PF_X) {
ffffffffc020491e:	0017f513          	andi	a0,a5,1
        if (ph->p_flags & ELF_PF_W) {
ffffffffc0204922:	8b89                	andi	a5,a5,2
        if (ph->p_flags & ELF_PF_R) {
ffffffffc0204924:	0e071663          	bnez	a4,ffffffffc0204a10 <do_execve+0x2dc>
        if (ph->p_flags & ELF_PF_W) {
ffffffffc0204928:	1a079d63          	bnez	a5,ffffffffc0204ae2 <do_execve+0x3ae>
        if (ph->p_flags & ELF_PF_X) {
ffffffffc020492c:	1c050063          	beqz	a0,ffffffffc0204aec <do_execve+0x3b8>
ffffffffc0204930:	05800793          	li	a5,88
ffffffffc0204934:	e03e                	sd	a5,0(sp)
ffffffffc0204936:	4691                	li	a3,4
ffffffffc0204938:	a0cd                	j	ffffffffc0204a1a <do_execve+0x2e6>
ffffffffc020493a:	0389d703          	lhu	a4,56(s3)
    for (int i = 0; i < elf->e_phnum; i++, ph++) {
ffffffffc020493e:	67e2                	ld	a5,24(sp)
ffffffffc0204940:	03848493          	addi	s1,s1,56
ffffffffc0204944:	0017869b          	addiw	a3,a5,1 # 7ff00001 <_binary_obj___user_matrix_out_size+0x7fef4791>
ffffffffc0204948:	ec36                	sd	a3,24(sp)
ffffffffc020494a:	0007079b          	sext.w	a5,a4
ffffffffc020494e:	f8f6c8e3          	blt	a3,a5,ffffffffc02048de <do_execve+0x1aa>
    struct vma_struct *entry_vma = find_vma(mm, elf->e_entry);
ffffffffc0204952:	0189b583          	ld	a1,24(s3)
ffffffffc0204956:	855a                	mv	a0,s6
ffffffffc0204958:	f69fe0ef          	jal	ffffffffc02038c0 <find_vma>
    if (entry_vma == NULL ||
ffffffffc020495c:	18050863          	beqz	a0,ffffffffc0204aec <do_execve+0x3b8>
        elf->e_entry < entry_vma->vm_start ||
ffffffffc0204960:	0189b983          	ld	s3,24(s3)
    if (entry_vma == NULL ||
ffffffffc0204964:	651c                	ld	a5,8(a0)
ffffffffc0204966:	18f9e363          	bltu	s3,a5,ffffffffc0204aec <do_execve+0x3b8>
        !(entry_vma->vm_flags & VM_EXEC)) {
ffffffffc020496a:	4d1c                	lw	a5,24(a0)
        elf->e_entry < entry_vma->vm_start ||
ffffffffc020496c:	8b91                	andi	a5,a5,4
ffffffffc020496e:	16078f63          	beqz	a5,ffffffffc0204aec <do_execve+0x3b8>
    ret = mm_map(mm, USTACKTOP - USTACKSIZE,
ffffffffc0204972:	4701                	li	a4,0
ffffffffc0204974:	46ad                	li	a3,11
ffffffffc0204976:	00100637          	lui	a2,0x100
ffffffffc020497a:	7ff005b7          	lui	a1,0x7ff00
ffffffffc020497e:	855a                	mv	a0,s6
ffffffffc0204980:	8a2ff0ef          	jal	ffffffffc0203a22 <mm_map>
ffffffffc0204984:	842a                	mv	s0,a0
    if (ret != 0) {
ffffffffc0204986:	ed21                	bnez	a0,ffffffffc02049de <do_execve+0x2aa>
ffffffffc0204988:	5bfd                	li	s7,-1
         va < USTACKTOP; va += PGSIZE) {
ffffffffc020498a:	4a05                	li	s4,1
    for (uintptr_t va = USTACKTOP - USTACKSIZE + PGSIZE;
ffffffffc020498c:	7ff014b7          	lui	s1,0x7ff01
ffffffffc0204990:	00cbda93          	srli	s5,s7,0xc
         va < USTACKTOP; va += PGSIZE) {
ffffffffc0204994:	0a7e                	slli	s4,s4,0x1f
ffffffffc0204996:	a81d                	j	ffffffffc02049cc <do_execve+0x298>
    return page - pages + nbase;
ffffffffc0204998:	000d3783          	ld	a5,0(s10)
ffffffffc020499c:	66a2                	ld	a3,8(sp)
    return KADDR(page2pa(page));
ffffffffc020499e:	000db703          	ld	a4,0(s11)
    return page - pages + nbase;
ffffffffc02049a2:	40f507b3          	sub	a5,a0,a5
ffffffffc02049a6:	8799                	srai	a5,a5,0x6
ffffffffc02049a8:	97b6                	add	a5,a5,a3
    return KADDR(page2pa(page));
ffffffffc02049aa:	0157f633          	and	a2,a5,s5
    return page2ppn(page) << PGSHIFT;
ffffffffc02049ae:	00c79693          	slli	a3,a5,0xc
    return KADDR(page2pa(page));
ffffffffc02049b2:	16e67063          	bgeu	a2,a4,ffffffffc0204b12 <do_execve+0x3de>
ffffffffc02049b6:	000c3503          	ld	a0,0(s8)
        memset(page2kva(page), 0, PGSIZE);
ffffffffc02049ba:	6605                	lui	a2,0x1
ffffffffc02049bc:	4581                	li	a1,0
ffffffffc02049be:	9536                	add	a0,a0,a3
ffffffffc02049c0:	3e5010ef          	jal	ffffffffc02065a4 <memset>
         va < USTACKTOP; va += PGSIZE) {
ffffffffc02049c4:	6785                	lui	a5,0x1
ffffffffc02049c6:	94be                	add	s1,s1,a5
ffffffffc02049c8:	17448163          	beq	s1,s4,ffffffffc0204b2a <do_execve+0x3f6>
        struct Page *page = pgdir_alloc_page(
ffffffffc02049cc:	018b3503          	ld	a0,24(s6)
ffffffffc02049d0:	0d600613          	li	a2,214
ffffffffc02049d4:	85a6                	mv	a1,s1
ffffffffc02049d6:	dc9fe0ef          	jal	ffffffffc020379e <pgdir_alloc_page>
        if (page == NULL) {
ffffffffc02049da:	fd5d                	bnez	a0,ffffffffc0204998 <do_execve+0x264>
                ret = -E_NO_MEM;
ffffffffc02049dc:	5471                	li	s0,-4
    exit_mmap(mm);
ffffffffc02049de:	855a                	mv	a0,s6
ffffffffc02049e0:	996ff0ef          	jal	ffffffffc0203b76 <exit_mmap>
    put_pgdir(mm);
ffffffffc02049e4:	855a                	mv	a0,s6
ffffffffc02049e6:	bf7ff0ef          	jal	ffffffffc02045dc <put_pgdir>
    mm_destroy(mm);
ffffffffc02049ea:	855a                	mv	a0,s6
ffffffffc02049ec:	fe5fe0ef          	jal	ffffffffc02039d0 <mm_destroy>
}
ffffffffc02049f0:	70ea                	ld	ra,184(sp)
ffffffffc02049f2:	8522                	mv	a0,s0
ffffffffc02049f4:	744a                	ld	s0,176(sp)
        return ret;
ffffffffc02049f6:	74aa                	ld	s1,168(sp)
ffffffffc02049f8:	69ea                	ld	s3,152(sp)
ffffffffc02049fa:	6a4a                	ld	s4,144(sp)
ffffffffc02049fc:	6aaa                	ld	s5,136(sp)
ffffffffc02049fe:	6b0a                	ld	s6,128(sp)
ffffffffc0204a00:	7be6                	ld	s7,120(sp)
ffffffffc0204a02:	7c46                	ld	s8,112(sp)
ffffffffc0204a04:	7ca6                	ld	s9,104(sp)
ffffffffc0204a06:	7d06                	ld	s10,96(sp)
ffffffffc0204a08:	6de6                	ld	s11,88(sp)
}
ffffffffc0204a0a:	790a                	ld	s2,160(sp)
ffffffffc0204a0c:	6129                	addi	sp,sp,192
ffffffffc0204a0e:	8082                	ret
        if (ph->p_flags & ELF_PF_W) {
ffffffffc0204a10:	efd5                	bnez	a5,ffffffffc0204acc <do_execve+0x398>
        if (ph->p_flags & ELF_PF_X) {
ffffffffc0204a12:	ed79                	bnez	a0,ffffffffc0204af0 <do_execve+0x3bc>
            perm |= PTE_R;
ffffffffc0204a14:	05200793          	li	a5,82
ffffffffc0204a18:	e03e                	sd	a5,0(sp)
        ret = mm_map(mm, ph->p_va, ph->p_memsz,
ffffffffc0204a1a:	4701                	li	a4,0
ffffffffc0204a1c:	855a                	mv	a0,s6
ffffffffc0204a1e:	804ff0ef          	jal	ffffffffc0203a22 <mm_map>
ffffffffc0204a22:	842a                	mv	s0,a0
        if (ret != 0) {
ffffffffc0204a24:	fd4d                	bnez	a0,ffffffffc02049de <do_execve+0x2aa>
        uintptr_t start = ROUNDDOWN(ph->p_va, PGSIZE);
ffffffffc0204a26:	0104ba03          	ld	s4,16(s1) # 7ff01010 <_binary_obj___user_matrix_out_size+0x7fef57a0>
            ROUNDUP(ph->p_va + ph->p_memsz, PGSIZE);
ffffffffc0204a2a:	0284bb83          	ld	s7,40(s1)
ffffffffc0204a2e:	6785                	lui	a5,0x1
        uintptr_t file_end = ph->p_va + ph->p_filesz;
ffffffffc0204a30:	7090                	ld	a2,32(s1)
            ROUNDUP(ph->p_va + ph->p_memsz, PGSIZE);
ffffffffc0204a32:	9bd2                	add	s7,s7,s4
ffffffffc0204a34:	17fd                	addi	a5,a5,-1 # fff <_binary_obj___user_softint_out_size-0x83c9>
        uintptr_t start = ROUNDDOWN(ph->p_va, PGSIZE);
ffffffffc0204a36:	76fd                	lui	a3,0xfffff
            ROUNDUP(ph->p_va + ph->p_memsz, PGSIZE);
ffffffffc0204a38:	9bbe                	add	s7,s7,a5
        uintptr_t start = ROUNDDOWN(ph->p_va, PGSIZE);
ffffffffc0204a3a:	00da7cb3          	and	s9,s4,a3
            ROUNDUP(ph->p_va + ph->p_memsz, PGSIZE);
ffffffffc0204a3e:	00dbfbb3          	and	s7,s7,a3
        uintptr_t file_end = ph->p_va + ph->p_filesz;
ffffffffc0204a42:	9a32                	add	s4,s4,a2
        for (uintptr_t la = start; la < end; la += PGSIZE) {
ffffffffc0204a44:	ef7cfbe3          	bgeu	s9,s7,ffffffffc020493a <do_execve+0x206>
ffffffffc0204a48:	57fd                	li	a5,-1
ffffffffc0204a4a:	83b1                	srli	a5,a5,0xc
ffffffffc0204a4c:	e83e                	sd	a5,16(sp)
                pgdir_alloc_page(mm->pgdir, la, perm);
ffffffffc0204a4e:	018b3503          	ld	a0,24(s6)
ffffffffc0204a52:	6602                	ld	a2,0(sp)
ffffffffc0204a54:	85e6                	mv	a1,s9
ffffffffc0204a56:	d49fe0ef          	jal	ffffffffc020379e <pgdir_alloc_page>
            if (page == NULL) {
ffffffffc0204a5a:	d149                	beqz	a0,ffffffffc02049dc <do_execve+0x2a8>
    return page - pages + nbase;
ffffffffc0204a5c:	000d3683          	ld	a3,0(s10)
ffffffffc0204a60:	6722                	ld	a4,8(sp)
    return KADDR(page2pa(page));
ffffffffc0204a62:	000db783          	ld	a5,0(s11)
    return page - pages + nbase;
ffffffffc0204a66:	40d506b3          	sub	a3,a0,a3
ffffffffc0204a6a:	8699                	srai	a3,a3,0x6
ffffffffc0204a6c:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0204a6e:	6742                	ld	a4,16(sp)
ffffffffc0204a70:	00e6f633          	and	a2,a3,a4
    return page2ppn(page) << PGSHIFT;
ffffffffc0204a74:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0204a76:	08f67e63          	bgeu	a2,a5,ffffffffc0204b12 <do_execve+0x3de>
ffffffffc0204a7a:	000c3783          	ld	a5,0(s8)
            memset(kva, 0, PGSIZE);
ffffffffc0204a7e:	6605                	lui	a2,0x1
ffffffffc0204a80:	4581                	li	a1,0
ffffffffc0204a82:	00f68433          	add	s0,a3,a5
ffffffffc0204a86:	8522                	mv	a0,s0
ffffffffc0204a88:	31d010ef          	jal	ffffffffc02065a4 <memset>
                la > ph->p_va ? la : ph->p_va;
ffffffffc0204a8c:	0104b803          	ld	a6,16(s1)
            uintptr_t copy_start =
ffffffffc0204a90:	86c2                	mv	a3,a6
ffffffffc0204a92:	01987363          	bgeu	a6,s9,ffffffffc0204a98 <do_execve+0x364>
ffffffffc0204a96:	86e6                	mv	a3,s9
                la + PGSIZE < file_end ?
ffffffffc0204a98:	6785                	lui	a5,0x1
ffffffffc0204a9a:	97e6                	add	a5,a5,s9
            uintptr_t copy_end =
ffffffffc0204a9c:	8652                	mv	a2,s4
ffffffffc0204a9e:	0147f363          	bgeu	a5,s4,ffffffffc0204aa4 <do_execve+0x370>
ffffffffc0204aa2:	863e                	mv	a2,a5
            if (copy_start < copy_end) {
ffffffffc0204aa4:	00c6e663          	bltu	a3,a2,ffffffffc0204ab0 <do_execve+0x37c>
        for (uintptr_t la = start; la < end; la += PGSIZE) {
ffffffffc0204aa8:	e977f9e3          	bgeu	a5,s7,ffffffffc020493a <do_execve+0x206>
ffffffffc0204aac:	8cbe                	mv	s9,a5
ffffffffc0204aae:	b745                	j	ffffffffc0204a4e <do_execve+0x31a>
                       copy_start - ph->p_va,
ffffffffc0204ab0:	648c                	ld	a1,8(s1)
                memcpy(kva + copy_start - la,
ffffffffc0204ab2:	41968533          	sub	a0,a3,s9
ffffffffc0204ab6:	8e15                	sub	a2,a2,a3
                       copy_start - ph->p_va,
ffffffffc0204ab8:	410585b3          	sub	a1,a1,a6
ffffffffc0204abc:	95b6                	add	a1,a1,a3
                memcpy(kva + copy_start - la,
ffffffffc0204abe:	95ce                	add	a1,a1,s3
ffffffffc0204ac0:	9522                	add	a0,a0,s0
ffffffffc0204ac2:	f03e                	sd	a5,32(sp)
ffffffffc0204ac4:	2f3010ef          	jal	ffffffffc02065b6 <memcpy>
ffffffffc0204ac8:	7782                	ld	a5,32(sp)
ffffffffc0204aca:	bff9                	j	ffffffffc0204aa8 <do_execve+0x374>
        if (ph->p_flags & ELF_PF_W) {
ffffffffc0204acc:	468d                	li	a3,3
            perm |= PTE_R | PTE_W | PTE_D;
ffffffffc0204ace:	0d600793          	li	a5,214
ffffffffc0204ad2:	e03e                	sd	a5,0(sp)
        if (ph->p_flags & ELF_PF_X) {
ffffffffc0204ad4:	d139                	beqz	a0,ffffffffc0204a1a <do_execve+0x2e6>
            vm_flags |= VM_EXEC;
ffffffffc0204ad6:	0de00793          	li	a5,222
ffffffffc0204ada:	0046e693          	ori	a3,a3,4
ffffffffc0204ade:	e03e                	sd	a5,0(sp)
ffffffffc0204ae0:	bf2d                	j	ffffffffc0204a1a <do_execve+0x2e6>
        if (ph->p_flags & ELF_PF_W) {
ffffffffc0204ae2:	4689                	li	a3,2
ffffffffc0204ae4:	b7ed                	j	ffffffffc0204ace <do_execve+0x39a>
ffffffffc0204ae6:	009c                	addi	a5,sp,64
ffffffffc0204ae8:	f43e                	sd	a5,40(sp)
ffffffffc0204aea:	b315                	j	ffffffffc020480e <do_execve+0xda>
            ret = -E_INVAL_ELF;
ffffffffc0204aec:	5461                	li	s0,-8
ffffffffc0204aee:	bdc5                	j	ffffffffc02049de <do_execve+0x2aa>
        if (ph->p_flags & ELF_PF_X) {
ffffffffc0204af0:	05a00793          	li	a5,90
ffffffffc0204af4:	e03e                	sd	a5,0(sp)
ffffffffc0204af6:	4695                	li	a3,5
        if (vm_flags == 0) {
ffffffffc0204af8:	b70d                	j	ffffffffc0204a1a <do_execve+0x2e6>
        return ret;
ffffffffc0204afa:	5461                	li	s0,-8
ffffffffc0204afc:	bdd5                	j	ffffffffc02049f0 <do_execve+0x2bc>
ffffffffc0204afe:	69ea                	ld	s3,152(sp)
ffffffffc0204b00:	6aaa                	ld	s5,136(sp)
ffffffffc0204b02:	7be6                	ld	s7,120(sp)
ffffffffc0204b04:	b1fd                	j	ffffffffc02047f2 <do_execve+0xbe>
ffffffffc0204b06:	6aaa                	ld	s5,136(sp)
ffffffffc0204b08:	b1ed                	j	ffffffffc02047f2 <do_execve+0xbe>
    if ((ret = setup_pgdir(mm)) != 0) {
ffffffffc0204b0a:	5471                	li	s0,-4
ffffffffc0204b0c:	bdf9                	j	ffffffffc02049ea <do_execve+0x2b6>
        return ret;
ffffffffc0204b0e:	5471                	li	s0,-4
ffffffffc0204b10:	b5c5                	j	ffffffffc02049f0 <do_execve+0x2bc>
ffffffffc0204b12:	00003617          	auipc	a2,0x3
ffffffffc0204b16:	80660613          	addi	a2,a2,-2042 # ffffffffc0207318 <etext+0xd4a>
ffffffffc0204b1a:	07400593          	li	a1,116
ffffffffc0204b1e:	00003517          	auipc	a0,0x3
ffffffffc0204b22:	82250513          	addi	a0,a0,-2014 # ffffffffc0207340 <etext+0xd72>
ffffffffc0204b26:	919fb0ef          	jal	ffffffffc020043e <__panic>
    mm->mm_count += 1;
ffffffffc0204b2a:	030b2783          	lw	a5,48(s6)
    current->mm = mm;
ffffffffc0204b2e:	000b5717          	auipc	a4,0xb5
ffffffffc0204b32:	57a70713          	addi	a4,a4,1402 # ffffffffc02ba0a8 <current>
ffffffffc0204b36:	6310                	ld	a2,0(a4)
ffffffffc0204b38:	2785                	addiw	a5,a5,1 # 1001 <_binary_obj___user_softint_out_size-0x83c7>
    current->pgdir = PADDR(mm->pgdir);
ffffffffc0204b3a:	018b3683          	ld	a3,24(s6)
ffffffffc0204b3e:	02fb2823          	sw	a5,48(s6)
    current->mm = mm;
ffffffffc0204b42:	03663423          	sd	s6,40(a2)
    current->pgdir = PADDR(mm->pgdir);
ffffffffc0204b46:	c02007b7          	lui	a5,0xc0200
ffffffffc0204b4a:	0af6e063          	bltu	a3,a5,ffffffffc0204bea <do_execve+0x4b6>
ffffffffc0204b4e:	000c3783          	ld	a5,0(s8)
        ((current->pgdir >> RISCV_PGSHIFT) & SATP64_PPN);
ffffffffc0204b52:	014bd713          	srli	a4,s7,0x14
    uint64_t satp_value =
ffffffffc0204b56:	1bfe                	slli	s7,s7,0x3f
    current->pgdir = PADDR(mm->pgdir);
ffffffffc0204b58:	8e9d                	sub	a3,a3,a5
        ((current->pgdir >> RISCV_PGSHIFT) & SATP64_PPN);
ffffffffc0204b5a:	00c6d793          	srli	a5,a3,0xc
ffffffffc0204b5e:	8ff9                	and	a5,a5,a4
    current->pgdir = PADDR(mm->pgdir);
ffffffffc0204b60:	f654                	sd	a3,168(a2)
    uint64_t satp_value =
ffffffffc0204b62:	0177e7b3          	or	a5,a5,s7
    write_csr(satp, satp_value);
ffffffffc0204b66:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma" ::: "memory");
ffffffffc0204b6a:	12000073          	sfence.vma
    struct trapframe *tf = current->tf;
ffffffffc0204b6e:	000b5797          	auipc	a5,0xb5
ffffffffc0204b72:	53a78793          	addi	a5,a5,1338 # ffffffffc02ba0a8 <current>
ffffffffc0204b76:	639c                	ld	a5,0(a5)
ffffffffc0204b78:	0a07ba83          	ld	s5,160(a5)
    uintptr_t status = read_csr(sstatus);
ffffffffc0204b7c:	10002a73          	csrr	s4,sstatus
                 & ~(SSTATUS_SPP | SSTATUS_SIE);
ffffffffc0204b80:	edda7a13          	andi	s4,s4,-291
    memset(tf, 0, sizeof(*tf));
ffffffffc0204b84:	12000613          	li	a2,288
ffffffffc0204b88:	4581                	li	a1,0
ffffffffc0204b8a:	8556                	mv	a0,s5
                 & ~(SSTATUS_SPP | SSTATUS_SIE);
ffffffffc0204b8c:	020a6a13          	ori	s4,s4,32
    memset(tf, 0, sizeof(*tf));
ffffffffc0204b90:	215010ef          	jal	ffffffffc02065a4 <memset>
    tf->gpr.sp = USTACKTOP;
ffffffffc0204b94:	009ab823          	sd	s1,16(s5)
    tf->epc = entry;
ffffffffc0204b98:	113ab423          	sd	s3,264(s5)
    tf->status = (status | SSTATUS_SPIE)
ffffffffc0204b9c:	114ab023          	sd	s4,256(s5)
    if (old_mm != NULL && mm_count_dec(old_mm) == 0) {
ffffffffc0204ba0:	00090963          	beqz	s2,ffffffffc0204bb2 <do_execve+0x47e>
    mm->mm_count -= 1;
ffffffffc0204ba4:	03092783          	lw	a5,48(s2)
ffffffffc0204ba8:	fff7871b          	addiw	a4,a5,-1
ffffffffc0204bac:	02e92823          	sw	a4,48(s2)
ffffffffc0204bb0:	c31d                	beqz	a4,ffffffffc0204bd6 <do_execve+0x4a2>
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204bb2:	000b5797          	auipc	a5,0xb5
ffffffffc0204bb6:	4f678793          	addi	a5,a5,1270 # ffffffffc02ba0a8 <current>
ffffffffc0204bba:	6384                	ld	s1,0(a5)
ffffffffc0204bbc:	4641                	li	a2,16
ffffffffc0204bbe:	4581                	li	a1,0
ffffffffc0204bc0:	0b448493          	addi	s1,s1,180
ffffffffc0204bc4:	8526                	mv	a0,s1
ffffffffc0204bc6:	1df010ef          	jal	ffffffffc02065a4 <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204bca:	75a2                	ld	a1,40(sp)
ffffffffc0204bcc:	463d                	li	a2,15
ffffffffc0204bce:	8526                	mv	a0,s1
ffffffffc0204bd0:	1e7010ef          	jal	ffffffffc02065b6 <memcpy>
    return 0;
ffffffffc0204bd4:	bd31                	j	ffffffffc02049f0 <do_execve+0x2bc>
        exit_mmap(old_mm);
ffffffffc0204bd6:	854a                	mv	a0,s2
ffffffffc0204bd8:	f9ffe0ef          	jal	ffffffffc0203b76 <exit_mmap>
        put_pgdir(old_mm);
ffffffffc0204bdc:	854a                	mv	a0,s2
ffffffffc0204bde:	9ffff0ef          	jal	ffffffffc02045dc <put_pgdir>
        mm_destroy(old_mm);
ffffffffc0204be2:	854a                	mv	a0,s2
ffffffffc0204be4:	dedfe0ef          	jal	ffffffffc02039d0 <mm_destroy>
ffffffffc0204be8:	b7e9                	j	ffffffffc0204bb2 <do_execve+0x47e>
    current->pgdir = PADDR(mm->pgdir);
ffffffffc0204bea:	00002617          	auipc	a2,0x2
ffffffffc0204bee:	7ce60613          	addi	a2,a2,1998 # ffffffffc02073b8 <etext+0xdea>
ffffffffc0204bf2:	24800593          	li	a1,584
ffffffffc0204bf6:	00003517          	auipc	a0,0x3
ffffffffc0204bfa:	24a50513          	addi	a0,a0,586 # ffffffffc0207e40 <etext+0x1872>
ffffffffc0204bfe:	841fb0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0204c02 <user_main>:
    panic("kernel_execve returned unexpectedly");

    return 0;
}
static int user_main(void *arg)
{
ffffffffc0204c02:	1141                	addi	sp,sp,-16
ffffffffc0204c04:	e022                	sd	s0,0(sp)
#ifdef TEST
    return KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
#else
    return KERNEL_EXECVE(exit);
ffffffffc0204c06:	000b5417          	auipc	s0,0xb5
ffffffffc0204c0a:	4a240413          	addi	s0,s0,1186 # ffffffffc02ba0a8 <current>
ffffffffc0204c0e:	601c                	ld	a5,0(s0)
ffffffffc0204c10:	00003617          	auipc	a2,0x3
ffffffffc0204c14:	24860613          	addi	a2,a2,584 # ffffffffc0207e58 <etext+0x188a>
ffffffffc0204c18:	00003517          	auipc	a0,0x3
ffffffffc0204c1c:	24850513          	addi	a0,a0,584 # ffffffffc0207e60 <etext+0x1892>
ffffffffc0204c20:	43cc                	lw	a1,4(a5)
{
ffffffffc0204c22:	e406                	sd	ra,8(sp)
    return KERNEL_EXECVE(exit);
ffffffffc0204c24:	d74fb0ef          	jal	ffffffffc0200198 <cprintf>
        (current->kstack + KSTACKSIZE -
ffffffffc0204c28:	6014                	ld	a3,0(s0)
ffffffffc0204c2a:	6709                	lui	a4,0x2
ffffffffc0204c2c:	ee070713          	addi	a4,a4,-288 # 1ee0 <_binary_obj___user_softint_out_size-0x74e8>
ffffffffc0204c30:	6a9c                	ld	a5,16(a3)
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0204c32:	00003517          	auipc	a0,0x3
ffffffffc0204c36:	22650513          	addi	a0,a0,550 # ffffffffc0207e58 <etext+0x188a>
        (current->kstack + KSTACKSIZE -
ffffffffc0204c3a:	97ba                	add	a5,a5,a4
    current->tf = (struct trapframe *)
ffffffffc0204c3c:	f2dc                	sd	a5,160(a3)
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0204c3e:	0a9010ef          	jal	ffffffffc02064e6 <strlen>
ffffffffc0204c42:	85aa                	mv	a1,a0
ffffffffc0204c44:	3fe06697          	auipc	a3,0x3fe06
ffffffffc0204c48:	d0c68693          	addi	a3,a3,-756 # a950 <_binary_obj___user_exit_out_size>
ffffffffc0204c4c:	00025617          	auipc	a2,0x25
ffffffffc0204c50:	ecc60613          	addi	a2,a2,-308 # ffffffffc0229b18 <_binary_obj___user_exit_out_start>
ffffffffc0204c54:	00003517          	auipc	a0,0x3
ffffffffc0204c58:	20450513          	addi	a0,a0,516 # ffffffffc0207e58 <etext+0x188a>
ffffffffc0204c5c:	ad9ff0ef          	jal	ffffffffc0204734 <do_execve>
    if (ret != 0) {
ffffffffc0204c60:	c509                	beqz	a0,ffffffffc0204c6a <user_main+0x68>
#endif
}
ffffffffc0204c62:	60a2                	ld	ra,8(sp)
ffffffffc0204c64:	6402                	ld	s0,0(sp)
ffffffffc0204c66:	0141                	addi	sp,sp,16
ffffffffc0204c68:	8082                	ret
    forkrets(current->tf);
ffffffffc0204c6a:	601c                	ld	a5,0(s0)
ffffffffc0204c6c:	73c8                	ld	a0,160(a5)
ffffffffc0204c6e:	adafc0ef          	jal	ffffffffc0200f48 <forkrets>
    panic("kernel_execve returned unexpectedly");
ffffffffc0204c72:	00003617          	auipc	a2,0x3
ffffffffc0204c76:	21660613          	addi	a2,a2,534 # ffffffffc0207e88 <etext+0x18ba>
ffffffffc0204c7a:	3c200593          	li	a1,962
ffffffffc0204c7e:	00003517          	auipc	a0,0x3
ffffffffc0204c82:	1c250513          	addi	a0,a0,450 # ffffffffc0207e40 <etext+0x1872>
ffffffffc0204c86:	fb8fb0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0204c8a <do_fork>:
{
ffffffffc0204c8a:	7119                	addi	sp,sp,-128
ffffffffc0204c8c:	ecce                	sd	s3,88(sp)
    if (nr_process >= MAX_PROCESS) {
ffffffffc0204c8e:	000b5997          	auipc	s3,0xb5
ffffffffc0204c92:	41298993          	addi	s3,s3,1042 # ffffffffc02ba0a0 <nr_process>
ffffffffc0204c96:	0009a703          	lw	a4,0(s3)
{
ffffffffc0204c9a:	fc86                	sd	ra,120(sp)
ffffffffc0204c9c:	f8a2                	sd	s0,112(sp)
    if (nr_process >= MAX_PROCESS) {
ffffffffc0204c9e:	6785                	lui	a5,0x1
ffffffffc0204ca0:	40f75d63          	bge	a4,a5,ffffffffc02050ba <do_fork+0x430>
ffffffffc0204ca4:	f4a6                	sd	s1,104(sp)
ffffffffc0204ca6:	f0ca                	sd	s2,96(sp)
ffffffffc0204ca8:	e4d6                	sd	s5,72(sp)
ffffffffc0204caa:	842a                	mv	s0,a0
ffffffffc0204cac:	892e                	mv	s2,a1
ffffffffc0204cae:	84b2                	mv	s1,a2
    struct proc_struct *proc = alloc_proc();
ffffffffc0204cb0:	8abff0ef          	jal	ffffffffc020455a <alloc_proc>
ffffffffc0204cb4:	8aaa                	mv	s5,a0
    if (proc == NULL) {
ffffffffc0204cb6:	40050463          	beqz	a0,ffffffffc02050be <do_fork+0x434>
ffffffffc0204cba:	fc5e                	sd	s7,56(sp)
    proc->parent = current;
ffffffffc0204cbc:	000b5b97          	auipc	s7,0xb5
ffffffffc0204cc0:	3ecb8b93          	addi	s7,s7,1004 # ffffffffc02ba0a8 <current>
ffffffffc0204cc4:	000bb783          	ld	a5,0(s7)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc0204cc8:	4509                	li	a0,2
    proc->parent = current;
ffffffffc0204cca:	02fab023          	sd	a5,32(s5)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc0204cce:	9f8fd0ef          	jal	ffffffffc0201ec6 <alloc_pages>
    if (page != NULL)
ffffffffc0204cd2:	3c050063          	beqz	a0,ffffffffc0205092 <do_fork+0x408>
ffffffffc0204cd6:	f862                	sd	s8,48(sp)
    return page - pages + nbase;
ffffffffc0204cd8:	000b5c17          	auipc	s8,0xb5
ffffffffc0204cdc:	3c0c0c13          	addi	s8,s8,960 # ffffffffc02ba098 <pages>
ffffffffc0204ce0:	000c3683          	ld	a3,0(s8)
ffffffffc0204ce4:	e8d2                	sd	s4,80(sp)
ffffffffc0204ce6:	00004a17          	auipc	s4,0x4
ffffffffc0204cea:	172a0a13          	addi	s4,s4,370 # ffffffffc0208e58 <nbase>
ffffffffc0204cee:	000a3703          	ld	a4,0(s4)
ffffffffc0204cf2:	f466                	sd	s9,40(sp)
ffffffffc0204cf4:	40d506b3          	sub	a3,a0,a3
    return KADDR(page2pa(page));
ffffffffc0204cf8:	000b5c97          	auipc	s9,0xb5
ffffffffc0204cfc:	398c8c93          	addi	s9,s9,920 # ffffffffc02ba090 <npage>
ffffffffc0204d00:	e0da                	sd	s6,64(sp)
    return page - pages + nbase;
ffffffffc0204d02:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0204d04:	5b7d                	li	s6,-1
ffffffffc0204d06:	000cb783          	ld	a5,0(s9)
    return page - pages + nbase;
ffffffffc0204d0a:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0204d0c:	00cb5b13          	srli	s6,s6,0xc
ffffffffc0204d10:	0166f633          	and	a2,a3,s6
ffffffffc0204d14:	f06a                	sd	s10,32(sp)
ffffffffc0204d16:	ec6e                	sd	s11,24(sp)
    return page2ppn(page) << PGSHIFT;
ffffffffc0204d18:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0204d1a:	3af67763          	bgeu	a2,a5,ffffffffc02050c8 <do_fork+0x43e>
    struct mm_struct *oldmm = current->mm;
ffffffffc0204d1e:	000bb603          	ld	a2,0(s7)
ffffffffc0204d22:	000b5d97          	auipc	s11,0xb5
ffffffffc0204d26:	366d8d93          	addi	s11,s11,870 # ffffffffc02ba088 <va_pa_offset>
ffffffffc0204d2a:	000db783          	ld	a5,0(s11)
ffffffffc0204d2e:	02863d03          	ld	s10,40(a2)
ffffffffc0204d32:	96be                	add	a3,a3,a5
        proc->kstack = (uintptr_t)page2kva(page);
ffffffffc0204d34:	00dab823          	sd	a3,16(s5)
    if (oldmm == NULL) {
ffffffffc0204d38:	2e0d0563          	beqz	s10,ffffffffc0205022 <do_fork+0x398>
    if ((clone_flags & CLONE_VM) == 0) {
ffffffffc0204d3c:	10047413          	andi	s0,s0,256
ffffffffc0204d40:	10040963          	beqz	s0,ffffffffc0204e52 <do_fork+0x1c8>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204d44:	100027f3          	csrr	a5,sstatus
ffffffffc0204d48:	8b89                	andi	a5,a5,2
ffffffffc0204d4a:	1a079863          	bnez	a5,ffffffffc0204efa <do_fork+0x270>
    mm->mm_count += 1;
ffffffffc0204d4e:	030d2783          	lw	a5,48(s10)
ffffffffc0204d52:	2785                	addiw	a5,a5,1 # 1001 <_binary_obj___user_softint_out_size-0x83c7>
ffffffffc0204d54:	02fd2823          	sw	a5,48(s10)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0204d58:	018d3783          	ld	a5,24(s10)
ffffffffc0204d5c:	c0200737          	lui	a4,0xc0200
    proc->mm = mm;
ffffffffc0204d60:	03aab423          	sd	s10,40(s5)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0204d64:	36e7ee63          	bltu	a5,a4,ffffffffc02050e0 <do_fork+0x456>
ffffffffc0204d68:	000db703          	ld	a4,0(s11)
    uintptr_t stack_top = proc->kstack + KSTACKSIZE;
ffffffffc0204d6c:	010ab683          	ld	a3,16(s5)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0204d70:	8f99                	sub	a5,a5,a4
ffffffffc0204d72:	0afab423          	sd	a5,168(s5)
    proc->tf = (struct trapframe *)(stack_top - sizeof(*proc->tf));
ffffffffc0204d76:	6789                	lui	a5,0x2
ffffffffc0204d78:	ee078793          	addi	a5,a5,-288 # 1ee0 <_binary_obj___user_softint_out_size-0x74e8>
ffffffffc0204d7c:	96be                	add	a3,a3,a5
ffffffffc0204d7e:	0adab023          	sd	a3,160(s5)
    *proc->tf = *tf;
ffffffffc0204d82:	87a6                	mv	a5,s1
ffffffffc0204d84:	8736                	mv	a4,a3
ffffffffc0204d86:	12048893          	addi	a7,s1,288
ffffffffc0204d8a:	0007b803          	ld	a6,0(a5)
ffffffffc0204d8e:	6788                	ld	a0,8(a5)
ffffffffc0204d90:	6b8c                	ld	a1,16(a5)
ffffffffc0204d92:	6f90                	ld	a2,24(a5)
ffffffffc0204d94:	01073023          	sd	a6,0(a4) # ffffffffc0200000 <kern_entry>
ffffffffc0204d98:	e708                	sd	a0,8(a4)
ffffffffc0204d9a:	eb0c                	sd	a1,16(a4)
ffffffffc0204d9c:	ef10                	sd	a2,24(a4)
ffffffffc0204d9e:	02078793          	addi	a5,a5,32
ffffffffc0204da2:	02070713          	addi	a4,a4,32
ffffffffc0204da6:	ff1792e3          	bne	a5,a7,ffffffffc0204d8a <do_fork+0x100>
    proc->tf->gpr.a0 = 0;
ffffffffc0204daa:	0406b823          	sd	zero,80(a3)
    proc->tf->gpr.sp = trap_in_kernel(tf) && esp == 0 ? (uintptr_t)proc->tf : esp;
ffffffffc0204dae:	8526                	mv	a0,s1
ffffffffc0204db0:	b99fb0ef          	jal	ffffffffc0200948 <trap_in_kernel>
ffffffffc0204db4:	0a0ab783          	ld	a5,160(s5)
ffffffffc0204db8:	c501                	beqz	a0,ffffffffc0204dc0 <do_fork+0x136>
ffffffffc0204dba:	00091363          	bnez	s2,ffffffffc0204dc0 <do_fork+0x136>
ffffffffc0204dbe:	893e                	mv	s2,a5
ffffffffc0204dc0:	0127b823          	sd	s2,16(a5)
    proc->context.ra = (uintptr_t)forkret;
ffffffffc0204dc4:	00000717          	auipc	a4,0x0
ffffffffc0204dc8:	80a70713          	addi	a4,a4,-2038 # ffffffffc02045ce <forkret>
ffffffffc0204dcc:	02eab823          	sd	a4,48(s5)
    proc->context.sp = (uintptr_t)proc->tf;
ffffffffc0204dd0:	02fabc23          	sd	a5,56(s5)
ffffffffc0204dd4:	100027f3          	csrr	a5,sstatus
ffffffffc0204dd8:	8b89                	andi	a5,a5,2
ffffffffc0204dda:	26079663          	bnez	a5,ffffffffc0205046 <do_fork+0x3bc>
    if (nr_process >= MAX_PROCESS) {
ffffffffc0204dde:	0009a703          	lw	a4,0(s3)
ffffffffc0204de2:	6785                	lui	a5,0x1
ffffffffc0204de4:	12f74563          	blt	a4,a5,ffffffffc0204f0e <do_fork+0x284>
        struct mm_struct *mm = proc->mm;
ffffffffc0204de8:	028ab403          	ld	s0,40(s5)
        bool release_mm = mm != NULL && mm_count_dec(mm) == 0;
ffffffffc0204dec:	c419                	beqz	s0,ffffffffc0204dfa <do_fork+0x170>
    mm->mm_count -= 1;
ffffffffc0204dee:	581c                	lw	a5,48(s0)
ffffffffc0204df0:	fff7871b          	addiw	a4,a5,-1 # fff <_binary_obj___user_softint_out_size-0x83c9>
ffffffffc0204df4:	d818                	sw	a4,48(s0)
ffffffffc0204df6:	26070c63          	beqz	a4,ffffffffc020506e <do_fork+0x3e4>
        ret = -E_NO_FREE_PROC;
ffffffffc0204dfa:	546d                	li	s0,-5
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0204dfc:	010ab683          	ld	a3,16(s5)
    return pa2page(PADDR(kva));
ffffffffc0204e00:	c02007b7          	lui	a5,0xc0200
ffffffffc0204e04:	30f6e763          	bltu	a3,a5,ffffffffc0205112 <do_fork+0x488>
ffffffffc0204e08:	000db703          	ld	a4,0(s11)
    if (PPN(pa) >= npage)
ffffffffc0204e0c:	000cb783          	ld	a5,0(s9)
    return pa2page(PADDR(kva));
ffffffffc0204e10:	8e99                	sub	a3,a3,a4
    if (PPN(pa) >= npage)
ffffffffc0204e12:	82b1                	srli	a3,a3,0xc
ffffffffc0204e14:	2ef6f363          	bgeu	a3,a5,ffffffffc02050fa <do_fork+0x470>
    return &pages[PPN(pa) - nbase];
ffffffffc0204e18:	000a3783          	ld	a5,0(s4)
ffffffffc0204e1c:	000c3503          	ld	a0,0(s8)
ffffffffc0204e20:	4589                	li	a1,2
ffffffffc0204e22:	8e9d                	sub	a3,a3,a5
ffffffffc0204e24:	069a                	slli	a3,a3,0x6
ffffffffc0204e26:	9536                	add	a0,a0,a3
ffffffffc0204e28:	8dcfd0ef          	jal	ffffffffc0201f04 <free_pages>
}
ffffffffc0204e2c:	6a46                	ld	s4,80(sp)
ffffffffc0204e2e:	6b06                	ld	s6,64(sp)
ffffffffc0204e30:	7c42                	ld	s8,48(sp)
ffffffffc0204e32:	7ca2                	ld	s9,40(sp)
ffffffffc0204e34:	7d02                	ld	s10,32(sp)
ffffffffc0204e36:	6de2                	ld	s11,24(sp)
    kfree(proc);
ffffffffc0204e38:	8556                	mv	a0,s5
ffffffffc0204e3a:	f57fc0ef          	jal	ffffffffc0201d90 <kfree>
}
ffffffffc0204e3e:	70e6                	ld	ra,120(sp)
ffffffffc0204e40:	8522                	mv	a0,s0
ffffffffc0204e42:	7446                	ld	s0,112(sp)
    return ret;
ffffffffc0204e44:	74a6                	ld	s1,104(sp)
ffffffffc0204e46:	7906                	ld	s2,96(sp)
ffffffffc0204e48:	6aa6                	ld	s5,72(sp)
ffffffffc0204e4a:	7be2                	ld	s7,56(sp)
}
ffffffffc0204e4c:	69e6                	ld	s3,88(sp)
ffffffffc0204e4e:	6109                	addi	sp,sp,128
ffffffffc0204e50:	8082                	ret
ffffffffc0204e52:	e43a                	sd	a4,8(sp)
        mm = mm_create();
ffffffffc0204e54:	a3dfe0ef          	jal	ffffffffc0203890 <mm_create>
        if (mm == NULL) {
ffffffffc0204e58:	6722                	ld	a4,8(sp)
        mm = mm_create();
ffffffffc0204e5a:	8baa                	mv	s7,a0
        if (mm == NULL) {
ffffffffc0204e5c:	22050663          	beqz	a0,ffffffffc0205088 <do_fork+0x3fe>
    if ((page = alloc_page()) == NULL)
ffffffffc0204e60:	4505                	li	a0,1
ffffffffc0204e62:	e43a                	sd	a4,8(sp)
ffffffffc0204e64:	862fd0ef          	jal	ffffffffc0201ec6 <alloc_pages>
ffffffffc0204e68:	20050d63          	beqz	a0,ffffffffc0205082 <do_fork+0x3f8>
    return page - pages + nbase;
ffffffffc0204e6c:	000c3683          	ld	a3,0(s8)
ffffffffc0204e70:	6722                	ld	a4,8(sp)
    return KADDR(page2pa(page));
ffffffffc0204e72:	000cb783          	ld	a5,0(s9)
    return page - pages + nbase;
ffffffffc0204e76:	40d506b3          	sub	a3,a0,a3
ffffffffc0204e7a:	8699                	srai	a3,a3,0x6
ffffffffc0204e7c:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0204e7e:	0166fb33          	and	s6,a3,s6
    return page2ppn(page) << PGSHIFT;
ffffffffc0204e82:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0204e84:	24fb7263          	bgeu	s6,a5,ffffffffc02050c8 <do_fork+0x43e>
ffffffffc0204e88:	000db783          	ld	a5,0(s11)
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
ffffffffc0204e8c:	6605                	lui	a2,0x1
ffffffffc0204e8e:	000b5597          	auipc	a1,0xb5
ffffffffc0204e92:	1f25b583          	ld	a1,498(a1) # ffffffffc02ba080 <boot_pgdir_va>
ffffffffc0204e96:	00f68433          	add	s0,a3,a5
ffffffffc0204e9a:	8522                	mv	a0,s0
ffffffffc0204e9c:	71a010ef          	jal	ffffffffc02065b6 <memcpy>
        lock(&(mm->mm_lock));
ffffffffc0204ea0:	038d0b13          	addi	s6,s10,56
    mm->pgdir = pgdir;
ffffffffc0204ea4:	008bbc23          	sd	s0,24(s7)
    return __test_and_op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0204ea8:	4785                	li	a5,1
ffffffffc0204eaa:	40fb37af          	amoor.d	a5,a5,(s6)
    while (!try_lock(lock))
ffffffffc0204eae:	8b85                	andi	a5,a5,1
ffffffffc0204eb0:	4405                	li	s0,1
ffffffffc0204eb2:	c799                	beqz	a5,ffffffffc0204ec0 <do_fork+0x236>
        schedule();
ffffffffc0204eb4:	681000ef          	jal	ffffffffc0205d34 <schedule>
ffffffffc0204eb8:	408b37af          	amoor.d	a5,s0,(s6)
    while (!try_lock(lock))
ffffffffc0204ebc:	8b85                	andi	a5,a5,1
ffffffffc0204ebe:	fbfd                	bnez	a5,ffffffffc0204eb4 <do_fork+0x22a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204ec0:	100027f3          	csrr	a5,sstatus
ffffffffc0204ec4:	8b89                	andi	a5,a5,2
ffffffffc0204ec6:	1c079863          	bnez	a5,ffffffffc0205096 <do_fork+0x40c>
        ret = dup_mmap(mm, oldmm);
ffffffffc0204eca:	85ea                	mv	a1,s10
ffffffffc0204ecc:	855e                	mv	a0,s7
ffffffffc0204ece:	c23fe0ef          	jal	ffffffffc0203af0 <dup_mmap>
ffffffffc0204ed2:	842a                	mv	s0,a0
    return __test_and_op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0204ed4:	57f9                	li	a5,-2
ffffffffc0204ed6:	60fb37af          	amoand.d	a5,a5,(s6)
ffffffffc0204eda:	8b85                	andi	a5,a5,1
    if (!test_and_clear_bit(0, lock))
ffffffffc0204edc:	24078763          	beqz	a5,ffffffffc020512a <do_fork+0x4a0>
        mm = mm_create();
ffffffffc0204ee0:	8d5e                	mv	s10,s7
        if (ret != 0) {
ffffffffc0204ee2:	e60401e3          	beqz	s0,ffffffffc0204d44 <do_fork+0xba>
            exit_mmap(mm);
ffffffffc0204ee6:	855e                	mv	a0,s7
ffffffffc0204ee8:	c8ffe0ef          	jal	ffffffffc0203b76 <exit_mmap>
            put_pgdir(mm);
ffffffffc0204eec:	855e                	mv	a0,s7
ffffffffc0204eee:	eeeff0ef          	jal	ffffffffc02045dc <put_pgdir>
            mm_destroy(mm);
ffffffffc0204ef2:	855e                	mv	a0,s7
ffffffffc0204ef4:	addfe0ef          	jal	ffffffffc02039d0 <mm_destroy>
    if (ret != 0) {
ffffffffc0204ef8:	b711                	j	ffffffffc0204dfc <do_fork+0x172>
        intr_disable();
ffffffffc0204efa:	a2dfb0ef          	jal	ffffffffc0200926 <intr_disable>
    mm->mm_count += 1;
ffffffffc0204efe:	030d2783          	lw	a5,48(s10)
ffffffffc0204f02:	2785                	addiw	a5,a5,1 # ffffffffc0200001 <kern_entry+0x1>
ffffffffc0204f04:	02fd2823          	sw	a5,48(s10)
        intr_enable();
ffffffffc0204f08:	a19fb0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0204f0c:	b5b1                	j	ffffffffc0204d58 <do_fork+0xce>
    return 0;
ffffffffc0204f0e:	4901                	li	s2,0
    if (++last_pid >= MAX_PID)
ffffffffc0204f10:	000b1517          	auipc	a0,0xb1
ffffffffc0204f14:	cdc50513          	addi	a0,a0,-804 # ffffffffc02b5bec <last_pid.1>
ffffffffc0204f18:	411c                	lw	a5,0(a0)
ffffffffc0204f1a:	6709                	lui	a4,0x2
ffffffffc0204f1c:	0017841b          	addiw	s0,a5,1
ffffffffc0204f20:	c100                	sw	s0,0(a0)
ffffffffc0204f22:	0ae45663          	bge	s0,a4,ffffffffc0204fce <do_fork+0x344>
    if (last_pid >= next_safe)
ffffffffc0204f26:	000b1897          	auipc	a7,0xb1
ffffffffc0204f2a:	cc288893          	addi	a7,a7,-830 # ffffffffc02b5be8 <next_safe.0>
ffffffffc0204f2e:	0008a783          	lw	a5,0(a7)
ffffffffc0204f32:	000b5497          	auipc	s1,0xb5
ffffffffc0204f36:	0d648493          	addi	s1,s1,214 # ffffffffc02ba008 <proc_list>
ffffffffc0204f3a:	0af45163          	bge	s0,a5,ffffffffc0204fdc <do_fork+0x352>
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc0204f3e:	45a9                	li	a1,10
    proc->pid = pid;
ffffffffc0204f40:	008aa223          	sw	s0,4(s5)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc0204f44:	0004051b          	sext.w	a0,s0
ffffffffc0204f48:	1a0010ef          	jal	ffffffffc02060e8 <hash32>
ffffffffc0204f4c:	02051793          	slli	a5,a0,0x20
ffffffffc0204f50:	01c7d513          	srli	a0,a5,0x1c
ffffffffc0204f54:	000b1797          	auipc	a5,0xb1
ffffffffc0204f58:	0b478793          	addi	a5,a5,180 # ffffffffc02b6008 <hash_list>
ffffffffc0204f5c:	953e                	add	a0,a0,a5
    __list_add(elm, listelm, listelm->next);
ffffffffc0204f5e:	650c                	ld	a1,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc0204f60:	020ab683          	ld	a3,32(s5)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc0204f64:	0d8a8793          	addi	a5,s5,216
    prev->next = next->prev = elm;
ffffffffc0204f68:	e19c                	sd	a5,0(a1)
    __list_add(elm, listelm, listelm->next);
ffffffffc0204f6a:	6490                	ld	a2,8(s1)
    prev->next = next->prev = elm;
ffffffffc0204f6c:	e51c                	sd	a5,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc0204f6e:	7af8                	ld	a4,240(a3)
    list_add(&proc_list, &(proc->list_link));
ffffffffc0204f70:	0c8a8793          	addi	a5,s5,200
    elm->next = next;
ffffffffc0204f74:	0ebab023          	sd	a1,224(s5)
    elm->prev = prev;
ffffffffc0204f78:	0caabc23          	sd	a0,216(s5)
    prev->next = next->prev = elm;
ffffffffc0204f7c:	e21c                	sd	a5,0(a2)
ffffffffc0204f7e:	e49c                	sd	a5,8(s1)
    elm->next = next;
ffffffffc0204f80:	0ccab823          	sd	a2,208(s5)
    elm->prev = prev;
ffffffffc0204f84:	0c9ab423          	sd	s1,200(s5)
    proc->yptr = NULL;
ffffffffc0204f88:	0e0abc23          	sd	zero,248(s5)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc0204f8c:	10eab023          	sd	a4,256(s5)
ffffffffc0204f90:	c319                	beqz	a4,ffffffffc0204f96 <do_fork+0x30c>
        proc->optr->yptr = proc;
ffffffffc0204f92:	0f573c23          	sd	s5,248(a4) # 20f8 <_binary_obj___user_softint_out_size-0x72d0>
    nr_process++;
ffffffffc0204f96:	0009a783          	lw	a5,0(s3)
    proc->parent->cptr = proc;
ffffffffc0204f9a:	0f56b823          	sd	s5,240(a3)
    wakeup_proc(proc);
ffffffffc0204f9e:	8556                	mv	a0,s5
    nr_process++;
ffffffffc0204fa0:	2785                	addiw	a5,a5,1
ffffffffc0204fa2:	00f9a023          	sw	a5,0(s3)
    wakeup_proc(proc);
ffffffffc0204fa6:	48b000ef          	jal	ffffffffc0205c30 <wakeup_proc>
    if (flag)
ffffffffc0204faa:	0e091163          	bnez	s2,ffffffffc020508c <do_fork+0x402>
ffffffffc0204fae:	74a6                	ld	s1,104(sp)
ffffffffc0204fb0:	7906                	ld	s2,96(sp)
ffffffffc0204fb2:	6a46                	ld	s4,80(sp)
ffffffffc0204fb4:	6aa6                	ld	s5,72(sp)
ffffffffc0204fb6:	6b06                	ld	s6,64(sp)
ffffffffc0204fb8:	7be2                	ld	s7,56(sp)
ffffffffc0204fba:	7c42                	ld	s8,48(sp)
ffffffffc0204fbc:	7ca2                	ld	s9,40(sp)
ffffffffc0204fbe:	7d02                	ld	s10,32(sp)
ffffffffc0204fc0:	6de2                	ld	s11,24(sp)
}
ffffffffc0204fc2:	70e6                	ld	ra,120(sp)
ffffffffc0204fc4:	8522                	mv	a0,s0
ffffffffc0204fc6:	7446                	ld	s0,112(sp)
ffffffffc0204fc8:	69e6                	ld	s3,88(sp)
ffffffffc0204fca:	6109                	addi	sp,sp,128
ffffffffc0204fcc:	8082                	ret
        last_pid = 1;
ffffffffc0204fce:	4785                	li	a5,1
ffffffffc0204fd0:	c11c                	sw	a5,0(a0)
        goto inside;
ffffffffc0204fd2:	4405                	li	s0,1
ffffffffc0204fd4:	000b1897          	auipc	a7,0xb1
ffffffffc0204fd8:	c1488893          	addi	a7,a7,-1004 # ffffffffc02b5be8 <next_safe.0>
    return listelm->next;
ffffffffc0204fdc:	000b5497          	auipc	s1,0xb5
ffffffffc0204fe0:	02c48493          	addi	s1,s1,44 # ffffffffc02ba008 <proc_list>
ffffffffc0204fe4:	0084b303          	ld	t1,8(s1)
        next_safe = MAX_PID;
ffffffffc0204fe8:	6789                	lui	a5,0x2
ffffffffc0204fea:	00f8a023          	sw	a5,0(a7)
ffffffffc0204fee:	86a2                	mv	a3,s0
ffffffffc0204ff0:	4581                	li	a1,0
        while ((le = list_next(le)) != list)
ffffffffc0204ff2:	04930563          	beq	t1,s1,ffffffffc020503c <do_fork+0x3b2>
ffffffffc0204ff6:	882e                	mv	a6,a1
ffffffffc0204ff8:	879a                	mv	a5,t1
ffffffffc0204ffa:	6609                	lui	a2,0x2
ffffffffc0204ffc:	a811                	j	ffffffffc0205010 <do_fork+0x386>
            else if (proc->pid > last_pid && next_safe > proc->pid)
ffffffffc0204ffe:	00e6d663          	bge	a3,a4,ffffffffc020500a <do_fork+0x380>
ffffffffc0205002:	00c75463          	bge	a4,a2,ffffffffc020500a <do_fork+0x380>
                next_safe = proc->pid;
ffffffffc0205006:	863a                	mv	a2,a4
            else if (proc->pid > last_pid && next_safe > proc->pid)
ffffffffc0205008:	4805                	li	a6,1
ffffffffc020500a:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc020500c:	02978463          	beq	a5,s1,ffffffffc0205034 <do_fork+0x3aa>
            if (proc->pid == last_pid)
ffffffffc0205010:	f3c7a703          	lw	a4,-196(a5) # 1f3c <_binary_obj___user_softint_out_size-0x748c>
ffffffffc0205014:	fee695e3          	bne	a3,a4,ffffffffc0204ffe <do_fork+0x374>
                if (++last_pid >= next_safe)
ffffffffc0205018:	2685                	addiw	a3,a3,1
ffffffffc020501a:	08c6d863          	bge	a3,a2,ffffffffc02050aa <do_fork+0x420>
ffffffffc020501e:	4585                	li	a1,1
ffffffffc0205020:	b7ed                	j	ffffffffc020500a <do_fork+0x380>
        proc->pgdir = boot_pgdir_pa;
ffffffffc0205022:	000b5797          	auipc	a5,0xb5
ffffffffc0205026:	0567b783          	ld	a5,86(a5) # ffffffffc02ba078 <boot_pgdir_pa>
        proc->mm = NULL;
ffffffffc020502a:	020ab423          	sd	zero,40(s5)
        proc->pgdir = boot_pgdir_pa;
ffffffffc020502e:	0afab423          	sd	a5,168(s5)
    if (ret != 0) {
ffffffffc0205032:	b391                	j	ffffffffc0204d76 <do_fork+0xec>
ffffffffc0205034:	00080463          	beqz	a6,ffffffffc020503c <do_fork+0x3b2>
ffffffffc0205038:	00c8a023          	sw	a2,0(a7)
ffffffffc020503c:	f00581e3          	beqz	a1,ffffffffc0204f3e <do_fork+0x2b4>
ffffffffc0205040:	c114                	sw	a3,0(a0)
            else if (proc->pid > last_pid && next_safe > proc->pid)
ffffffffc0205042:	8436                	mv	s0,a3
ffffffffc0205044:	bded                	j	ffffffffc0204f3e <do_fork+0x2b4>
        intr_disable();
ffffffffc0205046:	8e1fb0ef          	jal	ffffffffc0200926 <intr_disable>
    if (nr_process >= MAX_PROCESS) {
ffffffffc020504a:	0009a703          	lw	a4,0(s3)
ffffffffc020504e:	6785                	lui	a5,0x1
ffffffffc0205050:	06f74363          	blt	a4,a5,ffffffffc02050b6 <do_fork+0x42c>
        struct mm_struct *mm = proc->mm;
ffffffffc0205054:	028ab403          	ld	s0,40(s5)
        bool release_mm = mm != NULL && mm_count_dec(mm) == 0;
ffffffffc0205058:	c411                	beqz	s0,ffffffffc0205064 <do_fork+0x3da>
    mm->mm_count -= 1;
ffffffffc020505a:	581c                	lw	a5,48(s0)
ffffffffc020505c:	fff7871b          	addiw	a4,a5,-1 # fff <_binary_obj___user_softint_out_size-0x83c9>
ffffffffc0205060:	d818                	sw	a4,48(s0)
ffffffffc0205062:	c701                	beqz	a4,ffffffffc020506a <do_fork+0x3e0>
        intr_enable();
ffffffffc0205064:	8bdfb0ef          	jal	ffffffffc0200920 <intr_enable>
        if (release_mm) {
ffffffffc0205068:	bb49                	j	ffffffffc0204dfa <do_fork+0x170>
ffffffffc020506a:	8b7fb0ef          	jal	ffffffffc0200920 <intr_enable>
            exit_mmap(mm);
ffffffffc020506e:	8522                	mv	a0,s0
ffffffffc0205070:	b07fe0ef          	jal	ffffffffc0203b76 <exit_mmap>
            put_pgdir(mm);
ffffffffc0205074:	8522                	mv	a0,s0
ffffffffc0205076:	d66ff0ef          	jal	ffffffffc02045dc <put_pgdir>
            mm_destroy(mm);
ffffffffc020507a:	8522                	mv	a0,s0
ffffffffc020507c:	955fe0ef          	jal	ffffffffc02039d0 <mm_destroy>
ffffffffc0205080:	bbad                	j	ffffffffc0204dfa <do_fork+0x170>
            mm_destroy(mm);
ffffffffc0205082:	855e                	mv	a0,s7
ffffffffc0205084:	94dfe0ef          	jal	ffffffffc02039d0 <mm_destroy>
    ret = copy_mm(clone_flags, proc);
ffffffffc0205088:	5471                	li	s0,-4
ffffffffc020508a:	bb8d                	j	ffffffffc0204dfc <do_fork+0x172>
ffffffffc020508c:	895fb0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0205090:	bf39                	j	ffffffffc0204fae <do_fork+0x324>
    int ret = setup_kstack(proc);
ffffffffc0205092:	5471                	li	s0,-4
ffffffffc0205094:	b355                	j	ffffffffc0204e38 <do_fork+0x1ae>
        intr_disable();
ffffffffc0205096:	891fb0ef          	jal	ffffffffc0200926 <intr_disable>
        ret = dup_mmap(mm, oldmm);
ffffffffc020509a:	85ea                	mv	a1,s10
ffffffffc020509c:	855e                	mv	a0,s7
ffffffffc020509e:	a53fe0ef          	jal	ffffffffc0203af0 <dup_mmap>
ffffffffc02050a2:	842a                	mv	s0,a0
        intr_enable();
ffffffffc02050a4:	87dfb0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc02050a8:	b535                	j	ffffffffc0204ed4 <do_fork+0x24a>
                    if (last_pid >= MAX_PID)
ffffffffc02050aa:	6789                	lui	a5,0x2
ffffffffc02050ac:	00f6c363          	blt	a3,a5,ffffffffc02050b2 <do_fork+0x428>
                        last_pid = 1;
ffffffffc02050b0:	4685                	li	a3,1
                    goto repeat;
ffffffffc02050b2:	4585                	li	a1,1
ffffffffc02050b4:	bf3d                	j	ffffffffc0204ff2 <do_fork+0x368>
        return 1;
ffffffffc02050b6:	4905                	li	s2,1
ffffffffc02050b8:	bda1                	j	ffffffffc0204f10 <do_fork+0x286>
        return -E_NO_FREE_PROC;
ffffffffc02050ba:	546d                	li	s0,-5
ffffffffc02050bc:	b719                	j	ffffffffc0204fc2 <do_fork+0x338>
ffffffffc02050be:	74a6                	ld	s1,104(sp)
ffffffffc02050c0:	7906                	ld	s2,96(sp)
ffffffffc02050c2:	6aa6                	ld	s5,72(sp)
        return -E_NO_MEM;
ffffffffc02050c4:	5471                	li	s0,-4
ffffffffc02050c6:	bdf5                	j	ffffffffc0204fc2 <do_fork+0x338>
ffffffffc02050c8:	00002617          	auipc	a2,0x2
ffffffffc02050cc:	25060613          	addi	a2,a2,592 # ffffffffc0207318 <etext+0xd4a>
ffffffffc02050d0:	07400593          	li	a1,116
ffffffffc02050d4:	00002517          	auipc	a0,0x2
ffffffffc02050d8:	26c50513          	addi	a0,a0,620 # ffffffffc0207340 <etext+0xd72>
ffffffffc02050dc:	b62fb0ef          	jal	ffffffffc020043e <__panic>
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc02050e0:	86be                	mv	a3,a5
ffffffffc02050e2:	00002617          	auipc	a2,0x2
ffffffffc02050e6:	2d660613          	addi	a2,a2,726 # ffffffffc02073b8 <etext+0xdea>
ffffffffc02050ea:	1a200593          	li	a1,418
ffffffffc02050ee:	00003517          	auipc	a0,0x3
ffffffffc02050f2:	d5250513          	addi	a0,a0,-686 # ffffffffc0207e40 <etext+0x1872>
ffffffffc02050f6:	b48fb0ef          	jal	ffffffffc020043e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc02050fa:	00002617          	auipc	a2,0x2
ffffffffc02050fe:	2e660613          	addi	a2,a2,742 # ffffffffc02073e0 <etext+0xe12>
ffffffffc0205102:	06c00593          	li	a1,108
ffffffffc0205106:	00002517          	auipc	a0,0x2
ffffffffc020510a:	23a50513          	addi	a0,a0,570 # ffffffffc0207340 <etext+0xd72>
ffffffffc020510e:	b30fb0ef          	jal	ffffffffc020043e <__panic>
    return pa2page(PADDR(kva));
ffffffffc0205112:	00002617          	auipc	a2,0x2
ffffffffc0205116:	2a660613          	addi	a2,a2,678 # ffffffffc02073b8 <etext+0xdea>
ffffffffc020511a:	07a00593          	li	a1,122
ffffffffc020511e:	00002517          	auipc	a0,0x2
ffffffffc0205122:	22250513          	addi	a0,a0,546 # ffffffffc0207340 <etext+0xd72>
ffffffffc0205126:	b18fb0ef          	jal	ffffffffc020043e <__panic>
        panic("Unlock failed.\n");
ffffffffc020512a:	00003617          	auipc	a2,0x3
ffffffffc020512e:	cee60613          	addi	a2,a2,-786 # ffffffffc0207e18 <etext+0x184a>
ffffffffc0205132:	04000593          	li	a1,64
ffffffffc0205136:	00003517          	auipc	a0,0x3
ffffffffc020513a:	cf250513          	addi	a0,a0,-782 # ffffffffc0207e28 <etext+0x185a>
ffffffffc020513e:	b00fb0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0205142 <kernel_thread>:
{
ffffffffc0205142:	7129                	addi	sp,sp,-320
ffffffffc0205144:	fa22                	sd	s0,304(sp)
ffffffffc0205146:	f626                	sd	s1,296(sp)
ffffffffc0205148:	f24a                	sd	s2,288(sp)
ffffffffc020514a:	84ae                	mv	s1,a1
ffffffffc020514c:	892a                	mv	s2,a0
ffffffffc020514e:	8432                	mv	s0,a2
    memset(&tf, 0, sizeof(tf));
ffffffffc0205150:	4581                	li	a1,0
ffffffffc0205152:	12000613          	li	a2,288
ffffffffc0205156:	850a                	mv	a0,sp
{
ffffffffc0205158:	fe06                	sd	ra,312(sp)
    memset(&tf, 0, sizeof(tf));
ffffffffc020515a:	44a010ef          	jal	ffffffffc02065a4 <memset>
    tf.epc = (uintptr_t)kernel_thread_entry;
ffffffffc020515e:	fffff797          	auipc	a5,0xfffff
ffffffffc0205162:	3f478793          	addi	a5,a5,1012 # ffffffffc0204552 <kernel_thread_entry>
    tf.gpr.s0 = (uintptr_t)fn;
ffffffffc0205166:	e0ca                	sd	s2,64(sp)
    tf.gpr.s1 = (uintptr_t)arg;
ffffffffc0205168:	e4a6                	sd	s1,72(sp)
    tf.epc = (uintptr_t)kernel_thread_entry;
ffffffffc020516a:	e63e                	sd	a5,264(sp)
    tf.status = (read_csr(sstatus) |
ffffffffc020516c:	100027f3          	csrr	a5,sstatus
                 & ~(uintptr_t)SSTATUS_SIE;
ffffffffc0205170:	9bf5                	andi	a5,a5,-3
ffffffffc0205172:	1207e793          	ori	a5,a5,288
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc0205176:	860a                	mv	a2,sp
ffffffffc0205178:	10046513          	ori	a0,s0,256
ffffffffc020517c:	4581                	li	a1,0
    tf.status = (read_csr(sstatus) |
ffffffffc020517e:	e23e                	sd	a5,256(sp)
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc0205180:	b0bff0ef          	jal	ffffffffc0204c8a <do_fork>
}
ffffffffc0205184:	70f2                	ld	ra,312(sp)
ffffffffc0205186:	7452                	ld	s0,304(sp)
ffffffffc0205188:	74b2                	ld	s1,296(sp)
ffffffffc020518a:	7912                	ld	s2,288(sp)
ffffffffc020518c:	6131                	addi	sp,sp,320
ffffffffc020518e:	8082                	ret

ffffffffc0205190 <do_exit>:
{
ffffffffc0205190:	7179                	addi	sp,sp,-48
ffffffffc0205192:	f022                	sd	s0,32(sp)
    if (current == idleproc || current == initproc) {
ffffffffc0205194:	000b5417          	auipc	s0,0xb5
ffffffffc0205198:	f1440413          	addi	s0,s0,-236 # ffffffffc02ba0a8 <current>
ffffffffc020519c:	601c                	ld	a5,0(s0)
{
ffffffffc020519e:	f406                	sd	ra,40(sp)
ffffffffc02051a0:	e44e                	sd	s3,8(sp)
    if (current == idleproc || current == initproc) {
ffffffffc02051a2:	000b5717          	auipc	a4,0xb5
ffffffffc02051a6:	f1673703          	ld	a4,-234(a4) # ffffffffc02ba0b8 <idleproc>
ffffffffc02051aa:	0ee78063          	beq	a5,a4,ffffffffc020528a <do_exit+0xfa>
ffffffffc02051ae:	000b5997          	auipc	s3,0xb5
ffffffffc02051b2:	f0298993          	addi	s3,s3,-254 # ffffffffc02ba0b0 <initproc>
ffffffffc02051b6:	0009b703          	ld	a4,0(s3)
ffffffffc02051ba:	0ce78863          	beq	a5,a4,ffffffffc020528a <do_exit+0xfa>
ffffffffc02051be:	e84a                	sd	s2,16(sp)
ffffffffc02051c0:	ec26                	sd	s1,24(sp)
ffffffffc02051c2:	e052                	sd	s4,0(sp)
ffffffffc02051c4:	892a                	mv	s2,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02051c6:	100027f3          	csrr	a5,sstatus
ffffffffc02051ca:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02051cc:	4a01                	li	s4,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02051ce:	0e079a63          	bnez	a5,ffffffffc02052c2 <do_exit+0x132>
    struct mm_struct *mm = current->mm;
ffffffffc02051d2:	601c                	ld	a5,0(s0)
ffffffffc02051d4:	7784                	ld	s1,40(a5)
    if (mm != NULL) {
ffffffffc02051d6:	cc85                	beqz	s1,ffffffffc020520e <do_exit+0x7e>
            ((boot_pgdir_pa >> RISCV_PGSHIFT) & SATP64_PPN);
ffffffffc02051d8:	000b5697          	auipc	a3,0xb5
ffffffffc02051dc:	ea068693          	addi	a3,a3,-352 # ffffffffc02ba078 <boot_pgdir_pa>
ffffffffc02051e0:	629c                	ld	a5,0(a3)
ffffffffc02051e2:	577d                	li	a4,-1
ffffffffc02051e4:	01475613          	srli	a2,a4,0x14
ffffffffc02051e8:	83b1                	srli	a5,a5,0xc
ffffffffc02051ea:	8ff1                	and	a5,a5,a2
        uint64_t satp_value =
ffffffffc02051ec:	177e                	slli	a4,a4,0x3f
ffffffffc02051ee:	8fd9                	or	a5,a5,a4
        write_csr(satp, satp_value);
ffffffffc02051f0:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma" ::: "memory");
ffffffffc02051f4:	12000073          	sfence.vma
ffffffffc02051f8:	589c                	lw	a5,48(s1)
        current->pgdir = boot_pgdir_pa;
ffffffffc02051fa:	6010                	ld	a2,0(s0)
ffffffffc02051fc:	6294                	ld	a3,0(a3)
ffffffffc02051fe:	fff7871b          	addiw	a4,a5,-1
ffffffffc0205202:	f654                	sd	a3,168(a2)
ffffffffc0205204:	d898                	sw	a4,48(s1)
        if (mm_count_dec(mm) == 0) {
ffffffffc0205206:	cf71                	beqz	a4,ffffffffc02052e2 <do_exit+0x152>
        current->mm = NULL;
ffffffffc0205208:	601c                	ld	a5,0(s0)
ffffffffc020520a:	0207b423          	sd	zero,40(a5)
    current->state = PROC_ZOMBIE;
ffffffffc020520e:	601c                	ld	a5,0(s0)
ffffffffc0205210:	470d                	li	a4,3
    struct proc_struct *parent = current->parent;
ffffffffc0205212:	7388                	ld	a0,32(a5)
    current->state = PROC_ZOMBIE;
ffffffffc0205214:	c398                	sw	a4,0(a5)
    current->exit_code = error_code;
ffffffffc0205216:	0f27a423          	sw	s2,232(a5)
    if (parent != NULL && parent->state == PROC_SLEEPING &&
ffffffffc020521a:	c509                	beqz	a0,ffffffffc0205224 <do_exit+0x94>
ffffffffc020521c:	4118                	lw	a4,0(a0)
ffffffffc020521e:	4785                	li	a5,1
ffffffffc0205220:	08f70763          	beq	a4,a5,ffffffffc02052ae <do_exit+0x11e>
    struct proc_struct *first_child = current->cptr;
ffffffffc0205224:	00043803          	ld	a6,0(s0)
ffffffffc0205228:	0f083603          	ld	a2,240(a6) # fffffffffffff0f0 <end+0x3fd45020>
    if (first_child != NULL) {
ffffffffc020522c:	ce1d                	beqz	a2,ffffffffc020526a <do_exit+0xda>
            child->parent = initproc;
ffffffffc020522e:	0009b503          	ld	a0,0(s3)
        for (struct proc_struct *child = first_child; child != NULL;
ffffffffc0205232:	87b2                	mv	a5,a2
        bool has_zombie = 0;
ffffffffc0205234:	4581                	li	a1,0
            if (child->state == PROC_ZOMBIE) {
ffffffffc0205236:	468d                	li	a3,3
ffffffffc0205238:	a011                	j	ffffffffc020523c <do_exit+0xac>
             child = child->optr) {
ffffffffc020523a:	87ba                	mv	a5,a4
            if (child->state == PROC_ZOMBIE) {
ffffffffc020523c:	4398                	lw	a4,0(a5)
            child->parent = initproc;
ffffffffc020523e:	f388                	sd	a0,32(a5)
            if (child->state == PROC_ZOMBIE) {
ffffffffc0205240:	00d71363          	bne	a4,a3,ffffffffc0205246 <do_exit+0xb6>
                has_zombie = 1;
ffffffffc0205244:	4585                	li	a1,1
             child = child->optr) {
ffffffffc0205246:	1007b703          	ld	a4,256(a5)
        for (struct proc_struct *child = first_child; child != NULL;
ffffffffc020524a:	fb65                	bnez	a4,ffffffffc020523a <do_exit+0xaa>
        last_child->optr = initproc->cptr;
ffffffffc020524c:	7978                	ld	a4,240(a0)
        first_child->yptr = NULL;
ffffffffc020524e:	0e063c23          	sd	zero,248(a2)
        last_child->optr = initproc->cptr;
ffffffffc0205252:	10e7b023          	sd	a4,256(a5)
        if (initproc->cptr != NULL) {
ffffffffc0205256:	c311                	beqz	a4,ffffffffc020525a <do_exit+0xca>
            initproc->cptr->yptr = last_child;
ffffffffc0205258:	ff7c                	sd	a5,248(a4)
        initproc->cptr = first_child;
ffffffffc020525a:	f970                	sd	a2,240(a0)
        current->cptr = NULL;
ffffffffc020525c:	0e083823          	sd	zero,240(a6)
        if (has_zombie && initproc->state == PROC_SLEEPING &&
ffffffffc0205260:	c589                	beqz	a1,ffffffffc020526a <do_exit+0xda>
ffffffffc0205262:	4118                	lw	a4,0(a0)
ffffffffc0205264:	4785                	li	a5,1
ffffffffc0205266:	06f70263          	beq	a4,a5,ffffffffc02052ca <do_exit+0x13a>
    if (flag)
ffffffffc020526a:	020a1f63          	bnez	s4,ffffffffc02052a8 <do_exit+0x118>
    schedule();
ffffffffc020526e:	2c7000ef          	jal	ffffffffc0205d34 <schedule>
    panic("do_exit: zombie process resumed");
ffffffffc0205272:	00003617          	auipc	a2,0x3
ffffffffc0205276:	c6e60613          	addi	a2,a2,-914 # ffffffffc0207ee0 <etext+0x1912>
ffffffffc020527a:	32a00593          	li	a1,810
ffffffffc020527e:	00003517          	auipc	a0,0x3
ffffffffc0205282:	bc250513          	addi	a0,a0,-1086 # ffffffffc0207e40 <etext+0x1872>
ffffffffc0205286:	9b8fb0ef          	jal	ffffffffc020043e <__panic>
        panic("do_exit: idleproc or initproc cannot exit");
ffffffffc020528a:	00003617          	auipc	a2,0x3
ffffffffc020528e:	c2660613          	addi	a2,a2,-986 # ffffffffc0207eb0 <etext+0x18e2>
ffffffffc0205292:	2e900593          	li	a1,745
ffffffffc0205296:	00003517          	auipc	a0,0x3
ffffffffc020529a:	baa50513          	addi	a0,a0,-1110 # ffffffffc0207e40 <etext+0x1872>
ffffffffc020529e:	ec26                	sd	s1,24(sp)
ffffffffc02052a0:	e84a                	sd	s2,16(sp)
ffffffffc02052a2:	e052                	sd	s4,0(sp)
ffffffffc02052a4:	99afb0ef          	jal	ffffffffc020043e <__panic>
        intr_enable();
ffffffffc02052a8:	e78fb0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc02052ac:	b7c9                	j	ffffffffc020526e <do_exit+0xde>
    if (parent != NULL && parent->state == PROC_SLEEPING &&
ffffffffc02052ae:	0ec52703          	lw	a4,236(a0)
ffffffffc02052b2:	800007b7          	lui	a5,0x80000
ffffffffc02052b6:	0785                	addi	a5,a5,1 # ffffffff80000001 <_binary_obj___user_matrix_out_size+0xffffffff7fff4791>
ffffffffc02052b8:	f6f716e3          	bne	a4,a5,ffffffffc0205224 <do_exit+0x94>
        wakeup_proc(parent);
ffffffffc02052bc:	175000ef          	jal	ffffffffc0205c30 <wakeup_proc>
ffffffffc02052c0:	b795                	j	ffffffffc0205224 <do_exit+0x94>
        intr_disable();
ffffffffc02052c2:	e64fb0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc02052c6:	4a05                	li	s4,1
ffffffffc02052c8:	b729                	j	ffffffffc02051d2 <do_exit+0x42>
        if (has_zombie && initproc->state == PROC_SLEEPING &&
ffffffffc02052ca:	0ec52703          	lw	a4,236(a0)
ffffffffc02052ce:	800007b7          	lui	a5,0x80000
ffffffffc02052d2:	0785                	addi	a5,a5,1 # ffffffff80000001 <_binary_obj___user_matrix_out_size+0xffffffff7fff4791>
ffffffffc02052d4:	f8f71be3          	bne	a4,a5,ffffffffc020526a <do_exit+0xda>
            wakeup_proc(initproc);
ffffffffc02052d8:	159000ef          	jal	ffffffffc0205c30 <wakeup_proc>
    if (flag)
ffffffffc02052dc:	f80a09e3          	beqz	s4,ffffffffc020526e <do_exit+0xde>
ffffffffc02052e0:	b7e1                	j	ffffffffc02052a8 <do_exit+0x118>
            exit_mmap(mm);
ffffffffc02052e2:	8526                	mv	a0,s1
ffffffffc02052e4:	893fe0ef          	jal	ffffffffc0203b76 <exit_mmap>
            put_pgdir(mm);
ffffffffc02052e8:	8526                	mv	a0,s1
ffffffffc02052ea:	af2ff0ef          	jal	ffffffffc02045dc <put_pgdir>
            mm_destroy(mm);
ffffffffc02052ee:	8526                	mv	a0,s1
ffffffffc02052f0:	ee0fe0ef          	jal	ffffffffc02039d0 <mm_destroy>
ffffffffc02052f4:	bf11                	j	ffffffffc0205208 <do_exit+0x78>

ffffffffc02052f6 <do_wait>:
    if (pid < 0) {
ffffffffc02052f6:	20054263          	bltz	a0,ffffffffc02054fa <do_wait+0x204>
{
ffffffffc02052fa:	711d                	addi	sp,sp,-96
ffffffffc02052fc:	e4a6                	sd	s1,72(sp)
ffffffffc02052fe:	e0ca                	sd	s2,64(sp)
ffffffffc0205300:	ec86                	sd	ra,88(sp)
ffffffffc0205302:	ec5e                	sd	s7,24(sp)
ffffffffc0205304:	84aa                	mv	s1,a0
ffffffffc0205306:	892e                	mv	s2,a1
    if (code_store != NULL &&
ffffffffc0205308:	1a058063          	beqz	a1,ffffffffc02054a8 <do_wait+0x1b2>
        !user_mem_check(current->mm, (uintptr_t)code_store,
ffffffffc020530c:	000b5b97          	auipc	s7,0xb5
ffffffffc0205310:	d9cb8b93          	addi	s7,s7,-612 # ffffffffc02ba0a8 <current>
ffffffffc0205314:	000bb783          	ld	a5,0(s7)
ffffffffc0205318:	4685                	li	a3,1
ffffffffc020531a:	4611                	li	a2,4
ffffffffc020531c:	7788                	ld	a0,40(a5)
ffffffffc020531e:	bfdfe0ef          	jal	ffffffffc0203f1a <user_mem_check>
    if (code_store != NULL &&
ffffffffc0205322:	1c050563          	beqz	a0,ffffffffc02054ec <do_wait+0x1f6>
ffffffffc0205326:	e8a2                	sd	s0,80(sp)
ffffffffc0205328:	fc4e                	sd	s3,56(sp)
ffffffffc020532a:	f852                	sd	s4,48(sp)
ffffffffc020532c:	f456                	sd	s5,40(sp)
ffffffffc020532e:	f05a                	sd	s6,32(sp)
ffffffffc0205330:	e862                	sd	s8,16(sp)
    if (0 < pid && pid < MAX_PID)
ffffffffc0205332:	6989                	lui	s3,0x2
ffffffffc0205334:	00048b1b          	sext.w	s6,s1
ffffffffc0205338:	fff48a9b          	addiw	s5,s1,-1
ffffffffc020533c:	19f9                	addi	s3,s3,-2 # 1ffe <_binary_obj___user_softint_out_size-0x73ca>
        if (child->state != PROC_ZOMBIE) {
ffffffffc020533e:	4a0d                	li	s4,3
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205340:	100027f3          	csrr	a5,sstatus
ffffffffc0205344:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0205346:	4c01                	li	s8,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205348:	efd1                	bnez	a5,ffffffffc02053e4 <do_wait+0xee>
        if ((current->flags & PF_EXITING) != 0) {
ffffffffc020534a:	000bb703          	ld	a4,0(s7)
ffffffffc020534e:	0b072783          	lw	a5,176(a4)
ffffffffc0205352:	8b85                	andi	a5,a5,1
ffffffffc0205354:	18079e63          	bnez	a5,ffffffffc02054f0 <do_wait+0x1fa>
        if (pid > 0) {
ffffffffc0205358:	c8d1                	beqz	s1,ffffffffc02053ec <do_wait+0xf6>
    if (0 < pid && pid < MAX_PID)
ffffffffc020535a:	0359e863          	bltu	s3,s5,ffffffffc020538a <do_wait+0x94>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc020535e:	45a9                	li	a1,10
ffffffffc0205360:	855a                	mv	a0,s6
ffffffffc0205362:	587000ef          	jal	ffffffffc02060e8 <hash32>
ffffffffc0205366:	02051793          	slli	a5,a0,0x20
ffffffffc020536a:	01c7d513          	srli	a0,a5,0x1c
ffffffffc020536e:	000b1797          	auipc	a5,0xb1
ffffffffc0205372:	c9a78793          	addi	a5,a5,-870 # ffffffffc02b6008 <hash_list>
ffffffffc0205376:	953e                	add	a0,a0,a5
ffffffffc0205378:	87aa                	mv	a5,a0
        while ((le = list_next(le)) != list)
ffffffffc020537a:	a029                	j	ffffffffc0205384 <do_wait+0x8e>
            if (proc->pid == pid)
ffffffffc020537c:	f2c7a703          	lw	a4,-212(a5)
ffffffffc0205380:	02970463          	beq	a4,s1,ffffffffc02053a8 <do_wait+0xb2>
ffffffffc0205384:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0205386:	fef51be3          	bne	a0,a5,ffffffffc020537c <do_wait+0x86>
    if (flag)
ffffffffc020538a:	140c1d63          	bnez	s8,ffffffffc02054e4 <do_wait+0x1ee>
        return -E_BAD_PROC;
ffffffffc020538e:	5579                	li	a0,-2
ffffffffc0205390:	6446                	ld	s0,80(sp)
ffffffffc0205392:	79e2                	ld	s3,56(sp)
ffffffffc0205394:	7a42                	ld	s4,48(sp)
ffffffffc0205396:	7aa2                	ld	s5,40(sp)
ffffffffc0205398:	7b02                	ld	s6,32(sp)
ffffffffc020539a:	6c42                	ld	s8,16(sp)
}
ffffffffc020539c:	60e6                	ld	ra,88(sp)
ffffffffc020539e:	64a6                	ld	s1,72(sp)
ffffffffc02053a0:	6906                	ld	s2,64(sp)
ffffffffc02053a2:	6be2                	ld	s7,24(sp)
ffffffffc02053a4:	6125                	addi	sp,sp,96
ffffffffc02053a6:	8082                	ret
            if (child != NULL && child->parent != current) {
ffffffffc02053a8:	f487b683          	ld	a3,-184(a5)
ffffffffc02053ac:	000bb703          	ld	a4,0(s7)
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc02053b0:	f2878413          	addi	s0,a5,-216
            if (child != NULL && child->parent != current) {
ffffffffc02053b4:	fce69be3          	bne	a3,a4,ffffffffc020538a <do_wait+0x94>
        if (child->state != PROC_ZOMBIE) {
ffffffffc02053b8:	f287a783          	lw	a5,-216(a5)
ffffffffc02053bc:	05478363          	beq	a5,s4,ffffffffc0205402 <do_wait+0x10c>
            current->state = PROC_SLEEPING;
ffffffffc02053c0:	000bb703          	ld	a4,0(s7)
            current->wait_state = WT_CHILD;
ffffffffc02053c4:	800007b7          	lui	a5,0x80000
ffffffffc02053c8:	0785                	addi	a5,a5,1 # ffffffff80000001 <_binary_obj___user_matrix_out_size+0xffffffff7fff4791>
            current->state = PROC_SLEEPING;
ffffffffc02053ca:	4685                	li	a3,1
ffffffffc02053cc:	c314                	sw	a3,0(a4)
            current->wait_state = WT_CHILD;
ffffffffc02053ce:	0ef72623          	sw	a5,236(a4)
ffffffffc02053d2:	0e0c1963          	bnez	s8,ffffffffc02054c4 <do_wait+0x1ce>
            schedule();
ffffffffc02053d6:	15f000ef          	jal	ffffffffc0205d34 <schedule>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02053da:	100027f3          	csrr	a5,sstatus
ffffffffc02053de:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02053e0:	4c01                	li	s8,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02053e2:	d7a5                	beqz	a5,ffffffffc020534a <do_wait+0x54>
        intr_disable();
ffffffffc02053e4:	d42fb0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc02053e8:	4c05                	li	s8,1
ffffffffc02053ea:	b785                	j	ffffffffc020534a <do_wait+0x54>
            child = current->cptr;
ffffffffc02053ec:	7b74                	ld	a3,240(a4)
            for (struct proc_struct *p = child; p != NULL; p = p->optr) {
ffffffffc02053ee:	ded1                	beqz	a3,ffffffffc020538a <do_wait+0x94>
ffffffffc02053f0:	8436                	mv	s0,a3
                if (p->state == PROC_ZOMBIE) {
ffffffffc02053f2:	470d                	li	a4,3
ffffffffc02053f4:	a021                	j	ffffffffc02053fc <do_wait+0x106>
            for (struct proc_struct *p = child; p != NULL; p = p->optr) {
ffffffffc02053f6:	10043403          	ld	s0,256(s0)
ffffffffc02053fa:	c071                	beqz	s0,ffffffffc02054be <do_wait+0x1c8>
                if (p->state == PROC_ZOMBIE) {
ffffffffc02053fc:	401c                	lw	a5,0(s0)
ffffffffc02053fe:	fee79ce3          	bne	a5,a4,ffffffffc02053f6 <do_wait+0x100>
        if (code_store != NULL) {
ffffffffc0205402:	02090563          	beqz	s2,ffffffffc020542c <do_wait+0x136>
            int exit_code = child->exit_code;
ffffffffc0205406:	0e842783          	lw	a5,232(s0)
ffffffffc020540a:	c63e                	sw	a5,12(sp)
    if (flag)
ffffffffc020540c:	0a0c1f63          	bnez	s8,ffffffffc02054ca <do_wait+0x1d4>
            int ret = copy_to_user_checked(current->mm, code_store,
ffffffffc0205410:	000bb783          	ld	a5,0(s7)
ffffffffc0205414:	4691                	li	a3,4
ffffffffc0205416:	0070                	addi	a2,sp,12
ffffffffc0205418:	7788                	ld	a0,40(a5)
ffffffffc020541a:	85ca                	mv	a1,s2
ffffffffc020541c:	ea3fe0ef          	jal	ffffffffc02042be <copy_to_user_checked>
            if (ret != 0) {
ffffffffc0205420:	f925                	bnez	a0,ffffffffc0205390 <do_wait+0x9a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205422:	100027f3          	csrr	a5,sstatus
ffffffffc0205426:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0205428:	4c01                	li	s8,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020542a:	ebcd                	bnez	a5,ffffffffc02054dc <do_wait+0x1e6>
    __list_del(listelm->prev, listelm->next);
ffffffffc020542c:	6c74                	ld	a3,216(s0)
ffffffffc020542e:	7078                	ld	a4,224(s0)
    if (proc->optr != NULL)
ffffffffc0205430:	10043783          	ld	a5,256(s0)
    prev->next = next;
ffffffffc0205434:	e698                	sd	a4,8(a3)
    next->prev = prev;
ffffffffc0205436:	e314                	sd	a3,0(a4)
    __list_del(listelm->prev, listelm->next);
ffffffffc0205438:	6474                	ld	a3,200(s0)
ffffffffc020543a:	6878                	ld	a4,208(s0)
    prev->next = next;
ffffffffc020543c:	e698                	sd	a4,8(a3)
    next->prev = prev;
ffffffffc020543e:	e314                	sd	a3,0(a4)
ffffffffc0205440:	c399                	beqz	a5,ffffffffc0205446 <do_wait+0x150>
        proc->optr->yptr = proc->yptr;
ffffffffc0205442:	7c78                	ld	a4,248(s0)
ffffffffc0205444:	fff8                	sd	a4,248(a5)
    if (proc->yptr != NULL)
ffffffffc0205446:	7c78                	ld	a4,248(s0)
ffffffffc0205448:	c759                	beqz	a4,ffffffffc02054d6 <do_wait+0x1e0>
        proc->yptr->optr = proc->optr;
ffffffffc020544a:	10f73023          	sd	a5,256(a4)
    nr_process--;
ffffffffc020544e:	000b5717          	auipc	a4,0xb5
ffffffffc0205452:	c5270713          	addi	a4,a4,-942 # ffffffffc02ba0a0 <nr_process>
ffffffffc0205456:	431c                	lw	a5,0(a4)
ffffffffc0205458:	37fd                	addiw	a5,a5,-1
ffffffffc020545a:	c31c                	sw	a5,0(a4)
    if (flag)
ffffffffc020545c:	060c1a63          	bnez	s8,ffffffffc02054d0 <do_wait+0x1da>
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0205460:	6814                	ld	a3,16(s0)
    return pa2page(PADDR(kva));
ffffffffc0205462:	c02007b7          	lui	a5,0xc0200
ffffffffc0205466:	08f6ef63          	bltu	a3,a5,ffffffffc0205504 <do_wait+0x20e>
ffffffffc020546a:	000b5797          	auipc	a5,0xb5
ffffffffc020546e:	c1e7b783          	ld	a5,-994(a5) # ffffffffc02ba088 <va_pa_offset>
ffffffffc0205472:	8e9d                	sub	a3,a3,a5
    if (PPN(pa) >= npage)
ffffffffc0205474:	82b1                	srli	a3,a3,0xc
ffffffffc0205476:	000b5797          	auipc	a5,0xb5
ffffffffc020547a:	c1a7b783          	ld	a5,-998(a5) # ffffffffc02ba090 <npage>
ffffffffc020547e:	08f6ff63          	bgeu	a3,a5,ffffffffc020551c <do_wait+0x226>
    return &pages[PPN(pa) - nbase];
ffffffffc0205482:	00004797          	auipc	a5,0x4
ffffffffc0205486:	9d67b783          	ld	a5,-1578(a5) # ffffffffc0208e58 <nbase>
ffffffffc020548a:	8e9d                	sub	a3,a3,a5
ffffffffc020548c:	069a                	slli	a3,a3,0x6
ffffffffc020548e:	000b5517          	auipc	a0,0xb5
ffffffffc0205492:	c0a53503          	ld	a0,-1014(a0) # ffffffffc02ba098 <pages>
ffffffffc0205496:	9536                	add	a0,a0,a3
ffffffffc0205498:	4589                	li	a1,2
ffffffffc020549a:	a6bfc0ef          	jal	ffffffffc0201f04 <free_pages>
        kfree(child);
ffffffffc020549e:	8522                	mv	a0,s0
ffffffffc02054a0:	8f1fc0ef          	jal	ffffffffc0201d90 <kfree>
        return 0;
ffffffffc02054a4:	4501                	li	a0,0
ffffffffc02054a6:	b5ed                	j	ffffffffc0205390 <do_wait+0x9a>
ffffffffc02054a8:	e8a2                	sd	s0,80(sp)
ffffffffc02054aa:	fc4e                	sd	s3,56(sp)
ffffffffc02054ac:	f852                	sd	s4,48(sp)
ffffffffc02054ae:	f456                	sd	s5,40(sp)
ffffffffc02054b0:	f05a                	sd	s6,32(sp)
ffffffffc02054b2:	e862                	sd	s8,16(sp)
ffffffffc02054b4:	000b5b97          	auipc	s7,0xb5
ffffffffc02054b8:	bf4b8b93          	addi	s7,s7,-1036 # ffffffffc02ba0a8 <current>
ffffffffc02054bc:	bd9d                	j	ffffffffc0205332 <do_wait+0x3c>
        if (child->state != PROC_ZOMBIE) {
ffffffffc02054be:	429c                	lw	a5,0(a3)
        if (child == NULL) {
ffffffffc02054c0:	8436                	mv	s0,a3
ffffffffc02054c2:	bded                	j	ffffffffc02053bc <do_wait+0xc6>
        intr_enable();
ffffffffc02054c4:	c5cfb0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc02054c8:	b739                	j	ffffffffc02053d6 <do_wait+0xe0>
ffffffffc02054ca:	c56fb0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc02054ce:	b789                	j	ffffffffc0205410 <do_wait+0x11a>
ffffffffc02054d0:	c50fb0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc02054d4:	b771                	j	ffffffffc0205460 <do_wait+0x16a>
        proc->parent->cptr = proc->optr;
ffffffffc02054d6:	7018                	ld	a4,32(s0)
ffffffffc02054d8:	fb7c                	sd	a5,240(a4)
ffffffffc02054da:	bf95                	j	ffffffffc020544e <do_wait+0x158>
        intr_disable();
ffffffffc02054dc:	c4afb0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc02054e0:	4c05                	li	s8,1
ffffffffc02054e2:	b7a9                	j	ffffffffc020542c <do_wait+0x136>
        intr_enable();
ffffffffc02054e4:	c3cfb0ef          	jal	ffffffffc0200920 <intr_enable>
        return -E_BAD_PROC;
ffffffffc02054e8:	5579                	li	a0,-2
ffffffffc02054ea:	b55d                	j	ffffffffc0205390 <do_wait+0x9a>
        return -E_INVAL;
ffffffffc02054ec:	5575                	li	a0,-3
ffffffffc02054ee:	b57d                	j	ffffffffc020539c <do_wait+0xa6>
    if (flag)
ffffffffc02054f0:	000c1763          	bnez	s8,ffffffffc02054fe <do_wait+0x208>
            return do_exit(-E_KILLED);
ffffffffc02054f4:	555d                	li	a0,-9
ffffffffc02054f6:	c9bff0ef          	jal	ffffffffc0205190 <do_exit>
        return -E_BAD_PROC;
ffffffffc02054fa:	5579                	li	a0,-2
}
ffffffffc02054fc:	8082                	ret
        intr_enable();
ffffffffc02054fe:	c22fb0ef          	jal	ffffffffc0200920 <intr_enable>
ffffffffc0205502:	bfcd                	j	ffffffffc02054f4 <do_wait+0x1fe>
    return pa2page(PADDR(kva));
ffffffffc0205504:	00002617          	auipc	a2,0x2
ffffffffc0205508:	eb460613          	addi	a2,a2,-332 # ffffffffc02073b8 <etext+0xdea>
ffffffffc020550c:	07a00593          	li	a1,122
ffffffffc0205510:	00002517          	auipc	a0,0x2
ffffffffc0205514:	e3050513          	addi	a0,a0,-464 # ffffffffc0207340 <etext+0xd72>
ffffffffc0205518:	f27fa0ef          	jal	ffffffffc020043e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc020551c:	00002617          	auipc	a2,0x2
ffffffffc0205520:	ec460613          	addi	a2,a2,-316 # ffffffffc02073e0 <etext+0xe12>
ffffffffc0205524:	06c00593          	li	a1,108
ffffffffc0205528:	00002517          	auipc	a0,0x2
ffffffffc020552c:	e1850513          	addi	a0,a0,-488 # ffffffffc0207340 <etext+0xd72>
ffffffffc0205530:	f0ffa0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0205534 <init_main>:
static int init_main(void *arg)
{
ffffffffc0205534:	1141                	addi	sp,sp,-16
ffffffffc0205536:	e406                	sd	ra,8(sp)
ffffffffc0205538:	e022                	sd	s0,0(sp)
    /* 仅在启用扩展调度算法时运行对应的测试。 */
#ifdef LAB6_STATIC_PRIORITY
    static_priority_run_demo();
#elif defined(LAB6_SJF)
    sjf_run_demo();
ffffffffc020553a:	4f8000ef          	jal	ffffffffc0205a32 <sjf_run_demo>
#elif defined(LAB6_FIFO) || defined(LAB6_LCFS)
    fifo_lcfs_run_demo();
#endif
    size_t free_pages_count = nr_free_pages();
ffffffffc020553e:	a07fc0ef          	jal	ffffffffc0201f44 <nr_free_pages>
ffffffffc0205542:	842a                	mv	s0,a0

    int pid = kernel_thread(user_main, NULL, 0);
ffffffffc0205544:	4601                	li	a2,0
ffffffffc0205546:	4581                	li	a1,0
ffffffffc0205548:	fffff517          	auipc	a0,0xfffff
ffffffffc020554c:	6ba50513          	addi	a0,a0,1722 # ffffffffc0204c02 <user_main>
ffffffffc0205550:	bf3ff0ef          	jal	ffffffffc0205142 <kernel_thread>

    if (pid <= 0) {
ffffffffc0205554:	00a04563          	bgtz	a0,ffffffffc020555e <init_main+0x2a>
ffffffffc0205558:	a0a5                	j	ffffffffc02055c0 <init_main+0x8c>
        panic("create user_main failed");
    }

    while (do_wait(0, NULL) == 0) {
        schedule();
ffffffffc020555a:	7da000ef          	jal	ffffffffc0205d34 <schedule>
    while (do_wait(0, NULL) == 0) {
ffffffffc020555e:	4581                	li	a1,0
ffffffffc0205560:	4501                	li	a0,0
ffffffffc0205562:	d95ff0ef          	jal	ffffffffc02052f6 <do_wait>
ffffffffc0205566:	d975                	beqz	a0,ffffffffc020555a <init_main+0x26>
    }

    assert(current == initproc);
ffffffffc0205568:	000b5717          	auipc	a4,0xb5
ffffffffc020556c:	b4873703          	ld	a4,-1208(a4) # ffffffffc02ba0b0 <initproc>
ffffffffc0205570:	000b5797          	auipc	a5,0xb5
ffffffffc0205574:	b387b783          	ld	a5,-1224(a5) # ffffffffc02ba0a8 <current>
ffffffffc0205578:	02e78263          	beq	a5,a4,ffffffffc020559c <init_main+0x68>
ffffffffc020557c:	00003697          	auipc	a3,0x3
ffffffffc0205580:	99c68693          	addi	a3,a3,-1636 # ffffffffc0207f18 <etext+0x194a>
ffffffffc0205584:	00002617          	auipc	a2,0x2
ffffffffc0205588:	9e460613          	addi	a2,a2,-1564 # ffffffffc0206f68 <etext+0x99a>
ffffffffc020558c:	3e400593          	li	a1,996
ffffffffc0205590:	00003517          	auipc	a0,0x3
ffffffffc0205594:	8b050513          	addi	a0,a0,-1872 # ffffffffc0207e40 <etext+0x1872>
ffffffffc0205598:	ea7fa0ef          	jal	ffffffffc020043e <__panic>
    assert(initproc->cptr == NULL);
ffffffffc020559c:	7bfc                	ld	a5,240(a5)
ffffffffc020559e:	cf8d                	beqz	a5,ffffffffc02055d8 <init_main+0xa4>
ffffffffc02055a0:	00003697          	auipc	a3,0x3
ffffffffc02055a4:	99068693          	addi	a3,a3,-1648 # ffffffffc0207f30 <etext+0x1962>
ffffffffc02055a8:	00002617          	auipc	a2,0x2
ffffffffc02055ac:	9c060613          	addi	a2,a2,-1600 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02055b0:	3e500593          	li	a1,997
ffffffffc02055b4:	00003517          	auipc	a0,0x3
ffffffffc02055b8:	88c50513          	addi	a0,a0,-1908 # ffffffffc0207e40 <etext+0x1872>
ffffffffc02055bc:	e83fa0ef          	jal	ffffffffc020043e <__panic>
        panic("create user_main failed");
ffffffffc02055c0:	00003617          	auipc	a2,0x3
ffffffffc02055c4:	94060613          	addi	a2,a2,-1728 # ffffffffc0207f00 <etext+0x1932>
ffffffffc02055c8:	3dd00593          	li	a1,989
ffffffffc02055cc:	00003517          	auipc	a0,0x3
ffffffffc02055d0:	87450513          	addi	a0,a0,-1932 # ffffffffc0207e40 <etext+0x1872>
ffffffffc02055d4:	e6bfa0ef          	jal	ffffffffc020043e <__panic>
    assert(nr_process == 2);
ffffffffc02055d8:	000b5717          	auipc	a4,0xb5
ffffffffc02055dc:	ac872703          	lw	a4,-1336(a4) # ffffffffc02ba0a0 <nr_process>
ffffffffc02055e0:	4789                	li	a5,2
ffffffffc02055e2:	02f70263          	beq	a4,a5,ffffffffc0205606 <init_main+0xd2>
ffffffffc02055e6:	00003697          	auipc	a3,0x3
ffffffffc02055ea:	96268693          	addi	a3,a3,-1694 # ffffffffc0207f48 <etext+0x197a>
ffffffffc02055ee:	00002617          	auipc	a2,0x2
ffffffffc02055f2:	97a60613          	addi	a2,a2,-1670 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02055f6:	3e600593          	li	a1,998
ffffffffc02055fa:	00003517          	auipc	a0,0x3
ffffffffc02055fe:	84650513          	addi	a0,a0,-1978 # ffffffffc0207e40 <etext+0x1872>
ffffffffc0205602:	e3dfa0ef          	jal	ffffffffc020043e <__panic>

    cprintf("all user-mode processes have quit.\n");
ffffffffc0205606:	00003517          	auipc	a0,0x3
ffffffffc020560a:	95250513          	addi	a0,a0,-1710 # ffffffffc0207f58 <etext+0x198a>
ffffffffc020560e:	b8bfa0ef          	jal	ffffffffc0200198 <cprintf>

    if (nr_free_pages() == free_pages_count) {
ffffffffc0205612:	933fc0ef          	jal	ffffffffc0201f44 <nr_free_pages>
ffffffffc0205616:	02850b63          	beq	a0,s0,ffffffffc020564c <init_main+0x118>
        cprintf("init check memory pass.\n");
    } else {
        cprintf("free pages before: %lu, after: %lu\n",
ffffffffc020561a:	92bfc0ef          	jal	ffffffffc0201f44 <nr_free_pages>
ffffffffc020561e:	862a                	mv	a2,a0
ffffffffc0205620:	85a2                	mv	a1,s0
ffffffffc0205622:	00003517          	auipc	a0,0x3
ffffffffc0205626:	97e50513          	addi	a0,a0,-1666 # ffffffffc0207fa0 <etext+0x19d2>
ffffffffc020562a:	b6ffa0ef          	jal	ffffffffc0200198 <cprintf>
                free_pages_count, nr_free_pages());
    }

#ifdef DEBUG_GRADE
    cprintf("End of Test.\n");
ffffffffc020562e:	00003517          	auipc	a0,0x3
ffffffffc0205632:	99a50513          	addi	a0,a0,-1638 # ffffffffc0207fc8 <etext+0x19fa>
ffffffffc0205636:	b63fa0ef          	jal	ffffffffc0200198 <cprintf>
	SBI_CALL_0(SBI_SHUTDOWN);
ffffffffc020563a:	4501                	li	a0,0
ffffffffc020563c:	4581                	li	a1,0
ffffffffc020563e:	4601                	li	a2,0
ffffffffc0205640:	48a1                	li	a7,8
ffffffffc0205642:	00000073          	ecall
    sbi_shutdown();
#endif
    while (1) {
        schedule();
ffffffffc0205646:	6ee000ef          	jal	ffffffffc0205d34 <schedule>
    while (1) {
ffffffffc020564a:	bff5                	j	ffffffffc0205646 <init_main+0x112>
        cprintf("init check memory pass.\n");
ffffffffc020564c:	00003517          	auipc	a0,0x3
ffffffffc0205650:	93450513          	addi	a0,a0,-1740 # ffffffffc0207f80 <etext+0x19b2>
ffffffffc0205654:	b45fa0ef          	jal	ffffffffc0200198 <cprintf>
ffffffffc0205658:	bfd9                	j	ffffffffc020562e <init_main+0xfa>

ffffffffc020565a <do_yield>:
    current->need_resched = 1;
ffffffffc020565a:	000b5797          	auipc	a5,0xb5
ffffffffc020565e:	a4e7b783          	ld	a5,-1458(a5) # ffffffffc02ba0a8 <current>
ffffffffc0205662:	4705                	li	a4,1
ffffffffc0205664:	ef98                	sd	a4,24(a5)
}
ffffffffc0205666:	4501                	li	a0,0
ffffffffc0205668:	8082                	ret

ffffffffc020566a <do_kill>:
    if (pid <= 0 || pid >= MAX_PID) {
ffffffffc020566a:	6789                	lui	a5,0x2
ffffffffc020566c:	fff5071b          	addiw	a4,a0,-1
ffffffffc0205670:	17f9                	addi	a5,a5,-2 # 1ffe <_binary_obj___user_softint_out_size-0x73ca>
ffffffffc0205672:	0ce7e263          	bltu	a5,a4,ffffffffc0205736 <do_kill+0xcc>
{
ffffffffc0205676:	7179                	addi	sp,sp,-48
ffffffffc0205678:	f022                	sd	s0,32(sp)
ffffffffc020567a:	f406                	sd	ra,40(sp)
ffffffffc020567c:	842a                	mv	s0,a0
ffffffffc020567e:	ec26                	sd	s1,24(sp)
ffffffffc0205680:	2501                	sext.w	a0,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205682:	100027f3          	csrr	a5,sstatus
ffffffffc0205686:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0205688:	4481                	li	s1,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020568a:	ebc1                	bnez	a5,ffffffffc020571a <do_kill+0xb0>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc020568c:	45a9                	li	a1,10
ffffffffc020568e:	25b000ef          	jal	ffffffffc02060e8 <hash32>
ffffffffc0205692:	02051793          	slli	a5,a0,0x20
ffffffffc0205696:	01c7d713          	srli	a4,a5,0x1c
ffffffffc020569a:	000b1797          	auipc	a5,0xb1
ffffffffc020569e:	96e78793          	addi	a5,a5,-1682 # ffffffffc02b6008 <hash_list>
ffffffffc02056a2:	973e                	add	a4,a4,a5
ffffffffc02056a4:	87ba                	mv	a5,a4
        while ((le = list_next(le)) != list)
ffffffffc02056a6:	a029                	j	ffffffffc02056b0 <do_kill+0x46>
            if (proc->pid == pid)
ffffffffc02056a8:	f2c7a683          	lw	a3,-212(a5)
ffffffffc02056ac:	00868c63          	beq	a3,s0,ffffffffc02056c4 <do_kill+0x5a>
    return listelm->next;
ffffffffc02056b0:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc02056b2:	fef71be3          	bne	a4,a5,ffffffffc02056a8 <do_kill+0x3e>
        ret = -E_BAD_PROC;
ffffffffc02056b6:	5579                	li	a0,-2
    if (flag)
ffffffffc02056b8:	e8a1                	bnez	s1,ffffffffc0205708 <do_kill+0x9e>
}
ffffffffc02056ba:	70a2                	ld	ra,40(sp)
ffffffffc02056bc:	7402                	ld	s0,32(sp)
ffffffffc02056be:	64e2                	ld	s1,24(sp)
ffffffffc02056c0:	6145                	addi	sp,sp,48
ffffffffc02056c2:	8082                	ret
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc02056c4:	f2878713          	addi	a4,a5,-216
    } else if (proc == idleproc || proc == initproc ||
ffffffffc02056c8:	000b5697          	auipc	a3,0xb5
ffffffffc02056cc:	9f06b683          	ld	a3,-1552(a3) # ffffffffc02ba0b8 <idleproc>
        ret = -E_INVAL;
ffffffffc02056d0:	5575                	li	a0,-3
    } else if (proc == idleproc || proc == initproc ||
ffffffffc02056d2:	fee683e3          	beq	a3,a4,ffffffffc02056b8 <do_kill+0x4e>
ffffffffc02056d6:	000b5697          	auipc	a3,0xb5
ffffffffc02056da:	9da6b683          	ld	a3,-1574(a3) # ffffffffc02ba0b0 <initproc>
ffffffffc02056de:	fce68de3          	beq	a3,a4,ffffffffc02056b8 <do_kill+0x4e>
               proc->state == PROC_ZOMBIE ||
ffffffffc02056e2:	f287a683          	lw	a3,-216(a5)
    } else if (proc == idleproc || proc == initproc ||
ffffffffc02056e6:	460d                	li	a2,3
ffffffffc02056e8:	fcc688e3          	beq	a3,a2,ffffffffc02056b8 <do_kill+0x4e>
               (proc->flags & PF_EXITING) != 0) {
ffffffffc02056ec:	fd87a603          	lw	a2,-40(a5)
               proc->state == PROC_ZOMBIE ||
ffffffffc02056f0:	00167593          	andi	a1,a2,1
ffffffffc02056f4:	f1f1                	bnez	a1,ffffffffc02056b8 <do_kill+0x4e>
        proc->flags |= PF_EXITING;
ffffffffc02056f6:	00166613          	ori	a2,a2,1
ffffffffc02056fa:	fcc7ac23          	sw	a2,-40(a5)
        if (proc->state == PROC_SLEEPING &&
ffffffffc02056fe:	4605                	li	a2,1
ffffffffc0205700:	02c68363          	beq	a3,a2,ffffffffc0205726 <do_kill+0xbc>
    int ret = 0;
ffffffffc0205704:	4501                	li	a0,0
ffffffffc0205706:	d8d5                	beqz	s1,ffffffffc02056ba <do_kill+0x50>
ffffffffc0205708:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc020570a:	a16fb0ef          	jal	ffffffffc0200920 <intr_enable>
}
ffffffffc020570e:	70a2                	ld	ra,40(sp)
ffffffffc0205710:	7402                	ld	s0,32(sp)
ffffffffc0205712:	6522                	ld	a0,8(sp)
ffffffffc0205714:	64e2                	ld	s1,24(sp)
ffffffffc0205716:	6145                	addi	sp,sp,48
ffffffffc0205718:	8082                	ret
ffffffffc020571a:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc020571c:	a0afb0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc0205720:	6522                	ld	a0,8(sp)
ffffffffc0205722:	4485                	li	s1,1
ffffffffc0205724:	b7a5                	j	ffffffffc020568c <do_kill+0x22>
        if (proc->state == PROC_SLEEPING &&
ffffffffc0205726:	4bdc                	lw	a5,20(a5)
ffffffffc0205728:	fc07dee3          	bgez	a5,ffffffffc0205704 <do_kill+0x9a>
            wakeup_proc(proc);
ffffffffc020572c:	853a                	mv	a0,a4
ffffffffc020572e:	502000ef          	jal	ffffffffc0205c30 <wakeup_proc>
    int ret = 0;
ffffffffc0205732:	4501                	li	a0,0
ffffffffc0205734:	bfc9                	j	ffffffffc0205706 <do_kill+0x9c>
        return -E_INVAL;
ffffffffc0205736:	5575                	li	a0,-3
}
ffffffffc0205738:	8082                	ret

ffffffffc020573a <proc_init>:
    }

    return 0;
}
void proc_init(void)
{
ffffffffc020573a:	1101                	addi	sp,sp,-32
ffffffffc020573c:	e426                	sd	s1,8(sp)
    elm->prev = elm->next = elm;
ffffffffc020573e:	000b5797          	auipc	a5,0xb5
ffffffffc0205742:	8ca78793          	addi	a5,a5,-1846 # ffffffffc02ba008 <proc_list>
ffffffffc0205746:	ec06                	sd	ra,24(sp)
ffffffffc0205748:	e822                	sd	s0,16(sp)
ffffffffc020574a:	e04a                	sd	s2,0(sp)
ffffffffc020574c:	000b1497          	auipc	s1,0xb1
ffffffffc0205750:	8bc48493          	addi	s1,s1,-1860 # ffffffffc02b6008 <hash_list>
ffffffffc0205754:	e79c                	sd	a5,8(a5)
ffffffffc0205756:	e39c                	sd	a5,0(a5)
    int pid;

    list_init(&proc_list);

    for (int i = 0; i < HASH_LIST_SIZE; i++) {
ffffffffc0205758:	000b5717          	auipc	a4,0xb5
ffffffffc020575c:	8b070713          	addi	a4,a4,-1872 # ffffffffc02ba008 <proc_list>
ffffffffc0205760:	87a6                	mv	a5,s1
ffffffffc0205762:	e79c                	sd	a5,8(a5)
ffffffffc0205764:	e39c                	sd	a5,0(a5)
ffffffffc0205766:	07c1                	addi	a5,a5,16
ffffffffc0205768:	fee79de3          	bne	a5,a4,ffffffffc0205762 <proc_init+0x28>
        list_init(&hash_list[i]);
    }

    idleproc = alloc_proc();
ffffffffc020576c:	deffe0ef          	jal	ffffffffc020455a <alloc_proc>
ffffffffc0205770:	000b5917          	auipc	s2,0xb5
ffffffffc0205774:	94890913          	addi	s2,s2,-1720 # ffffffffc02ba0b8 <idleproc>
ffffffffc0205778:	00a93023          	sd	a0,0(s2)

    if (idleproc == NULL) {
ffffffffc020577c:	c16d                	beqz	a0,ffffffffc020585e <proc_init+0x124>
        panic("cannot allocate idleproc");
    }

    idleproc->pid = 0;
    idleproc->state = PROC_RUNNABLE;
ffffffffc020577e:	4789                	li	a5,2
    idleproc->kstack = (uintptr_t)bootstack;
    idleproc->need_resched = 1;
ffffffffc0205780:	4405                	li	s0,1
    idleproc->state = PROC_RUNNABLE;
ffffffffc0205782:	e11c                	sd	a5,0(a0)
    idleproc->kstack = (uintptr_t)bootstack;
ffffffffc0205784:	00004797          	auipc	a5,0x4
ffffffffc0205788:	87c78793          	addi	a5,a5,-1924 # ffffffffc0209000 <bootstack>
ffffffffc020578c:	e91c                	sd	a5,16(a0)
    idleproc->need_resched = 1;
ffffffffc020578e:	ed00                	sd	s0,24(a0)

    memcpy(idleproc->name, "idle", sizeof("idle"));
ffffffffc0205790:	4615                	li	a2,5
ffffffffc0205792:	00003597          	auipc	a1,0x3
ffffffffc0205796:	86658593          	addi	a1,a1,-1946 # ffffffffc0207ff8 <etext+0x1a2a>
ffffffffc020579a:	0b450513          	addi	a0,a0,180
ffffffffc020579e:	619000ef          	jal	ffffffffc02065b6 <memcpy>

    nr_process = 1;
    current = idleproc;
ffffffffc02057a2:	00093783          	ld	a5,0(s2)

    pid = kernel_thread(init_main, NULL, 0);
ffffffffc02057a6:	4601                	li	a2,0
ffffffffc02057a8:	4581                	li	a1,0
ffffffffc02057aa:	00000517          	auipc	a0,0x0
ffffffffc02057ae:	d8a50513          	addi	a0,a0,-630 # ffffffffc0205534 <init_main>
    nr_process = 1;
ffffffffc02057b2:	000b5717          	auipc	a4,0xb5
ffffffffc02057b6:	8e872723          	sw	s0,-1810(a4) # ffffffffc02ba0a0 <nr_process>
    current = idleproc;
ffffffffc02057ba:	000b5717          	auipc	a4,0xb5
ffffffffc02057be:	8ef73723          	sd	a5,-1810(a4) # ffffffffc02ba0a8 <current>
    pid = kernel_thread(init_main, NULL, 0);
ffffffffc02057c2:	981ff0ef          	jal	ffffffffc0205142 <kernel_thread>
ffffffffc02057c6:	842a                	mv	s0,a0

    if (pid < 0) {
ffffffffc02057c8:	06054f63          	bltz	a0,ffffffffc0205846 <proc_init+0x10c>
    if (0 < pid && pid < MAX_PID)
ffffffffc02057cc:	6789                	lui	a5,0x2
ffffffffc02057ce:	fff5071b          	addiw	a4,a0,-1
ffffffffc02057d2:	17f9                	addi	a5,a5,-2 # 1ffe <_binary_obj___user_softint_out_size-0x73ca>
ffffffffc02057d4:	2501                	sext.w	a0,a0
ffffffffc02057d6:	02e7e463          	bltu	a5,a4,ffffffffc02057fe <proc_init+0xc4>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc02057da:	45a9                	li	a1,10
ffffffffc02057dc:	10d000ef          	jal	ffffffffc02060e8 <hash32>
ffffffffc02057e0:	02051713          	slli	a4,a0,0x20
ffffffffc02057e4:	01c75793          	srli	a5,a4,0x1c
ffffffffc02057e8:	00f486b3          	add	a3,s1,a5
ffffffffc02057ec:	8536                	mv	a0,a3
        while ((le = list_next(le)) != list)
ffffffffc02057ee:	a029                	j	ffffffffc02057f8 <proc_init+0xbe>
            if (proc->pid == pid)
ffffffffc02057f0:	f2c52703          	lw	a4,-212(a0)
ffffffffc02057f4:	02870563          	beq	a4,s0,ffffffffc020581e <proc_init+0xe4>
    return listelm->next;
ffffffffc02057f8:	6508                	ld	a0,8(a0)
        while ((le = list_next(le)) != list)
ffffffffc02057fa:	fea69be3          	bne	a3,a0,ffffffffc02057f0 <proc_init+0xb6>
    }

    initproc = find_proc(pid);

    if (initproc == NULL) {
        panic("cannot find initproc");
ffffffffc02057fe:	00003617          	auipc	a2,0x3
ffffffffc0205802:	82260613          	addi	a2,a2,-2014 # ffffffffc0208020 <etext+0x1a52>
ffffffffc0205806:	41e00593          	li	a1,1054
ffffffffc020580a:	00002517          	auipc	a0,0x2
ffffffffc020580e:	63650513          	addi	a0,a0,1590 # ffffffffc0207e40 <etext+0x1872>
    initproc = find_proc(pid);
ffffffffc0205812:	000b5797          	auipc	a5,0xb5
ffffffffc0205816:	8807bf23          	sd	zero,-1890(a5) # ffffffffc02ba0b0 <initproc>
        panic("cannot find initproc");
ffffffffc020581a:	c25fa0ef          	jal	ffffffffc020043e <__panic>
    }

    memcpy(initproc->name, "init", sizeof("init"));
}
ffffffffc020581e:	6442                	ld	s0,16(sp)
ffffffffc0205820:	60e2                	ld	ra,24(sp)
ffffffffc0205822:	64a2                	ld	s1,8(sp)
ffffffffc0205824:	6902                	ld	s2,0(sp)
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc0205826:	f2850713          	addi	a4,a0,-216
    initproc = find_proc(pid);
ffffffffc020582a:	000b5797          	auipc	a5,0xb5
ffffffffc020582e:	88e7b323          	sd	a4,-1914(a5) # ffffffffc02ba0b0 <initproc>
    memcpy(initproc->name, "init", sizeof("init"));
ffffffffc0205832:	4615                	li	a2,5
ffffffffc0205834:	00002597          	auipc	a1,0x2
ffffffffc0205838:	7e458593          	addi	a1,a1,2020 # ffffffffc0208018 <etext+0x1a4a>
ffffffffc020583c:	fdc50513          	addi	a0,a0,-36
}
ffffffffc0205840:	6105                	addi	sp,sp,32
    memcpy(initproc->name, "init", sizeof("init"));
ffffffffc0205842:	5750006f          	j	ffffffffc02065b6 <memcpy>
        panic("cannot create initproc");
ffffffffc0205846:	00002617          	auipc	a2,0x2
ffffffffc020584a:	7ba60613          	addi	a2,a2,1978 # ffffffffc0208000 <etext+0x1a32>
ffffffffc020584e:	41800593          	li	a1,1048
ffffffffc0205852:	00002517          	auipc	a0,0x2
ffffffffc0205856:	5ee50513          	addi	a0,a0,1518 # ffffffffc0207e40 <etext+0x1872>
ffffffffc020585a:	be5fa0ef          	jal	ffffffffc020043e <__panic>
        panic("cannot allocate idleproc");
ffffffffc020585e:	00002617          	auipc	a2,0x2
ffffffffc0205862:	77a60613          	addi	a2,a2,1914 # ffffffffc0207fd8 <etext+0x1a0a>
ffffffffc0205866:	40800593          	li	a1,1032
ffffffffc020586a:	00002517          	auipc	a0,0x2
ffffffffc020586e:	5d650513          	addi	a0,a0,1494 # ffffffffc0207e40 <etext+0x1872>
ffffffffc0205872:	bcdfa0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0205876 <lab6_set_priority>:

void lab6_set_priority(uint32_t priority)
{
ffffffffc0205876:	1141                	addi	sp,sp,-16
ffffffffc0205878:	e022                	sd	s0,0(sp)
    cprintf("set priority to %d\n", priority);
ffffffffc020587a:	85aa                	mv	a1,a0
{
ffffffffc020587c:	842a                	mv	s0,a0
    cprintf("set priority to %d\n", priority);
ffffffffc020587e:	00002517          	auipc	a0,0x2
ffffffffc0205882:	7ba50513          	addi	a0,a0,1978 # ffffffffc0208038 <etext+0x1a6a>
{
ffffffffc0205886:	e406                	sd	ra,8(sp)
    cprintf("set priority to %d\n", priority);
ffffffffc0205888:	911fa0ef          	jal	ffffffffc0200198 <cprintf>
    if (priority == 0) {
        current->lab6_priority = 1;
ffffffffc020588c:	000b5797          	auipc	a5,0xb5
ffffffffc0205890:	81c7b783          	ld	a5,-2020(a5) # ffffffffc02ba0a8 <current>
    if (priority == 0) {
ffffffffc0205894:	e801                	bnez	s0,ffffffffc02058a4 <lab6_set_priority+0x2e>
    } else {
        current->lab6_priority = priority;
    }
}
ffffffffc0205896:	60a2                	ld	ra,8(sp)
ffffffffc0205898:	6402                	ld	s0,0(sp)
        current->lab6_priority = 1;
ffffffffc020589a:	4705                	li	a4,1
ffffffffc020589c:	14e7a223          	sw	a4,324(a5)
}
ffffffffc02058a0:	0141                	addi	sp,sp,16
ffffffffc02058a2:	8082                	ret
ffffffffc02058a4:	60a2                	ld	ra,8(sp)
        current->lab6_priority = priority;
ffffffffc02058a6:	1487a223          	sw	s0,324(a5)
}
ffffffffc02058aa:	6402                	ld	s0,0(sp)
ffffffffc02058ac:	0141                	addi	sp,sp,16
ffffffffc02058ae:	8082                	ret

ffffffffc02058b0 <switch_to>:
.align 2
.globl switch_to
.type switch_to, @function
switch_to:
    # a0: old context, a1: new context; each RV64 slot is 8 bytes.
    STORE ra, 0 * REGBYTES(a0)
ffffffffc02058b0:	00153023          	sd	ra,0(a0)
    STORE sp, 1 * REGBYTES(a0)
ffffffffc02058b4:	00253423          	sd	sp,8(a0)
    STORE s0, 2 * REGBYTES(a0)
ffffffffc02058b8:	e900                	sd	s0,16(a0)
    STORE s1, 3 * REGBYTES(a0)
ffffffffc02058ba:	ed04                	sd	s1,24(a0)
    STORE s2, 4 * REGBYTES(a0)
ffffffffc02058bc:	03253023          	sd	s2,32(a0)
    STORE s3, 5 * REGBYTES(a0)
ffffffffc02058c0:	03353423          	sd	s3,40(a0)
    STORE s4, 6 * REGBYTES(a0)
ffffffffc02058c4:	03453823          	sd	s4,48(a0)
    STORE s5, 7 * REGBYTES(a0)
ffffffffc02058c8:	03553c23          	sd	s5,56(a0)
    STORE s6, 8 * REGBYTES(a0)
ffffffffc02058cc:	05653023          	sd	s6,64(a0)
    STORE s7, 9 * REGBYTES(a0)
ffffffffc02058d0:	05753423          	sd	s7,72(a0)
    STORE s8, 10 * REGBYTES(a0)
ffffffffc02058d4:	05853823          	sd	s8,80(a0)
    STORE s9, 11 * REGBYTES(a0)
ffffffffc02058d8:	05953c23          	sd	s9,88(a0)
    STORE s10, 12 * REGBYTES(a0)
ffffffffc02058dc:	07a53023          	sd	s10,96(a0)
    STORE s11, 13 * REGBYTES(a0)
ffffffffc02058e0:	07b53423          	sd	s11,104(a0)

    LOAD ra, 0 * REGBYTES(a1)
ffffffffc02058e4:	0005b083          	ld	ra,0(a1)
    LOAD sp, 1 * REGBYTES(a1)
ffffffffc02058e8:	0085b103          	ld	sp,8(a1)
    LOAD s0, 2 * REGBYTES(a1)
ffffffffc02058ec:	6980                	ld	s0,16(a1)
    LOAD s1, 3 * REGBYTES(a1)
ffffffffc02058ee:	6d84                	ld	s1,24(a1)
    LOAD s2, 4 * REGBYTES(a1)
ffffffffc02058f0:	0205b903          	ld	s2,32(a1)
    LOAD s3, 5 * REGBYTES(a1)
ffffffffc02058f4:	0285b983          	ld	s3,40(a1)
    LOAD s4, 6 * REGBYTES(a1)
ffffffffc02058f8:	0305ba03          	ld	s4,48(a1)
    LOAD s5, 7 * REGBYTES(a1)
ffffffffc02058fc:	0385ba83          	ld	s5,56(a1)
    LOAD s6, 8 * REGBYTES(a1)
ffffffffc0205900:	0405bb03          	ld	s6,64(a1)
    LOAD s7, 9 * REGBYTES(a1)
ffffffffc0205904:	0485bb83          	ld	s7,72(a1)
    LOAD s8, 10 * REGBYTES(a1)
ffffffffc0205908:	0505bc03          	ld	s8,80(a1)
    LOAD s9, 11 * REGBYTES(a1)
ffffffffc020590c:	0585bc83          	ld	s9,88(a1)
    LOAD s10, 12 * REGBYTES(a1)
ffffffffc0205910:	0605bd03          	ld	s10,96(a1)
    LOAD s11, 13 * REGBYTES(a1)
ffffffffc0205914:	0685bd83          	ld	s11,104(a1)

    ret
ffffffffc0205918:	8082                	ret

ffffffffc020591a <sjf_init>:
#include <sync.h>

static void sjf_init(struct run_queue *rq)
{
    list_init(&rq->run_list);
    rq->proc_num = 0;
ffffffffc020591a:	4795                	li	a5,5
ffffffffc020591c:	1782                	slli	a5,a5,0x20
    elm->prev = elm->next = elm;
ffffffffc020591e:	e508                	sd	a0,8(a0)
ffffffffc0205920:	e108                	sd	a0,0(a0)
ffffffffc0205922:	e91c                	sd	a5,16(a0)
    rq->lab6_run_pool = NULL;
ffffffffc0205924:	00053c23          	sd	zero,24(a0)
    rq->max_time_slice = MAX_TIME_SLICE;
}
ffffffffc0205928:	8082                	ret

ffffffffc020592a <sjf_pick_next>:
    return listelm->next;
ffffffffc020592a:	6518                	ld	a4,8(a0)
    proc->rq = NULL;
    rq->proc_num--;
}

static struct proc_struct *sjf_pick_next(struct run_queue *rq)
{
ffffffffc020592c:	86aa                	mv	a3,a0
    list_entry_t *head = &rq->run_list;
    struct proc_struct *best = NULL;

    for (list_entry_t *entry = list_next(head);
         entry != head;
ffffffffc020592e:	02e50663          	beq	a0,a4,ffffffffc020595a <sjf_pick_next+0x30>
ffffffffc0205932:	671c                	ld	a5,8(a4)
         entry = list_next(entry)) {
        struct proc_struct *proc = le2proc(entry, run_link);
ffffffffc0205934:	ef070513          	addi	a0,a4,-272
         entry != head;
ffffffffc0205938:	02f68063          	beq	a3,a5,ffffffffc0205958 <sjf_pick_next+0x2e>
        if (best == NULL || proc->sjf_burst_ticks < best->sjf_burst_ticks) {
ffffffffc020593c:	5f10                	lw	a2,56(a4)
ffffffffc020593e:	5f98                	lw	a4,56(a5)
ffffffffc0205940:	00c76663          	bltu	a4,a2,ffffffffc020594c <sjf_pick_next+0x22>
ffffffffc0205944:	679c                	ld	a5,8(a5)
         entry != head;
ffffffffc0205946:	fef69ce3          	bne	a3,a5,ffffffffc020593e <sjf_pick_next+0x14>
ffffffffc020594a:	8082                	ret
ffffffffc020594c:	873e                	mv	a4,a5
ffffffffc020594e:	671c                	ld	a5,8(a4)
        struct proc_struct *proc = le2proc(entry, run_link);
ffffffffc0205950:	ef070513          	addi	a0,a4,-272
         entry != head;
ffffffffc0205954:	fef694e3          	bne	a3,a5,ffffffffc020593c <sjf_pick_next+0x12>
            best = proc;
        }
    }
    return best;
}
ffffffffc0205958:	8082                	ret
    struct proc_struct *best = NULL;
ffffffffc020595a:	4501                	li	a0,0
ffffffffc020595c:	8082                	ret

ffffffffc020595e <sjf_proc_tick>:

static void sjf_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    /* 进程阻塞、退出或主动让出 CPU 后，才重新选择。 */
}
ffffffffc020595e:	8082                	ret

ffffffffc0205960 <sjf_demo_worker>:
static int sjf_demo_worker(void *arg)
{
    struct sjf_job *job = arg;
    job->start = ticks;

    while (ticks - job->start < job->burst) {
ffffffffc0205960:	410c                	lw	a1,0(a0)
    job->start = ticks;
ffffffffc0205962:	000b4717          	auipc	a4,0xb4
ffffffffc0205966:	6ee70713          	addi	a4,a4,1774 # ffffffffc02ba050 <ticks>
ffffffffc020596a:	6314                	ld	a3,0(a4)
{
ffffffffc020596c:	1141                	addi	sp,sp,-16
ffffffffc020596e:	e406                	sd	ra,8(sp)
    while (ticks - job->start < job->burst) {
ffffffffc0205970:	02059613          	slli	a2,a1,0x20
{
ffffffffc0205974:	882a                	mv	a6,a0
    job->start = ticks;
ffffffffc0205976:	e514                	sd	a3,8(a0)
    while (ticks - job->start < job->burst) {
ffffffffc0205978:	9201                	srli	a2,a2,0x20
ffffffffc020597a:	631c                	ld	a5,0(a4)
ffffffffc020597c:	8f95                	sub	a5,a5,a3
ffffffffc020597e:	fec7eee3          	bltu	a5,a2,ffffffffc020597a <sjf_demo_worker+0x1a>
    }

    job->finish = ticks;
ffffffffc0205982:	631c                	ld	a5,0(a4)
    cprintf("[SJF] finished burst=%u\n", job->burst);
ffffffffc0205984:	00002517          	auipc	a0,0x2
ffffffffc0205988:	6cc50513          	addi	a0,a0,1740 # ffffffffc0208050 <etext+0x1a82>
    job->finish = ticks;
ffffffffc020598c:	00f83823          	sd	a5,16(a6)
    cprintf("[SJF] finished burst=%u\n", job->burst);
ffffffffc0205990:	809fa0ef          	jal	ffffffffc0200198 <cprintf>
    return 0;
}
ffffffffc0205994:	60a2                	ld	ra,8(sp)
ffffffffc0205996:	4501                	li	a0,0
ffffffffc0205998:	0141                	addi	sp,sp,16
ffffffffc020599a:	8082                	ret

ffffffffc020599c <sjf_dequeue>:
    assert(proc->rq == rq && rq->proc_num > 0);
ffffffffc020599c:	1085b703          	ld	a4,264(a1)
ffffffffc02059a0:	02a71563          	bne	a4,a0,ffffffffc02059ca <sjf_dequeue+0x2e>
ffffffffc02059a4:	4b1c                	lw	a5,16(a4)
ffffffffc02059a6:	c395                	beqz	a5,ffffffffc02059ca <sjf_dequeue+0x2e>
    __list_del(listelm->prev, listelm->next);
ffffffffc02059a8:	1105b503          	ld	a0,272(a1)
ffffffffc02059ac:	1185b603          	ld	a2,280(a1)
    list_del_init(&proc->run_link);
ffffffffc02059b0:	11058693          	addi	a3,a1,272
    rq->proc_num--;
ffffffffc02059b4:	37fd                	addiw	a5,a5,-1
    prev->next = next;
ffffffffc02059b6:	e510                	sd	a2,8(a0)
    next->prev = prev;
ffffffffc02059b8:	e208                	sd	a0,0(a2)
    elm->prev = elm->next = elm;
ffffffffc02059ba:	10d5bc23          	sd	a3,280(a1)
ffffffffc02059be:	10d5b823          	sd	a3,272(a1)
    proc->rq = NULL;
ffffffffc02059c2:	1005b423          	sd	zero,264(a1)
    rq->proc_num--;
ffffffffc02059c6:	cb1c                	sw	a5,16(a4)
ffffffffc02059c8:	8082                	ret
{
ffffffffc02059ca:	1141                	addi	sp,sp,-16
    assert(proc->rq == rq && rq->proc_num > 0);
ffffffffc02059cc:	00002697          	auipc	a3,0x2
ffffffffc02059d0:	6a468693          	addi	a3,a3,1700 # ffffffffc0208070 <etext+0x1aa2>
ffffffffc02059d4:	00001617          	auipc	a2,0x1
ffffffffc02059d8:	59460613          	addi	a2,a2,1428 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02059dc:	45e9                	li	a1,26
ffffffffc02059de:	00002517          	auipc	a0,0x2
ffffffffc02059e2:	6ba50513          	addi	a0,a0,1722 # ffffffffc0208098 <etext+0x1aca>
{
ffffffffc02059e6:	e406                	sd	ra,8(sp)
    assert(proc->rq == rq && rq->proc_num > 0);
ffffffffc02059e8:	a57fa0ef          	jal	ffffffffc020043e <__panic>

ffffffffc02059ec <sjf_enqueue>:
    assert(proc->rq == NULL);
ffffffffc02059ec:	1085b783          	ld	a5,264(a1)
ffffffffc02059f0:	e385                	bnez	a5,ffffffffc0205a10 <sjf_enqueue+0x24>
    __list_add(elm, listelm->prev, listelm);
ffffffffc02059f2:	6118                	ld	a4,0(a0)
    rq->proc_num++;
ffffffffc02059f4:	491c                	lw	a5,16(a0)
    list_add_before(&rq->run_list, &proc->run_link);
ffffffffc02059f6:	11058693          	addi	a3,a1,272
    prev->next = next->prev = elm;
ffffffffc02059fa:	e114                	sd	a3,0(a0)
ffffffffc02059fc:	e714                	sd	a3,8(a4)
    elm->next = next;
ffffffffc02059fe:	10a5bc23          	sd	a0,280(a1)
    elm->prev = prev;
ffffffffc0205a02:	10e5b823          	sd	a4,272(a1)
    proc->rq = rq;
ffffffffc0205a06:	10a5b423          	sd	a0,264(a1)
    rq->proc_num++;
ffffffffc0205a0a:	2785                	addiw	a5,a5,1
ffffffffc0205a0c:	c91c                	sw	a5,16(a0)
ffffffffc0205a0e:	8082                	ret
{
ffffffffc0205a10:	1141                	addi	sp,sp,-16
    assert(proc->rq == NULL);
ffffffffc0205a12:	00002697          	auipc	a3,0x2
ffffffffc0205a16:	6ae68693          	addi	a3,a3,1710 # ffffffffc02080c0 <etext+0x1af2>
ffffffffc0205a1a:	00001617          	auipc	a2,0x1
ffffffffc0205a1e:	54e60613          	addi	a2,a2,1358 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0205a22:	45c9                	li	a1,18
ffffffffc0205a24:	00002517          	auipc	a0,0x2
ffffffffc0205a28:	67450513          	addi	a0,a0,1652 # ffffffffc0208098 <etext+0x1aca>
{
ffffffffc0205a2c:	e406                	sd	ra,8(sp)
    assert(proc->rq == NULL);
ffffffffc0205a2e:	a11fa0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0205a32 <sjf_run_demo>:

void sjf_run_demo(void)
{
ffffffffc0205a32:	7135                	addi	sp,sp,-160
    struct sjf_job jobs[] = {{.burst = 8}, {.burst = 2}, {.burst = 5}};
ffffffffc0205a34:	04400613          	li	a2,68
ffffffffc0205a38:	4581                	li	a1,0
ffffffffc0205a3a:	0868                	addi	a0,sp,28
{
ffffffffc0205a3c:	ed06                	sd	ra,152(sp)
ffffffffc0205a3e:	e922                	sd	s0,144(sp)
ffffffffc0205a40:	e526                	sd	s1,136(sp)
ffffffffc0205a42:	e14a                	sd	s2,128(sp)
ffffffffc0205a44:	fcce                	sd	s3,120(sp)
ffffffffc0205a46:	f8d2                	sd	s4,112(sp)
ffffffffc0205a48:	f4d6                	sd	s5,104(sp)
ffffffffc0205a4a:	f0da                	sd	s6,96(sp)
    struct sjf_job jobs[] = {{.burst = 8}, {.burst = 2}, {.burst = 5}};
ffffffffc0205a4c:	359000ef          	jal	ffffffffc02065a4 <memset>
ffffffffc0205a50:	47a1                	li	a5,8
ffffffffc0205a52:	cc3e                	sw	a5,24(sp)
ffffffffc0205a54:	4789                	li	a5,2
ffffffffc0205a56:	d83e                	sw	a5,48(sp)
ffffffffc0205a58:	4795                	li	a5,5
ffffffffc0205a5a:	c4be                	sw	a5,72(sp)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205a5c:	100027f3          	csrr	a5,sstatus
ffffffffc0205a60:	8b89                	andi	a5,a5,2
ffffffffc0205a62:	4a81                	li	s5,0
ffffffffc0205a64:	e7c5                	bnez	a5,ffffffffc0205b0c <sjf_run_demo+0xda>
    int pids[sizeof(jobs) / sizeof(jobs[0])];
    bool intr_flag;

    local_intr_save(intr_flag);
    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
ffffffffc0205a66:	0820                	addi	s0,sp,24
ffffffffc0205a68:	00810913          	addi	s2,sp,8
ffffffffc0205a6c:	06010a13          	addi	s4,sp,96
        return 1;
ffffffffc0205a70:	89ca                	mv	s3,s2
ffffffffc0205a72:	84a2                	mv	s1,s0
        pids[i] = kernel_thread(sjf_demo_worker, &jobs[i], 0);
ffffffffc0205a74:	00000b17          	auipc	s6,0x0
ffffffffc0205a78:	eecb0b13          	addi	s6,s6,-276 # ffffffffc0205960 <sjf_demo_worker>
ffffffffc0205a7c:	4601                	li	a2,0
ffffffffc0205a7e:	85a6                	mv	a1,s1
ffffffffc0205a80:	855a                	mv	a0,s6
ffffffffc0205a82:	ec0ff0ef          	jal	ffffffffc0205142 <kernel_thread>
ffffffffc0205a86:	00a9a023          	sw	a0,0(s3)
        assert(pids[i] > 0);
ffffffffc0205a8a:	0aa05563          	blez	a0,ffffffffc0205b34 <sjf_run_demo+0x102>
        struct proc_struct *proc = find_proc(pids[i]);
ffffffffc0205a8e:	c4dfe0ef          	jal	ffffffffc02046da <find_proc>
        assert(proc != NULL);
ffffffffc0205a92:	c149                	beqz	a0,ffffffffc0205b14 <sjf_run_demo+0xe2>
        proc->sjf_burst_ticks = jobs[i].burst;
ffffffffc0205a94:	409c                	lw	a5,0(s1)
    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
ffffffffc0205a96:	04e1                	addi	s1,s1,24
ffffffffc0205a98:	0991                	addi	s3,s3,4
        proc->sjf_burst_ticks = jobs[i].burst;
ffffffffc0205a9a:	14f52423          	sw	a5,328(a0)
    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
ffffffffc0205a9e:	fd449fe3          	bne	s1,s4,ffffffffc0205a7c <sjf_run_demo+0x4a>
    }
    size_t ready = ticks;
ffffffffc0205aa2:	000b4497          	auipc	s1,0xb4
ffffffffc0205aa6:	5ae4b483          	ld	s1,1454(s1) # ffffffffc02ba050 <ticks>
    if (flag)
ffffffffc0205aaa:	040a9e63          	bnez	s5,ffffffffc0205b06 <sjf_run_demo+0xd4>
ffffffffc0205aae:	00c90993          	addi	s3,s2,12
    local_intr_restore(intr_flag);

    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
        assert(do_wait(pids[i], NULL) == 0);
ffffffffc0205ab2:	00092503          	lw	a0,0(s2)
ffffffffc0205ab6:	4581                	li	a1,0
ffffffffc0205ab8:	83fff0ef          	jal	ffffffffc02052f6 <do_wait>
ffffffffc0205abc:	ed41                	bnez	a0,ffffffffc0205b54 <sjf_run_demo+0x122>
    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
ffffffffc0205abe:	0911                	addi	s2,s2,4
ffffffffc0205ac0:	ff3919e3          	bne	s2,s3,ffffffffc0205ab2 <sjf_run_demo+0x80>
    }

    assert(jobs[1].finish <= jobs[2].start);
ffffffffc0205ac4:	6706                	ld	a4,64(sp)
ffffffffc0205ac6:	67c6                	ld	a5,80(sp)
ffffffffc0205ac8:	0ce7e663          	bltu	a5,a4,ffffffffc0205b94 <sjf_run_demo+0x162>
    assert(jobs[2].finish <= jobs[0].start);
ffffffffc0205acc:	6766                	ld	a4,88(sp)
ffffffffc0205ace:	7782                	ld	a5,32(sp)

    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
        cprintf("[SJF] burst=%u wait=%lu turnaround=%lu ticks\n",
ffffffffc0205ad0:	00002917          	auipc	s2,0x2
ffffffffc0205ad4:	68890913          	addi	s2,s2,1672 # ffffffffc0208158 <etext+0x1b8a>
    assert(jobs[2].finish <= jobs[0].start);
ffffffffc0205ad8:	08e7ee63          	bltu	a5,a4,ffffffffc0205b74 <sjf_run_demo+0x142>
                jobs[i].burst, (unsigned long)(jobs[i].start - ready),
                (unsigned long)(jobs[i].finish - ready));
ffffffffc0205adc:	6814                	ld	a3,16(s0)
                jobs[i].burst, (unsigned long)(jobs[i].start - ready),
ffffffffc0205ade:	6410                	ld	a2,8(s0)
        cprintf("[SJF] burst=%u wait=%lu turnaround=%lu ticks\n",
ffffffffc0205ae0:	400c                	lw	a1,0(s0)
ffffffffc0205ae2:	8e85                	sub	a3,a3,s1
ffffffffc0205ae4:	8e05                	sub	a2,a2,s1
ffffffffc0205ae6:	854a                	mv	a0,s2
    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
ffffffffc0205ae8:	0461                	addi	s0,s0,24
        cprintf("[SJF] burst=%u wait=%lu turnaround=%lu ticks\n",
ffffffffc0205aea:	eaefa0ef          	jal	ffffffffc0200198 <cprintf>
    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
ffffffffc0205aee:	ff4417e3          	bne	s0,s4,ffffffffc0205adc <sjf_run_demo+0xaa>
    }
}
ffffffffc0205af2:	60ea                	ld	ra,152(sp)
ffffffffc0205af4:	644a                	ld	s0,144(sp)
ffffffffc0205af6:	64aa                	ld	s1,136(sp)
ffffffffc0205af8:	690a                	ld	s2,128(sp)
ffffffffc0205afa:	79e6                	ld	s3,120(sp)
ffffffffc0205afc:	7a46                	ld	s4,112(sp)
ffffffffc0205afe:	7aa6                	ld	s5,104(sp)
ffffffffc0205b00:	7b06                	ld	s6,96(sp)
ffffffffc0205b02:	610d                	addi	sp,sp,160
ffffffffc0205b04:	8082                	ret
        intr_enable();
ffffffffc0205b06:	e1bfa0ef          	jal	ffffffffc0200920 <intr_enable>
    for (size_t i = 0; i < sizeof(jobs) / sizeof(jobs[0]); i++) {
ffffffffc0205b0a:	b755                	j	ffffffffc0205aae <sjf_run_demo+0x7c>
        intr_disable();
ffffffffc0205b0c:	e1bfa0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc0205b10:	4a85                	li	s5,1
ffffffffc0205b12:	bf91                	j	ffffffffc0205a66 <sjf_run_demo+0x34>
        assert(proc != NULL);
ffffffffc0205b14:	00002697          	auipc	a3,0x2
ffffffffc0205b18:	5d468693          	addi	a3,a3,1492 # ffffffffc02080e8 <etext+0x1b1a>
ffffffffc0205b1c:	00001617          	auipc	a2,0x1
ffffffffc0205b20:	44c60613          	addi	a2,a2,1100 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0205b24:	05d00593          	li	a1,93
ffffffffc0205b28:	00002517          	auipc	a0,0x2
ffffffffc0205b2c:	57050513          	addi	a0,a0,1392 # ffffffffc0208098 <etext+0x1aca>
ffffffffc0205b30:	90ffa0ef          	jal	ffffffffc020043e <__panic>
        assert(pids[i] > 0);
ffffffffc0205b34:	00002697          	auipc	a3,0x2
ffffffffc0205b38:	5a468693          	addi	a3,a3,1444 # ffffffffc02080d8 <etext+0x1b0a>
ffffffffc0205b3c:	00001617          	auipc	a2,0x1
ffffffffc0205b40:	42c60613          	addi	a2,a2,1068 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0205b44:	05b00593          	li	a1,91
ffffffffc0205b48:	00002517          	auipc	a0,0x2
ffffffffc0205b4c:	55050513          	addi	a0,a0,1360 # ffffffffc0208098 <etext+0x1aca>
ffffffffc0205b50:	8effa0ef          	jal	ffffffffc020043e <__panic>
        assert(do_wait(pids[i], NULL) == 0);
ffffffffc0205b54:	00002697          	auipc	a3,0x2
ffffffffc0205b58:	5a468693          	addi	a3,a3,1444 # ffffffffc02080f8 <etext+0x1b2a>
ffffffffc0205b5c:	00001617          	auipc	a2,0x1
ffffffffc0205b60:	40c60613          	addi	a2,a2,1036 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0205b64:	06400593          	li	a1,100
ffffffffc0205b68:	00002517          	auipc	a0,0x2
ffffffffc0205b6c:	53050513          	addi	a0,a0,1328 # ffffffffc0208098 <etext+0x1aca>
ffffffffc0205b70:	8cffa0ef          	jal	ffffffffc020043e <__panic>
    assert(jobs[2].finish <= jobs[0].start);
ffffffffc0205b74:	00002697          	auipc	a3,0x2
ffffffffc0205b78:	5c468693          	addi	a3,a3,1476 # ffffffffc0208138 <etext+0x1b6a>
ffffffffc0205b7c:	00001617          	auipc	a2,0x1
ffffffffc0205b80:	3ec60613          	addi	a2,a2,1004 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0205b84:	06800593          	li	a1,104
ffffffffc0205b88:	00002517          	auipc	a0,0x2
ffffffffc0205b8c:	51050513          	addi	a0,a0,1296 # ffffffffc0208098 <etext+0x1aca>
ffffffffc0205b90:	8affa0ef          	jal	ffffffffc020043e <__panic>
    assert(jobs[1].finish <= jobs[2].start);
ffffffffc0205b94:	00002697          	auipc	a3,0x2
ffffffffc0205b98:	58468693          	addi	a3,a3,1412 # ffffffffc0208118 <etext+0x1b4a>
ffffffffc0205b9c:	00001617          	auipc	a2,0x1
ffffffffc0205ba0:	3cc60613          	addi	a2,a2,972 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0205ba4:	06700593          	li	a1,103
ffffffffc0205ba8:	00002517          	auipc	a0,0x2
ffffffffc0205bac:	4f050513          	addi	a0,a0,1264 # ffffffffc0208098 <etext+0x1aca>
ffffffffc0205bb0:	88ffa0ef          	jal	ffffffffc020043e <__panic>

ffffffffc0205bb4 <sched_class_proc_tick>:
    return sched_class->pick_next(rq);
}

void sched_class_proc_tick(struct proc_struct *proc)
{
    if (proc != idleproc)
ffffffffc0205bb4:	000b4797          	auipc	a5,0xb4
ffffffffc0205bb8:	5047b783          	ld	a5,1284(a5) # ffffffffc02ba0b8 <idleproc>
{
ffffffffc0205bbc:	85aa                	mv	a1,a0
    if (proc != idleproc)
ffffffffc0205bbe:	00a78c63          	beq	a5,a0,ffffffffc0205bd6 <sched_class_proc_tick+0x22>
    {
        sched_class->proc_tick(rq, proc);
ffffffffc0205bc2:	000b4797          	auipc	a5,0xb4
ffffffffc0205bc6:	5067b783          	ld	a5,1286(a5) # ffffffffc02ba0c8 <sched_class>
ffffffffc0205bca:	779c                	ld	a5,40(a5)
ffffffffc0205bcc:	000b4517          	auipc	a0,0xb4
ffffffffc0205bd0:	4f453503          	ld	a0,1268(a0) # ffffffffc02ba0c0 <rq>
ffffffffc0205bd4:	8782                	jr	a5
    }
    else
    {
        proc->need_resched = 1;
ffffffffc0205bd6:	4705                	li	a4,1
ffffffffc0205bd8:	ef98                	sd	a4,24(a5)
    }
}
ffffffffc0205bda:	8082                	ret

ffffffffc0205bdc <sched_init>:

static struct run_queue __rq;

void sched_init(void)
{
ffffffffc0205bdc:	1141                	addi	sp,sp,-16
#elif defined(LAB6_RR)
    sched_class = &default_sched_class;
#elif defined(LAB6_STATIC_PRIORITY)
    sched_class = &static_priority_sched_class;
#elif defined(LAB6_SJF)
    sched_class = &sjf_sched_class;
ffffffffc0205bde:	000b0697          	auipc	a3,0xb0
ffffffffc0205be2:	fd268693          	addi	a3,a3,-46 # ffffffffc02b5bb0 <sjf_sched_class>
{
ffffffffc0205be6:	e022                	sd	s0,0(sp)
ffffffffc0205be8:	e406                	sd	ra,8(sp)
    elm->prev = elm->next = elm;
ffffffffc0205bea:	000b4797          	auipc	a5,0xb4
ffffffffc0205bee:	44e78793          	addi	a5,a5,1102 # ffffffffc02ba038 <timer_list>
    sched_class = &stride_sched_class;
#endif

    rq = &__rq;
    rq->max_time_slice = MAX_TIME_SLICE;
    sched_class->init(rq);
ffffffffc0205bf2:	6690                	ld	a2,8(a3)
    rq = &__rq;
ffffffffc0205bf4:	000b4717          	auipc	a4,0xb4
ffffffffc0205bf8:	42470713          	addi	a4,a4,1060 # ffffffffc02ba018 <__rq>
ffffffffc0205bfc:	e79c                	sd	a5,8(a5)
ffffffffc0205bfe:	e39c                	sd	a5,0(a5)
    rq->max_time_slice = MAX_TIME_SLICE;
ffffffffc0205c00:	4795                	li	a5,5
    sched_class = &sjf_sched_class;
ffffffffc0205c02:	000b4417          	auipc	s0,0xb4
ffffffffc0205c06:	4c640413          	addi	s0,s0,1222 # ffffffffc02ba0c8 <sched_class>
    rq->max_time_slice = MAX_TIME_SLICE;
ffffffffc0205c0a:	cb5c                	sw	a5,20(a4)
    sched_class->init(rq);
ffffffffc0205c0c:	853a                	mv	a0,a4
    sched_class = &sjf_sched_class;
ffffffffc0205c0e:	e014                	sd	a3,0(s0)
    rq = &__rq;
ffffffffc0205c10:	000b4797          	auipc	a5,0xb4
ffffffffc0205c14:	4ae7b823          	sd	a4,1200(a5) # ffffffffc02ba0c0 <rq>
    sched_class->init(rq);
ffffffffc0205c18:	9602                	jalr	a2

    cprintf("sched class: %s\n", sched_class->name);
ffffffffc0205c1a:	601c                	ld	a5,0(s0)
}
ffffffffc0205c1c:	6402                	ld	s0,0(sp)
ffffffffc0205c1e:	60a2                	ld	ra,8(sp)
    cprintf("sched class: %s\n", sched_class->name);
ffffffffc0205c20:	638c                	ld	a1,0(a5)
ffffffffc0205c22:	00002517          	auipc	a0,0x2
ffffffffc0205c26:	57650513          	addi	a0,a0,1398 # ffffffffc0208198 <etext+0x1bca>
}
ffffffffc0205c2a:	0141                	addi	sp,sp,16
    cprintf("sched class: %s\n", sched_class->name);
ffffffffc0205c2c:	d6cfa06f          	j	ffffffffc0200198 <cprintf>

ffffffffc0205c30 <wakeup_proc>:

void wakeup_proc(struct proc_struct *proc)
{
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0205c30:	4118                	lw	a4,0(a0)
{
ffffffffc0205c32:	1141                	addi	sp,sp,-16
ffffffffc0205c34:	e406                	sd	ra,8(sp)
ffffffffc0205c36:	e022                	sd	s0,0(sp)
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0205c38:	478d                	li	a5,3
ffffffffc0205c3a:	0cf70163          	beq	a4,a5,ffffffffc0205cfc <wakeup_proc+0xcc>
ffffffffc0205c3e:	842a                	mv	s0,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205c40:	100027f3          	csrr	a5,sstatus
ffffffffc0205c44:	8b89                	andi	a5,a5,2
ffffffffc0205c46:	e7a9                	bnez	a5,ffffffffc0205c90 <wakeup_proc+0x60>
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        if (proc->state != PROC_RUNNABLE)
ffffffffc0205c48:	4789                	li	a5,2
ffffffffc0205c4a:	06f70d63          	beq	a4,a5,ffffffffc0205cc4 <wakeup_proc+0x94>
        {
            proc->state = PROC_RUNNABLE;
ffffffffc0205c4e:	c11c                	sw	a5,0(a0)
            proc->wait_state = 0;
ffffffffc0205c50:	0e052623          	sw	zero,236(a0)
            if (proc != current)
ffffffffc0205c54:	000b4797          	auipc	a5,0xb4
ffffffffc0205c58:	4547b783          	ld	a5,1108(a5) # ffffffffc02ba0a8 <current>
ffffffffc0205c5c:	02f50663          	beq	a0,a5,ffffffffc0205c88 <wakeup_proc+0x58>
    if (proc != idleproc)
ffffffffc0205c60:	000b4797          	auipc	a5,0xb4
ffffffffc0205c64:	4587b783          	ld	a5,1112(a5) # ffffffffc02ba0b8 <idleproc>
ffffffffc0205c68:	02f50063          	beq	a0,a5,ffffffffc0205c88 <wakeup_proc+0x58>
        {
            warn("wakeup runnable process.\n");
        }
    }
    local_intr_restore(intr_flag);
}
ffffffffc0205c6c:	6402                	ld	s0,0(sp)
        sched_class->enqueue(rq, proc);
ffffffffc0205c6e:	000b4797          	auipc	a5,0xb4
ffffffffc0205c72:	45a7b783          	ld	a5,1114(a5) # ffffffffc02ba0c8 <sched_class>
}
ffffffffc0205c76:	60a2                	ld	ra,8(sp)
        sched_class->enqueue(rq, proc);
ffffffffc0205c78:	6b9c                	ld	a5,16(a5)
ffffffffc0205c7a:	85aa                	mv	a1,a0
ffffffffc0205c7c:	000b4517          	auipc	a0,0xb4
ffffffffc0205c80:	44453503          	ld	a0,1092(a0) # ffffffffc02ba0c0 <rq>
}
ffffffffc0205c84:	0141                	addi	sp,sp,16
        sched_class->enqueue(rq, proc);
ffffffffc0205c86:	8782                	jr	a5
}
ffffffffc0205c88:	60a2                	ld	ra,8(sp)
ffffffffc0205c8a:	6402                	ld	s0,0(sp)
ffffffffc0205c8c:	0141                	addi	sp,sp,16
ffffffffc0205c8e:	8082                	ret
        intr_disable();
ffffffffc0205c90:	c97fa0ef          	jal	ffffffffc0200926 <intr_disable>
        if (proc->state != PROC_RUNNABLE)
ffffffffc0205c94:	4018                	lw	a4,0(s0)
ffffffffc0205c96:	4789                	li	a5,2
ffffffffc0205c98:	04f70563          	beq	a4,a5,ffffffffc0205ce2 <wakeup_proc+0xb2>
            proc->state = PROC_RUNNABLE;
ffffffffc0205c9c:	c01c                	sw	a5,0(s0)
            proc->wait_state = 0;
ffffffffc0205c9e:	0e042623          	sw	zero,236(s0)
            if (proc != current)
ffffffffc0205ca2:	000b4797          	auipc	a5,0xb4
ffffffffc0205ca6:	4067b783          	ld	a5,1030(a5) # ffffffffc02ba0a8 <current>
ffffffffc0205caa:	00f40863          	beq	s0,a5,ffffffffc0205cba <wakeup_proc+0x8a>
    if (proc != idleproc)
ffffffffc0205cae:	000b4797          	auipc	a5,0xb4
ffffffffc0205cb2:	40a7b783          	ld	a5,1034(a5) # ffffffffc02ba0b8 <idleproc>
ffffffffc0205cb6:	06f41363          	bne	s0,a5,ffffffffc0205d1c <wakeup_proc+0xec>
}
ffffffffc0205cba:	6402                	ld	s0,0(sp)
ffffffffc0205cbc:	60a2                	ld	ra,8(sp)
ffffffffc0205cbe:	0141                	addi	sp,sp,16
        intr_enable();
ffffffffc0205cc0:	c61fa06f          	j	ffffffffc0200920 <intr_enable>
ffffffffc0205cc4:	6402                	ld	s0,0(sp)
ffffffffc0205cc6:	60a2                	ld	ra,8(sp)
            warn("wakeup runnable process.\n");
ffffffffc0205cc8:	00002617          	auipc	a2,0x2
ffffffffc0205ccc:	52060613          	addi	a2,a2,1312 # ffffffffc02081e8 <etext+0x1c1a>
ffffffffc0205cd0:	06000593          	li	a1,96
ffffffffc0205cd4:	00002517          	auipc	a0,0x2
ffffffffc0205cd8:	4fc50513          	addi	a0,a0,1276 # ffffffffc02081d0 <etext+0x1c02>
}
ffffffffc0205cdc:	0141                	addi	sp,sp,16
            warn("wakeup runnable process.\n");
ffffffffc0205cde:	fcafa06f          	j	ffffffffc02004a8 <__warn>
ffffffffc0205ce2:	00002617          	auipc	a2,0x2
ffffffffc0205ce6:	50660613          	addi	a2,a2,1286 # ffffffffc02081e8 <etext+0x1c1a>
ffffffffc0205cea:	06000593          	li	a1,96
ffffffffc0205cee:	00002517          	auipc	a0,0x2
ffffffffc0205cf2:	4e250513          	addi	a0,a0,1250 # ffffffffc02081d0 <etext+0x1c02>
ffffffffc0205cf6:	fb2fa0ef          	jal	ffffffffc02004a8 <__warn>
    if (flag)
ffffffffc0205cfa:	b7c1                	j	ffffffffc0205cba <wakeup_proc+0x8a>
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0205cfc:	00002697          	auipc	a3,0x2
ffffffffc0205d00:	4b468693          	addi	a3,a3,1204 # ffffffffc02081b0 <etext+0x1be2>
ffffffffc0205d04:	00001617          	auipc	a2,0x1
ffffffffc0205d08:	26460613          	addi	a2,a2,612 # ffffffffc0206f68 <etext+0x99a>
ffffffffc0205d0c:	05100593          	li	a1,81
ffffffffc0205d10:	00002517          	auipc	a0,0x2
ffffffffc0205d14:	4c050513          	addi	a0,a0,1216 # ffffffffc02081d0 <etext+0x1c02>
ffffffffc0205d18:	f26fa0ef          	jal	ffffffffc020043e <__panic>
        sched_class->enqueue(rq, proc);
ffffffffc0205d1c:	000b4797          	auipc	a5,0xb4
ffffffffc0205d20:	3ac7b783          	ld	a5,940(a5) # ffffffffc02ba0c8 <sched_class>
ffffffffc0205d24:	6b9c                	ld	a5,16(a5)
ffffffffc0205d26:	85a2                	mv	a1,s0
ffffffffc0205d28:	000b4517          	auipc	a0,0xb4
ffffffffc0205d2c:	39853503          	ld	a0,920(a0) # ffffffffc02ba0c0 <rq>
ffffffffc0205d30:	9782                	jalr	a5
ffffffffc0205d32:	b761                	j	ffffffffc0205cba <wakeup_proc+0x8a>

ffffffffc0205d34 <schedule>:

//lab4 请补充你在lab4中的代码
void schedule(void)
{
ffffffffc0205d34:	7179                	addi	sp,sp,-48
ffffffffc0205d36:	f406                	sd	ra,40(sp)
ffffffffc0205d38:	f022                	sd	s0,32(sp)
ffffffffc0205d3a:	ec26                	sd	s1,24(sp)
ffffffffc0205d3c:	e84a                	sd	s2,16(sp)
ffffffffc0205d3e:	e44e                	sd	s3,8(sp)
ffffffffc0205d40:	e052                	sd	s4,0(sp)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205d42:	100027f3          	csrr	a5,sstatus
ffffffffc0205d46:	8b89                	andi	a5,a5,2
ffffffffc0205d48:	4a01                	li	s4,0
ffffffffc0205d4a:	e3cd                	bnez	a5,ffffffffc0205dec <schedule+0xb8>
    bool intr_flag;

    local_intr_save(intr_flag);
    current->need_resched = 0;
ffffffffc0205d4c:	000b4497          	auipc	s1,0xb4
ffffffffc0205d50:	35c48493          	addi	s1,s1,860 # ffffffffc02ba0a8 <current>
ffffffffc0205d54:	608c                	ld	a1,0(s1)

    if (current->state == PROC_RUNNABLE) {
ffffffffc0205d56:	4789                	li	a5,2
ffffffffc0205d58:	000b4917          	auipc	s2,0xb4
ffffffffc0205d5c:	36890913          	addi	s2,s2,872 # ffffffffc02ba0c0 <rq>
ffffffffc0205d60:	4198                	lw	a4,0(a1)
    current->need_resched = 0;
ffffffffc0205d62:	0005bc23          	sd	zero,24(a1)
    if (current->state == PROC_RUNNABLE) {
ffffffffc0205d66:	000b4997          	auipc	s3,0xb4
ffffffffc0205d6a:	36298993          	addi	s3,s3,866 # ffffffffc02ba0c8 <sched_class>
ffffffffc0205d6e:	06f70263          	beq	a4,a5,ffffffffc0205dd2 <schedule+0x9e>
    return sched_class->pick_next(rq);
ffffffffc0205d72:	0009b783          	ld	a5,0(s3)
ffffffffc0205d76:	00093503          	ld	a0,0(s2)
ffffffffc0205d7a:	739c                	ld	a5,32(a5)
ffffffffc0205d7c:	9782                	jalr	a5
ffffffffc0205d7e:	842a                	mv	s0,a0
        sched_class_enqueue(current);
    }

    struct proc_struct *next = sched_class_pick_next();
    if (next != NULL) {
ffffffffc0205d80:	c521                	beqz	a0,ffffffffc0205dc8 <schedule+0x94>
    sched_class->dequeue(rq, proc);
ffffffffc0205d82:	0009b783          	ld	a5,0(s3)
ffffffffc0205d86:	00093503          	ld	a0,0(s2)
ffffffffc0205d8a:	85a2                	mv	a1,s0
ffffffffc0205d8c:	6f9c                	ld	a5,24(a5)
ffffffffc0205d8e:	9782                	jalr	a5
        sched_class_dequeue(next);
    } else {
        next = idleproc;
    }

    next->runs++;
ffffffffc0205d90:	441c                	lw	a5,8(s0)
    if (next != current) {
ffffffffc0205d92:	6098                	ld	a4,0(s1)
    next->runs++;
ffffffffc0205d94:	2785                	addiw	a5,a5,1
ffffffffc0205d96:	c41c                	sw	a5,8(s0)
    if (next != current) {
ffffffffc0205d98:	00870563          	beq	a4,s0,ffffffffc0205da2 <schedule+0x6e>
        proc_run(next);
ffffffffc0205d9c:	8522                	mv	a0,s0
ffffffffc0205d9e:	8cffe0ef          	jal	ffffffffc020466c <proc_run>
    if (flag)
ffffffffc0205da2:	000a1a63          	bnez	s4,ffffffffc0205db6 <schedule+0x82>
    }

    local_intr_restore(intr_flag);
}
ffffffffc0205da6:	70a2                	ld	ra,40(sp)
ffffffffc0205da8:	7402                	ld	s0,32(sp)
ffffffffc0205daa:	64e2                	ld	s1,24(sp)
ffffffffc0205dac:	6942                	ld	s2,16(sp)
ffffffffc0205dae:	69a2                	ld	s3,8(sp)
ffffffffc0205db0:	6a02                	ld	s4,0(sp)
ffffffffc0205db2:	6145                	addi	sp,sp,48
ffffffffc0205db4:	8082                	ret
ffffffffc0205db6:	7402                	ld	s0,32(sp)
ffffffffc0205db8:	70a2                	ld	ra,40(sp)
ffffffffc0205dba:	64e2                	ld	s1,24(sp)
ffffffffc0205dbc:	6942                	ld	s2,16(sp)
ffffffffc0205dbe:	69a2                	ld	s3,8(sp)
ffffffffc0205dc0:	6a02                	ld	s4,0(sp)
ffffffffc0205dc2:	6145                	addi	sp,sp,48
        intr_enable();
ffffffffc0205dc4:	b5dfa06f          	j	ffffffffc0200920 <intr_enable>
        next = idleproc;
ffffffffc0205dc8:	000b4417          	auipc	s0,0xb4
ffffffffc0205dcc:	2f043403          	ld	s0,752(s0) # ffffffffc02ba0b8 <idleproc>
ffffffffc0205dd0:	b7c1                	j	ffffffffc0205d90 <schedule+0x5c>
    if (proc != idleproc)
ffffffffc0205dd2:	000b4797          	auipc	a5,0xb4
ffffffffc0205dd6:	2e67b783          	ld	a5,742(a5) # ffffffffc02ba0b8 <idleproc>
ffffffffc0205dda:	f8f58ce3          	beq	a1,a5,ffffffffc0205d72 <schedule+0x3e>
        sched_class->enqueue(rq, proc);
ffffffffc0205dde:	0009b783          	ld	a5,0(s3)
ffffffffc0205de2:	00093503          	ld	a0,0(s2)
ffffffffc0205de6:	6b9c                	ld	a5,16(a5)
ffffffffc0205de8:	9782                	jalr	a5
ffffffffc0205dea:	b761                	j	ffffffffc0205d72 <schedule+0x3e>
        intr_disable();
ffffffffc0205dec:	b3bfa0ef          	jal	ffffffffc0200926 <intr_disable>
        return 1;
ffffffffc0205df0:	4a05                	li	s4,1
ffffffffc0205df2:	bfa9                	j	ffffffffc0205d4c <schedule+0x18>

ffffffffc0205df4 <sys_getpid>:
}

static int
sys_getpid(uint64_t arg[])
{
    return current->pid;
ffffffffc0205df4:	000b4797          	auipc	a5,0xb4
ffffffffc0205df8:	2b47b783          	ld	a5,692(a5) # ffffffffc02ba0a8 <current>
}
ffffffffc0205dfc:	43c8                	lw	a0,4(a5)
ffffffffc0205dfe:	8082                	ret

ffffffffc0205e00 <sys_gettime>:
    return 0;
}

static int sys_gettime(uint64_t arg[])
{
    return (int)(ticks * 10);
ffffffffc0205e00:	000b4797          	auipc	a5,0xb4
ffffffffc0205e04:	2507b783          	ld	a5,592(a5) # ffffffffc02ba050 <ticks>
ffffffffc0205e08:	0027951b          	slliw	a0,a5,0x2
ffffffffc0205e0c:	9d3d                	addw	a0,a0,a5
}
ffffffffc0205e0e:	0015151b          	slliw	a0,a0,0x1
ffffffffc0205e12:	8082                	ret

ffffffffc0205e14 <sys_lab6_set_priority>:

static int sys_lab6_set_priority(uint64_t arg[])
{
    lab6_set_priority((uint32_t)arg[0]);
ffffffffc0205e14:	4108                	lw	a0,0(a0)
{
ffffffffc0205e16:	1141                	addi	sp,sp,-16
ffffffffc0205e18:	e406                	sd	ra,8(sp)
    lab6_set_priority((uint32_t)arg[0]);
ffffffffc0205e1a:	a5dff0ef          	jal	ffffffffc0205876 <lab6_set_priority>
    return 0;
}
ffffffffc0205e1e:	60a2                	ld	ra,8(sp)
ffffffffc0205e20:	4501                	li	a0,0
ffffffffc0205e22:	0141                	addi	sp,sp,16
ffffffffc0205e24:	8082                	ret

ffffffffc0205e26 <sys_pgdir>:
{
ffffffffc0205e26:	715d                	addi	sp,sp,-80
    struct mm_struct *mm = current->mm;
ffffffffc0205e28:	000b4797          	auipc	a5,0xb4
ffffffffc0205e2c:	2807b783          	ld	a5,640(a5) # ffffffffc02ba0a8 <current>
{
ffffffffc0205e30:	fc26                	sd	s1,56(sp)
    struct mm_struct *mm = current->mm;
ffffffffc0205e32:	7784                	ld	s1,40(a5)
{
ffffffffc0205e34:	e486                	sd	ra,72(sp)
    if (mm == NULL || mm->pgdir == NULL) {
ffffffffc0205e36:	cce9                	beqz	s1,ffffffffc0205f10 <sys_pgdir+0xea>
ffffffffc0205e38:	6c98                	ld	a4,24(s1)
ffffffffc0205e3a:	cb79                	beqz	a4,ffffffffc0205f10 <sys_pgdir+0xea>
    cprintf("user page table (pid %d):\n", current->pid);
ffffffffc0205e3c:	43cc                	lw	a1,4(a5)
ffffffffc0205e3e:	f84a                	sd	s2,48(sp)
ffffffffc0205e40:	00002517          	auipc	a0,0x2
ffffffffc0205e44:	3c850513          	addi	a0,a0,968 # ffffffffc0208208 <etext+0x1c3a>
    for (uintptr_t va = USERBASE; va < USERTOP; ) {
ffffffffc0205e48:	80000937          	lui	s2,0x80000
ffffffffc0205e4c:	e0a2                	sd	s0,64(sp)
ffffffffc0205e4e:	f44e                	sd	s3,40(sp)
ffffffffc0205e50:	f052                	sd	s4,32(sp)
ffffffffc0205e52:	ec56                	sd	s5,24(sp)
ffffffffc0205e54:	e85a                	sd	s6,16(sp)
ffffffffc0205e56:	e45e                	sd	s7,8(sp)
ffffffffc0205e58:	e062                	sd	s8,0(sp)
ffffffffc0205e5a:	00200437          	lui	s0,0x200
    cprintf("user page table (pid %d):\n", current->pid);
ffffffffc0205e5e:	b3afa0ef          	jal	ffffffffc0200198 <cprintf>
                    (unsigned long long)(va + PGSIZE),
ffffffffc0205e62:	6a05                	lui	s4,0x1
        if ((pte & (PTE_V | PTE_U)) == (PTE_V | PTE_U) &&
ffffffffc0205e64:	49c5                	li	s3,17
            (pte & (PTE_R | PTE_X)) != 0 &&
ffffffffc0205e66:	4b91                	li	s7,4
            va = ROUNDUP(va + 1, PTSIZE);
ffffffffc0205e68:	00200b37          	lui	s6,0x200
ffffffffc0205e6c:	ffe00ab7          	lui	s5,0xffe00
    for (uintptr_t va = USERBASE; va < USERTOP; ) {
ffffffffc0205e70:	fff94913          	not	s2,s2
        pte_t *ptep = get_pte(mm->pgdir, va, 0);
ffffffffc0205e74:	6c88                	ld	a0,24(s1)
ffffffffc0205e76:	4601                	li	a2,0
ffffffffc0205e78:	85a2                	mv	a1,s0
ffffffffc0205e7a:	904fc0ef          	jal	ffffffffc0201f7e <get_pte>
        if (ptep == NULL) {
ffffffffc0205e7e:	c159                	beqz	a0,ffffffffc0205f04 <sys_pgdir+0xde>
        pte_t pte = *ptep;
ffffffffc0205e80:	610c                	ld	a1,0(a0)
                    (unsigned long long)(va + PGSIZE),
ffffffffc0205e82:	01440c33          	add	s8,s0,s4
        if ((pte & (PTE_V | PTE_U)) == (PTE_V | PTE_U) &&
ffffffffc0205e86:	0115f793          	andi	a5,a1,17
ffffffffc0205e8a:	03378263          	beq	a5,s3,ffffffffc0205eae <sys_pgdir+0x88>
        va += PGSIZE;
ffffffffc0205e8e:	8462                	mv	s0,s8
    for (uintptr_t va = USERBASE; va < USERTOP; ) {
ffffffffc0205e90:	fe8972e3          	bgeu	s2,s0,ffffffffc0205e74 <sys_pgdir+0x4e>
ffffffffc0205e94:	6406                	ld	s0,64(sp)
ffffffffc0205e96:	7942                	ld	s2,48(sp)
ffffffffc0205e98:	79a2                	ld	s3,40(sp)
ffffffffc0205e9a:	7a02                	ld	s4,32(sp)
ffffffffc0205e9c:	6ae2                	ld	s5,24(sp)
ffffffffc0205e9e:	6b42                	ld	s6,16(sp)
ffffffffc0205ea0:	6ba2                	ld	s7,8(sp)
ffffffffc0205ea2:	6c02                	ld	s8,0(sp)
    return 0;
ffffffffc0205ea4:	4501                	li	a0,0
}
ffffffffc0205ea6:	60a6                	ld	ra,72(sp)
ffffffffc0205ea8:	74e2                	ld	s1,56(sp)
ffffffffc0205eaa:	6161                	addi	sp,sp,80
ffffffffc0205eac:	8082                	ret
            (pte & (PTE_R | PTE_X)) != 0 &&
ffffffffc0205eae:	00a5f793          	andi	a5,a1,10
        if ((pte & (PTE_V | PTE_U)) == (PTE_V | PTE_U) &&
ffffffffc0205eb2:	dff1                	beqz	a5,ffffffffc0205e8e <sys_pgdir+0x68>
            (!(pte & PTE_W) || (pte & PTE_R))) {
ffffffffc0205eb4:	0065f793          	andi	a5,a1,6
            (pte & (PTE_R | PTE_X)) != 0 &&
ffffffffc0205eb8:	fd778be3          	beq	a5,s7,ffffffffc0205e8e <sys_pgdir+0x68>
            cprintf("  [0x%016llx, 0x%016llx) -> 0x%016llx %c%c%c%c\n",
ffffffffc0205ebc:	777d                	lui	a4,0xfffff
                    (unsigned long long)PTE_ADDR(pte),
ffffffffc0205ebe:	00259693          	slli	a3,a1,0x2
                    pte & PTE_R ? 'r' : '-', pte & PTE_W ? 'w' : '-',
ffffffffc0205ec2:	0025f793          	andi	a5,a1,2
            cprintf("  [0x%016llx, 0x%016llx) -> 0x%016llx %c%c%c%c\n",
ffffffffc0205ec6:	8ef9                	and	a3,a3,a4
ffffffffc0205ec8:	02d00713          	li	a4,45
ffffffffc0205ecc:	c399                	beqz	a5,ffffffffc0205ed2 <sys_pgdir+0xac>
ffffffffc0205ece:	07200713          	li	a4,114
                    pte & PTE_R ? 'r' : '-', pte & PTE_W ? 'w' : '-',
ffffffffc0205ed2:	0045f613          	andi	a2,a1,4
            cprintf("  [0x%016llx, 0x%016llx) -> 0x%016llx %c%c%c%c\n",
ffffffffc0205ed6:	02d00793          	li	a5,45
ffffffffc0205eda:	c219                	beqz	a2,ffffffffc0205ee0 <sys_pgdir+0xba>
ffffffffc0205edc:	07700793          	li	a5,119
                    pte & PTE_X ? 'x' : '-', 'u');
ffffffffc0205ee0:	89a1                	andi	a1,a1,8
            cprintf("  [0x%016llx, 0x%016llx) -> 0x%016llx %c%c%c%c\n",
ffffffffc0205ee2:	02d00813          	li	a6,45
ffffffffc0205ee6:	c199                	beqz	a1,ffffffffc0205eec <sys_pgdir+0xc6>
ffffffffc0205ee8:	07800813          	li	a6,120
ffffffffc0205eec:	85a2                	mv	a1,s0
ffffffffc0205eee:	07500893          	li	a7,117
ffffffffc0205ef2:	8662                	mv	a2,s8
ffffffffc0205ef4:	00002517          	auipc	a0,0x2
ffffffffc0205ef8:	33450513          	addi	a0,a0,820 # ffffffffc0208228 <etext+0x1c5a>
ffffffffc0205efc:	a9cfa0ef          	jal	ffffffffc0200198 <cprintf>
        va += PGSIZE;
ffffffffc0205f00:	8462                	mv	s0,s8
ffffffffc0205f02:	b779                	j	ffffffffc0205e90 <sys_pgdir+0x6a>
            va = ROUNDUP(va + 1, PTSIZE);
ffffffffc0205f04:	945a                	add	s0,s0,s6
ffffffffc0205f06:	01547433          	and	s0,s0,s5
    for (uintptr_t va = USERBASE; va < USERTOP; ) {
ffffffffc0205f0a:	f68975e3          	bgeu	s2,s0,ffffffffc0205e74 <sys_pgdir+0x4e>
ffffffffc0205f0e:	b759                	j	ffffffffc0205e94 <sys_pgdir+0x6e>
        return -E_INVAL;
ffffffffc0205f10:	5575                	li	a0,-3
ffffffffc0205f12:	bf51                	j	ffffffffc0205ea6 <sys_pgdir+0x80>

ffffffffc0205f14 <sys_putc>:
    cputchar((int)arg[0]);
ffffffffc0205f14:	4108                	lw	a0,0(a0)
{
ffffffffc0205f16:	1141                	addi	sp,sp,-16
ffffffffc0205f18:	e406                	sd	ra,8(sp)
    cputchar((int)arg[0]);
ffffffffc0205f1a:	ab2fa0ef          	jal	ffffffffc02001cc <cputchar>
}
ffffffffc0205f1e:	60a2                	ld	ra,8(sp)
ffffffffc0205f20:	4501                	li	a0,0
ffffffffc0205f22:	0141                	addi	sp,sp,16
ffffffffc0205f24:	8082                	ret

ffffffffc0205f26 <sys_kill>:
    return do_kill((int)arg[0]);
ffffffffc0205f26:	4108                	lw	a0,0(a0)
ffffffffc0205f28:	f42ff06f          	j	ffffffffc020566a <do_kill>

ffffffffc0205f2c <sys_yield>:
    return do_yield();
ffffffffc0205f2c:	f2eff06f          	j	ffffffffc020565a <do_yield>

ffffffffc0205f30 <syscall_user_buffer>:
{
ffffffffc0205f30:	715d                	addi	sp,sp,-80
ffffffffc0205f32:	f84a                	sd	s2,48(sp)
    struct mm_struct *mm = current->mm;
ffffffffc0205f34:	000b4797          	auipc	a5,0xb4
ffffffffc0205f38:	1747b783          	ld	a5,372(a5) # ffffffffc02ba0a8 <current>
{
ffffffffc0205f3c:	e486                	sd	ra,72(sp)
    struct mm_struct *mm = current->mm;
ffffffffc0205f3e:	0287b903          	ld	s2,40(a5)
    if (len == 0 || len > (uintptr_t)-1 - start ||
ffffffffc0205f42:	c5c1                	beqz	a1,ffffffffc0205fca <syscall_user_buffer+0x9a>
ffffffffc0205f44:	e0a2                	sd	s0,64(sp)
ffffffffc0205f46:	f44e                	sd	s3,40(sp)
ffffffffc0205f48:	00b509b3          	add	s3,a0,a1
ffffffffc0205f4c:	842a                	mv	s0,a0
ffffffffc0205f4e:	06a9ec63          	bltu	s3,a0,ffffffffc0205fc6 <syscall_user_buffer+0x96>
ffffffffc0205f52:	06090a63          	beqz	s2,ffffffffc0205fc6 <syscall_user_buffer+0x96>
        mm == NULL || mm->pgdir == NULL ||
ffffffffc0205f56:	01893783          	ld	a5,24(s2) # ffffffff80000018 <_binary_obj___user_matrix_out_size+0xffffffff7fff47a8>
ffffffffc0205f5a:	c7b5                	beqz	a5,ffffffffc0205fc6 <syscall_user_buffer+0x96>
ffffffffc0205f5c:	fc26                	sd	s1,56(sp)
        !user_mem_check(mm, start, len, write)) {
ffffffffc0205f5e:	86b2                	mv	a3,a2
ffffffffc0205f60:	84b2                	mv	s1,a2
ffffffffc0205f62:	862e                	mv	a2,a1
ffffffffc0205f64:	85aa                	mv	a1,a0
ffffffffc0205f66:	854a                	mv	a0,s2
ffffffffc0205f68:	fb3fd0ef          	jal	ffffffffc0203f1a <user_mem_check>
        mm == NULL || mm->pgdir == NULL ||
ffffffffc0205f6c:	c525                	beqz	a0,ffffffffc0205fd4 <syscall_user_buffer+0xa4>
    for (uintptr_t va = ROUNDDOWN(start, PGSIZE); va < end; va += PGSIZE) {
ffffffffc0205f6e:	77fd                	lui	a5,0xfffff
ffffffffc0205f70:	8c7d                	and	s0,s0,a5
ffffffffc0205f72:	05347563          	bgeu	s0,s3,ffffffffc0205fbc <syscall_user_buffer+0x8c>
ffffffffc0205f76:	f052                	sd	s4,32(sp)
ffffffffc0205f78:	ec56                	sd	s5,24(sp)
ffffffffc0205f7a:	e85a                	sd	s6,16(sp)
ffffffffc0205f7c:	e45e                	sd	s7,8(sp)
        if (ptep == NULL || (*ptep & required) != required) {
ffffffffc0205f7e:	4acd                	li	s5,19
        if (write && (*ptep & (PTE_W | PTE_COW)) != PTE_W &&
ffffffffc0205f80:	4b11                	li	s6,4
ffffffffc0205f82:	10000b93          	li	s7,256
    for (uintptr_t va = ROUNDDOWN(start, PGSIZE); va < end; va += PGSIZE) {
ffffffffc0205f86:	6a05                	lui	s4,0x1
        pte_t *ptep = get_pte(mm->pgdir, va, 0);
ffffffffc0205f88:	01893503          	ld	a0,24(s2)
ffffffffc0205f8c:	85a2                	mv	a1,s0
ffffffffc0205f8e:	4601                	li	a2,0
ffffffffc0205f90:	feffb0ef          	jal	ffffffffc0201f7e <get_pte>
    for (uintptr_t va = ROUNDDOWN(start, PGSIZE); va < end; va += PGSIZE) {
ffffffffc0205f94:	9452                	add	s0,s0,s4
        if (ptep == NULL || (*ptep & required) != required) {
ffffffffc0205f96:	c139                	beqz	a0,ffffffffc0205fdc <syscall_user_buffer+0xac>
ffffffffc0205f98:	611c                	ld	a5,0(a0)
ffffffffc0205f9a:	0137f713          	andi	a4,a5,19
        if (write && (*ptep & (PTE_W | PTE_COW)) != PTE_W &&
ffffffffc0205f9e:	1047f793          	andi	a5,a5,260
        if (ptep == NULL || (*ptep & required) != required) {
ffffffffc0205fa2:	03571d63          	bne	a4,s5,ffffffffc0205fdc <syscall_user_buffer+0xac>
        if (write && (*ptep & (PTE_W | PTE_COW)) != PTE_W &&
ffffffffc0205fa6:	c489                	beqz	s1,ffffffffc0205fb0 <syscall_user_buffer+0x80>
ffffffffc0205fa8:	01678463          	beq	a5,s6,ffffffffc0205fb0 <syscall_user_buffer+0x80>
ffffffffc0205fac:	03779863          	bne	a5,s7,ffffffffc0205fdc <syscall_user_buffer+0xac>
    for (uintptr_t va = ROUNDDOWN(start, PGSIZE); va < end; va += PGSIZE) {
ffffffffc0205fb0:	fd346ce3          	bltu	s0,s3,ffffffffc0205f88 <syscall_user_buffer+0x58>
ffffffffc0205fb4:	7a02                	ld	s4,32(sp)
ffffffffc0205fb6:	6ae2                	ld	s5,24(sp)
ffffffffc0205fb8:	6b42                	ld	s6,16(sp)
ffffffffc0205fba:	6ba2                	ld	s7,8(sp)
ffffffffc0205fbc:	6406                	ld	s0,64(sp)
ffffffffc0205fbe:	74e2                	ld	s1,56(sp)
ffffffffc0205fc0:	79a2                	ld	s3,40(sp)
    return 1;
ffffffffc0205fc2:	4505                	li	a0,1
ffffffffc0205fc4:	a021                	j	ffffffffc0205fcc <syscall_user_buffer+0x9c>
ffffffffc0205fc6:	6406                	ld	s0,64(sp)
ffffffffc0205fc8:	79a2                	ld	s3,40(sp)
        return 0;
ffffffffc0205fca:	4501                	li	a0,0
}
ffffffffc0205fcc:	60a6                	ld	ra,72(sp)
ffffffffc0205fce:	7942                	ld	s2,48(sp)
ffffffffc0205fd0:	6161                	addi	sp,sp,80
ffffffffc0205fd2:	8082                	ret
ffffffffc0205fd4:	6406                	ld	s0,64(sp)
ffffffffc0205fd6:	74e2                	ld	s1,56(sp)
ffffffffc0205fd8:	79a2                	ld	s3,40(sp)
ffffffffc0205fda:	bfc5                	j	ffffffffc0205fca <syscall_user_buffer+0x9a>
ffffffffc0205fdc:	6406                	ld	s0,64(sp)
ffffffffc0205fde:	74e2                	ld	s1,56(sp)
ffffffffc0205fe0:	79a2                	ld	s3,40(sp)
ffffffffc0205fe2:	7a02                	ld	s4,32(sp)
ffffffffc0205fe4:	6ae2                	ld	s5,24(sp)
ffffffffc0205fe6:	6b42                	ld	s6,16(sp)
ffffffffc0205fe8:	6ba2                	ld	s7,8(sp)
ffffffffc0205fea:	b7c5                	j	ffffffffc0205fca <syscall_user_buffer+0x9a>

ffffffffc0205fec <sys_exec>:
{
ffffffffc0205fec:	1141                	addi	sp,sp,-16
ffffffffc0205fee:	e022                	sd	s0,0(sp)
    if (!syscall_user_buffer((uintptr_t)arg[0], (size_t)arg[1], 0) ||
ffffffffc0205ff0:	650c                	ld	a1,8(a0)
{
ffffffffc0205ff2:	842a                	mv	s0,a0
    if (!syscall_user_buffer((uintptr_t)arg[0], (size_t)arg[1], 0) ||
ffffffffc0205ff4:	6108                	ld	a0,0(a0)
ffffffffc0205ff6:	4601                	li	a2,0
{
ffffffffc0205ff8:	e406                	sd	ra,8(sp)
    if (!syscall_user_buffer((uintptr_t)arg[0], (size_t)arg[1], 0) ||
ffffffffc0205ffa:	f37ff0ef          	jal	ffffffffc0205f30 <syscall_user_buffer>
ffffffffc0205ffe:	c105                	beqz	a0,ffffffffc020601e <sys_exec+0x32>
        !syscall_user_buffer((uintptr_t)arg[2], (size_t)arg[3], 0)) {
ffffffffc0206000:	6c0c                	ld	a1,24(s0)
ffffffffc0206002:	6808                	ld	a0,16(s0)
ffffffffc0206004:	4601                	li	a2,0
ffffffffc0206006:	f2bff0ef          	jal	ffffffffc0205f30 <syscall_user_buffer>
    if (!syscall_user_buffer((uintptr_t)arg[0], (size_t)arg[1], 0) ||
ffffffffc020600a:	c911                	beqz	a0,ffffffffc020601e <sys_exec+0x32>
    return do_execve((const char *)(uintptr_t)arg[0], (size_t)arg[1],
ffffffffc020600c:	6c14                	ld	a3,24(s0)
ffffffffc020600e:	6810                	ld	a2,16(s0)
ffffffffc0206010:	640c                	ld	a1,8(s0)
ffffffffc0206012:	6008                	ld	a0,0(s0)
}
ffffffffc0206014:	6402                	ld	s0,0(sp)
ffffffffc0206016:	60a2                	ld	ra,8(sp)
ffffffffc0206018:	0141                	addi	sp,sp,16
    return do_execve((const char *)(uintptr_t)arg[0], (size_t)arg[1],
ffffffffc020601a:	f1afe06f          	j	ffffffffc0204734 <do_execve>
}
ffffffffc020601e:	60a2                	ld	ra,8(sp)
ffffffffc0206020:	6402                	ld	s0,0(sp)
ffffffffc0206022:	5575                	li	a0,-3
ffffffffc0206024:	0141                	addi	sp,sp,16
ffffffffc0206026:	8082                	ret

ffffffffc0206028 <sys_wait>:
{
ffffffffc0206028:	1101                	addi	sp,sp,-32
ffffffffc020602a:	e426                	sd	s1,8(sp)
    int *store = (int *)(uintptr_t)arg[1];
ffffffffc020602c:	6504                	ld	s1,8(a0)
{
ffffffffc020602e:	e822                	sd	s0,16(sp)
ffffffffc0206030:	ec06                	sd	ra,24(sp)
ffffffffc0206032:	842a                	mv	s0,a0
    if (store != NULL &&
ffffffffc0206034:	c499                	beqz	s1,ffffffffc0206042 <sys_wait+0x1a>
        !syscall_user_buffer((uintptr_t)store, sizeof(*store), 1)) {
ffffffffc0206036:	4605                	li	a2,1
ffffffffc0206038:	4591                	li	a1,4
ffffffffc020603a:	8526                	mv	a0,s1
ffffffffc020603c:	ef5ff0ef          	jal	ffffffffc0205f30 <syscall_user_buffer>
    if (store != NULL &&
ffffffffc0206040:	c909                	beqz	a0,ffffffffc0206052 <sys_wait+0x2a>
    return do_wait((int)arg[0], store);
ffffffffc0206042:	4008                	lw	a0,0(s0)
}
ffffffffc0206044:	6442                	ld	s0,16(sp)
ffffffffc0206046:	60e2                	ld	ra,24(sp)
    return do_wait((int)arg[0], store);
ffffffffc0206048:	85a6                	mv	a1,s1
}
ffffffffc020604a:	64a2                	ld	s1,8(sp)
ffffffffc020604c:	6105                	addi	sp,sp,32
    return do_wait((int)arg[0], store);
ffffffffc020604e:	aa8ff06f          	j	ffffffffc02052f6 <do_wait>
}
ffffffffc0206052:	60e2                	ld	ra,24(sp)
ffffffffc0206054:	6442                	ld	s0,16(sp)
ffffffffc0206056:	64a2                	ld	s1,8(sp)
ffffffffc0206058:	5575                	li	a0,-3
ffffffffc020605a:	6105                	addi	sp,sp,32
ffffffffc020605c:	8082                	ret

ffffffffc020605e <sys_fork>:
    struct trapframe *tf = current->tf;
ffffffffc020605e:	000b4797          	auipc	a5,0xb4
ffffffffc0206062:	04a7b783          	ld	a5,74(a5) # ffffffffc02ba0a8 <current>
ffffffffc0206066:	73d0                	ld	a2,160(a5)
    return do_fork(0, tf->gpr.sp, tf);
ffffffffc0206068:	4501                	li	a0,0
ffffffffc020606a:	6a0c                	ld	a1,16(a2)
ffffffffc020606c:	c1ffe06f          	j	ffffffffc0204c8a <do_fork>

ffffffffc0206070 <sys_exit>:
    return do_exit((int)arg[0]);
ffffffffc0206070:	4108                	lw	a0,0(a0)
ffffffffc0206072:	91eff06f          	j	ffffffffc0205190 <do_exit>

ffffffffc0206076 <syscall>:

#define NUM_SYSCALLS        ((sizeof(syscalls)) / (sizeof(syscalls[0])))

void
syscall(void)
{
ffffffffc0206076:	7139                	addi	sp,sp,-64
ffffffffc0206078:	fc06                	sd	ra,56(sp)
ffffffffc020607a:	f822                	sd	s0,48(sp)
    assert(current != NULL && current->tf != NULL);
ffffffffc020607c:	000b4797          	auipc	a5,0xb4
ffffffffc0206080:	02c7b783          	ld	a5,44(a5) # ffffffffc02ba0a8 <current>
ffffffffc0206084:	c3b1                	beqz	a5,ffffffffc02060c8 <syscall+0x52>
ffffffffc0206086:	73c0                	ld	s0,160(a5)
ffffffffc0206088:	c021                	beqz	s0,ffffffffc02060c8 <syscall+0x52>
    static_assert(offsetof(struct trapframe, epc) == 33 * sizeof(uintptr_t));

    struct trapframe *tf = current->tf;
    uint64_t num = tf->gpr.a0;
    uint64_t arg[5] = {
        tf->gpr.a1, tf->gpr.a2, tf->gpr.a3, tf->gpr.a4, tf->gpr.a5,
ffffffffc020608a:	7028                	ld	a0,96(s0)
ffffffffc020608c:	7c38                	ld	a4,120(s0)
ffffffffc020608e:	7430                	ld	a2,104(s0)
ffffffffc0206090:	7834                	ld	a3,112(s0)
    uint64_t arg[5] = {
ffffffffc0206092:	6c2c                	ld	a1,88(s0)
    uint64_t num = tf->gpr.a0;
ffffffffc0206094:	683c                	ld	a5,80(s0)
    uint64_t arg[5] = {
ffffffffc0206096:	e82a                	sd	a0,16(sp)
ffffffffc0206098:	f43a                	sd	a4,40(sp)
ffffffffc020609a:	e42e                	sd	a1,8(sp)
ffffffffc020609c:	ec32                	sd	a2,24(sp)
ffffffffc020609e:	f036                	sd	a3,32(sp)
    };
    int ret = -E_INVAL;
    if (num < NUM_SYSCALLS && syscalls[num] != NULL) {
ffffffffc02060a0:	0ff00713          	li	a4,255
ffffffffc02060a4:	5575                	li	a0,-3
ffffffffc02060a6:	00f76c63          	bltu	a4,a5,ffffffffc02060be <syscall+0x48>
ffffffffc02060aa:	078e                	slli	a5,a5,0x3
ffffffffc02060ac:	00002717          	auipc	a4,0x2
ffffffffc02060b0:	38c70713          	addi	a4,a4,908 # ffffffffc0208438 <syscalls>
ffffffffc02060b4:	97ba                	add	a5,a5,a4
ffffffffc02060b6:	639c                	ld	a5,0(a5)
ffffffffc02060b8:	c399                	beqz	a5,ffffffffc02060be <syscall+0x48>
        ret = syscalls[num](arg);
ffffffffc02060ba:	0028                	addi	a0,sp,8
ffffffffc02060bc:	9782                	jalr	a5
    }
    /* Sign-extend errors to XLEN; exec may have replaced this same frame. */
    tf->gpr.a0 = (uintptr_t)(intptr_t)ret;
}
ffffffffc02060be:	70e2                	ld	ra,56(sp)
    tf->gpr.a0 = (uintptr_t)(intptr_t)ret;
ffffffffc02060c0:	e828                	sd	a0,80(s0)
}
ffffffffc02060c2:	7442                	ld	s0,48(sp)
ffffffffc02060c4:	6121                	addi	sp,sp,64
ffffffffc02060c6:	8082                	ret
    assert(current != NULL && current->tf != NULL);
ffffffffc02060c8:	00002697          	auipc	a3,0x2
ffffffffc02060cc:	19068693          	addi	a3,a3,400 # ffffffffc0208258 <etext+0x1c8a>
ffffffffc02060d0:	00001617          	auipc	a2,0x1
ffffffffc02060d4:	e9860613          	addi	a2,a2,-360 # ffffffffc0206f68 <etext+0x99a>
ffffffffc02060d8:	0a600593          	li	a1,166
ffffffffc02060dc:	00002517          	auipc	a0,0x2
ffffffffc02060e0:	1a450513          	addi	a0,a0,420 # ffffffffc0208280 <etext+0x1cb2>
ffffffffc02060e4:	b5afa0ef          	jal	ffffffffc020043e <__panic>

ffffffffc02060e8 <hash32>:
 *
 * High bits are more random, so we use them.
 * */
uint32_t
hash32(uint32_t val, unsigned int bits) {
    uint32_t hash = val * GOLDEN_RATIO_PRIME_32;
ffffffffc02060e8:	9e3707b7          	lui	a5,0x9e370
ffffffffc02060ec:	2785                	addiw	a5,a5,1 # ffffffff9e370001 <_binary_obj___user_matrix_out_size+0xffffffff9e364791>
ffffffffc02060ee:	02a787bb          	mulw	a5,a5,a0
    return (hash >> (32 - bits));
ffffffffc02060f2:	02000513          	li	a0,32
ffffffffc02060f6:	9d0d                	subw	a0,a0,a1
}
ffffffffc02060f8:	00a7d53b          	srlw	a0,a5,a0
ffffffffc02060fc:	8082                	ret

ffffffffc02060fe <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
ffffffffc02060fe:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0206102:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
ffffffffc0206104:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0206108:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
ffffffffc020610a:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc020610e:	f022                	sd	s0,32(sp)
ffffffffc0206110:	ec26                	sd	s1,24(sp)
ffffffffc0206112:	e84a                	sd	s2,16(sp)
ffffffffc0206114:	f406                	sd	ra,40(sp)
ffffffffc0206116:	84aa                	mv	s1,a0
ffffffffc0206118:	892e                	mv	s2,a1
    // first recursively print all preceding (more significant) digits
    if (num >= base) {
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
ffffffffc020611a:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
ffffffffc020611e:	2a01                	sext.w	s4,s4
    if (num >= base) {
ffffffffc0206120:	05067063          	bgeu	a2,a6,ffffffffc0206160 <printnum+0x62>
ffffffffc0206124:	e44e                	sd	s3,8(sp)
ffffffffc0206126:	89be                	mv	s3,a5
        while (-- width > 0)
ffffffffc0206128:	4785                	li	a5,1
ffffffffc020612a:	00e7d763          	bge	a5,a4,ffffffffc0206138 <printnum+0x3a>
            putch(padc, putdat);
ffffffffc020612e:	85ca                	mv	a1,s2
ffffffffc0206130:	854e                	mv	a0,s3
        while (-- width > 0)
ffffffffc0206132:	347d                	addiw	s0,s0,-1 # 1fffff <_binary_obj___user_matrix_out_size+0x1f478f>
            putch(padc, putdat);
ffffffffc0206134:	9482                	jalr	s1
        while (-- width > 0)
ffffffffc0206136:	fc65                	bnez	s0,ffffffffc020612e <printnum+0x30>
ffffffffc0206138:	69a2                	ld	s3,8(sp)
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
ffffffffc020613a:	1a02                	slli	s4,s4,0x20
ffffffffc020613c:	020a5a13          	srli	s4,s4,0x20
ffffffffc0206140:	00002797          	auipc	a5,0x2
ffffffffc0206144:	15878793          	addi	a5,a5,344 # ffffffffc0208298 <etext+0x1cca>
ffffffffc0206148:	97d2                	add	a5,a5,s4
    // Crashes if num >= base. No idea what going on here
    // Here is a quick fix
    // update: Stack grows downward and destory the SBI
    // sbi_console_putchar("0123456789abcdef"[mod]);
    // (*(int *)putdat)++;
}
ffffffffc020614a:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc020614c:	0007c503          	lbu	a0,0(a5)
}
ffffffffc0206150:	70a2                	ld	ra,40(sp)
ffffffffc0206152:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0206154:	85ca                	mv	a1,s2
ffffffffc0206156:	87a6                	mv	a5,s1
}
ffffffffc0206158:	6942                	ld	s2,16(sp)
ffffffffc020615a:	64e2                	ld	s1,24(sp)
ffffffffc020615c:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
ffffffffc020615e:	8782                	jr	a5
        printnum(putch, putdat, result, base, width - 1, padc);
ffffffffc0206160:	03065633          	divu	a2,a2,a6
ffffffffc0206164:	8722                	mv	a4,s0
ffffffffc0206166:	f99ff0ef          	jal	ffffffffc02060fe <printnum>
ffffffffc020616a:	bfc1                	j	ffffffffc020613a <printnum+0x3c>

ffffffffc020616c <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
ffffffffc020616c:	7119                	addi	sp,sp,-128
ffffffffc020616e:	f4a6                	sd	s1,104(sp)
ffffffffc0206170:	f0ca                	sd	s2,96(sp)
ffffffffc0206172:	ecce                	sd	s3,88(sp)
ffffffffc0206174:	e8d2                	sd	s4,80(sp)
ffffffffc0206176:	e4d6                	sd	s5,72(sp)
ffffffffc0206178:	e0da                	sd	s6,64(sp)
ffffffffc020617a:	f862                	sd	s8,48(sp)
ffffffffc020617c:	fc86                	sd	ra,120(sp)
ffffffffc020617e:	f8a2                	sd	s0,112(sp)
ffffffffc0206180:	fc5e                	sd	s7,56(sp)
ffffffffc0206182:	f466                	sd	s9,40(sp)
ffffffffc0206184:	f06a                	sd	s10,32(sp)
ffffffffc0206186:	ec6e                	sd	s11,24(sp)
ffffffffc0206188:	892a                	mv	s2,a0
ffffffffc020618a:	84ae                	mv	s1,a1
ffffffffc020618c:	8c32                	mv	s8,a2
ffffffffc020618e:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0206190:	02500993          	li	s3,37
        char padc = ' ';
        width = precision = -1;
        lflag = altflag = 0;

    reswitch:
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206194:	05500b13          	li	s6,85
ffffffffc0206198:	00003a97          	auipc	s5,0x3
ffffffffc020619c:	aa0a8a93          	addi	s5,s5,-1376 # ffffffffc0208c38 <syscalls+0x800>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc02061a0:	000c4503          	lbu	a0,0(s8)
ffffffffc02061a4:	001c0413          	addi	s0,s8,1
ffffffffc02061a8:	01350a63          	beq	a0,s3,ffffffffc02061bc <vprintfmt+0x50>
            if (ch == '\0') {
ffffffffc02061ac:	cd0d                	beqz	a0,ffffffffc02061e6 <vprintfmt+0x7a>
            putch(ch, putdat);
ffffffffc02061ae:	85a6                	mv	a1,s1
ffffffffc02061b0:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc02061b2:	00044503          	lbu	a0,0(s0)
ffffffffc02061b6:	0405                	addi	s0,s0,1
ffffffffc02061b8:	ff351ae3          	bne	a0,s3,ffffffffc02061ac <vprintfmt+0x40>
        char padc = ' ';
ffffffffc02061bc:	02000d93          	li	s11,32
        lflag = altflag = 0;
ffffffffc02061c0:	4b81                	li	s7,0
ffffffffc02061c2:	4601                	li	a2,0
        width = precision = -1;
ffffffffc02061c4:	5d7d                	li	s10,-1
ffffffffc02061c6:	5cfd                	li	s9,-1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02061c8:	00044683          	lbu	a3,0(s0)
ffffffffc02061cc:	00140c13          	addi	s8,s0,1
ffffffffc02061d0:	fdd6859b          	addiw	a1,a3,-35
ffffffffc02061d4:	0ff5f593          	zext.b	a1,a1
ffffffffc02061d8:	02bb6663          	bltu	s6,a1,ffffffffc0206204 <vprintfmt+0x98>
ffffffffc02061dc:	058a                	slli	a1,a1,0x2
ffffffffc02061de:	95d6                	add	a1,a1,s5
ffffffffc02061e0:	4198                	lw	a4,0(a1)
ffffffffc02061e2:	9756                	add	a4,a4,s5
ffffffffc02061e4:	8702                	jr	a4
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
ffffffffc02061e6:	70e6                	ld	ra,120(sp)
ffffffffc02061e8:	7446                	ld	s0,112(sp)
ffffffffc02061ea:	74a6                	ld	s1,104(sp)
ffffffffc02061ec:	7906                	ld	s2,96(sp)
ffffffffc02061ee:	69e6                	ld	s3,88(sp)
ffffffffc02061f0:	6a46                	ld	s4,80(sp)
ffffffffc02061f2:	6aa6                	ld	s5,72(sp)
ffffffffc02061f4:	6b06                	ld	s6,64(sp)
ffffffffc02061f6:	7be2                	ld	s7,56(sp)
ffffffffc02061f8:	7c42                	ld	s8,48(sp)
ffffffffc02061fa:	7ca2                	ld	s9,40(sp)
ffffffffc02061fc:	7d02                	ld	s10,32(sp)
ffffffffc02061fe:	6de2                	ld	s11,24(sp)
ffffffffc0206200:	6109                	addi	sp,sp,128
ffffffffc0206202:	8082                	ret
            putch('%', putdat);
ffffffffc0206204:	85a6                	mv	a1,s1
ffffffffc0206206:	02500513          	li	a0,37
ffffffffc020620a:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
ffffffffc020620c:	fff44703          	lbu	a4,-1(s0)
ffffffffc0206210:	02500793          	li	a5,37
ffffffffc0206214:	8c22                	mv	s8,s0
ffffffffc0206216:	f8f705e3          	beq	a4,a5,ffffffffc02061a0 <vprintfmt+0x34>
ffffffffc020621a:	02500713          	li	a4,37
ffffffffc020621e:	ffec4783          	lbu	a5,-2(s8)
ffffffffc0206222:	1c7d                	addi	s8,s8,-1
ffffffffc0206224:	fee79de3          	bne	a5,a4,ffffffffc020621e <vprintfmt+0xb2>
ffffffffc0206228:	bfa5                	j	ffffffffc02061a0 <vprintfmt+0x34>
                ch = *fmt;
ffffffffc020622a:	00144783          	lbu	a5,1(s0)
                if (ch < '0' || ch > '9') {
ffffffffc020622e:	4725                	li	a4,9
                precision = precision * 10 + ch - '0';
ffffffffc0206230:	fd068d1b          	addiw	s10,a3,-48
                if (ch < '0' || ch > '9') {
ffffffffc0206234:	fd07859b          	addiw	a1,a5,-48
                ch = *fmt;
ffffffffc0206238:	0007869b          	sext.w	a3,a5
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc020623c:	8462                	mv	s0,s8
                if (ch < '0' || ch > '9') {
ffffffffc020623e:	02b76563          	bltu	a4,a1,ffffffffc0206268 <vprintfmt+0xfc>
ffffffffc0206242:	4525                	li	a0,9
                ch = *fmt;
ffffffffc0206244:	00144783          	lbu	a5,1(s0)
                precision = precision * 10 + ch - '0';
ffffffffc0206248:	002d171b          	slliw	a4,s10,0x2
ffffffffc020624c:	01a7073b          	addw	a4,a4,s10
ffffffffc0206250:	0017171b          	slliw	a4,a4,0x1
ffffffffc0206254:	9f35                	addw	a4,a4,a3
                if (ch < '0' || ch > '9') {
ffffffffc0206256:	fd07859b          	addiw	a1,a5,-48
            for (precision = 0; ; ++ fmt) {
ffffffffc020625a:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
ffffffffc020625c:	fd070d1b          	addiw	s10,a4,-48
                ch = *fmt;
ffffffffc0206260:	0007869b          	sext.w	a3,a5
                if (ch < '0' || ch > '9') {
ffffffffc0206264:	feb570e3          	bgeu	a0,a1,ffffffffc0206244 <vprintfmt+0xd8>
            if (width < 0)
ffffffffc0206268:	f60cd0e3          	bgez	s9,ffffffffc02061c8 <vprintfmt+0x5c>
                width = precision, precision = -1;
ffffffffc020626c:	8cea                	mv	s9,s10
ffffffffc020626e:	5d7d                	li	s10,-1
ffffffffc0206270:	bfa1                	j	ffffffffc02061c8 <vprintfmt+0x5c>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206272:	8db6                	mv	s11,a3
ffffffffc0206274:	8462                	mv	s0,s8
ffffffffc0206276:	bf89                	j	ffffffffc02061c8 <vprintfmt+0x5c>
ffffffffc0206278:	8462                	mv	s0,s8
            altflag = 1;
ffffffffc020627a:	4b85                	li	s7,1
            goto reswitch;
ffffffffc020627c:	b7b1                	j	ffffffffc02061c8 <vprintfmt+0x5c>
    if (lflag >= 2) {
ffffffffc020627e:	4785                	li	a5,1
            precision = va_arg(ap, int);
ffffffffc0206280:	008a0713          	addi	a4,s4,8 # 1008 <_binary_obj___user_softint_out_size-0x83c0>
    if (lflag >= 2) {
ffffffffc0206284:	00c7c463          	blt	a5,a2,ffffffffc020628c <vprintfmt+0x120>
    else if (lflag) {
ffffffffc0206288:	1a060163          	beqz	a2,ffffffffc020642a <vprintfmt+0x2be>
        return va_arg(*ap, unsigned long);
ffffffffc020628c:	000a3603          	ld	a2,0(s4)
ffffffffc0206290:	46c1                	li	a3,16
ffffffffc0206292:	8a3a                	mv	s4,a4
            printnum(putch, putdat, num, base, width, padc);
ffffffffc0206294:	000d879b          	sext.w	a5,s11
ffffffffc0206298:	8766                	mv	a4,s9
ffffffffc020629a:	85a6                	mv	a1,s1
ffffffffc020629c:	854a                	mv	a0,s2
ffffffffc020629e:	e61ff0ef          	jal	ffffffffc02060fe <printnum>
            break;
ffffffffc02062a2:	bdfd                	j	ffffffffc02061a0 <vprintfmt+0x34>
            putch(va_arg(ap, int), putdat);
ffffffffc02062a4:	000a2503          	lw	a0,0(s4)
ffffffffc02062a8:	85a6                	mv	a1,s1
ffffffffc02062aa:	0a21                	addi	s4,s4,8
ffffffffc02062ac:	9902                	jalr	s2
            break;
ffffffffc02062ae:	bdcd                	j	ffffffffc02061a0 <vprintfmt+0x34>
    if (lflag >= 2) {
ffffffffc02062b0:	4785                	li	a5,1
            precision = va_arg(ap, int);
ffffffffc02062b2:	008a0713          	addi	a4,s4,8
    if (lflag >= 2) {
ffffffffc02062b6:	00c7c463          	blt	a5,a2,ffffffffc02062be <vprintfmt+0x152>
    else if (lflag) {
ffffffffc02062ba:	16060363          	beqz	a2,ffffffffc0206420 <vprintfmt+0x2b4>
        return va_arg(*ap, unsigned long);
ffffffffc02062be:	000a3603          	ld	a2,0(s4)
ffffffffc02062c2:	46a9                	li	a3,10
ffffffffc02062c4:	8a3a                	mv	s4,a4
ffffffffc02062c6:	b7f9                	j	ffffffffc0206294 <vprintfmt+0x128>
            putch('0', putdat);
ffffffffc02062c8:	85a6                	mv	a1,s1
ffffffffc02062ca:	03000513          	li	a0,48
ffffffffc02062ce:	9902                	jalr	s2
            putch('x', putdat);
ffffffffc02062d0:	85a6                	mv	a1,s1
ffffffffc02062d2:	07800513          	li	a0,120
ffffffffc02062d6:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc02062d8:	000a3603          	ld	a2,0(s4)
            goto number;
ffffffffc02062dc:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc02062de:	0a21                	addi	s4,s4,8
            goto number;
ffffffffc02062e0:	bf55                	j	ffffffffc0206294 <vprintfmt+0x128>
            putch(ch, putdat);
ffffffffc02062e2:	85a6                	mv	a1,s1
ffffffffc02062e4:	02500513          	li	a0,37
ffffffffc02062e8:	9902                	jalr	s2
            break;
ffffffffc02062ea:	bd5d                	j	ffffffffc02061a0 <vprintfmt+0x34>
            precision = va_arg(ap, int);
ffffffffc02062ec:	000a2d03          	lw	s10,0(s4)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02062f0:	8462                	mv	s0,s8
            precision = va_arg(ap, int);
ffffffffc02062f2:	0a21                	addi	s4,s4,8
            goto process_precision;
ffffffffc02062f4:	bf95                	j	ffffffffc0206268 <vprintfmt+0xfc>
    if (lflag >= 2) {
ffffffffc02062f6:	4785                	li	a5,1
            precision = va_arg(ap, int);
ffffffffc02062f8:	008a0713          	addi	a4,s4,8
    if (lflag >= 2) {
ffffffffc02062fc:	00c7c463          	blt	a5,a2,ffffffffc0206304 <vprintfmt+0x198>
    else if (lflag) {
ffffffffc0206300:	10060b63          	beqz	a2,ffffffffc0206416 <vprintfmt+0x2aa>
        return va_arg(*ap, unsigned long);
ffffffffc0206304:	000a3603          	ld	a2,0(s4)
ffffffffc0206308:	46a1                	li	a3,8
ffffffffc020630a:	8a3a                	mv	s4,a4
ffffffffc020630c:	b761                	j	ffffffffc0206294 <vprintfmt+0x128>
            if (width < 0)
ffffffffc020630e:	fffcc793          	not	a5,s9
ffffffffc0206312:	97fd                	srai	a5,a5,0x3f
ffffffffc0206314:	00fcf7b3          	and	a5,s9,a5
ffffffffc0206318:	00078c9b          	sext.w	s9,a5
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc020631c:	8462                	mv	s0,s8
            goto reswitch;
ffffffffc020631e:	b56d                	j	ffffffffc02061c8 <vprintfmt+0x5c>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0206320:	000a3403          	ld	s0,0(s4)
ffffffffc0206324:	008a0793          	addi	a5,s4,8
ffffffffc0206328:	e43e                	sd	a5,8(sp)
ffffffffc020632a:	12040063          	beqz	s0,ffffffffc020644a <vprintfmt+0x2de>
            if (width > 0 && padc != '-') {
ffffffffc020632e:	0d905963          	blez	s9,ffffffffc0206400 <vprintfmt+0x294>
ffffffffc0206332:	02d00793          	li	a5,45
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206336:	00140a13          	addi	s4,s0,1
            if (width > 0 && padc != '-') {
ffffffffc020633a:	12fd9763          	bne	s11,a5,ffffffffc0206468 <vprintfmt+0x2fc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc020633e:	00044783          	lbu	a5,0(s0)
ffffffffc0206342:	0007851b          	sext.w	a0,a5
ffffffffc0206346:	cb9d                	beqz	a5,ffffffffc020637c <vprintfmt+0x210>
ffffffffc0206348:	547d                	li	s0,-1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc020634a:	05e00d93          	li	s11,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc020634e:	000d4563          	bltz	s10,ffffffffc0206358 <vprintfmt+0x1ec>
ffffffffc0206352:	3d7d                	addiw	s10,s10,-1
ffffffffc0206354:	028d0263          	beq	s10,s0,ffffffffc0206378 <vprintfmt+0x20c>
                    putch('?', putdat);
ffffffffc0206358:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc020635a:	0c0b8d63          	beqz	s7,ffffffffc0206434 <vprintfmt+0x2c8>
ffffffffc020635e:	3781                	addiw	a5,a5,-32
ffffffffc0206360:	0cfdfa63          	bgeu	s11,a5,ffffffffc0206434 <vprintfmt+0x2c8>
                    putch('?', putdat);
ffffffffc0206364:	03f00513          	li	a0,63
ffffffffc0206368:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc020636a:	000a4783          	lbu	a5,0(s4)
ffffffffc020636e:	3cfd                	addiw	s9,s9,-1
ffffffffc0206370:	0a05                	addi	s4,s4,1
ffffffffc0206372:	0007851b          	sext.w	a0,a5
ffffffffc0206376:	ffe1                	bnez	a5,ffffffffc020634e <vprintfmt+0x1e2>
            for (; width > 0; width --) {
ffffffffc0206378:	01905963          	blez	s9,ffffffffc020638a <vprintfmt+0x21e>
                putch(' ', putdat);
ffffffffc020637c:	85a6                	mv	a1,s1
ffffffffc020637e:	02000513          	li	a0,32
            for (; width > 0; width --) {
ffffffffc0206382:	3cfd                	addiw	s9,s9,-1
                putch(' ', putdat);
ffffffffc0206384:	9902                	jalr	s2
            for (; width > 0; width --) {
ffffffffc0206386:	fe0c9be3          	bnez	s9,ffffffffc020637c <vprintfmt+0x210>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc020638a:	6a22                	ld	s4,8(sp)
ffffffffc020638c:	bd11                	j	ffffffffc02061a0 <vprintfmt+0x34>
    if (lflag >= 2) {
ffffffffc020638e:	4785                	li	a5,1
            precision = va_arg(ap, int);
ffffffffc0206390:	008a0b93          	addi	s7,s4,8
    if (lflag >= 2) {
ffffffffc0206394:	00c7c363          	blt	a5,a2,ffffffffc020639a <vprintfmt+0x22e>
    else if (lflag) {
ffffffffc0206398:	ce25                	beqz	a2,ffffffffc0206410 <vprintfmt+0x2a4>
        return va_arg(*ap, long);
ffffffffc020639a:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
ffffffffc020639e:	08044d63          	bltz	s0,ffffffffc0206438 <vprintfmt+0x2cc>
            num = getint(&ap, lflag);
ffffffffc02063a2:	8622                	mv	a2,s0
ffffffffc02063a4:	8a5e                	mv	s4,s7
ffffffffc02063a6:	46a9                	li	a3,10
ffffffffc02063a8:	b5f5                	j	ffffffffc0206294 <vprintfmt+0x128>
            if (err < 0) {
ffffffffc02063aa:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc02063ae:	4661                	li	a2,24
            if (err < 0) {
ffffffffc02063b0:	41f7d71b          	sraiw	a4,a5,0x1f
ffffffffc02063b4:	8fb9                	xor	a5,a5,a4
ffffffffc02063b6:	40e786bb          	subw	a3,a5,a4
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc02063ba:	02d64663          	blt	a2,a3,ffffffffc02063e6 <vprintfmt+0x27a>
ffffffffc02063be:	00369713          	slli	a4,a3,0x3
ffffffffc02063c2:	00003797          	auipc	a5,0x3
ffffffffc02063c6:	9ce78793          	addi	a5,a5,-1586 # ffffffffc0208d90 <error_string>
ffffffffc02063ca:	97ba                	add	a5,a5,a4
ffffffffc02063cc:	639c                	ld	a5,0(a5)
ffffffffc02063ce:	cf81                	beqz	a5,ffffffffc02063e6 <vprintfmt+0x27a>
                printfmt(putch, putdat, "%s", p);
ffffffffc02063d0:	86be                	mv	a3,a5
ffffffffc02063d2:	00000617          	auipc	a2,0x0
ffffffffc02063d6:	22660613          	addi	a2,a2,550 # ffffffffc02065f8 <etext+0x2a>
ffffffffc02063da:	85a6                	mv	a1,s1
ffffffffc02063dc:	854a                	mv	a0,s2
ffffffffc02063de:	0e8000ef          	jal	ffffffffc02064c6 <printfmt>
            err = va_arg(ap, int);
ffffffffc02063e2:	0a21                	addi	s4,s4,8
ffffffffc02063e4:	bb75                	j	ffffffffc02061a0 <vprintfmt+0x34>
                printfmt(putch, putdat, "error %d", err);
ffffffffc02063e6:	00002617          	auipc	a2,0x2
ffffffffc02063ea:	ed260613          	addi	a2,a2,-302 # ffffffffc02082b8 <etext+0x1cea>
ffffffffc02063ee:	85a6                	mv	a1,s1
ffffffffc02063f0:	854a                	mv	a0,s2
ffffffffc02063f2:	0d4000ef          	jal	ffffffffc02064c6 <printfmt>
            err = va_arg(ap, int);
ffffffffc02063f6:	0a21                	addi	s4,s4,8
ffffffffc02063f8:	b365                	j	ffffffffc02061a0 <vprintfmt+0x34>
            lflag ++;
ffffffffc02063fa:	2605                	addiw	a2,a2,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02063fc:	8462                	mv	s0,s8
            goto reswitch;
ffffffffc02063fe:	b3e9                	j	ffffffffc02061c8 <vprintfmt+0x5c>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206400:	00044783          	lbu	a5,0(s0)
ffffffffc0206404:	0007851b          	sext.w	a0,a5
ffffffffc0206408:	d3c9                	beqz	a5,ffffffffc020638a <vprintfmt+0x21e>
ffffffffc020640a:	00140a13          	addi	s4,s0,1
ffffffffc020640e:	bf2d                	j	ffffffffc0206348 <vprintfmt+0x1dc>
        return va_arg(*ap, int);
ffffffffc0206410:	000a2403          	lw	s0,0(s4)
ffffffffc0206414:	b769                	j	ffffffffc020639e <vprintfmt+0x232>
        return va_arg(*ap, unsigned int);
ffffffffc0206416:	000a6603          	lwu	a2,0(s4)
ffffffffc020641a:	46a1                	li	a3,8
ffffffffc020641c:	8a3a                	mv	s4,a4
ffffffffc020641e:	bd9d                	j	ffffffffc0206294 <vprintfmt+0x128>
ffffffffc0206420:	000a6603          	lwu	a2,0(s4)
ffffffffc0206424:	46a9                	li	a3,10
ffffffffc0206426:	8a3a                	mv	s4,a4
ffffffffc0206428:	b5b5                	j	ffffffffc0206294 <vprintfmt+0x128>
ffffffffc020642a:	000a6603          	lwu	a2,0(s4)
ffffffffc020642e:	46c1                	li	a3,16
ffffffffc0206430:	8a3a                	mv	s4,a4
ffffffffc0206432:	b58d                	j	ffffffffc0206294 <vprintfmt+0x128>
                    putch(ch, putdat);
ffffffffc0206434:	9902                	jalr	s2
ffffffffc0206436:	bf15                	j	ffffffffc020636a <vprintfmt+0x1fe>
                putch('-', putdat);
ffffffffc0206438:	85a6                	mv	a1,s1
ffffffffc020643a:	02d00513          	li	a0,45
ffffffffc020643e:	9902                	jalr	s2
                num = -(long long)num;
ffffffffc0206440:	40800633          	neg	a2,s0
ffffffffc0206444:	8a5e                	mv	s4,s7
ffffffffc0206446:	46a9                	li	a3,10
ffffffffc0206448:	b5b1                	j	ffffffffc0206294 <vprintfmt+0x128>
            if (width > 0 && padc != '-') {
ffffffffc020644a:	01905663          	blez	s9,ffffffffc0206456 <vprintfmt+0x2ea>
ffffffffc020644e:	02d00793          	li	a5,45
ffffffffc0206452:	04fd9263          	bne	s11,a5,ffffffffc0206496 <vprintfmt+0x32a>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206456:	02800793          	li	a5,40
ffffffffc020645a:	00002a17          	auipc	s4,0x2
ffffffffc020645e:	e57a0a13          	addi	s4,s4,-425 # ffffffffc02082b1 <etext+0x1ce3>
ffffffffc0206462:	02800513          	li	a0,40
ffffffffc0206466:	b5cd                	j	ffffffffc0206348 <vprintfmt+0x1dc>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0206468:	85ea                	mv	a1,s10
ffffffffc020646a:	8522                	mv	a0,s0
ffffffffc020646c:	094000ef          	jal	ffffffffc0206500 <strnlen>
ffffffffc0206470:	40ac8cbb          	subw	s9,s9,a0
ffffffffc0206474:	01905963          	blez	s9,ffffffffc0206486 <vprintfmt+0x31a>
                    putch(padc, putdat);
ffffffffc0206478:	2d81                	sext.w	s11,s11
ffffffffc020647a:	85a6                	mv	a1,s1
ffffffffc020647c:	856e                	mv	a0,s11
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc020647e:	3cfd                	addiw	s9,s9,-1
                    putch(padc, putdat);
ffffffffc0206480:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0206482:	fe0c9ce3          	bnez	s9,ffffffffc020647a <vprintfmt+0x30e>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206486:	00044783          	lbu	a5,0(s0)
ffffffffc020648a:	0007851b          	sext.w	a0,a5
ffffffffc020648e:	ea079de3          	bnez	a5,ffffffffc0206348 <vprintfmt+0x1dc>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0206492:	6a22                	ld	s4,8(sp)
ffffffffc0206494:	b331                	j	ffffffffc02061a0 <vprintfmt+0x34>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0206496:	85ea                	mv	a1,s10
ffffffffc0206498:	00002517          	auipc	a0,0x2
ffffffffc020649c:	e1850513          	addi	a0,a0,-488 # ffffffffc02082b0 <etext+0x1ce2>
ffffffffc02064a0:	060000ef          	jal	ffffffffc0206500 <strnlen>
ffffffffc02064a4:	40ac8cbb          	subw	s9,s9,a0
                p = "(null)";
ffffffffc02064a8:	00002417          	auipc	s0,0x2
ffffffffc02064ac:	e0840413          	addi	s0,s0,-504 # ffffffffc02082b0 <etext+0x1ce2>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc02064b0:	00002a17          	auipc	s4,0x2
ffffffffc02064b4:	e01a0a13          	addi	s4,s4,-511 # ffffffffc02082b1 <etext+0x1ce3>
ffffffffc02064b8:	02800793          	li	a5,40
ffffffffc02064bc:	02800513          	li	a0,40
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc02064c0:	fb904ce3          	bgtz	s9,ffffffffc0206478 <vprintfmt+0x30c>
ffffffffc02064c4:	b551                	j	ffffffffc0206348 <vprintfmt+0x1dc>

ffffffffc02064c6 <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc02064c6:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
ffffffffc02064c8:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc02064cc:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc02064ce:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc02064d0:	ec06                	sd	ra,24(sp)
ffffffffc02064d2:	f83a                	sd	a4,48(sp)
ffffffffc02064d4:	fc3e                	sd	a5,56(sp)
ffffffffc02064d6:	e0c2                	sd	a6,64(sp)
ffffffffc02064d8:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc02064da:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc02064dc:	c91ff0ef          	jal	ffffffffc020616c <vprintfmt>
}
ffffffffc02064e0:	60e2                	ld	ra,24(sp)
ffffffffc02064e2:	6161                	addi	sp,sp,80
ffffffffc02064e4:	8082                	ret

ffffffffc02064e6 <strlen>:
 * The strlen() function returns the length of string @s.
 * */
size_t
strlen(const char *s) {
    size_t cnt = 0;
    while (*s ++ != '\0') {
ffffffffc02064e6:	00054783          	lbu	a5,0(a0)
strlen(const char *s) {
ffffffffc02064ea:	872a                	mv	a4,a0
    size_t cnt = 0;
ffffffffc02064ec:	4501                	li	a0,0
    while (*s ++ != '\0') {
ffffffffc02064ee:	cb81                	beqz	a5,ffffffffc02064fe <strlen+0x18>
        cnt ++;
ffffffffc02064f0:	0505                	addi	a0,a0,1
    while (*s ++ != '\0') {
ffffffffc02064f2:	00a707b3          	add	a5,a4,a0
ffffffffc02064f6:	0007c783          	lbu	a5,0(a5)
ffffffffc02064fa:	fbfd                	bnez	a5,ffffffffc02064f0 <strlen+0xa>
ffffffffc02064fc:	8082                	ret
    }
    return cnt;
}
ffffffffc02064fe:	8082                	ret

ffffffffc0206500 <strnlen>:
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
    size_t cnt = 0;
ffffffffc0206500:	4781                	li	a5,0
    while (cnt < len && *s ++ != '\0') {
ffffffffc0206502:	e589                	bnez	a1,ffffffffc020650c <strnlen+0xc>
ffffffffc0206504:	a811                	j	ffffffffc0206518 <strnlen+0x18>
        cnt ++;
ffffffffc0206506:	0785                	addi	a5,a5,1
    while (cnt < len && *s ++ != '\0') {
ffffffffc0206508:	00f58863          	beq	a1,a5,ffffffffc0206518 <strnlen+0x18>
ffffffffc020650c:	00f50733          	add	a4,a0,a5
ffffffffc0206510:	00074703          	lbu	a4,0(a4)
ffffffffc0206514:	fb6d                	bnez	a4,ffffffffc0206506 <strnlen+0x6>
ffffffffc0206516:	85be                	mv	a1,a5
    }
    return cnt;
}
ffffffffc0206518:	852e                	mv	a0,a1
ffffffffc020651a:	8082                	ret

ffffffffc020651c <strcpy>:
char *
strcpy(char *dst, const char *src) {
#ifdef __HAVE_ARCH_STRCPY
    return __strcpy(dst, src);
#else
    char *p = dst;
ffffffffc020651c:	87aa                	mv	a5,a0
    while ((*p ++ = *src ++) != '\0')
ffffffffc020651e:	0005c703          	lbu	a4,0(a1)
ffffffffc0206522:	0785                	addi	a5,a5,1
ffffffffc0206524:	0585                	addi	a1,a1,1
ffffffffc0206526:	fee78fa3          	sb	a4,-1(a5)
ffffffffc020652a:	fb75                	bnez	a4,ffffffffc020651e <strcpy+0x2>
        /* nothing */;
    return dst;
#endif /* __HAVE_ARCH_STRCPY */
}
ffffffffc020652c:	8082                	ret

ffffffffc020652e <strcmp>:
int
strcmp(const char *s1, const char *s2) {
#ifdef __HAVE_ARCH_STRCMP
    return __strcmp(s1, s2);
#else
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc020652e:	00054783          	lbu	a5,0(a0)
ffffffffc0206532:	e791                	bnez	a5,ffffffffc020653e <strcmp+0x10>
ffffffffc0206534:	a02d                	j	ffffffffc020655e <strcmp+0x30>
ffffffffc0206536:	00054783          	lbu	a5,0(a0)
ffffffffc020653a:	cf89                	beqz	a5,ffffffffc0206554 <strcmp+0x26>
ffffffffc020653c:	85b6                	mv	a1,a3
ffffffffc020653e:	0005c703          	lbu	a4,0(a1)
        s1 ++, s2 ++;
ffffffffc0206542:	0505                	addi	a0,a0,1
ffffffffc0206544:	00158693          	addi	a3,a1,1
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0206548:	fef707e3          	beq	a4,a5,ffffffffc0206536 <strcmp+0x8>
    }
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc020654c:	0007851b          	sext.w	a0,a5
#endif /* __HAVE_ARCH_STRCMP */
}
ffffffffc0206550:	9d19                	subw	a0,a0,a4
ffffffffc0206552:	8082                	ret
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0206554:	0015c703          	lbu	a4,1(a1)
ffffffffc0206558:	4501                	li	a0,0
}
ffffffffc020655a:	9d19                	subw	a0,a0,a4
ffffffffc020655c:	8082                	ret
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc020655e:	0005c703          	lbu	a4,0(a1)
ffffffffc0206562:	4501                	li	a0,0
ffffffffc0206564:	b7f5                	j	ffffffffc0206550 <strcmp+0x22>

ffffffffc0206566 <strncmp>:
 * the characters differ, until a terminating null-character is reached, or
 * until @n characters match in both strings, whichever happens first.
 * */
int
strncmp(const char *s1, const char *s2, size_t n) {
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0206566:	ce01                	beqz	a2,ffffffffc020657e <strncmp+0x18>
ffffffffc0206568:	00054783          	lbu	a5,0(a0)
        n --, s1 ++, s2 ++;
ffffffffc020656c:	167d                	addi	a2,a2,-1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc020656e:	cb91                	beqz	a5,ffffffffc0206582 <strncmp+0x1c>
ffffffffc0206570:	0005c703          	lbu	a4,0(a1)
ffffffffc0206574:	00f71763          	bne	a4,a5,ffffffffc0206582 <strncmp+0x1c>
        n --, s1 ++, s2 ++;
ffffffffc0206578:	0505                	addi	a0,a0,1
ffffffffc020657a:	0585                	addi	a1,a1,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc020657c:	f675                	bnez	a2,ffffffffc0206568 <strncmp+0x2>
    }
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc020657e:	4501                	li	a0,0
ffffffffc0206580:	8082                	ret
ffffffffc0206582:	00054503          	lbu	a0,0(a0)
ffffffffc0206586:	0005c783          	lbu	a5,0(a1)
ffffffffc020658a:	9d1d                	subw	a0,a0,a5
}
ffffffffc020658c:	8082                	ret

ffffffffc020658e <strchr>:
 * The strchr() function returns a pointer to the first occurrence of
 * character in @s. If the value is not found, the function returns 'NULL'.
 * */
char *
strchr(const char *s, char c) {
    while (*s != '\0') {
ffffffffc020658e:	00054783          	lbu	a5,0(a0)
ffffffffc0206592:	c799                	beqz	a5,ffffffffc02065a0 <strchr+0x12>
        if (*s == c) {
ffffffffc0206594:	00f58763          	beq	a1,a5,ffffffffc02065a2 <strchr+0x14>
    while (*s != '\0') {
ffffffffc0206598:	00154783          	lbu	a5,1(a0)
            return (char *)s;
        }
        s ++;
ffffffffc020659c:	0505                	addi	a0,a0,1
    while (*s != '\0') {
ffffffffc020659e:	fbfd                	bnez	a5,ffffffffc0206594 <strchr+0x6>
    }
    return NULL;
ffffffffc02065a0:	4501                	li	a0,0
}
ffffffffc02065a2:	8082                	ret

ffffffffc02065a4 <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
ffffffffc02065a4:	ca01                	beqz	a2,ffffffffc02065b4 <memset+0x10>
ffffffffc02065a6:	962a                	add	a2,a2,a0
    char *p = s;
ffffffffc02065a8:	87aa                	mv	a5,a0
        *p ++ = c;
ffffffffc02065aa:	0785                	addi	a5,a5,1
ffffffffc02065ac:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
ffffffffc02065b0:	fef61de3          	bne	a2,a5,ffffffffc02065aa <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
ffffffffc02065b4:	8082                	ret

ffffffffc02065b6 <memcpy>:
#ifdef __HAVE_ARCH_MEMCPY
    return __memcpy(dst, src, n);
#else
    const char *s = src;
    char *d = dst;
    while (n -- > 0) {
ffffffffc02065b6:	ca19                	beqz	a2,ffffffffc02065cc <memcpy+0x16>
ffffffffc02065b8:	962e                	add	a2,a2,a1
    char *d = dst;
ffffffffc02065ba:	87aa                	mv	a5,a0
        *d ++ = *s ++;
ffffffffc02065bc:	0005c703          	lbu	a4,0(a1)
ffffffffc02065c0:	0585                	addi	a1,a1,1
ffffffffc02065c2:	0785                	addi	a5,a5,1
ffffffffc02065c4:	fee78fa3          	sb	a4,-1(a5)
    while (n -- > 0) {
ffffffffc02065c8:	feb61ae3          	bne	a2,a1,ffffffffc02065bc <memcpy+0x6>
    }
    return dst;
#endif /* __HAVE_ARCH_MEMCPY */
}
ffffffffc02065cc:	8082                	ret
