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

- **Verify that image is built for arm64:**
    - To make sure that the image is built for arm64, the following command:
        - `file arch/arm64/boot/Image`
    - The output is:
        - `Image: Linux kernel ARM64 boot executable Image, little-endian, 4K pages`
    - To get the sha256sum of the image:
        - `sha256sum Image > Image.sha256`

- **Deploy to the card:**
    - The card has 2 partitions:

        1- 

        2- 

- **Create rootfs for Qemu:**
    - `mkdir -p mnt`
    - `truncate -s 256M rootfs.ext4`
    - `mkfs.ext4 -F -L rootfs rootfs.ext4`
    - `sudo mount -o loop rootfs.ext4 mnt`
    - `sudo make modules_install INSTALL_MOD_PATH=mnt`
    - `sudo umount mnt`
    - `