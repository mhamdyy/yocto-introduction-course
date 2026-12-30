# Mini-guide — Building out-of-tree modules against *your* kernel

> **Read this before starting the modules homework.** The lesson showed you *what* an out-of-tree
> build looks like. This guide covers the two things around it that no lesson covered and that eat
> everyone's time: **pointing kbuild at the right kernel tree**, and **getting a shell and your `.ko`
> onto the board**.
>
> ⚠️ **Why it matters:** a module is not a normal program. It is only valid for **one exact kernel
> build**. Get the tree wrong and everything compiles perfectly — and then refuses to load.
>
> 👉 For **which toolchain to install and where to get sources**, use
> **[`system-setup.md`](../system-setup.md)** — the single source of truth for the whole course, and
> what keeps everyone on the same compiler. Don't substitute whatever your distribution happens to
> ship; small toolchain differences produce confusing, hard-to-compare failures. **If you are using
> the course Docker image from that document, everything below already works inside it**, including the
> QEMU parts. Only the SD card (§5) is a job for your laptop: a container can't see it.

---

## 1. What `KDIR` must point at

An out-of-tree build is really the **kernel's own build system** compiling your file:

```makefile
obj-m += hello.o

KDIR ?= /lib/modules/$(shell uname -r)/build

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules
clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean
```

