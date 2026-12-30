// SPDX-License-Identifier: GPL-2.0
/*
 * provided.c — the source of provided.ko, the module you get with the Kernel Modules homework.
 *
 * Read it if you like, but don't build it: checkpoints 1 and 2 are about the binary.
 */
#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

static char *name = "world";
module_param(name, charp, 0644);
MODULE_PARM_DESC(name, "who to greet");

static int __init provided_init(void)
{
	pr_info("hello, %s!\n", name);
	return 0;
}

static void __exit provided_exit(void)
{
	pr_info("goodbye, %s!\n", name);
}

module_init(provided_init);
module_exit(provided_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Embedded Linux & Yocto Course");
MODULE_DESCRIPTION("Course sample module");
