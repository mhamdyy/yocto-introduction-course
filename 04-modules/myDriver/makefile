obj-m += mydriver.o

KDIR ?= $(HOME)/linux-work/raspberrypi-kernel/

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules
clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean
