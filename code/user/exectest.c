#include <defs.h>
#include <elf.h>
#include <stdio.h>
#include <string.h>
#include <syscall.h>
#include <ulib.h>
#include <unistd.h>

#define STRINGIFY_(x) #x
#define STRINGIFY(x) STRINGIFY_(x)

/* A position-independent RV64 program copied into a small ELF image below.
 * It verifies exec's a0=0 and fresh user SP, prints a marker, then exits.
 * Keeping this as assembler lets the toolchain encode branches/relocations. */
asm(".pushsection .rodata.exec_probe, \"a\"\n"
    ".option push\n.option norvc\n.balign 4\n"
    ".global exec_probe_start, exec_probe_end\n"
    "exec_probe_start:\n"
    "bnez a0, 2f\n"
    "li t0, 1\n"
    "slli t0, t0, 31\n"
    "bne sp, t0, 2f\n"
    "lla s0, 5f\n"
    "1: lbu a1, 0(s0)\n"
    "beqz a1, 3f\n"
    "li a0, " STRINGIFY(SYS_putc) "\n"
    "li a2, 0\nli a3, 0\nli a4, 0\nli a5, 0\n"
    "ecall\n"
    "addi s0, s0, 1\n"
    "j 1b\n"
    "3: li a1, 0\nj 4f\n"
    "2: li a1, -10\n"
    "4: li a0, " STRINGIFY(SYS_exit) "\n"
    "li a2, 0\nli a3, 0\nli a4, 0\nli a5, 0\n"
    "ecall\nj .\n"
    "5: .asciz \"exec replacement pass.\\n\"\n"
    "exec_probe_end:\n"
    ".option pop\n.popsection\n");

extern unsigned char exec_probe_start[], exec_probe_end[];

int
main(void)
{
    struct {
        struct elfhdr elf;
        struct proghdr ph;
        unsigned char text[512];
    } image;
    memset(&image, 0, sizeof(image));
    size_t len = exec_probe_end - exec_probe_start;
    assert(len <= sizeof(image.text));
    image.elf.e_magic = ELF_MAGIC;
    image.elf.e_elf[0] = 2; /* ELFCLASS64 */
    image.elf.e_elf[1] = 1; /* little endian */
    image.elf.e_elf[2] = 1;
    image.elf.e_type = 2;
    image.elf.e_machine = 243; /* EM_RISCV */
    image.elf.e_version = 1;
    image.elf.e_entry = 0x00800000;
    image.elf.e_phoff = sizeof(image.elf);
    image.elf.e_ehsize = sizeof(image.elf);
    image.elf.e_phentsize = sizeof(image.ph);
    image.elf.e_phnum = 1;
    image.ph.p_type = ELF_PT_LOAD;
    image.ph.p_flags = ELF_PF_R | ELF_PF_X;
    image.ph.p_offset = sizeof(image.elf) + sizeof(image.ph);
    image.ph.p_va = image.elf.e_entry;
    image.ph.p_filesz = image.ph.p_memsz = len;
    image.ph.p_align = 1;
    memcpy(image.text, exec_probe_start, len);

    const char name[] = "execprobe";
    int ret = sys_exec(name, sizeof(name) - 1, (unsigned char *)&image,
                       image.ph.p_offset + len);
    panic("successful exec returned: %d", ret);
}
