#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

static char *name = "world";
module_param(name, charp, 0644);
MODULE_PARM_DESC(name, "who to greet");

static int __init myDriver_init(void)
{
    pr_info("hello, %s!\n", name);
    return 0;
}

static void __exit myDriver_exit(void)
{
    pr_info("goodbye, %s!\n", name);
}

module_init(myDriver_init);
module_exit(myDriver_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Mohamed Hamdy");
MODULE_DESCRIPTION("Course sample module");
