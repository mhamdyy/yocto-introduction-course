#!/usr/bin/env bash
#
# mkrootfs.sh — a small root filesystem in one file, so that your kernel boots to a shell.
#
#   ./mkrootfs.sh
#
# It works on ~/work/rootfs, the folder you installed your kernel modules into:
#
#   1. The first time, it builds BusyBox (one program that is the shell, ls, insmod, modprobe, init, ...)
#      and installs it there, with the two files BusyBox's init needs.
#   2. Every time, it packs the folder into ~/work/rootfs.cpio.gz.
#
# So after every change in ~/work/rootfs, run it again and copy the new file to your card. The kernel
# unpacks the file into RAM at boot: this is called an initramfs. Whatever you change on the running
# board is gone after a reboot, so change the folder, not the board.
#
# We hand you this script because the root filesystem is the topic of the next lesson. There you build
# one yourself and put it on its own partition. Needs no root. Works in the course Docker image.
#
set -euo pipefail

WORK=${WORK:-$HOME/work}
ROOTFS=$WORK/rootfs
OUT=$WORK/rootfs.cpio.gz

BUSYBOX=busybox-1.37.0
BUSYBOX_SHA=3311dff32e746499f4df0d5df04d7eb396382d7e108bb9250e7b519b837043a4

export ARCH=arm64
export CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}

die() { printf 'mkrootfs.sh: %s\n' "$*" >&2; exit 1; }

for t in make curl tar sha256sum cpio gzip fakeroot "${CROSS_COMPILE}gcc"; do
    command -v "$t" >/dev/null || die "missing tool: $t (see system-setup.md)"
done
mkdir -p "$ROOTFS"
[ -n "$(ls "$ROOTFS/lib/modules" 2>/dev/null)" ] ||
    echo "mkrootfs.sh: note: no kernel modules in $ROOTFS yet (kernel homework, checkpoint 5)"

# ---- 1. BusyBox, only the first time ---------------------------------------
if [ ! -x "$ROOTFS/bin/busybox" ]; then
    cd "$WORK"
    [ -f "$BUSYBOX.tar.bz2" ] || curl -fL --retry 3 -O "https://busybox.net/downloads/$BUSYBOX.tar.bz2"
    echo "$BUSYBOX_SHA  $BUSYBOX.tar.bz2" | sha256sum -c - >/dev/null || die "wrong checksum: delete $BUSYBOX.tar.bz2 and try again"
    [ -d "$BUSYBOX" ] || tar xf "$BUSYBOX.tar.bz2"
    cd "$BUSYBOX"
    make defconfig >/dev/null
    # STATIC          no shared libraries needed on the board
    # TC, SHA*        don't compile with this toolchain, and nobody needs them here
    # MODPROBE_SMALL  off, because the small modprobe ignores modules.dep and /etc/modprobe.d
    # LSMOD_PRETTY    lsmod with the usual columns
    sed -i -e 's/^# CONFIG_STATIC is not set/CONFIG_STATIC=y/' \
           -e 's/^CONFIG_TC=y/# CONFIG_TC is not set/' \
           -e 's/^CONFIG_SHA1_HWACCEL=y/# CONFIG_SHA1_HWACCEL is not set/' \
           -e 's/^CONFIG_SHA256_HWACCEL=y/# CONFIG_SHA256_HWACCEL is not set/' \
           -e 's/^CONFIG_MODPROBE_SMALL=y/# CONFIG_MODPROBE_SMALL is not set/' \
           -e 's/^# CONFIG_FEATURE_LSMOD_PRETTY_2_6_OUTPUT is not set/CONFIG_FEATURE_LSMOD_PRETTY_2_6_OUTPUT=y/' .config
    yes '' 2>/dev/null | make oldconfig >/dev/null || true
    echo "mkrootfs.sh: building $BUSYBOX ..."
    make -j"$(nproc)" >build.log 2>&1 || die "BusyBox did not build, see $WORK/$BUSYBOX/build.log"
    make CONFIG_PREFIX="$ROOTFS" install >/dev/null
fi

mkdir -p "$ROOTFS"/{dev,proc,sys,tmp,root,etc/init.d}

# BusyBox's init reads this file: run rcS once, then offer a shell on the console.
[ -f "$ROOTFS/etc/inittab" ] || cat > "$ROOTFS/etc/inittab" <<'END'
::sysinit:/etc/init.d/rcS
console::askfirst:-/bin/sh
::ctrlaltdel:/sbin/reboot
END

# rcS runs at every boot. This is the file to edit when something has to happen at boot.
[ -f "$ROOTFS/etc/init.d/rcS" ] || cat > "$ROOTFS/etc/init.d/rcS" <<'END'
#!/bin/sh
mount -t proc     none /proc
mount -t sysfs    none /sys
mount -t devtmpfs none /dev
END
chmod +x "$ROOTFS/etc/init.d/rcS"

# ---- 2. pack it, every time -------------------------------------------------
# In the file everything belongs to root, and /dev/console is a real device. fakeroot does both without
# being root, and only inside the file: your folder stays yours.
ROOTFS=$ROOTFS fakeroot sh -euc '
    cd "$ROOTFS"
    rm -f dev/console dev/null
    mknod -m 600 dev/console c 5 1
    mknod -m 666 dev/null    c 1 3
    chown -hR 0:0 .
    find . | cpio --quiet -o -H newc' | gzip -1 > "$OUT"

printf 'mkrootfs.sh: wrote %s (%s)\n' "$OUT" "$(du -h "$OUT" | cut -f1)"
