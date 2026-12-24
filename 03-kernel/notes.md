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

    1- `vmLinux`: which is raw ELF file and symbols that is used for debugging only.

    2- `Image`: which is raw binary.

    3- `Image.gz`: which is compressed version of Image

- **Verify that image is built for arm64:**
    - To make sure that the image is built for arm64, the following command:
        - `file arch/arm64/boot/Image`
    - The output is:
        - `Image: Linux kernel ARM64 boot executable Image, little-endian, 4K pages`
    - To get the sha256sum of the image:
        - `sha256sum Image > Image.sha256`

- **Deploy to the card:**
    - The card has 2 partitions:

        1- Primary FAT32 partition which contains the firmware, bootloader and kernel (start4.elf, fixup4.dat, bcm2711-rpi-4-b.dtb, u-boot.bin, Image, config.txt and disable-bt.dtbo) and it should be FAT because the bootloader firmware explicitly expects FAT filesystem and  it will not recognise other file systems (like ext4) as a valid boot partition.

        2- Ext4 partition which contains the root filesystem.

    - To install the modules into the root filesystem use:
        - `make modules_install INSTALL_MOD_PATH=../rootfs/` where `INSTALL_MOD_PATH` refers to the path of filesystem where the modules will be installed in.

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


- **Stretch goal:**
    - The homework is done on QEMU.
    - Changing the UART baud rate from `115200` to `9600` means that to send same amount of logs during boot would take 12X more time afte downgrading the UART baud rate.
    - For production device that must keep its logI would
        - Change `console` parameter in the kernel commandline to be null
        - Disable UART by setting the enable_uart to 0 in the config.txt file

- **List Issues that I faced:**

    ***1 - build root compiled without setting cross compile so it gave Kernel Panic***
        - When I forgot about cross compile variable and tried to compile the busybox without this flag.
        - The busybox was compiled for the x86 architecture instead of arm64 architecture, which caused Kernel Panic.

    ***2- head command was not working:***
        - When I tried to use the command `dmesg | head` it gave me an error that `head` command is not found.
        - I enabled the `head` command in the busybox and recompile it and it works after that.

    ***3- make bcm2711_defconfig before setting the ARCH gave an error that the file don't exist***
        - When I tried to call `make bcm2711_defconfig` before setting the `ARCH` variable, it gave me an error that the file don't exist. `bcm2711_defconfig` should be called after setting the the ARCH variable.