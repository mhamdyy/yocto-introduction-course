# Linux Module notes

- **Inspect the module we gave you:**
    - Running the command `modinfo ./mismatched.ko` provide the info about the `mismatch.ko`.
    - Its license is `GPL`.
    - Its description is `Course sample module`.
    - Its author is `Embedded Linux & Yocto Course`.
    - It take one parameter which is `name:who to greet (charp)`.
    - It is built for `6.18.70-v8+ SMP preempt mod_unload modversions aarch64` kernel and the info is in the field `vermagic`.
    - This module doesn't match the kernel running on my board as my board have another kernel `Linux (none) 6.18.68-v8-Mohamed_Custom_Build+ #1 SMP PREEMPT Sun Dec 20 01:30:12 EET 2026 aarch64 GNU/Linux` which can be identified via the command `uname -a`.
    - The info about the mismatch.ko file exists in the file itself in `.modinfo` section where it can be read via `readelf -p .modinfo mismatch.ko`.

- **Try to load it:**
    - The kernel refused to load the module.
    - The loader prints this error message "insmod: can't insert '/home/user/mismatched.ko': invalid module format".
    - The Kernel prints this error message "[   25.441054] provided: disagrees about version of symbol module_layout", to obtain it run `dmesg` command.
    - The kernel failed to load the module because it is built for another kernel version and this can be detected via comparing the `vermagic` value in the mismatch.ko file against the current kernel version that can be read via `uname -a` .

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
    - Add these lines to init file in initramfs with passing the parameter to the `modprobe` command as I am using BusyBox rootfs.
        - `modprobe myDriver name="mohamed"`

- **Now break it on purpose:**
    - No, the kernel still works, it is expected as oops is not equal to panic so it will continue working.
    - The line that tells where it died is:
        - `[   25.783700] pc : crashme_init+0x2c/0xff8 [crashme]`
    - It is part of the `Call trace` section and it should be read from top to bottom as it represents the call stack where the function at the top is the one that caused the oops.
    - After the Oops finishes, the kernel adds the D flag. Its internal state may now be corrupted from the Oops, so the kernel can no longer be trusted.
    - `scripts/faddr2line` and pass to it the path of crashme.ko and `crashme_init+0x2c/0xff8` which will resolve it to the line in the source code.
    - The parameter that would make the kernel panic with any oops is `CONFIG_PANIC_ON_OOPS` to be `y`. This will make the kernel panics and the system halts.
    - The product would want to have the `oops=panic` if it is the system is safety critical and the software can not continue working with any corruption in the kernel.
    - The product would want not to have the `oops=panic` if the system is not safety critical and the software can continue working for networking or logging.

- **Questions you'll be asked afterwards:**
    - The `CROSS_COMPILE`and `ARCH` should be set according to the toolchain installed and architecture on the different board. Also `KDIR` should be set to the kernel path where the `.config`, `Modules.symver` and other build files are prepared for the different board.

    - Debugging the handed .ko file:
        - `file .ko` to know the architecture of .ko file and check if it matches the target architecture.
        - `modinfo .ko` to get the `vermagic` field and compare it to the `uname -r` of the target.
        - `dmesg | tail - n10` after `insmod .ko` command to check the kernel logs to find the exact reason of module loading failure.

    - The module runs inside the kernel-space and it can direct calls its functions. But the programs runs inside the user-space and access the kernel via system calls.

    - The program run in the user-space isolated from the kernel but the module run within the kernel-space as part of the kernel so it can corrupt its memory or cause kernel panic. Module code should be strictly reviewed and all inputs should be validated according to its type and value range and handle all possible failures and errors.


<TODO> checksum of crashme.ko
