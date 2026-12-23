# Kernel Build notes

- **Clone the raspberry pi kernel repo:**
    - raspberrypi/linux repo is chosen as it has the best support for the RaspberryPi boards.
    - `git clone https://github.com/raspberrypi/linux.git`

- **Set the cross compiler and the architecture for compiling the kernel:**
    - The following variables that tells make about which compiler to use and which target architecture.
    - `export CROSS_COMPILE=aarch64-linux-`
    - `export ARCH=arm64`

- **Set the kernel as mention in the raspberry pi documentation:**
    - `KERNEL=kernel8`

- **Use the default configurations for Raspberry Pi 4 Model b:**
    - arch/arm64/configs/bcm2711_defconfig is the ready made for the raspberry pi 4 model b.
    - `make bcm2711_defconfig` is used to generate .config file.
    - `make menuconfig` is used to open the configuration menu.
    - `make savedefconfig` is used to save configurations minimal kernel configuration. 

- **In the .config file modify the following line:**
    - `CONFIG_LOCALVERSION` to have the value `-v8-Mohamed_CUSTOM_KERNEL`.
    - `CONFIG_LOCALVERSION` is a configuration symbol where it show the kernel version.
    - `make -s kernelrelease` is used to print the kernel version before compiling.
        - The output is `6.18.68-v8-Mohamed_Custom_Build+`

- **Build the kernel image:**
    - `make -j6 Image.gz modules dtbs`

- **Deliverables produced by Build are:**
    1- <TODO>

    2- <TODO>

    3- <TODO>


- **Verify that image is built for arm64:**
    - To make sure that the image is built for arm64, the following command:
        - `file arch/arm64/boot/Image`
    - The output is:
        - `Image: Linux kernel ARM64 boot executable Image, little-endian, 4K pages`
    - To get the sha256sum of the image:
        - `sha256sum Image > Image.sha256`

- **Deploy to the card:**
    - The card has 2 partitions:

        1- <TODO>

        2- <TODO>

why does the boot partition have to be FAT? <TODO>
The modules you just built also have to reach the root filesystem. There is a make target for that, and it takes a variable telling it where to install. Find both. <TODO>

- **Create statically linked busybox for Qemu:**
    - Clone the busybox repo:
      - `git clone https://git.busybox.net/busybox`
    - Checkout the latest stable branch:
        - `git checkout 1_37_stable`
    - Build it:
        - `make`
    - Install the binaries into nfsroot folder:
        - `make install`
        - `cd ..`
    - Create the directory structure and init script:
        - `mkdir -p initramfs/{bin,sbin,etc,proc,sys,usr/bin,usr/sbin}`
        - `cp -a nfsroot/* initramfs/`
        - Create the init file in the path `initramfs/init` with the following contents:

                #!/bin/sh
                export PATH=/bin:/sbin:/usr/bin:/usr/sbin
                /bin/busybox --install -s

                mount -t proc none /proc
                mount -t sysfs none /sys

                echo "Booted static BusyBox in QEMU!"
                exec /bin/sh

        - Change the init file permissions to be executable:
            - `chmod +x initramfs/init`

        - Create the initramfs.cpio.gz file:
            - `cd initramfs`
            - `find . -print0 | cpio --null -ov --format=newc | gzip -9 > ../initramfs.cpio.gz`

- **Run QEMU Command:**
    - `qemu-system-aarch64 -M virt -cpu cortex-a72 -m 2G -nographic -kernel Image -initrd initramfs.cpio.gz --append "console=ttyAMA0 rootwait earlycon keep_bootcon"`


- **Stretch goal:** <TODO>
Done on Qemu 
How much slower was it? Why should the console speed affect boot time at all? <TODO>
What would you do about it on a production device that must keep its logs? <TODO>

- **List Issues that I faced:**

    ***1 - build root compiled without setting cross compile so it gave Kernel Panic***
    <TODO>

    ***2- head command was not working:***
    <TODO>

    ***3- make bcm2711_defconfig before setting the ARCH gave an error that the file don't exist***
    <TODO>