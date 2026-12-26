#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

static int __init crashme_init(void)
{
    int* ptr = NULL;
    pr_info("crashme init!\n");

    WRITE_ONCE(*ptr,42);
    return 0;
}

static void __exit crashme_exit(void)
{
    pr_info("crashme exit!\n");
}

module_init(crashme_init);
module_exit(crashme_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Mohamed Hamdy");
MODULE_DESCRIPTION("Crash Me module");
