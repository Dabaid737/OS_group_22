
obj/__user_matrix.out:     file format elf64-littleriscv


Disassembly of section .text:

0000000000800020 <_start>:
    # move down the esp register
    # since it may cause page fault in backtrace
    # subl $0x20, %esp

    # call user-program function
    call umain
  800020:	166000ef          	jal	800186 <umain>
1:  j 1b
  800024:	a001                	j	800024 <_start+0x4>

0000000000800026 <__panic>:
#include <stdio.h>
#include <ulib.h>
#include <error.h>

void
__panic(const char *file, int line, const char *fmt, ...) {
  800026:	715d                	addi	sp,sp,-80
  800028:	e822                	sd	s0,16(sp)
  80002a:	fc3e                	sd	a5,56(sp)
  80002c:	8432                	mv	s0,a2
    // print the 'message'
    va_list ap;
    va_start(ap, fmt);
  80002e:	103c                	addi	a5,sp,40
    cprintf("user panic at %s:%d:\n    ", file, line);
  800030:	862e                	mv	a2,a1
  800032:	85aa                	mv	a1,a0
  800034:	00000517          	auipc	a0,0x0
  800038:	7a450513          	addi	a0,a0,1956 # 8007d8 <main+0xca>
__panic(const char *file, int line, const char *fmt, ...) {
  80003c:	ec06                	sd	ra,24(sp)
  80003e:	f436                	sd	a3,40(sp)
  800040:	f83a                	sd	a4,48(sp)
  800042:	e0c2                	sd	a6,64(sp)
  800044:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
  800046:	e43e                	sd	a5,8(sp)
    cprintf("user panic at %s:%d:\n    ", file, line);
  800048:	058000ef          	jal	8000a0 <cprintf>
    vcprintf(fmt, ap);
  80004c:	65a2                	ld	a1,8(sp)
  80004e:	8522                	mv	a0,s0
  800050:	030000ef          	jal	800080 <vcprintf>
    cprintf("\n");
  800054:	00000517          	auipc	a0,0x0
  800058:	7a450513          	addi	a0,a0,1956 # 8007f8 <main+0xea>
  80005c:	044000ef          	jal	8000a0 <cprintf>
    va_end(ap);
    exit(-E_PANIC);
  800060:	5559                	li	a0,-10
  800062:	100000ef          	jal	800162 <exit>

0000000000800066 <cputch>:
/* *
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt) {
  800066:	1141                	addi	sp,sp,-16
  800068:	e022                	sd	s0,0(sp)
  80006a:	e406                	sd	ra,8(sp)
  80006c:	842e                	mv	s0,a1
    sys_putc(c);
  80006e:	0e0000ef          	jal	80014e <sys_putc>
    (*cnt) ++;
  800072:	401c                	lw	a5,0(s0)
}
  800074:	60a2                	ld	ra,8(sp)
    (*cnt) ++;
  800076:	2785                	addiw	a5,a5,1
  800078:	c01c                	sw	a5,0(s0)
}
  80007a:	6402                	ld	s0,0(sp)
  80007c:	0141                	addi	sp,sp,16
  80007e:	8082                	ret

0000000000800080 <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int
vcprintf(const char *fmt, va_list ap) {
  800080:	1101                	addi	sp,sp,-32
  800082:	862a                	mv	a2,a0
  800084:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void*)cputch, &cnt, fmt, ap);
  800086:	00000517          	auipc	a0,0x0
  80008a:	fe050513          	addi	a0,a0,-32 # 800066 <cputch>
  80008e:	006c                	addi	a1,sp,12
vcprintf(const char *fmt, va_list ap) {
  800090:	ec06                	sd	ra,24(sp)
    int cnt = 0;
  800092:	c602                	sw	zero,12(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
  800094:	16c000ef          	jal	800200 <vprintfmt>
    return cnt;
}
  800098:	60e2                	ld	ra,24(sp)
  80009a:	4532                	lw	a0,12(sp)
  80009c:	6105                	addi	sp,sp,32
  80009e:	8082                	ret

00000000008000a0 <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int
cprintf(const char *fmt, ...) {
  8000a0:	711d                	addi	sp,sp,-96
    va_list ap;

    va_start(ap, fmt);
  8000a2:	02810313          	addi	t1,sp,40
cprintf(const char *fmt, ...) {
  8000a6:	f42e                	sd	a1,40(sp)
  8000a8:	f832                	sd	a2,48(sp)
  8000aa:	fc36                	sd	a3,56(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
  8000ac:	862a                	mv	a2,a0
  8000ae:	004c                	addi	a1,sp,4
  8000b0:	00000517          	auipc	a0,0x0
  8000b4:	fb650513          	addi	a0,a0,-74 # 800066 <cputch>
  8000b8:	869a                	mv	a3,t1
cprintf(const char *fmt, ...) {
  8000ba:	ec06                	sd	ra,24(sp)
  8000bc:	e0ba                	sd	a4,64(sp)
  8000be:	e4be                	sd	a5,72(sp)
  8000c0:	e8c2                	sd	a6,80(sp)
  8000c2:	ecc6                	sd	a7,88(sp)
    va_start(ap, fmt);
  8000c4:	e41a                	sd	t1,8(sp)
    int cnt = 0;
  8000c6:	c202                	sw	zero,4(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
  8000c8:	138000ef          	jal	800200 <vprintfmt>
    int cnt = vcprintf(fmt, ap);
    va_end(ap);

    return cnt;
}
  8000cc:	60e2                	ld	ra,24(sp)
  8000ce:	4512                	lw	a0,4(sp)
  8000d0:	6125                	addi	sp,sp,96
  8000d2:	8082                	ret

00000000008000d4 <sys_exit>:
    return (intptr_t)a0;
}

int
sys_exit(int64_t error_code)
{
  8000d4:	85aa                	mv	a1,a0
    register uintptr_t a2 asm("a2") = arg2;
  8000d6:	4601                	li	a2,0
    register uintptr_t a0 asm("a0") = num;
  8000d8:	4505                	li	a0,1
    register uintptr_t a3 asm("a3") = arg3;
  8000da:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  8000dc:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  8000de:	4781                	li	a5,0
    asm volatile ("ecall"
  8000e0:	00000073          	ecall
    return (int)syscall(SYS_exit, (uintptr_t)error_code, 0, 0, 0, 0);
}
  8000e4:	2501                	sext.w	a0,a0
  8000e6:	8082                	ret

00000000008000e8 <sys_fork>:
    register uintptr_t a0 asm("a0") = num;
  8000e8:	4509                	li	a0,2
    register uintptr_t a1 asm("a1") = arg1;
  8000ea:	4581                	li	a1,0
    register uintptr_t a2 asm("a2") = arg2;
  8000ec:	4601                	li	a2,0
    register uintptr_t a3 asm("a3") = arg3;
  8000ee:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  8000f0:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  8000f2:	4781                	li	a5,0
    asm volatile ("ecall"
  8000f4:	00000073          	ecall

int
sys_fork(void)
{
    return (int)syscall(SYS_fork, 0, 0, 0, 0, 0);
}
  8000f8:	2501                	sext.w	a0,a0
  8000fa:	8082                	ret

00000000008000fc <sys_wait>:

int
sys_wait(int64_t pid, int *store)
{
  8000fc:	87aa                	mv	a5,a0
  8000fe:	862e                	mv	a2,a1
    register uintptr_t a0 asm("a0") = num;
  800100:	450d                	li	a0,3
    register uintptr_t a1 asm("a1") = arg1;
  800102:	85be                	mv	a1,a5
    register uintptr_t a3 asm("a3") = arg3;
  800104:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  800106:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  800108:	4781                	li	a5,0
    asm volatile ("ecall"
  80010a:	00000073          	ecall
    return (int)syscall(SYS_wait, (uintptr_t)pid, (uintptr_t)store, 0, 0, 0);
}
  80010e:	2501                	sext.w	a0,a0
  800110:	8082                	ret

0000000000800112 <sys_yield>:
    register uintptr_t a0 asm("a0") = num;
  800112:	4529                	li	a0,10
    register uintptr_t a1 asm("a1") = arg1;
  800114:	4581                	li	a1,0
    register uintptr_t a2 asm("a2") = arg2;
  800116:	4601                	li	a2,0
    register uintptr_t a3 asm("a3") = arg3;
  800118:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  80011a:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  80011c:	4781                	li	a5,0
    asm volatile ("ecall"
  80011e:	00000073          	ecall

int
sys_yield(void)
{
    return (int)syscall(SYS_yield, 0, 0, 0, 0, 0);
}
  800122:	2501                	sext.w	a0,a0
  800124:	8082                	ret

0000000000800126 <sys_kill>:

int
sys_kill(int64_t pid)
{
  800126:	85aa                	mv	a1,a0
    register uintptr_t a2 asm("a2") = arg2;
  800128:	4601                	li	a2,0
    register uintptr_t a0 asm("a0") = num;
  80012a:	4531                	li	a0,12
    register uintptr_t a3 asm("a3") = arg3;
  80012c:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  80012e:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  800130:	4781                	li	a5,0
    asm volatile ("ecall"
  800132:	00000073          	ecall
    return (int)syscall(SYS_kill, (uintptr_t)pid, 0, 0, 0, 0);
}
  800136:	2501                	sext.w	a0,a0
  800138:	8082                	ret

000000000080013a <sys_getpid>:
    register uintptr_t a0 asm("a0") = num;
  80013a:	4549                	li	a0,18
    register uintptr_t a1 asm("a1") = arg1;
  80013c:	4581                	li	a1,0
    register uintptr_t a2 asm("a2") = arg2;
  80013e:	4601                	li	a2,0
    register uintptr_t a3 asm("a3") = arg3;
  800140:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  800142:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  800144:	4781                	li	a5,0
    asm volatile ("ecall"
  800146:	00000073          	ecall

int
sys_getpid(void)
{
    return (int)syscall(SYS_getpid, 0, 0, 0, 0, 0);
}
  80014a:	2501                	sext.w	a0,a0
  80014c:	8082                	ret

000000000080014e <sys_putc>:

int
sys_putc(int64_t c)
{
  80014e:	85aa                	mv	a1,a0
    register uintptr_t a2 asm("a2") = arg2;
  800150:	4601                	li	a2,0
    register uintptr_t a0 asm("a0") = num;
  800152:	4579                	li	a0,30
    register uintptr_t a3 asm("a3") = arg3;
  800154:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  800156:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  800158:	4781                	li	a5,0
    asm volatile ("ecall"
  80015a:	00000073          	ecall
    return (int)syscall(SYS_putc, (uintptr_t)c, 0, 0, 0, 0);
}
  80015e:	2501                	sext.w	a0,a0
  800160:	8082                	ret

0000000000800162 <exit>:
#include <syscall.h>
#include <stdio.h>
#include <ulib.h>

void
exit(int error_code) {
  800162:	1141                	addi	sp,sp,-16
  800164:	e406                	sd	ra,8(sp)
    sys_exit(error_code);
  800166:	f6fff0ef          	jal	8000d4 <sys_exit>
    cprintf("BUG: exit failed.\n");
  80016a:	00000517          	auipc	a0,0x0
  80016e:	69650513          	addi	a0,a0,1686 # 800800 <main+0xf2>
  800172:	f2fff0ef          	jal	8000a0 <cprintf>
    while (1);
  800176:	a001                	j	800176 <exit+0x14>

0000000000800178 <fork>:
}

int
fork(void) {
    return sys_fork();
  800178:	bf85                	j	8000e8 <sys_fork>

000000000080017a <wait>:
}

int
wait(void) {
    return sys_wait(0, NULL);
  80017a:	4581                	li	a1,0
  80017c:	4501                	li	a0,0
  80017e:	bfbd                	j	8000fc <sys_wait>

0000000000800180 <yield>:
    return sys_wait(pid, store);
}

void
yield(void) {
    sys_yield();
  800180:	bf49                	j	800112 <sys_yield>

0000000000800182 <kill>:
}

int
kill(int pid) {
    return sys_kill(pid);
  800182:	b755                	j	800126 <sys_kill>

0000000000800184 <getpid>:
}

int
getpid(void) {
    return sys_getpid();
  800184:	bf5d                	j	80013a <sys_getpid>

0000000000800186 <umain>:
#include <ulib.h>

int main(void);

void
umain(void) {
  800186:	1141                	addi	sp,sp,-16
  800188:	e406                	sd	ra,8(sp)
    int ret = main();
  80018a:	584000ef          	jal	80070e <main>
    exit(ret);
  80018e:	fd5ff0ef          	jal	800162 <exit>

0000000000800192 <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
  800192:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
  800196:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
  800198:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
  80019c:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
  80019e:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
  8001a2:	f022                	sd	s0,32(sp)
  8001a4:	ec26                	sd	s1,24(sp)
  8001a6:	e84a                	sd	s2,16(sp)
  8001a8:	f406                	sd	ra,40(sp)
  8001aa:	84aa                	mv	s1,a0
  8001ac:	892e                	mv	s2,a1
    // first recursively print all preceding (more significant) digits
    if (num >= base) {
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
  8001ae:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
  8001b2:	2a01                	sext.w	s4,s4
    if (num >= base) {
  8001b4:	05067063          	bgeu	a2,a6,8001f4 <printnum+0x62>
  8001b8:	e44e                	sd	s3,8(sp)
  8001ba:	89be                	mv	s3,a5
        while (-- width > 0)
  8001bc:	4785                	li	a5,1
  8001be:	00e7d763          	bge	a5,a4,8001cc <printnum+0x3a>
            putch(padc, putdat);
  8001c2:	85ca                	mv	a1,s2
  8001c4:	854e                	mv	a0,s3
        while (-- width > 0)
  8001c6:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
  8001c8:	9482                	jalr	s1
        while (-- width > 0)
  8001ca:	fc65                	bnez	s0,8001c2 <printnum+0x30>
  8001cc:	69a2                	ld	s3,8(sp)
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
  8001ce:	1a02                	slli	s4,s4,0x20
  8001d0:	020a5a13          	srli	s4,s4,0x20
  8001d4:	00000797          	auipc	a5,0x0
  8001d8:	64478793          	addi	a5,a5,1604 # 800818 <main+0x10a>
  8001dc:	97d2                	add	a5,a5,s4
    // Crashes if num >= base. No idea what going on here
    // Here is a quick fix
    // update: Stack grows downward and destory the SBI
    // sbi_console_putchar("0123456789abcdef"[mod]);
    // (*(int *)putdat)++;
}
  8001de:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
  8001e0:	0007c503          	lbu	a0,0(a5)
}
  8001e4:	70a2                	ld	ra,40(sp)
  8001e6:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
  8001e8:	85ca                	mv	a1,s2
  8001ea:	87a6                	mv	a5,s1
}
  8001ec:	6942                	ld	s2,16(sp)
  8001ee:	64e2                	ld	s1,24(sp)
  8001f0:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
  8001f2:	8782                	jr	a5
        printnum(putch, putdat, result, base, width - 1, padc);
  8001f4:	03065633          	divu	a2,a2,a6
  8001f8:	8722                	mv	a4,s0
  8001fa:	f99ff0ef          	jal	800192 <printnum>
  8001fe:	bfc1                	j	8001ce <printnum+0x3c>

0000000000800200 <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
  800200:	7119                	addi	sp,sp,-128
  800202:	f4a6                	sd	s1,104(sp)
  800204:	f0ca                	sd	s2,96(sp)
  800206:	ecce                	sd	s3,88(sp)
  800208:	e8d2                	sd	s4,80(sp)
  80020a:	e4d6                	sd	s5,72(sp)
  80020c:	e0da                	sd	s6,64(sp)
  80020e:	f862                	sd	s8,48(sp)
  800210:	fc86                	sd	ra,120(sp)
  800212:	f8a2                	sd	s0,112(sp)
  800214:	fc5e                	sd	s7,56(sp)
  800216:	f466                	sd	s9,40(sp)
  800218:	f06a                	sd	s10,32(sp)
  80021a:	ec6e                	sd	s11,24(sp)
  80021c:	892a                	mv	s2,a0
  80021e:	84ae                	mv	s1,a1
  800220:	8c32                	mv	s8,a2
  800222:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  800224:	02500993          	li	s3,37
        char padc = ' ';
        width = precision = -1;
        lflag = altflag = 0;

    reswitch:
        switch (ch = *(unsigned char *)fmt ++) {
  800228:	05500b13          	li	s6,85
  80022c:	00000a97          	auipc	s5,0x0
  800230:	764a8a93          	addi	s5,s5,1892 # 800990 <main+0x282>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  800234:	000c4503          	lbu	a0,0(s8)
  800238:	001c0413          	addi	s0,s8,1
  80023c:	01350a63          	beq	a0,s3,800250 <vprintfmt+0x50>
            if (ch == '\0') {
  800240:	cd0d                	beqz	a0,80027a <vprintfmt+0x7a>
            putch(ch, putdat);
  800242:	85a6                	mv	a1,s1
  800244:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  800246:	00044503          	lbu	a0,0(s0)
  80024a:	0405                	addi	s0,s0,1
  80024c:	ff351ae3          	bne	a0,s3,800240 <vprintfmt+0x40>
        char padc = ' ';
  800250:	02000d93          	li	s11,32
        lflag = altflag = 0;
  800254:	4b81                	li	s7,0
  800256:	4601                	li	a2,0
        width = precision = -1;
  800258:	5d7d                	li	s10,-1
  80025a:	5cfd                	li	s9,-1
        switch (ch = *(unsigned char *)fmt ++) {
  80025c:	00044683          	lbu	a3,0(s0)
  800260:	00140c13          	addi	s8,s0,1
  800264:	fdd6859b          	addiw	a1,a3,-35
  800268:	0ff5f593          	zext.b	a1,a1
  80026c:	02bb6663          	bltu	s6,a1,800298 <vprintfmt+0x98>
  800270:	058a                	slli	a1,a1,0x2
  800272:	95d6                	add	a1,a1,s5
  800274:	4198                	lw	a4,0(a1)
  800276:	9756                	add	a4,a4,s5
  800278:	8702                	jr	a4
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
  80027a:	70e6                	ld	ra,120(sp)
  80027c:	7446                	ld	s0,112(sp)
  80027e:	74a6                	ld	s1,104(sp)
  800280:	7906                	ld	s2,96(sp)
  800282:	69e6                	ld	s3,88(sp)
  800284:	6a46                	ld	s4,80(sp)
  800286:	6aa6                	ld	s5,72(sp)
  800288:	6b06                	ld	s6,64(sp)
  80028a:	7be2                	ld	s7,56(sp)
  80028c:	7c42                	ld	s8,48(sp)
  80028e:	7ca2                	ld	s9,40(sp)
  800290:	7d02                	ld	s10,32(sp)
  800292:	6de2                	ld	s11,24(sp)
  800294:	6109                	addi	sp,sp,128
  800296:	8082                	ret
            putch('%', putdat);
  800298:	85a6                	mv	a1,s1
  80029a:	02500513          	li	a0,37
  80029e:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
  8002a0:	fff44703          	lbu	a4,-1(s0)
  8002a4:	02500793          	li	a5,37
  8002a8:	8c22                	mv	s8,s0
  8002aa:	f8f705e3          	beq	a4,a5,800234 <vprintfmt+0x34>
  8002ae:	02500713          	li	a4,37
  8002b2:	ffec4783          	lbu	a5,-2(s8)
  8002b6:	1c7d                	addi	s8,s8,-1
  8002b8:	fee79de3          	bne	a5,a4,8002b2 <vprintfmt+0xb2>
  8002bc:	bfa5                	j	800234 <vprintfmt+0x34>
                ch = *fmt;
  8002be:	00144783          	lbu	a5,1(s0)
                if (ch < '0' || ch > '9') {
  8002c2:	4725                	li	a4,9
                precision = precision * 10 + ch - '0';
  8002c4:	fd068d1b          	addiw	s10,a3,-48
                if (ch < '0' || ch > '9') {
  8002c8:	fd07859b          	addiw	a1,a5,-48
                ch = *fmt;
  8002cc:	0007869b          	sext.w	a3,a5
        switch (ch = *(unsigned char *)fmt ++) {
  8002d0:	8462                	mv	s0,s8
                if (ch < '0' || ch > '9') {
  8002d2:	02b76563          	bltu	a4,a1,8002fc <vprintfmt+0xfc>
  8002d6:	4525                	li	a0,9
                ch = *fmt;
  8002d8:	00144783          	lbu	a5,1(s0)
                precision = precision * 10 + ch - '0';
  8002dc:	002d171b          	slliw	a4,s10,0x2
  8002e0:	01a7073b          	addw	a4,a4,s10
  8002e4:	0017171b          	slliw	a4,a4,0x1
  8002e8:	9f35                	addw	a4,a4,a3
                if (ch < '0' || ch > '9') {
  8002ea:	fd07859b          	addiw	a1,a5,-48
            for (precision = 0; ; ++ fmt) {
  8002ee:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
  8002f0:	fd070d1b          	addiw	s10,a4,-48
                ch = *fmt;
  8002f4:	0007869b          	sext.w	a3,a5
                if (ch < '0' || ch > '9') {
  8002f8:	feb570e3          	bgeu	a0,a1,8002d8 <vprintfmt+0xd8>
            if (width < 0)
  8002fc:	f60cd0e3          	bgez	s9,80025c <vprintfmt+0x5c>
                width = precision, precision = -1;
  800300:	8cea                	mv	s9,s10
  800302:	5d7d                	li	s10,-1
  800304:	bfa1                	j	80025c <vprintfmt+0x5c>
        switch (ch = *(unsigned char *)fmt ++) {
  800306:	8db6                	mv	s11,a3
  800308:	8462                	mv	s0,s8
  80030a:	bf89                	j	80025c <vprintfmt+0x5c>
  80030c:	8462                	mv	s0,s8
            altflag = 1;
  80030e:	4b85                	li	s7,1
            goto reswitch;
  800310:	b7b1                	j	80025c <vprintfmt+0x5c>
    if (lflag >= 2) {
  800312:	4785                	li	a5,1
            precision = va_arg(ap, int);
  800314:	008a0713          	addi	a4,s4,8
    if (lflag >= 2) {
  800318:	00c7c463          	blt	a5,a2,800320 <vprintfmt+0x120>
    else if (lflag) {
  80031c:	1a060163          	beqz	a2,8004be <vprintfmt+0x2be>
        return va_arg(*ap, unsigned long);
  800320:	000a3603          	ld	a2,0(s4)
  800324:	46c1                	li	a3,16
  800326:	8a3a                	mv	s4,a4
            printnum(putch, putdat, num, base, width, padc);
  800328:	000d879b          	sext.w	a5,s11
  80032c:	8766                	mv	a4,s9
  80032e:	85a6                	mv	a1,s1
  800330:	854a                	mv	a0,s2
  800332:	e61ff0ef          	jal	800192 <printnum>
            break;
  800336:	bdfd                	j	800234 <vprintfmt+0x34>
            putch(va_arg(ap, int), putdat);
  800338:	000a2503          	lw	a0,0(s4)
  80033c:	85a6                	mv	a1,s1
  80033e:	0a21                	addi	s4,s4,8
  800340:	9902                	jalr	s2
            break;
  800342:	bdcd                	j	800234 <vprintfmt+0x34>
    if (lflag >= 2) {
  800344:	4785                	li	a5,1
            precision = va_arg(ap, int);
  800346:	008a0713          	addi	a4,s4,8
    if (lflag >= 2) {
  80034a:	00c7c463          	blt	a5,a2,800352 <vprintfmt+0x152>
    else if (lflag) {
  80034e:	16060363          	beqz	a2,8004b4 <vprintfmt+0x2b4>
        return va_arg(*ap, unsigned long);
  800352:	000a3603          	ld	a2,0(s4)
  800356:	46a9                	li	a3,10
  800358:	8a3a                	mv	s4,a4
  80035a:	b7f9                	j	800328 <vprintfmt+0x128>
            putch('0', putdat);
  80035c:	85a6                	mv	a1,s1
  80035e:	03000513          	li	a0,48
  800362:	9902                	jalr	s2
            putch('x', putdat);
  800364:	85a6                	mv	a1,s1
  800366:	07800513          	li	a0,120
  80036a:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
  80036c:	000a3603          	ld	a2,0(s4)
            goto number;
  800370:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
  800372:	0a21                	addi	s4,s4,8
            goto number;
  800374:	bf55                	j	800328 <vprintfmt+0x128>
            putch(ch, putdat);
  800376:	85a6                	mv	a1,s1
  800378:	02500513          	li	a0,37
  80037c:	9902                	jalr	s2
            break;
  80037e:	bd5d                	j	800234 <vprintfmt+0x34>
            precision = va_arg(ap, int);
  800380:	000a2d03          	lw	s10,0(s4)
        switch (ch = *(unsigned char *)fmt ++) {
  800384:	8462                	mv	s0,s8
            precision = va_arg(ap, int);
  800386:	0a21                	addi	s4,s4,8
            goto process_precision;
  800388:	bf95                	j	8002fc <vprintfmt+0xfc>
    if (lflag >= 2) {
  80038a:	4785                	li	a5,1
            precision = va_arg(ap, int);
  80038c:	008a0713          	addi	a4,s4,8
    if (lflag >= 2) {
  800390:	00c7c463          	blt	a5,a2,800398 <vprintfmt+0x198>
    else if (lflag) {
  800394:	10060b63          	beqz	a2,8004aa <vprintfmt+0x2aa>
        return va_arg(*ap, unsigned long);
  800398:	000a3603          	ld	a2,0(s4)
  80039c:	46a1                	li	a3,8
  80039e:	8a3a                	mv	s4,a4
  8003a0:	b761                	j	800328 <vprintfmt+0x128>
            if (width < 0)
  8003a2:	fffcc793          	not	a5,s9
  8003a6:	97fd                	srai	a5,a5,0x3f
  8003a8:	00fcf7b3          	and	a5,s9,a5
  8003ac:	00078c9b          	sext.w	s9,a5
        switch (ch = *(unsigned char *)fmt ++) {
  8003b0:	8462                	mv	s0,s8
            goto reswitch;
  8003b2:	b56d                	j	80025c <vprintfmt+0x5c>
            if ((p = va_arg(ap, char *)) == NULL) {
  8003b4:	000a3403          	ld	s0,0(s4)
  8003b8:	008a0793          	addi	a5,s4,8
  8003bc:	e43e                	sd	a5,8(sp)
  8003be:	12040063          	beqz	s0,8004de <vprintfmt+0x2de>
            if (width > 0 && padc != '-') {
  8003c2:	0d905963          	blez	s9,800494 <vprintfmt+0x294>
  8003c6:	02d00793          	li	a5,45
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003ca:	00140a13          	addi	s4,s0,1
            if (width > 0 && padc != '-') {
  8003ce:	12fd9763          	bne	s11,a5,8004fc <vprintfmt+0x2fc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003d2:	00044783          	lbu	a5,0(s0)
  8003d6:	0007851b          	sext.w	a0,a5
  8003da:	cb9d                	beqz	a5,800410 <vprintfmt+0x210>
  8003dc:	547d                	li	s0,-1
                if (altflag && (ch < ' ' || ch > '~')) {
  8003de:	05e00d93          	li	s11,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003e2:	000d4563          	bltz	s10,8003ec <vprintfmt+0x1ec>
  8003e6:	3d7d                	addiw	s10,s10,-1
  8003e8:	028d0263          	beq	s10,s0,80040c <vprintfmt+0x20c>
                    putch('?', putdat);
  8003ec:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
  8003ee:	0c0b8d63          	beqz	s7,8004c8 <vprintfmt+0x2c8>
  8003f2:	3781                	addiw	a5,a5,-32
  8003f4:	0cfdfa63          	bgeu	s11,a5,8004c8 <vprintfmt+0x2c8>
                    putch('?', putdat);
  8003f8:	03f00513          	li	a0,63
  8003fc:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003fe:	000a4783          	lbu	a5,0(s4)
  800402:	3cfd                	addiw	s9,s9,-1
  800404:	0a05                	addi	s4,s4,1
  800406:	0007851b          	sext.w	a0,a5
  80040a:	ffe1                	bnez	a5,8003e2 <vprintfmt+0x1e2>
            for (; width > 0; width --) {
  80040c:	01905963          	blez	s9,80041e <vprintfmt+0x21e>
                putch(' ', putdat);
  800410:	85a6                	mv	a1,s1
  800412:	02000513          	li	a0,32
            for (; width > 0; width --) {
  800416:	3cfd                	addiw	s9,s9,-1
                putch(' ', putdat);
  800418:	9902                	jalr	s2
            for (; width > 0; width --) {
  80041a:	fe0c9be3          	bnez	s9,800410 <vprintfmt+0x210>
            if ((p = va_arg(ap, char *)) == NULL) {
  80041e:	6a22                	ld	s4,8(sp)
  800420:	bd11                	j	800234 <vprintfmt+0x34>
    if (lflag >= 2) {
  800422:	4785                	li	a5,1
            precision = va_arg(ap, int);
  800424:	008a0b93          	addi	s7,s4,8
    if (lflag >= 2) {
  800428:	00c7c363          	blt	a5,a2,80042e <vprintfmt+0x22e>
    else if (lflag) {
  80042c:	ce25                	beqz	a2,8004a4 <vprintfmt+0x2a4>
        return va_arg(*ap, long);
  80042e:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
  800432:	08044d63          	bltz	s0,8004cc <vprintfmt+0x2cc>
            num = getint(&ap, lflag);
  800436:	8622                	mv	a2,s0
  800438:	8a5e                	mv	s4,s7
  80043a:	46a9                	li	a3,10
  80043c:	b5f5                	j	800328 <vprintfmt+0x128>
            if (err < 0) {
  80043e:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
  800442:	4661                	li	a2,24
            if (err < 0) {
  800444:	41f7d71b          	sraiw	a4,a5,0x1f
  800448:	8fb9                	xor	a5,a5,a4
  80044a:	40e786bb          	subw	a3,a5,a4
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
  80044e:	02d64663          	blt	a2,a3,80047a <vprintfmt+0x27a>
  800452:	00369713          	slli	a4,a3,0x3
  800456:	00000797          	auipc	a5,0x0
  80045a:	69278793          	addi	a5,a5,1682 # 800ae8 <error_string>
  80045e:	97ba                	add	a5,a5,a4
  800460:	639c                	ld	a5,0(a5)
  800462:	cf81                	beqz	a5,80047a <vprintfmt+0x27a>
                printfmt(putch, putdat, "%s", p);
  800464:	86be                	mv	a3,a5
  800466:	00000617          	auipc	a2,0x0
  80046a:	3e260613          	addi	a2,a2,994 # 800848 <main+0x13a>
  80046e:	85a6                	mv	a1,s1
  800470:	854a                	mv	a0,s2
  800472:	0e8000ef          	jal	80055a <printfmt>
            err = va_arg(ap, int);
  800476:	0a21                	addi	s4,s4,8
  800478:	bb75                	j	800234 <vprintfmt+0x34>
                printfmt(putch, putdat, "error %d", err);
  80047a:	00000617          	auipc	a2,0x0
  80047e:	3be60613          	addi	a2,a2,958 # 800838 <main+0x12a>
  800482:	85a6                	mv	a1,s1
  800484:	854a                	mv	a0,s2
  800486:	0d4000ef          	jal	80055a <printfmt>
            err = va_arg(ap, int);
  80048a:	0a21                	addi	s4,s4,8
  80048c:	b365                	j	800234 <vprintfmt+0x34>
            lflag ++;
  80048e:	2605                	addiw	a2,a2,1
        switch (ch = *(unsigned char *)fmt ++) {
  800490:	8462                	mv	s0,s8
            goto reswitch;
  800492:	b3e9                	j	80025c <vprintfmt+0x5c>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  800494:	00044783          	lbu	a5,0(s0)
  800498:	0007851b          	sext.w	a0,a5
  80049c:	d3c9                	beqz	a5,80041e <vprintfmt+0x21e>
  80049e:	00140a13          	addi	s4,s0,1
  8004a2:	bf2d                	j	8003dc <vprintfmt+0x1dc>
        return va_arg(*ap, int);
  8004a4:	000a2403          	lw	s0,0(s4)
  8004a8:	b769                	j	800432 <vprintfmt+0x232>
        return va_arg(*ap, unsigned int);
  8004aa:	000a6603          	lwu	a2,0(s4)
  8004ae:	46a1                	li	a3,8
  8004b0:	8a3a                	mv	s4,a4
  8004b2:	bd9d                	j	800328 <vprintfmt+0x128>
  8004b4:	000a6603          	lwu	a2,0(s4)
  8004b8:	46a9                	li	a3,10
  8004ba:	8a3a                	mv	s4,a4
  8004bc:	b5b5                	j	800328 <vprintfmt+0x128>
  8004be:	000a6603          	lwu	a2,0(s4)
  8004c2:	46c1                	li	a3,16
  8004c4:	8a3a                	mv	s4,a4
  8004c6:	b58d                	j	800328 <vprintfmt+0x128>
                    putch(ch, putdat);
  8004c8:	9902                	jalr	s2
  8004ca:	bf15                	j	8003fe <vprintfmt+0x1fe>
                putch('-', putdat);
  8004cc:	85a6                	mv	a1,s1
  8004ce:	02d00513          	li	a0,45
  8004d2:	9902                	jalr	s2
                num = -(long long)num;
  8004d4:	40800633          	neg	a2,s0
  8004d8:	8a5e                	mv	s4,s7
  8004da:	46a9                	li	a3,10
  8004dc:	b5b1                	j	800328 <vprintfmt+0x128>
            if (width > 0 && padc != '-') {
  8004de:	01905663          	blez	s9,8004ea <vprintfmt+0x2ea>
  8004e2:	02d00793          	li	a5,45
  8004e6:	04fd9263          	bne	s11,a5,80052a <vprintfmt+0x32a>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8004ea:	02800793          	li	a5,40
  8004ee:	00000a17          	auipc	s4,0x0
  8004f2:	343a0a13          	addi	s4,s4,835 # 800831 <main+0x123>
  8004f6:	02800513          	li	a0,40
  8004fa:	b5cd                	j	8003dc <vprintfmt+0x1dc>
                for (width -= strnlen(p, precision); width > 0; width --) {
  8004fc:	85ea                	mv	a1,s10
  8004fe:	8522                	mv	a0,s0
  800500:	0c0000ef          	jal	8005c0 <strnlen>
  800504:	40ac8cbb          	subw	s9,s9,a0
  800508:	01905963          	blez	s9,80051a <vprintfmt+0x31a>
                    putch(padc, putdat);
  80050c:	2d81                	sext.w	s11,s11
  80050e:	85a6                	mv	a1,s1
  800510:	856e                	mv	a0,s11
                for (width -= strnlen(p, precision); width > 0; width --) {
  800512:	3cfd                	addiw	s9,s9,-1
                    putch(padc, putdat);
  800514:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
  800516:	fe0c9ce3          	bnez	s9,80050e <vprintfmt+0x30e>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  80051a:	00044783          	lbu	a5,0(s0)
  80051e:	0007851b          	sext.w	a0,a5
  800522:	ea079de3          	bnez	a5,8003dc <vprintfmt+0x1dc>
            if ((p = va_arg(ap, char *)) == NULL) {
  800526:	6a22                	ld	s4,8(sp)
  800528:	b331                	j	800234 <vprintfmt+0x34>
                for (width -= strnlen(p, precision); width > 0; width --) {
  80052a:	85ea                	mv	a1,s10
  80052c:	00000517          	auipc	a0,0x0
  800530:	30450513          	addi	a0,a0,772 # 800830 <main+0x122>
  800534:	08c000ef          	jal	8005c0 <strnlen>
  800538:	40ac8cbb          	subw	s9,s9,a0
                p = "(null)";
  80053c:	00000417          	auipc	s0,0x0
  800540:	2f440413          	addi	s0,s0,756 # 800830 <main+0x122>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  800544:	00000a17          	auipc	s4,0x0
  800548:	2eda0a13          	addi	s4,s4,749 # 800831 <main+0x123>
  80054c:	02800793          	li	a5,40
  800550:	02800513          	li	a0,40
                for (width -= strnlen(p, precision); width > 0; width --) {
  800554:	fb904ce3          	bgtz	s9,80050c <vprintfmt+0x30c>
  800558:	b551                	j	8003dc <vprintfmt+0x1dc>

000000000080055a <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  80055a:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
  80055c:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  800560:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
  800562:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  800564:	ec06                	sd	ra,24(sp)
  800566:	f83a                	sd	a4,48(sp)
  800568:	fc3e                	sd	a5,56(sp)
  80056a:	e0c2                	sd	a6,64(sp)
  80056c:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
  80056e:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
  800570:	c91ff0ef          	jal	800200 <vprintfmt>
}
  800574:	60e2                	ld	ra,24(sp)
  800576:	6161                	addi	sp,sp,80
  800578:	8082                	ret

000000000080057a <rand>:
 *
 * The rand() function return a value in the range [0, RAND_MAX].
 * */
int
rand(void) {
    next = (next * 0x5DEECE66DLL + 0xBLL) & ((1LL << 48) - 1);
  80057a:	00001697          	auipc	a3,0x1
  80057e:	a8668693          	addi	a3,a3,-1402 # 801000 <next>
  800582:	002ef737          	lui	a4,0x2ef
  800586:	629c                	ld	a5,0(a3)
  800588:	76770713          	addi	a4,a4,1895 # 2ef767 <_start-0x5108b9>
  80058c:	0736                	slli	a4,a4,0xd
  80058e:	66d70713          	addi	a4,a4,1645
  800592:	02e787b3          	mul	a5,a5,a4
    unsigned long long result = (next >> 12);
    return (int)do_div(result, RAND_MAX + 1);
  800596:	80000737          	lui	a4,0x80000
  80059a:	fff74713          	not	a4,a4
    next = (next * 0x5DEECE66DLL + 0xBLL) & ((1LL << 48) - 1);
  80059e:	07ad                	addi	a5,a5,11
  8005a0:	07c2                	slli	a5,a5,0x10
  8005a2:	83c1                	srli	a5,a5,0x10
    unsigned long long result = (next >> 12);
  8005a4:	00c7d513          	srli	a0,a5,0xc
    return (int)do_div(result, RAND_MAX + 1);
  8005a8:	02e57533          	remu	a0,a0,a4
    next = (next * 0x5DEECE66DLL + 0xBLL) & ((1LL << 48) - 1);
  8005ac:	e29c                	sd	a5,0(a3)
}
  8005ae:	2505                	addiw	a0,a0,1
  8005b0:	8082                	ret

00000000008005b2 <srand>:
 * srand - seed the random number generator with the given number
 * @seed:   the required seed number
 * */
void
srand(unsigned int seed) {
    next = seed;
  8005b2:	1502                	slli	a0,a0,0x20
  8005b4:	9101                	srli	a0,a0,0x20
  8005b6:	00001797          	auipc	a5,0x1
  8005ba:	a4a7b523          	sd	a0,-1462(a5) # 801000 <next>
}
  8005be:	8082                	ret

00000000008005c0 <strnlen>:
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
    size_t cnt = 0;
  8005c0:	4781                	li	a5,0
    while (cnt < len && *s ++ != '\0') {
  8005c2:	e589                	bnez	a1,8005cc <strnlen+0xc>
  8005c4:	a811                	j	8005d8 <strnlen+0x18>
        cnt ++;
  8005c6:	0785                	addi	a5,a5,1
    while (cnt < len && *s ++ != '\0') {
  8005c8:	00f58863          	beq	a1,a5,8005d8 <strnlen+0x18>
  8005cc:	00f50733          	add	a4,a0,a5
  8005d0:	00074703          	lbu	a4,0(a4) # ffffffff80000000 <mata+0xffffffff7f7fecd8>
  8005d4:	fb6d                	bnez	a4,8005c6 <strnlen+0x6>
  8005d6:	85be                	mv	a1,a5
    }
    return cnt;
}
  8005d8:	852e                	mv	a0,a1
  8005da:	8082                	ret

00000000008005dc <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
  8005dc:	ca01                	beqz	a2,8005ec <memset+0x10>
  8005de:	962a                	add	a2,a2,a0
    char *p = s;
  8005e0:	87aa                	mv	a5,a0
        *p ++ = c;
  8005e2:	0785                	addi	a5,a5,1
  8005e4:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
  8005e8:	fef61de3          	bne	a2,a5,8005e2 <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
  8005ec:	8082                	ret

00000000008005ee <work>:
static int mata[MATSIZE][MATSIZE];
static int matb[MATSIZE][MATSIZE];
static int matc[MATSIZE][MATSIZE];

void
work(unsigned int times) {
  8005ee:	7179                	addi	sp,sp,-48
  8005f0:	ec26                	sd	s1,24(sp)
  8005f2:	00001497          	auipc	s1,0x1
  8005f6:	d3648493          	addi	s1,s1,-714 # 801328 <mata>
  8005fa:	f022                	sd	s0,32(sp)
  8005fc:	e84a                	sd	s2,16(sp)
  8005fe:	e44e                	sd	s3,8(sp)
  800600:	f406                	sd	ra,40(sp)
  800602:	89aa                	mv	s3,a0
  800604:	00001917          	auipc	s2,0x1
  800608:	b9490913          	addi	s2,s2,-1132 # 801198 <matb>
  80060c:	00001597          	auipc	a1,0x1
  800610:	bb458593          	addi	a1,a1,-1100 # 8011c0 <matb+0x28>
  800614:	00001417          	auipc	s0,0x1
  800618:	d3c40413          	addi	s0,s0,-708 # 801350 <mata+0x28>
  80061c:	8626                	mv	a2,s1
    int i, j, k, size = MATSIZE;
    for (i = 0; i < size; i ++) {
        for (j = 0; j < size; j ++) {
            mata[i][j] = matb[i][j] = 1;
  80061e:	4685                	li	a3,1
        for (j = 0; j < size; j ++) {
  800620:	fd858793          	addi	a5,a1,-40
work(unsigned int times) {
  800624:	8732                	mv	a4,a2
            mata[i][j] = matb[i][j] = 1;
  800626:	c394                	sw	a3,0(a5)
  800628:	c314                	sw	a3,0(a4)
        for (j = 0; j < size; j ++) {
  80062a:	0791                	addi	a5,a5,4
  80062c:	0711                	addi	a4,a4,4
  80062e:	feb79ce3          	bne	a5,a1,800626 <work+0x38>
    for (i = 0; i < size; i ++) {
  800632:	02878593          	addi	a1,a5,40
  800636:	02860613          	addi	a2,a2,40
  80063a:	fe8593e3          	bne	a1,s0,800620 <work+0x32>
        }
    }

    yield();
  80063e:	b43ff0ef          	jal	800180 <yield>

    cprintf("pid %d is running (%d times)!.\n", getpid(), times);
  800642:	b43ff0ef          	jal	800184 <getpid>
  800646:	85aa                	mv	a1,a0
  800648:	864e                	mv	a2,s3
  80064a:	00000517          	auipc	a0,0x0
  80064e:	2c650513          	addi	a0,a0,710 # 800910 <main+0x202>
  800652:	a4fff0ef          	jal	8000a0 <cprintf>

    while (times -- > 0) {
  800656:	fff98f9b          	addiw	t6,s3,-1
  80065a:	00001e97          	auipc	t4,0x1
  80065e:	ccee8e93          	addi	t4,t4,-818 # 801328 <mata>
  800662:	00001f17          	auipc	t5,0x1
  800666:	e56f0f13          	addi	t5,t5,-426 # 8014b8 <mata+0x190>
  80066a:	00001397          	auipc	t2,0x1
  80066e:	9c638393          	addi	t2,t2,-1594 # 801030 <matc+0x28>
  800672:	52fd                	li	t0,-1
  800674:	08098163          	beqz	s3,8006f6 <work+0x108>
        for (i = 0; i < size; i ++) {
  800678:	00001317          	auipc	t1,0x1
  80067c:	99030313          	addi	t1,t1,-1648 # 801008 <matc>
work(unsigned int times) {
  800680:	8e1a                	mv	t3,t1
  800682:	88a6                	mv	a7,s1
  800684:	8576                	mv	a0,t4
  800686:	8872                	mv	a6,t3
            for (j = 0; j < size; j ++) {
                matc[i][j] = 0;
                for (k = 0; k < size; k ++) {
  800688:	e7050713          	addi	a4,a0,-400
work(unsigned int times) {
  80068c:	86c6                	mv	a3,a7
  80068e:	4601                	li	a2,0
                    matc[i][j] += mata[i][k] * matb[k][j];
  800690:	428c                	lw	a1,0(a3)
  800692:	431c                	lw	a5,0(a4)
                for (k = 0; k < size; k ++) {
  800694:	02870713          	addi	a4,a4,40
  800698:	0691                	addi	a3,a3,4
                    matc[i][j] += mata[i][k] * matb[k][j];
  80069a:	02b787bb          	mulw	a5,a5,a1
  80069e:	9e3d                	addw	a2,a2,a5
                for (k = 0; k < size; k ++) {
  8006a0:	fea718e3          	bne	a4,a0,800690 <work+0xa2>
  8006a4:	00c82023          	sw	a2,0(a6)
            for (j = 0; j < size; j ++) {
  8006a8:	00470513          	addi	a0,a4,4
  8006ac:	0811                	addi	a6,a6,4
  8006ae:	fc851de3          	bne	a0,s0,800688 <work+0x9a>
        for (i = 0; i < size; i ++) {
  8006b2:	02888893          	addi	a7,a7,40
  8006b6:	028e0e13          	addi	t3,t3,40
  8006ba:	fd1f15e3          	bne	t5,a7,800684 <work+0x96>
  8006be:	859e                	mv	a1,t2
  8006c0:	8826                	mv	a6,s1
  8006c2:	854a                	mv	a0,s2
work(unsigned int times) {
  8006c4:	86aa                	mv	a3,a0
  8006c6:	8742                	mv	a4,a6
  8006c8:	879a                	mv	a5,t1
                }
            }
        }
        for (i = 0; i < size; i ++) {
            for (j = 0; j < size; j ++) {
                mata[i][j] = matb[i][j] = matc[i][j];
  8006ca:	6390                	ld	a2,0(a5)
  8006cc:	0721                	addi	a4,a4,8
  8006ce:	07a1                	addi	a5,a5,8
  8006d0:	e290                	sd	a2,0(a3)
  8006d2:	fec73c23          	sd	a2,-8(a4)
            for (j = 0; j < size; j ++) {
  8006d6:	06a1                	addi	a3,a3,8
  8006d8:	feb799e3          	bne	a5,a1,8006ca <work+0xdc>
        for (i = 0; i < size; i ++) {
  8006dc:	02850513          	addi	a0,a0,40
  8006e0:	02830313          	addi	t1,t1,40
  8006e4:	02880813          	addi	a6,a6,40
  8006e8:	02878593          	addi	a1,a5,40
  8006ec:	fcae9ce3          	bne	t4,a0,8006c4 <work+0xd6>
    while (times -- > 0) {
  8006f0:	3ffd                	addiw	t6,t6,-1
  8006f2:	f85f93e3          	bne	t6,t0,800678 <work+0x8a>
            }
        }
    }
    cprintf("pid %d done!.\n", getpid());
  8006f6:	a8fff0ef          	jal	800184 <getpid>
  8006fa:	85aa                	mv	a1,a0
  8006fc:	00000517          	auipc	a0,0x0
  800700:	23450513          	addi	a0,a0,564 # 800930 <main+0x222>
  800704:	99dff0ef          	jal	8000a0 <cprintf>
    exit(0);
  800708:	4501                	li	a0,0
  80070a:	a59ff0ef          	jal	800162 <exit>

000000000080070e <main>:
}

const int total = 21;

int
main(void) {
  80070e:	7175                	addi	sp,sp,-144
  800710:	f4ce                	sd	s3,104(sp)
    int pids[total];
    memset(pids, 0, sizeof(pids));
  800712:	05400613          	li	a2,84
  800716:	4581                	li	a1,0
  800718:	0028                	addi	a0,sp,8
  80071a:	00810993          	addi	s3,sp,8
main(void) {
  80071e:	e122                	sd	s0,128(sp)
  800720:	fca6                	sd	s1,120(sp)
  800722:	f8ca                	sd	s2,112(sp)
  800724:	e506                	sd	ra,136(sp)
    memset(pids, 0, sizeof(pids));
  800726:	84ce                	mv	s1,s3
  800728:	eb5ff0ef          	jal	8005dc <memset>

    int i;
    for (i = 0; i < total; i ++) {
  80072c:	4401                	li	s0,0
  80072e:	4955                	li	s2,21
        if ((pids[i] = fork()) == 0) {
  800730:	a49ff0ef          	jal	800178 <fork>
  800734:	c088                	sw	a0,0(s1)
  800736:	cd2d                	beqz	a0,8007b0 <main+0xa2>
            srand(i * i);
            int times = (((unsigned int)rand()) % total);
            times = (times * times + 10) * 100;
            work(times);
        }
        if (pids[i] < 0) {
  800738:	04054663          	bltz	a0,800784 <main+0x76>
    for (i = 0; i < total; i ++) {
  80073c:	2405                	addiw	s0,s0,1
  80073e:	0491                	addi	s1,s1,4
  800740:	ff2418e3          	bne	s0,s2,800730 <main+0x22>
            goto failed;
        }
    }

    cprintf("fork ok.\n");
  800744:	00000517          	auipc	a0,0x0
  800748:	1fc50513          	addi	a0,a0,508 # 800940 <main+0x232>
  80074c:	955ff0ef          	jal	8000a0 <cprintf>
  800750:	4455                	li	s0,21

    for (i = 0; i < total; i ++) {
        if (wait() != 0) {
  800752:	a29ff0ef          	jal	80017a <wait>
  800756:	e10d                	bnez	a0,800778 <main+0x6a>
    for (i = 0; i < total; i ++) {
  800758:	347d                	addiw	s0,s0,-1
  80075a:	fc65                	bnez	s0,800752 <main+0x44>
            cprintf("wait failed.\n");
            goto failed;
        }
    }

    cprintf("matrix pass.\n");
  80075c:	00000517          	auipc	a0,0x0
  800760:	20450513          	addi	a0,a0,516 # 800960 <main+0x252>
  800764:	93dff0ef          	jal	8000a0 <cprintf>
        if (pids[i] > 0) {
            kill(pids[i]);
        }
    }
    panic("FAIL: T.T\n");
}
  800768:	60aa                	ld	ra,136(sp)
  80076a:	640a                	ld	s0,128(sp)
  80076c:	74e6                	ld	s1,120(sp)
  80076e:	7946                	ld	s2,112(sp)
  800770:	79a6                	ld	s3,104(sp)
  800772:	4501                	li	a0,0
  800774:	6149                	addi	sp,sp,144
  800776:	8082                	ret
            cprintf("wait failed.\n");
  800778:	00000517          	auipc	a0,0x0
  80077c:	1d850513          	addi	a0,a0,472 # 800950 <main+0x242>
  800780:	921ff0ef          	jal	8000a0 <cprintf>
    for (i = 0; i < total; i ++) {
  800784:	08e0                	addi	s0,sp,92
        if (pids[i] > 0) {
  800786:	0009a503          	lw	a0,0(s3)
  80078a:	00a05463          	blez	a0,800792 <main+0x84>
            kill(pids[i]);
  80078e:	9f5ff0ef          	jal	800182 <kill>
    for (i = 0; i < total; i ++) {
  800792:	0991                	addi	s3,s3,4
  800794:	fe8999e3          	bne	s3,s0,800786 <main+0x78>
    panic("FAIL: T.T\n");
  800798:	00000617          	auipc	a2,0x0
  80079c:	1d860613          	addi	a2,a2,472 # 800970 <main+0x262>
  8007a0:	05200593          	li	a1,82
  8007a4:	00000517          	auipc	a0,0x0
  8007a8:	1dc50513          	addi	a0,a0,476 # 800980 <main+0x272>
  8007ac:	87bff0ef          	jal	800026 <__panic>
            srand(i * i);
  8007b0:	0284053b          	mulw	a0,s0,s0
  8007b4:	dffff0ef          	jal	8005b2 <srand>
            int times = (((unsigned int)rand()) % total);
  8007b8:	dc3ff0ef          	jal	80057a <rand>
  8007bc:	47d5                	li	a5,21
  8007be:	02f577bb          	remuw	a5,a0,a5
            times = (times * times + 10) * 100;
  8007c2:	06400513          	li	a0,100
  8007c6:	02f787bb          	mulw	a5,a5,a5
  8007ca:	27a9                	addiw	a5,a5,10
  8007cc:	02f5053b          	mulw	a0,a0,a5
            work(times);
  8007d0:	e1fff0ef          	jal	8005ee <work>
