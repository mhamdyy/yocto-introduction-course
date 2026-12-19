# U-Boot Build notes

- **Configure U-Boot build for Raspberry Pi 4 model b:**
    - `make O=build rpi_arm64_defconfig`

- **Add the path of the cross compiler to the PATH variable:**
    - `export PATH=$PWD/aarch64--glibc--stable-2024.05-1/bin:$PATH`

- **Set the cross compiler and the architecture for compiling U-boot:**
    - `export CROSS_COMPILE=aarch64-linux-`
    - `export ARCH=arm64`

- **Compile U-Boot:**
    - `cd build`
    - `make -j$(nproc)`

- **Run U-boot in QEMU:**
    - `qemu-system-aarch64 -M raspi4b -kernel u-boot.bin -dtb arch/arm/dts/bcm2711-rpi-4-b.dtb -display none -serial null -serial mon:stdio`