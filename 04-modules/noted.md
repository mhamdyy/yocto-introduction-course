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
    - 
