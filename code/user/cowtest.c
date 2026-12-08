#include <stdio.h>
#include <ulib.h>

static volatile int data[1024]
    __attribute__((aligned(4096))) = {7};

int main(void)
{
    cprintf("COW target VA: 0x%016lx\n",
            (unsigned long)&data[0]);

    int pid = fork();
    assert(pid >= 0);

    if (pid == 0) {
        assert(data[0] == 7);

        cprintf("COW child before write\n");
        print_pgdir();

        data[0] = 20;

        cprintf("COW child after write\n");
        print_pgdir();

        assert(data[0] == 20);
        exit(0);
    }

    assert(data[0] == 7);

    cprintf("COW parent before write\n");
    print_pgdir();

    data[0] = 10;

    cprintf("COW parent after write\n");
    print_pgdir();

    assert(waitpid(pid, NULL) == 0);
    assert(data[0] == 10);

    cprintf("COW test pass.\n");
    return 0;
}