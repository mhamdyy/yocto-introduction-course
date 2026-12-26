# Linux Module notes

- **Inspect the module we gave you:**
    - Running the command `modinfo ./mismatched.ko` provide the info about the `mismatch.ko`.
    - Its license is `GPL`.
    - Its description is `Course sample module`.
    - Its author is `Embedded Linux & Yocto Course`.
    - It take one parameter which is `name:who to greet (charp)`.
    - It is built for `6.18.70-v8+ SMP preempt mod_unload modversions aarch64` kernel and the info is in the field `vermagic`.
    - This module doesn't match the kernel running on my board as my board have another kernel `Linux (none) 6.18.68-v8-Mohamed_Custom_Build+ #1 SMP PREEMPT Sun Dec 20 01:30:12 EET 2026 aarch64 GNU/Linux` which can be identifed via the command `uname -a`.
    - The info about the mismatch.ko file exists in the file itself in `.modinfo` section where it can be read via `readelf -p .modinfo mismatch.ko`.

- **Try to load it:**
    - The kernel refused to load the module.
    - The loader prints this error message "insmod: can't insert '/home/user/mismatched.ko': invalid module format".
    - The Kernel prints this error message "[   25.441054] provided: disagrees about version of symbol module_layout", to obtain it run `dmesg` command.
    - The kernel failed to load the module because it is built for another kernel version and this can be detected via comparing the `vermagic` value in the mismatch.ko file againt the current kernel version that can be read via `uname -a` .

- **Write and build your own:**
    - The `init` and `exit` functions are the functions that are required by kernel and will be called by kernel while loading and unloading the module.
    - The return of the `init` function decides what the kernel will abort the loading or not, if the `init` return `0` then loading is ok and if the `init` returns value >0 then the kernel will abort the module loading.
    - The messages go to the kernel ring buffer and can be read via `dmesg` command.
    - `MODULE_LICENSE` macro is not optional when it is left out, it gave compilation error `ERROR: modpost: missing MODULE_LICENSE() in myDriver.o`
    - The build should be called after setting the three variables for:
        - `ARCH=arm64` to set the architecture.
        - `CROSS_COMPILE=aarch64-linux-` to set the toolchain.
        - `KDIR=../../../../raspberrypi-kernel/` to set the kernel tree.
    - To add the module to the `modules.dep` so the module can be loaded using the command `modprobe`:
        - Copy the module to the root file system:
            - `sudo cp myDriver.ko ../../../../initramfs/lib/modules/6.18.68-v8-Mohamed_Custom_Build+/extra/`
        - Rebuild the modules dependency file:
            - `sudo depmod -b ../../../../initramfs/ 6.18.68-v8-Mohamed_Custom_Build+`

- **Make it load at boot with, with your name:**
    - add these lines to init file in initramfs
modprobe myDriver name="mohamed"


it still works

