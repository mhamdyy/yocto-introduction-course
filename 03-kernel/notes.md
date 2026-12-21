# Kernel Build notes

- **Clone the raspberry pi kernel repo:**
    - `git clone https://github.com/raspberrypi/linux.git`

- **Set the cross compiler and the architecture for compiling the kernel:**
    - `export CROSS_COMPILE=aarch64-linux-`
    - `export ARCH=arm64`

- **Set the kernel as mention in the raspberry pi documentation:**
    - `KERNEL=kernel8`

- **Use the default configurations for Raspberry Pi 4 Model b:**
    - `make bcm2711_defconfig`

- **In the .config file modify the following line:**
    - `CONFIG_LOCALVERSION` to have the value `-v8-Mohamed_CUSTOM_KERNEL`

- **Build the kernel image:**
    - `make -j6 Image.gz modules dtbs`


