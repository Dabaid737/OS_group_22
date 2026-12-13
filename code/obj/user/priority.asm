
obj/__user_priority.out:     file format elf64-littleriscv


Disassembly of section .text:

0000000000800020 <_start>:
    # move down the esp register
    # since it may cause page fault in backtrace
    # subl $0x20, %esp

    # call user-program function
    call umain
  800020:	17c000ef          	jal	80019c <umain>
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
  800038:	74c50513          	addi	a0,a0,1868 # 800780 <main+0x1c2>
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
  800058:	74c50513          	addi	a0,a0,1868 # 8007a0 <main+0x1e2>
  80005c:	044000ef          	jal	8000a0 <cprintf>
    va_end(ap);
    exit(-E_PANIC);
  800060:	5559                	li	a0,-10
  800062:	114000ef          	jal	800176 <exit>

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
  80006e:	0cc000ef          	jal	80013a <sys_putc>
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
  800094:	182000ef          	jal	800216 <vprintfmt>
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
  8000c8:	14e000ef          	jal	800216 <vprintfmt>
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

0000000000800112 <sys_kill>:
    return (int)syscall(SYS_yield, 0, 0, 0, 0, 0);
}

int
sys_kill(int64_t pid)
{
  800112:	85aa                	mv	a1,a0
    register uintptr_t a2 asm("a2") = arg2;
  800114:	4601                	li	a2,0
    register uintptr_t a0 asm("a0") = num;
  800116:	4531                	li	a0,12
    register uintptr_t a3 asm("a3") = arg3;
  800118:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  80011a:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  80011c:	4781                	li	a5,0
    asm volatile ("ecall"
  80011e:	00000073          	ecall
    return (int)syscall(SYS_kill, (uintptr_t)pid, 0, 0, 0, 0);
}
  800122:	2501                	sext.w	a0,a0
  800124:	8082                	ret

0000000000800126 <sys_getpid>:
    register uintptr_t a0 asm("a0") = num;
  800126:	4549                	li	a0,18
    register uintptr_t a1 asm("a1") = arg1;
  800128:	4581                	li	a1,0
    register uintptr_t a2 asm("a2") = arg2;
  80012a:	4601                	li	a2,0
    register uintptr_t a3 asm("a3") = arg3;
  80012c:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  80012e:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  800130:	4781                	li	a5,0
    asm volatile ("ecall"
  800132:	00000073          	ecall

int
sys_getpid(void)
{
    return (int)syscall(SYS_getpid, 0, 0, 0, 0, 0);
}
  800136:	2501                	sext.w	a0,a0
  800138:	8082                	ret

000000000080013a <sys_putc>:

int
sys_putc(int64_t c)
{
  80013a:	85aa                	mv	a1,a0
    register uintptr_t a2 asm("a2") = arg2;
  80013c:	4601                	li	a2,0
    register uintptr_t a0 asm("a0") = num;
  80013e:	4579                	li	a0,30
    register uintptr_t a3 asm("a3") = arg3;
  800140:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  800142:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  800144:	4781                	li	a5,0
    asm volatile ("ecall"
  800146:	00000073          	ecall
    return (int)syscall(SYS_putc, (uintptr_t)c, 0, 0, 0, 0);
}
  80014a:	2501                	sext.w	a0,a0
  80014c:	8082                	ret

000000000080014e <sys_gettime>:
    register uintptr_t a0 asm("a0") = num;
  80014e:	4545                	li	a0,17
    register uintptr_t a1 asm("a1") = arg1;
  800150:	4581                	li	a1,0
    register uintptr_t a2 asm("a2") = arg2;
  800152:	4601                	li	a2,0
    register uintptr_t a3 asm("a3") = arg3;
  800154:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  800156:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  800158:	4781                	li	a5,0
    asm volatile ("ecall"
  80015a:	00000073          	ecall
}

int sys_gettime(void)
{
    return (int)syscall(SYS_gettime, 0, 0, 0, 0, 0);
}
  80015e:	2501                	sext.w	a0,a0
  800160:	8082                	ret

0000000000800162 <sys_lab6_set_priority>:

void sys_lab6_set_priority(uint64_t priority)
{
  800162:	85aa                	mv	a1,a0
    register uintptr_t a2 asm("a2") = arg2;
  800164:	4601                	li	a2,0
    register uintptr_t a0 asm("a0") = num;
  800166:	0ff00513          	li	a0,255
    register uintptr_t a3 asm("a3") = arg3;
  80016a:	4681                	li	a3,0
    register uintptr_t a4 asm("a4") = arg4;
  80016c:	4701                	li	a4,0
    register uintptr_t a5 asm("a5") = arg5;
  80016e:	4781                	li	a5,0
    asm volatile ("ecall"
  800170:	00000073          	ecall
    syscall(SYS_lab6_set_priority, (uintptr_t)priority, 0, 0, 0, 0);
  800174:	8082                	ret

0000000000800176 <exit>:
#include <syscall.h>
#include <stdio.h>
#include <ulib.h>

void
exit(int error_code) {
  800176:	1141                	addi	sp,sp,-16
  800178:	e406                	sd	ra,8(sp)
    sys_exit(error_code);
  80017a:	f5bff0ef          	jal	8000d4 <sys_exit>
    cprintf("BUG: exit failed.\n");
  80017e:	00000517          	auipc	a0,0x0
  800182:	62a50513          	addi	a0,a0,1578 # 8007a8 <main+0x1ea>
  800186:	f1bff0ef          	jal	8000a0 <cprintf>
    while (1);
  80018a:	a001                	j	80018a <exit+0x14>

000000000080018c <fork>:
}

int
fork(void) {
    return sys_fork();
  80018c:	bfb1                	j	8000e8 <sys_fork>

000000000080018e <waitpid>:
    return sys_wait(0, NULL);
}

int
waitpid(int pid, int *store) {
    return sys_wait(pid, store);
  80018e:	b7bd                	j	8000fc <sys_wait>

0000000000800190 <kill>:
    sys_yield();
}

int
kill(int pid) {
    return sys_kill(pid);
  800190:	b749                	j	800112 <sys_kill>

0000000000800192 <getpid>:
}

int
getpid(void) {
    return sys_getpid();
  800192:	bf51                	j	800126 <sys_getpid>

0000000000800194 <gettime_msec>:
    sys_pgdir();
}

unsigned int
gettime_msec(void) {
    return (unsigned int)sys_gettime();
  800194:	bf6d                	j	80014e <sys_gettime>

0000000000800196 <lab6_setpriority>:
}

void
lab6_setpriority(uint32_t priority)
{
    sys_lab6_set_priority(priority);
  800196:	1502                	slli	a0,a0,0x20
  800198:	9101                	srli	a0,a0,0x20
  80019a:	b7e1                	j	800162 <sys_lab6_set_priority>

000000000080019c <umain>:
#include <ulib.h>

int main(void);

void
umain(void) {
  80019c:	1141                	addi	sp,sp,-16
  80019e:	e406                	sd	ra,8(sp)
    int ret = main();
  8001a0:	41e000ef          	jal	8005be <main>
    exit(ret);
  8001a4:	fd3ff0ef          	jal	800176 <exit>

00000000008001a8 <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
  8001a8:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
  8001ac:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
  8001ae:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
  8001b2:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
  8001b4:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
  8001b8:	f022                	sd	s0,32(sp)
  8001ba:	ec26                	sd	s1,24(sp)
  8001bc:	e84a                	sd	s2,16(sp)
  8001be:	f406                	sd	ra,40(sp)
  8001c0:	84aa                	mv	s1,a0
  8001c2:	892e                	mv	s2,a1
    // first recursively print all preceding (more significant) digits
    if (num >= base) {
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
  8001c4:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
  8001c8:	2a01                	sext.w	s4,s4
    if (num >= base) {
  8001ca:	05067063          	bgeu	a2,a6,80020a <printnum+0x62>
  8001ce:	e44e                	sd	s3,8(sp)
  8001d0:	89be                	mv	s3,a5
        while (-- width > 0)
  8001d2:	4785                	li	a5,1
  8001d4:	00e7d763          	bge	a5,a4,8001e2 <printnum+0x3a>
            putch(padc, putdat);
  8001d8:	85ca                	mv	a1,s2
  8001da:	854e                	mv	a0,s3
        while (-- width > 0)
  8001dc:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
  8001de:	9482                	jalr	s1
        while (-- width > 0)
  8001e0:	fc65                	bnez	s0,8001d8 <printnum+0x30>
  8001e2:	69a2                	ld	s3,8(sp)
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
  8001e4:	1a02                	slli	s4,s4,0x20
  8001e6:	020a5a13          	srli	s4,s4,0x20
  8001ea:	00000797          	auipc	a5,0x0
  8001ee:	5d678793          	addi	a5,a5,1494 # 8007c0 <main+0x202>
  8001f2:	97d2                	add	a5,a5,s4
    // Crashes if num >= base. No idea what going on here
    // Here is a quick fix
    // update: Stack grows downward and destory the SBI
    // sbi_console_putchar("0123456789abcdef"[mod]);
    // (*(int *)putdat)++;
}
  8001f4:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
  8001f6:	0007c503          	lbu	a0,0(a5)
}
  8001fa:	70a2                	ld	ra,40(sp)
  8001fc:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
  8001fe:	85ca                	mv	a1,s2
  800200:	87a6                	mv	a5,s1
}
  800202:	6942                	ld	s2,16(sp)
  800204:	64e2                	ld	s1,24(sp)
  800206:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
  800208:	8782                	jr	a5
        printnum(putch, putdat, result, base, width - 1, padc);
  80020a:	03065633          	divu	a2,a2,a6
  80020e:	8722                	mv	a4,s0
  800210:	f99ff0ef          	jal	8001a8 <printnum>
  800214:	bfc1                	j	8001e4 <printnum+0x3c>

0000000000800216 <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
  800216:	7119                	addi	sp,sp,-128
  800218:	f4a6                	sd	s1,104(sp)
  80021a:	f0ca                	sd	s2,96(sp)
  80021c:	ecce                	sd	s3,88(sp)
  80021e:	e8d2                	sd	s4,80(sp)
  800220:	e4d6                	sd	s5,72(sp)
  800222:	e0da                	sd	s6,64(sp)
  800224:	f862                	sd	s8,48(sp)
  800226:	fc86                	sd	ra,120(sp)
  800228:	f8a2                	sd	s0,112(sp)
  80022a:	fc5e                	sd	s7,56(sp)
  80022c:	f466                	sd	s9,40(sp)
  80022e:	f06a                	sd	s10,32(sp)
  800230:	ec6e                	sd	s11,24(sp)
  800232:	892a                	mv	s2,a0
  800234:	84ae                	mv	s1,a1
  800236:	8c32                	mv	s8,a2
  800238:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  80023a:	02500993          	li	s3,37
        char padc = ' ';
        width = precision = -1;
        lflag = altflag = 0;

    reswitch:
        switch (ch = *(unsigned char *)fmt ++) {
  80023e:	05500b13          	li	s6,85
  800242:	00000a97          	auipc	s5,0x0
  800246:	72ea8a93          	addi	s5,s5,1838 # 800970 <main+0x3b2>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  80024a:	000c4503          	lbu	a0,0(s8)
  80024e:	001c0413          	addi	s0,s8,1
  800252:	01350a63          	beq	a0,s3,800266 <vprintfmt+0x50>
            if (ch == '\0') {
  800256:	cd0d                	beqz	a0,800290 <vprintfmt+0x7a>
            putch(ch, putdat);
  800258:	85a6                	mv	a1,s1
  80025a:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  80025c:	00044503          	lbu	a0,0(s0)
  800260:	0405                	addi	s0,s0,1
  800262:	ff351ae3          	bne	a0,s3,800256 <vprintfmt+0x40>
        char padc = ' ';
  800266:	02000d93          	li	s11,32
        lflag = altflag = 0;
  80026a:	4b81                	li	s7,0
  80026c:	4601                	li	a2,0
        width = precision = -1;
  80026e:	5d7d                	li	s10,-1
  800270:	5cfd                	li	s9,-1
        switch (ch = *(unsigned char *)fmt ++) {
  800272:	00044683          	lbu	a3,0(s0)
  800276:	00140c13          	addi	s8,s0,1
  80027a:	fdd6859b          	addiw	a1,a3,-35
  80027e:	0ff5f593          	zext.b	a1,a1
  800282:	02bb6663          	bltu	s6,a1,8002ae <vprintfmt+0x98>
  800286:	058a                	slli	a1,a1,0x2
  800288:	95d6                	add	a1,a1,s5
  80028a:	4198                	lw	a4,0(a1)
  80028c:	9756                	add	a4,a4,s5
  80028e:	8702                	jr	a4
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
  800290:	70e6                	ld	ra,120(sp)
  800292:	7446                	ld	s0,112(sp)
  800294:	74a6                	ld	s1,104(sp)
  800296:	7906                	ld	s2,96(sp)
  800298:	69e6                	ld	s3,88(sp)
  80029a:	6a46                	ld	s4,80(sp)
  80029c:	6aa6                	ld	s5,72(sp)
  80029e:	6b06                	ld	s6,64(sp)
  8002a0:	7be2                	ld	s7,56(sp)
  8002a2:	7c42                	ld	s8,48(sp)
  8002a4:	7ca2                	ld	s9,40(sp)
  8002a6:	7d02                	ld	s10,32(sp)
  8002a8:	6de2                	ld	s11,24(sp)
  8002aa:	6109                	addi	sp,sp,128
  8002ac:	8082                	ret
            putch('%', putdat);
  8002ae:	85a6                	mv	a1,s1
  8002b0:	02500513          	li	a0,37
  8002b4:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
  8002b6:	fff44703          	lbu	a4,-1(s0)
  8002ba:	02500793          	li	a5,37
  8002be:	8c22                	mv	s8,s0
  8002c0:	f8f705e3          	beq	a4,a5,80024a <vprintfmt+0x34>
  8002c4:	02500713          	li	a4,37
  8002c8:	ffec4783          	lbu	a5,-2(s8)
  8002cc:	1c7d                	addi	s8,s8,-1
  8002ce:	fee79de3          	bne	a5,a4,8002c8 <vprintfmt+0xb2>
  8002d2:	bfa5                	j	80024a <vprintfmt+0x34>
                ch = *fmt;
  8002d4:	00144783          	lbu	a5,1(s0)
                if (ch < '0' || ch > '9') {
  8002d8:	4725                	li	a4,9
                precision = precision * 10 + ch - '0';
  8002da:	fd068d1b          	addiw	s10,a3,-48
                if (ch < '0' || ch > '9') {
  8002de:	fd07859b          	addiw	a1,a5,-48
                ch = *fmt;
  8002e2:	0007869b          	sext.w	a3,a5
        switch (ch = *(unsigned char *)fmt ++) {
  8002e6:	8462                	mv	s0,s8
                if (ch < '0' || ch > '9') {
  8002e8:	02b76563          	bltu	a4,a1,800312 <vprintfmt+0xfc>
  8002ec:	4525                	li	a0,9
                ch = *fmt;
  8002ee:	00144783          	lbu	a5,1(s0)
                precision = precision * 10 + ch - '0';
  8002f2:	002d171b          	slliw	a4,s10,0x2
  8002f6:	01a7073b          	addw	a4,a4,s10
  8002fa:	0017171b          	slliw	a4,a4,0x1
  8002fe:	9f35                	addw	a4,a4,a3
                if (ch < '0' || ch > '9') {
  800300:	fd07859b          	addiw	a1,a5,-48
            for (precision = 0; ; ++ fmt) {
  800304:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
  800306:	fd070d1b          	addiw	s10,a4,-48
                ch = *fmt;
  80030a:	0007869b          	sext.w	a3,a5
                if (ch < '0' || ch > '9') {
  80030e:	feb570e3          	bgeu	a0,a1,8002ee <vprintfmt+0xd8>
            if (width < 0)
  800312:	f60cd0e3          	bgez	s9,800272 <vprintfmt+0x5c>
                width = precision, precision = -1;
  800316:	8cea                	mv	s9,s10
  800318:	5d7d                	li	s10,-1
  80031a:	bfa1                	j	800272 <vprintfmt+0x5c>
        switch (ch = *(unsigned char *)fmt ++) {
  80031c:	8db6                	mv	s11,a3
  80031e:	8462                	mv	s0,s8
  800320:	bf89                	j	800272 <vprintfmt+0x5c>
  800322:	8462                	mv	s0,s8
            altflag = 1;
  800324:	4b85                	li	s7,1
            goto reswitch;
  800326:	b7b1                	j	800272 <vprintfmt+0x5c>
    if (lflag >= 2) {
  800328:	4785                	li	a5,1
            precision = va_arg(ap, int);
  80032a:	008a0713          	addi	a4,s4,8
    if (lflag >= 2) {
  80032e:	00c7c463          	blt	a5,a2,800336 <vprintfmt+0x120>
    else if (lflag) {
  800332:	1a060163          	beqz	a2,8004d4 <vprintfmt+0x2be>
        return va_arg(*ap, unsigned long);
  800336:	000a3603          	ld	a2,0(s4)
  80033a:	46c1                	li	a3,16
  80033c:	8a3a                	mv	s4,a4
            printnum(putch, putdat, num, base, width, padc);
  80033e:	000d879b          	sext.w	a5,s11
  800342:	8766                	mv	a4,s9
  800344:	85a6                	mv	a1,s1
  800346:	854a                	mv	a0,s2
  800348:	e61ff0ef          	jal	8001a8 <printnum>
            break;
  80034c:	bdfd                	j	80024a <vprintfmt+0x34>
            putch(va_arg(ap, int), putdat);
  80034e:	000a2503          	lw	a0,0(s4)
  800352:	85a6                	mv	a1,s1
  800354:	0a21                	addi	s4,s4,8
  800356:	9902                	jalr	s2
            break;
  800358:	bdcd                	j	80024a <vprintfmt+0x34>
    if (lflag >= 2) {
  80035a:	4785                	li	a5,1
            precision = va_arg(ap, int);
  80035c:	008a0713          	addi	a4,s4,8
    if (lflag >= 2) {
  800360:	00c7c463          	blt	a5,a2,800368 <vprintfmt+0x152>
    else if (lflag) {
  800364:	16060363          	beqz	a2,8004ca <vprintfmt+0x2b4>
        return va_arg(*ap, unsigned long);
  800368:	000a3603          	ld	a2,0(s4)
  80036c:	46a9                	li	a3,10
  80036e:	8a3a                	mv	s4,a4
  800370:	b7f9                	j	80033e <vprintfmt+0x128>
            putch('0', putdat);
  800372:	85a6                	mv	a1,s1
  800374:	03000513          	li	a0,48
  800378:	9902                	jalr	s2
            putch('x', putdat);
  80037a:	85a6                	mv	a1,s1
  80037c:	07800513          	li	a0,120
  800380:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
  800382:	000a3603          	ld	a2,0(s4)
            goto number;
  800386:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
  800388:	0a21                	addi	s4,s4,8
            goto number;
  80038a:	bf55                	j	80033e <vprintfmt+0x128>
            putch(ch, putdat);
  80038c:	85a6                	mv	a1,s1
  80038e:	02500513          	li	a0,37
  800392:	9902                	jalr	s2
            break;
  800394:	bd5d                	j	80024a <vprintfmt+0x34>
            precision = va_arg(ap, int);
  800396:	000a2d03          	lw	s10,0(s4)
        switch (ch = *(unsigned char *)fmt ++) {
  80039a:	8462                	mv	s0,s8
            precision = va_arg(ap, int);
  80039c:	0a21                	addi	s4,s4,8
            goto process_precision;
  80039e:	bf95                	j	800312 <vprintfmt+0xfc>
    if (lflag >= 2) {
  8003a0:	4785                	li	a5,1
            precision = va_arg(ap, int);
  8003a2:	008a0713          	addi	a4,s4,8
    if (lflag >= 2) {
  8003a6:	00c7c463          	blt	a5,a2,8003ae <vprintfmt+0x198>
    else if (lflag) {
  8003aa:	10060b63          	beqz	a2,8004c0 <vprintfmt+0x2aa>
        return va_arg(*ap, unsigned long);
  8003ae:	000a3603          	ld	a2,0(s4)
  8003b2:	46a1                	li	a3,8
  8003b4:	8a3a                	mv	s4,a4
  8003b6:	b761                	j	80033e <vprintfmt+0x128>
            if (width < 0)
  8003b8:	fffcc793          	not	a5,s9
  8003bc:	97fd                	srai	a5,a5,0x3f
  8003be:	00fcf7b3          	and	a5,s9,a5
  8003c2:	00078c9b          	sext.w	s9,a5
        switch (ch = *(unsigned char *)fmt ++) {
  8003c6:	8462                	mv	s0,s8
            goto reswitch;
  8003c8:	b56d                	j	800272 <vprintfmt+0x5c>
            if ((p = va_arg(ap, char *)) == NULL) {
  8003ca:	000a3403          	ld	s0,0(s4)
  8003ce:	008a0793          	addi	a5,s4,8
  8003d2:	e43e                	sd	a5,8(sp)
  8003d4:	12040063          	beqz	s0,8004f4 <vprintfmt+0x2de>
            if (width > 0 && padc != '-') {
  8003d8:	0d905963          	blez	s9,8004aa <vprintfmt+0x294>
  8003dc:	02d00793          	li	a5,45
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003e0:	00140a13          	addi	s4,s0,1
            if (width > 0 && padc != '-') {
  8003e4:	12fd9763          	bne	s11,a5,800512 <vprintfmt+0x2fc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003e8:	00044783          	lbu	a5,0(s0)
  8003ec:	0007851b          	sext.w	a0,a5
  8003f0:	cb9d                	beqz	a5,800426 <vprintfmt+0x210>
  8003f2:	547d                	li	s0,-1
                if (altflag && (ch < ' ' || ch > '~')) {
  8003f4:	05e00d93          	li	s11,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003f8:	000d4563          	bltz	s10,800402 <vprintfmt+0x1ec>
  8003fc:	3d7d                	addiw	s10,s10,-1
  8003fe:	028d0263          	beq	s10,s0,800422 <vprintfmt+0x20c>
                    putch('?', putdat);
  800402:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
  800404:	0c0b8d63          	beqz	s7,8004de <vprintfmt+0x2c8>
  800408:	3781                	addiw	a5,a5,-32
  80040a:	0cfdfa63          	bgeu	s11,a5,8004de <vprintfmt+0x2c8>
                    putch('?', putdat);
  80040e:	03f00513          	li	a0,63
  800412:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  800414:	000a4783          	lbu	a5,0(s4)
  800418:	3cfd                	addiw	s9,s9,-1
  80041a:	0a05                	addi	s4,s4,1
  80041c:	0007851b          	sext.w	a0,a5
  800420:	ffe1                	bnez	a5,8003f8 <vprintfmt+0x1e2>
            for (; width > 0; width --) {
  800422:	01905963          	blez	s9,800434 <vprintfmt+0x21e>
                putch(' ', putdat);
  800426:	85a6                	mv	a1,s1
  800428:	02000513          	li	a0,32
            for (; width > 0; width --) {
  80042c:	3cfd                	addiw	s9,s9,-1
                putch(' ', putdat);
  80042e:	9902                	jalr	s2
            for (; width > 0; width --) {
  800430:	fe0c9be3          	bnez	s9,800426 <vprintfmt+0x210>
            if ((p = va_arg(ap, char *)) == NULL) {
  800434:	6a22                	ld	s4,8(sp)
  800436:	bd11                	j	80024a <vprintfmt+0x34>
    if (lflag >= 2) {
  800438:	4785                	li	a5,1
            precision = va_arg(ap, int);
  80043a:	008a0b93          	addi	s7,s4,8
    if (lflag >= 2) {
  80043e:	00c7c363          	blt	a5,a2,800444 <vprintfmt+0x22e>
    else if (lflag) {
  800442:	ce25                	beqz	a2,8004ba <vprintfmt+0x2a4>
        return va_arg(*ap, long);
  800444:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
  800448:	08044d63          	bltz	s0,8004e2 <vprintfmt+0x2cc>
            num = getint(&ap, lflag);
  80044c:	8622                	mv	a2,s0
  80044e:	8a5e                	mv	s4,s7
  800450:	46a9                	li	a3,10
  800452:	b5f5                	j	80033e <vprintfmt+0x128>
            if (err < 0) {
  800454:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
  800458:	4661                	li	a2,24
            if (err < 0) {
  80045a:	41f7d71b          	sraiw	a4,a5,0x1f
  80045e:	8fb9                	xor	a5,a5,a4
  800460:	40e786bb          	subw	a3,a5,a4
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
  800464:	02d64663          	blt	a2,a3,800490 <vprintfmt+0x27a>
  800468:	00369713          	slli	a4,a3,0x3
  80046c:	00000797          	auipc	a5,0x0
  800470:	65c78793          	addi	a5,a5,1628 # 800ac8 <error_string>
  800474:	97ba                	add	a5,a5,a4
  800476:	639c                	ld	a5,0(a5)
  800478:	cf81                	beqz	a5,800490 <vprintfmt+0x27a>
                printfmt(putch, putdat, "%s", p);
  80047a:	86be                	mv	a3,a5
  80047c:	00000617          	auipc	a2,0x0
  800480:	37460613          	addi	a2,a2,884 # 8007f0 <main+0x232>
  800484:	85a6                	mv	a1,s1
  800486:	854a                	mv	a0,s2
  800488:	0e8000ef          	jal	800570 <printfmt>
            err = va_arg(ap, int);
  80048c:	0a21                	addi	s4,s4,8
  80048e:	bb75                	j	80024a <vprintfmt+0x34>
                printfmt(putch, putdat, "error %d", err);
  800490:	00000617          	auipc	a2,0x0
  800494:	35060613          	addi	a2,a2,848 # 8007e0 <main+0x222>
  800498:	85a6                	mv	a1,s1
  80049a:	854a                	mv	a0,s2
  80049c:	0d4000ef          	jal	800570 <printfmt>
            err = va_arg(ap, int);
  8004a0:	0a21                	addi	s4,s4,8
  8004a2:	b365                	j	80024a <vprintfmt+0x34>
            lflag ++;
  8004a4:	2605                	addiw	a2,a2,1
        switch (ch = *(unsigned char *)fmt ++) {
  8004a6:	8462                	mv	s0,s8
            goto reswitch;
  8004a8:	b3e9                	j	800272 <vprintfmt+0x5c>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8004aa:	00044783          	lbu	a5,0(s0)
  8004ae:	0007851b          	sext.w	a0,a5
  8004b2:	d3c9                	beqz	a5,800434 <vprintfmt+0x21e>
  8004b4:	00140a13          	addi	s4,s0,1
  8004b8:	bf2d                	j	8003f2 <vprintfmt+0x1dc>
        return va_arg(*ap, int);
  8004ba:	000a2403          	lw	s0,0(s4)
  8004be:	b769                	j	800448 <vprintfmt+0x232>
        return va_arg(*ap, unsigned int);
  8004c0:	000a6603          	lwu	a2,0(s4)
  8004c4:	46a1                	li	a3,8
  8004c6:	8a3a                	mv	s4,a4
  8004c8:	bd9d                	j	80033e <vprintfmt+0x128>
  8004ca:	000a6603          	lwu	a2,0(s4)
  8004ce:	46a9                	li	a3,10
  8004d0:	8a3a                	mv	s4,a4
  8004d2:	b5b5                	j	80033e <vprintfmt+0x128>
  8004d4:	000a6603          	lwu	a2,0(s4)
  8004d8:	46c1                	li	a3,16
  8004da:	8a3a                	mv	s4,a4
  8004dc:	b58d                	j	80033e <vprintfmt+0x128>
                    putch(ch, putdat);
  8004de:	9902                	jalr	s2
  8004e0:	bf15                	j	800414 <vprintfmt+0x1fe>
                putch('-', putdat);
  8004e2:	85a6                	mv	a1,s1
  8004e4:	02d00513          	li	a0,45
  8004e8:	9902                	jalr	s2
                num = -(long long)num;
  8004ea:	40800633          	neg	a2,s0
  8004ee:	8a5e                	mv	s4,s7
  8004f0:	46a9                	li	a3,10
  8004f2:	b5b1                	j	80033e <vprintfmt+0x128>
            if (width > 0 && padc != '-') {
  8004f4:	01905663          	blez	s9,800500 <vprintfmt+0x2ea>
  8004f8:	02d00793          	li	a5,45
  8004fc:	04fd9263          	bne	s11,a5,800540 <vprintfmt+0x32a>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  800500:	02800793          	li	a5,40
  800504:	00000a17          	auipc	s4,0x0
  800508:	2d5a0a13          	addi	s4,s4,725 # 8007d9 <main+0x21b>
  80050c:	02800513          	li	a0,40
  800510:	b5cd                	j	8003f2 <vprintfmt+0x1dc>
                for (width -= strnlen(p, precision); width > 0; width --) {
  800512:	85ea                	mv	a1,s10
  800514:	8522                	mv	a0,s0
  800516:	07a000ef          	jal	800590 <strnlen>
  80051a:	40ac8cbb          	subw	s9,s9,a0
  80051e:	01905963          	blez	s9,800530 <vprintfmt+0x31a>
                    putch(padc, putdat);
  800522:	2d81                	sext.w	s11,s11
  800524:	85a6                	mv	a1,s1
  800526:	856e                	mv	a0,s11
                for (width -= strnlen(p, precision); width > 0; width --) {
  800528:	3cfd                	addiw	s9,s9,-1
                    putch(padc, putdat);
  80052a:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
  80052c:	fe0c9ce3          	bnez	s9,800524 <vprintfmt+0x30e>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  800530:	00044783          	lbu	a5,0(s0)
  800534:	0007851b          	sext.w	a0,a5
  800538:	ea079de3          	bnez	a5,8003f2 <vprintfmt+0x1dc>
            if ((p = va_arg(ap, char *)) == NULL) {
  80053c:	6a22                	ld	s4,8(sp)
  80053e:	b331                	j	80024a <vprintfmt+0x34>
                for (width -= strnlen(p, precision); width > 0; width --) {
  800540:	85ea                	mv	a1,s10
  800542:	00000517          	auipc	a0,0x0
  800546:	29650513          	addi	a0,a0,662 # 8007d8 <main+0x21a>
  80054a:	046000ef          	jal	800590 <strnlen>
  80054e:	40ac8cbb          	subw	s9,s9,a0
                p = "(null)";
  800552:	00000417          	auipc	s0,0x0
  800556:	28640413          	addi	s0,s0,646 # 8007d8 <main+0x21a>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  80055a:	00000a17          	auipc	s4,0x0
  80055e:	27fa0a13          	addi	s4,s4,639 # 8007d9 <main+0x21b>
  800562:	02800793          	li	a5,40
  800566:	02800513          	li	a0,40
                for (width -= strnlen(p, precision); width > 0; width --) {
  80056a:	fb904ce3          	bgtz	s9,800522 <vprintfmt+0x30c>
  80056e:	b551                	j	8003f2 <vprintfmt+0x1dc>

0000000000800570 <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  800570:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
  800572:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  800576:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
  800578:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  80057a:	ec06                	sd	ra,24(sp)
  80057c:	f83a                	sd	a4,48(sp)
  80057e:	fc3e                	sd	a5,56(sp)
  800580:	e0c2                	sd	a6,64(sp)
  800582:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
  800584:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
  800586:	c91ff0ef          	jal	800216 <vprintfmt>
}
  80058a:	60e2                	ld	ra,24(sp)
  80058c:	6161                	addi	sp,sp,80
  80058e:	8082                	ret

0000000000800590 <strnlen>:
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
    size_t cnt = 0;
  800590:	4781                	li	a5,0
    while (cnt < len && *s ++ != '\0') {
  800592:	e589                	bnez	a1,80059c <strnlen+0xc>
  800594:	a811                	j	8005a8 <strnlen+0x18>
        cnt ++;
  800596:	0785                	addi	a5,a5,1
    while (cnt < len && *s ++ != '\0') {
  800598:	00f58863          	beq	a1,a5,8005a8 <strnlen+0x18>
  80059c:	00f50733          	add	a4,a0,a5
  8005a0:	00074703          	lbu	a4,0(a4)
  8005a4:	fb6d                	bnez	a4,800596 <strnlen+0x6>
  8005a6:	85be                	mv	a1,a5
    }
    return cnt;
}
  8005a8:	852e                	mv	a0,a1
  8005aa:	8082                	ret

00000000008005ac <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
  8005ac:	ca01                	beqz	a2,8005bc <memset+0x10>
  8005ae:	962a                	add	a2,a2,a0
    char *p = s;
  8005b0:	87aa                	mv	a5,a0
        *p ++ = c;
  8005b2:	0785                	addi	a5,a5,1
  8005b4:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
  8005b8:	fef61de3          	bne	a2,a5,8005b2 <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
  8005bc:	8082                	ret

00000000008005be <main>:
          j = !j;
     }
}

int
main(void) {
  8005be:	711d                	addi	sp,sp,-96
     int i,time;
     memset(pids, 0, sizeof(pids));
  8005c0:	4651                	li	a2,20
  8005c2:	4581                	li	a1,0
  8005c4:	00001517          	auipc	a0,0x1
  8005c8:	a3c50513          	addi	a0,a0,-1476 # 801000 <pids>
main(void) {
  8005cc:	ec86                	sd	ra,88(sp)
  8005ce:	e8a2                	sd	s0,80(sp)
  8005d0:	e4a6                	sd	s1,72(sp)
  8005d2:	e0ca                	sd	s2,64(sp)
  8005d4:	fc4e                	sd	s3,56(sp)
  8005d6:	f852                	sd	s4,48(sp)
  8005d8:	f456                	sd	s5,40(sp)
  8005da:	f05a                	sd	s6,32(sp)
  8005dc:	ec5e                	sd	s7,24(sp)
     memset(pids, 0, sizeof(pids));
  8005de:	fcfff0ef          	jal	8005ac <memset>
     lab6_setpriority(TOTAL + 1);
  8005e2:	4519                	li	a0,6
  8005e4:	00001a97          	auipc	s5,0x1
  8005e8:	a4ca8a93          	addi	s5,s5,-1460 # 801030 <acc>
  8005ec:	00001917          	auipc	s2,0x1
  8005f0:	a1490913          	addi	s2,s2,-1516 # 801000 <pids>
  8005f4:	ba3ff0ef          	jal	800196 <lab6_setpriority>

     for (i = 0; i < TOTAL; i ++) {
  8005f8:	89d6                	mv	s3,s5
     lab6_setpriority(TOTAL + 1);
  8005fa:	84ca                	mv	s1,s2
     for (i = 0; i < TOTAL; i ++) {
  8005fc:	4401                	li	s0,0
  8005fe:	4a15                	li	s4,5
          acc[i]=0;
  800600:	0009a023          	sw	zero,0(s3)
          if ((pids[i] = fork()) == 0) {
  800604:	b89ff0ef          	jal	80018c <fork>
  800608:	c088                	sw	a0,0(s1)
  80060a:	c969                	beqz	a0,8006dc <main+0x11e>
                        }
                    }
               }
               
          }
          if (pids[i] < 0) {
  80060c:	14054063          	bltz	a0,80074c <main+0x18e>
     for (i = 0; i < TOTAL; i ++) {
  800610:	2405                	addiw	s0,s0,1
  800612:	0991                	addi	s3,s3,4
  800614:	0491                	addi	s1,s1,4
  800616:	ff4415e3          	bne	s0,s4,800600 <main+0x42>
               goto failed;
          }
     }

     cprintf("main: fork ok,now need to wait pids.\n");
  80061a:	00001497          	auipc	s1,0x1
  80061e:	9fe48493          	addi	s1,s1,-1538 # 801018 <status>
  800622:	00000517          	auipc	a0,0x0
  800626:	2b650513          	addi	a0,a0,694 # 8008d8 <main+0x31a>
  80062a:	a77ff0ef          	jal	8000a0 <cprintf>

     for (i = 0; i < TOTAL; i ++) {
  80062e:	00001997          	auipc	s3,0x1
  800632:	9fe98993          	addi	s3,s3,-1538 # 80102c <status+0x14>
     cprintf("main: fork ok,now need to wait pids.\n");
  800636:	8a26                	mv	s4,s1
  800638:	8426                	mv	s0,s1
         status[i]=0;
         waitpid(pids[i],&status[i]);
         cprintf("main: pid %d, acc %d, time %d\n",pids[i],status[i],gettime_msec()); 
  80063a:	00000b97          	auipc	s7,0x0
  80063e:	2c6b8b93          	addi	s7,s7,710 # 800900 <main+0x342>
         waitpid(pids[i],&status[i]);
  800642:	00092503          	lw	a0,0(s2)
  800646:	85a2                	mv	a1,s0
         status[i]=0;
  800648:	00042023          	sw	zero,0(s0)
         waitpid(pids[i],&status[i]);
  80064c:	b43ff0ef          	jal	80018e <waitpid>
         cprintf("main: pid %d, acc %d, time %d\n",pids[i],status[i],gettime_msec()); 
  800650:	00092a83          	lw	s5,0(s2)
  800654:	00042b03          	lw	s6,0(s0)
  800658:	b3dff0ef          	jal	800194 <gettime_msec>
  80065c:	0005069b          	sext.w	a3,a0
  800660:	865a                	mv	a2,s6
  800662:	85d6                	mv	a1,s5
  800664:	855e                	mv	a0,s7
     for (i = 0; i < TOTAL; i ++) {
  800666:	0411                	addi	s0,s0,4
         cprintf("main: pid %d, acc %d, time %d\n",pids[i],status[i],gettime_msec()); 
  800668:	a39ff0ef          	jal	8000a0 <cprintf>
     for (i = 0; i < TOTAL; i ++) {
  80066c:	0911                	addi	s2,s2,4
  80066e:	fd341ae3          	bne	s0,s3,800642 <main+0x84>
     }
     cprintf("main: wait pids over\n");
  800672:	00000517          	auipc	a0,0x0
  800676:	2ae50513          	addi	a0,a0,686 # 800920 <main+0x362>
  80067a:	a27ff0ef          	jal	8000a0 <cprintf>
     cprintf("sched result:");
  80067e:	00000517          	auipc	a0,0x0
  800682:	2ba50513          	addi	a0,a0,698 # 800938 <main+0x37a>
  800686:	a1bff0ef          	jal	8000a0 <cprintf>
     for (i = 0; i < TOTAL; i ++)
     {
         cprintf(" %d", (status[i] * 2 / status[0] + 1) / 2);
  80068a:	00000417          	auipc	s0,0x0
  80068e:	2be40413          	addi	s0,s0,702 # 800948 <main+0x38a>
  800692:	409c                	lw	a5,0(s1)
  800694:	000a2703          	lw	a4,0(s4)
  800698:	8522                	mv	a0,s0
  80069a:	0017979b          	slliw	a5,a5,0x1
  80069e:	02e7c7bb          	divw	a5,a5,a4
     for (i = 0; i < TOTAL; i ++)
  8006a2:	0491                	addi	s1,s1,4
         cprintf(" %d", (status[i] * 2 / status[0] + 1) / 2);
  8006a4:	2785                	addiw	a5,a5,1
  8006a6:	01f7d59b          	srliw	a1,a5,0x1f
  8006aa:	9dbd                	addw	a1,a1,a5
  8006ac:	4015d59b          	sraiw	a1,a1,0x1
  8006b0:	9f1ff0ef          	jal	8000a0 <cprintf>
     for (i = 0; i < TOTAL; i ++)
  8006b4:	fd349fe3          	bne	s1,s3,800692 <main+0xd4>
     }
     cprintf("\n");
  8006b8:	00000517          	auipc	a0,0x0
  8006bc:	0e850513          	addi	a0,a0,232 # 8007a0 <main+0x1e2>
  8006c0:	9e1ff0ef          	jal	8000a0 <cprintf>
          if (pids[i] > 0) {
               kill(pids[i]);
          }
     }
     panic("FAIL: T.T\n");
}
  8006c4:	60e6                	ld	ra,88(sp)
  8006c6:	6446                	ld	s0,80(sp)
  8006c8:	64a6                	ld	s1,72(sp)
  8006ca:	6906                	ld	s2,64(sp)
  8006cc:	79e2                	ld	s3,56(sp)
  8006ce:	7a42                	ld	s4,48(sp)
  8006d0:	7aa2                	ld	s5,40(sp)
  8006d2:	7b02                	ld	s6,32(sp)
  8006d4:	6be2                	ld	s7,24(sp)
  8006d6:	4501                	li	a0,0
  8006d8:	6125                	addi	sp,sp,96
  8006da:	8082                	ret
               lab6_setpriority(i + 1);
  8006dc:	0014051b          	addiw	a0,s0,1
               acc[i] = 0;
  8006e0:	040a                	slli	s0,s0,0x2
  8006e2:	9aa2                	add	s5,s5,s0
                    if(acc[i]%4000==0) {
  8006e4:	6405                	lui	s0,0x1
               lab6_setpriority(i + 1);
  8006e6:	ab1ff0ef          	jal	800196 <lab6_setpriority>
                    if(acc[i]%4000==0) {
  8006ea:	fa04041b          	addiw	s0,s0,-96 # fa0 <_start-0x7ff080>
               acc[i] = 0;
  8006ee:	000aa023          	sw	zero,0(s5)
                        if((time=gettime_msec())>MAX_TIME) {
  8006f2:	7d000913          	li	s2,2000
  8006f6:	000aa683          	lw	a3,0(s5)
  8006fa:	2685                	addiw	a3,a3,1
     volatile int j = 0;
  8006fc:	c602                	sw	zero,12(sp)
  8006fe:	0c800713          	li	a4,200
          j = !j;
  800702:	47b2                	lw	a5,12(sp)
     for (i = 0; i != 200; ++ i)
  800704:	377d                	addiw	a4,a4,-1
          j = !j;
  800706:	0017b793          	seqz	a5,a5
  80070a:	c63e                	sw	a5,12(sp)
     for (i = 0; i != 200; ++ i)
  80070c:	fb7d                	bnez	a4,800702 <main+0x144>
                    if(acc[i]%4000==0) {
  80070e:	0286f7bb          	remuw	a5,a3,s0
  800712:	0016871b          	addiw	a4,a3,1
  800716:	c399                	beqz	a5,80071c <main+0x15e>
  800718:	86ba                	mv	a3,a4
  80071a:	b7cd                	j	8006fc <main+0x13e>
  80071c:	00daa023          	sw	a3,0(s5)
                        if((time=gettime_msec())>MAX_TIME) {
  800720:	a75ff0ef          	jal	800194 <gettime_msec>
  800724:	0005049b          	sext.w	s1,a0
  800728:	fc9957e3          	bge	s2,s1,8006f6 <main+0x138>
                            cprintf("child pid %d, acc %d, time %d\n",getpid(),acc[i],time);
  80072c:	a67ff0ef          	jal	800192 <getpid>
  800730:	000aa603          	lw	a2,0(s5)
  800734:	85aa                	mv	a1,a0
  800736:	86a6                	mv	a3,s1
  800738:	00000517          	auipc	a0,0x0
  80073c:	18050513          	addi	a0,a0,384 # 8008b8 <main+0x2fa>
  800740:	961ff0ef          	jal	8000a0 <cprintf>
                            exit(acc[i]);
  800744:	000aa503          	lw	a0,0(s5)
  800748:	a2fff0ef          	jal	800176 <exit>
  80074c:	00001417          	auipc	s0,0x1
  800750:	8c840413          	addi	s0,s0,-1848 # 801014 <pids+0x14>
          if (pids[i] > 0) {
  800754:	00092503          	lw	a0,0(s2)
  800758:	00a05463          	blez	a0,800760 <main+0x1a2>
               kill(pids[i]);
  80075c:	a35ff0ef          	jal	800190 <kill>
     for (i = 0; i < TOTAL; i ++) {
  800760:	0911                	addi	s2,s2,4
  800762:	fe8919e3          	bne	s2,s0,800754 <main+0x196>
     panic("FAIL: T.T\n");
  800766:	00000617          	auipc	a2,0x0
  80076a:	1ea60613          	addi	a2,a2,490 # 800950 <main+0x392>
  80076e:	04b00593          	li	a1,75
  800772:	00000517          	auipc	a0,0x0
  800776:	1ee50513          	addi	a0,a0,494 # 800960 <main+0x3a2>
  80077a:	8adff0ef          	jal	800026 <__panic>