- `-C $(KDIR)` — *run make inside the kernel tree* (that's where the rules live).
- `M=$(PWD)` — *but build the code in this directory*. **Must be an absolute path.**

So `KDIR` has to be a kernel tree that is **configured and built**, not just unpacked. kbuild needs:

| It needs | Which comes from |
|---|---|
| `.config` + `include/generated/autoconf.h` | `make <board>_defconfig` |
| the host tools in `scripts/` | any build |
| `Module.symvers` (the symbol/CRC table) | a full `make modules` |

**You already have such a tree — the one from the kernel homework.** Use it. That is the whole point:
the module must match the kernel you built and booted.

```bash
export ARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-   # the prefix from system-setup.md §3
export KDIR=~/work/rpi-linux                   # your kernel tree from last time

make -C $KDIR M=$PWD modules
```

> **Native vs cross.** On your laptop, `/lib/modules/$(uname -r)/build` is a symlink your distro's
> `linux-headers` package provides — that's the *native* case, and it works fine for experimenting.
> For the Pi it is **wrong**: it would build an x86 module. Set `KDIR`, `ARCH` and `CROSS_COMPILE`
> explicitly.

> **Only have a source tree, not a full build?** `make modules_prepare` gets a tree far enough to
> compile external modules — but it does **not** produce `Module.symvers`, so modpost warns about
> missing symbol versions. Prefer the real, fully built tree.

---

## 2. `vermagic` — the string that decides whether it loads

Every `.ko` is stamped with a **version magic** string:

```text
vermagic: 6.18.44-v8-yourname+ SMP preempt mod_unload modversions aarch64
          └──────── uname -r ────────┘ └──── config-derived flags ────┘
```

Read it before you copy anything to the board:

```bash
modinfo ./hello.ko | grep vermagic     # what the module expects
# on the board:
uname -r                               # what the kernel is
```

### ⚠️ The release half is *not* what decides it

It is tempting to read that string as "this module belongs to exactly this kernel". It isn't —
and the kernel source says so out loud (`kernel/module/version.c`):

```c
/* First part is kernel version, which we ignore if module has crcs. */
int same_magic(const char *amagic, const char *bmagic, bool has_crcs)
{
	if (has_crcs) {
		amagic += strcspn(amagic, " ");     /* skip past the release string */
		bmagic += strcspn(bmagic, " ");
	}
	return strcmp(amagic, bmagic) == 0;
}
```

`bcm2711_defconfig` sets **`CONFIG_MODVERSIONS=y`**, so your modules carry a `__versions` section of
**per-symbol CRCs**, and the kernel therefore compares only the **flags tail** — `SMP preempt
mod_unload modversions aarch64`. The real compatibility check is those CRCs: a checksum of the type
signature of every kernel symbol your module uses.

The practical consequence, which surprises people:

> **A module built against a kernel that differs only in `CONFIG_LOCALVERSION` loads fine.** Your
> marker is *not* what binds the module to your kernel.

That is MODVERSIONS working as designed: it lets a module survive kernel rebuilds that don't change
the ABI it actually uses, and adding your name to the version string is exactly such a rebuild.

### So what does make it refuse?

| What differs | Result | Where the reason appears |
|---|---|---|
| Only `CONFIG_LOCALVERSION` | **loads** | — |
| A different kernel **version** (`struct module` changed size) | refuses | `dmesg`: `.gnu.linkonce.this_module section size must match the kernel's built struct module size at run time` |
| A nearby version where `struct module` is the **same size** | refuses | `dmesg`: `disagrees about version of symbol module_layout` |
| A flag in the tail (`SMP`, `preempt`, `mod_unload`, `modversions`) | refuses | `dmesg`: `version magic '…' should be '…'` |
| A subtler ABI change — a struct the module uses moved | refuses | `dmesg`: `disagrees about version of symbol <name>` |
| The module has **no** `__versions` at all (built with `CONFIG_MODVERSIONS=n`) | refuses | ⚠️ **nothing** — see below |
| Wrong architecture entirely | refuses | `dmesg`: complaint about the ELF header |

They are checked roughly in that order, so the first one that trips is the message you get.

`insmod` itself only ever receives an **errno**, so it can only say `Invalid module format`. Look in
`dmesg` for the reason:

```bash
dmesg | tail -3
```

> ⚠️ **One case is genuinely silent.** If the module has no `__versions` section, the kernel bails out
> through `try_to_force_load()`, which returns `-ENOEXEC` **without logging anything** when
> `CONFIG_MODULE_FORCE_LOAD` is off (the default). `insmod` says `Invalid module format`, `dmesg` says
> nothing at all, and you are left staring at an empty ring buffer. If that happens to you, compare
> `modinfo` output between the module and a known-good one — a missing `modversions` in the vermagic
> tail is the tell.

---

## 3. What the build produces

```text
hello.c        your source
hello.o        compiled object
hello.mod.c    generated by modpost — metadata, vermagic, license
hello.mod.o    compiled metadata
hello.ko       ← the loadable module (object + .modinfo section)
modules.order  build bookkeeping
Module.symvers symbols this directory exports
.*.cmd         hidden dependency/command files
```

`hello.ko` is an ELF **relocatable object** with an extra `.modinfo` section. Confirm what you made:

```bash
file hello.ko                 # ELF 64-bit LSB relocatable, ARM aarch64
modinfo hello.ko              # license, description, author, parm, vermagic, depends
```

---

## 4. Common build failures

| Message | Cause |
|---|---|
| `No rule to make target 'modules'` | `KDIR` isn't a kernel tree (typo, or you pointed at the source *tarball* dir) |
| `/lib/modules/<ver>/build: No such file or directory` | no headers package (native), or you never set `KDIR` (cross) |
| The `.ko` is x86 when you wanted arm64 | `ARCH` / `CROSS_COMPILE` not set — `sudo` also drops them, repeat them on the `sudo` line |
| `modpost: "foo" undefined!` | you called a symbol the kernel doesn't export (or its provider module isn't built alongside) |
| `module license 'unspecified' taints kernel` | `MODULE_LICENSE()` missing |
| `WARNING: modpost: missing MODULE_LICENSE()` at build time | same thing, caught earlier |
| Everything rebuilds every time | you're building in a directory kbuild also uses; keep your module in its **own** directory |

---

## 5. Getting a shell and your `.ko` onto the board

Your kernel needs a root filesystem before it can run a shell. Building one is the next lesson, so we
give you **[`mkrootfs.sh`](./mkrootfs.sh)**. It turns `~/work/rootfs`, the folder your kernel modules are
already in, into one file. The kernel unpacks that file into RAM at boot and runs `/sbin/init` from it.
This is called an **initramfs**. No second partition is needed.

### Build the file

```bash
./mkrootfs.sh                  # writes ~/work/rootfs.cpio.gz
```

The first run builds BusyBox and takes a minute or two. After that it only packs the folder again.

### Boot it on the Pi

Copy the file to the card, next to your kernel. Do this on your laptop, not in the container; `~/work` is the same
folder there:

```bash
lsblk                                   # identify the card — CHECK THIS
sudo mount /dev/sdX1 /mnt/boot
sudo cp ~/work/rootfs.cpio.gz /mnt/boot/
sync && sudo umount /mnt/boot
```

In U-Boot, the first seven lines are the same as in the kernel homework. The last three are new:

```text
fatload mmc 0:1 ${fdt_addr_r} bcm2711-rpi-4-b.dtb
fdt addr ${fdt_addr_r}
fdt resize 8192
setenv ovaddr 0x04000000
fatload mmc 0:1 ${ovaddr} overlays/disable-bt.dtbo
fdt apply ${ovaddr}
fatload mmc 0:1 ${kernel_addr_r} Image
fatload mmc 0:1 ${ramdisk_addr_r} rootfs.cpio.gz
setenv bootargs "console=ttyAMA0,115200 rdinit=/sbin/init"
booti ${kernel_addr_r} ${ramdisk_addr_r}:${filesize} ${fdt_addr_r}
```

- **`${ramdisk_addr_r}:${filesize}`** replaces the `-`, which meant "no initramfs". U-Boot sets `filesize`
  to the size of the last file it loaded, so load `rootfs.cpio.gz` last.
- **`console=ttyAMA0`, not `serial0`.** `earlycon` with `serial0` only prints. A shell also has to read what
  you type, and that needs the real driver, `ttyAMA0`.
- `rdinit=/sbin/init` is the first program the kernel starts.

You will boot many times, so let U-Boot do the typing. Enter this once:

```text
setenv ovaddr 0x04000000
setenv bootargs "console=ttyAMA0,115200 rdinit=/sbin/init"
setenv bootcmd 'fatload mmc 0:1 ${fdt_addr_r} bcm2711-rpi-4-b.dtb; fdt addr ${fdt_addr_r}; fdt resize 8192; fatload mmc 0:1 ${ovaddr} overlays/disable-bt.dtbo; fdt apply ${ovaddr}; fatload mmc 0:1 ${kernel_addr_r} Image; fatload mmc 0:1 ${ramdisk_addr_r} rootfs.cpio.gz; booti ${kernel_addr_r} ${ramdisk_addr_r}:${filesize} ${fdt_addr_r}'
saveenv
boot
```

From now on the board boots to your shell by itself. Press Enter at
`Please press Enter to activate this console.`

U-Boot keeps these settings on the card, in the file `uboot.env`. When you want its own defaults back, delete that
file.

### Boot it in QEMU

```bash
qemu-system-aarch64 -M virt -cpu cortex-a72 -m 2048 -nographic \
  -kernel ~/work/rpi-linux/arch/arm64/boot/Image -initrd ~/work/rootfs.cpio.gz \
  -append "console=ttyAMA0 rdinit=/sbin/init"
```

Quit with **Ctrl-A, then X**.

### Every time you change something

The root filesystem lives in RAM, so whatever you change on the running board is gone after a reboot.
Change the folder instead, and pack it again:

```bash
cp hello.ko ~/work/rootfs/root/
./mkrootfs.sh
```

Then copy `rootfs.cpio.gz` to the card again, or restart QEMU. On the board your file is in `/root`.

> **Dev loop tip:** the edit→build→load cycle is where you'll spend the hour. Make it a one-line script
> before you start iterating — you will run it a dozen times. QEMU is the fastest loop: no card to move.

> **One small file, and you don't want to move the card?** Paste it over the serial console. On your
> laptop: `base64 -w0 hello.ko`. On the board: `base64 -d > hello.ko`, paste, then Ctrl-D.

---

## 6. `/lib/modules/<release>/build` on the target is a broken symlink

After `modules_install`, the board has `/lib/modules/<release>/build` pointing at the path of your
*host's* kernel tree, which doesn't exist on the Pi. That is **normal** for a cross-built system.

The consequence: **you cannot build modules on the board.** Everything gets cross-compiled on the
host and copied over. If a tutorial tells you to `apt install raspberrypi-kernel-headers` and build
natively on the Pi, that tutorial is solving a different problem than yours.

---

## 7. Space and time

- The module build itself is **seconds** — all the cost was in last week's kernel build.
- Keep your kernel tree from the kernel homework. If you deleted it, you need it back **built**
  before anything here works. Budget the rebuild time accordingly.
