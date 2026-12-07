CROSS_COMPILE ?= aarch64-linux-gcc
CFLAGS ?= -Wall -Wextra -fPIC

libmessage.so: message.o
	$(CROSS_COMPILE) -shared -o libmessage.so

all: main.o libmessage.so
	$(CROSS_COMPILE) main.o -L. -lmessage -Wl,-rpath,'.' -o hello

message.o: message.c message.h
	$(CROSS_COMPILE) $(CFLAGS) -c message.c -o messag.o

main.o: main.c message.h
	$(CROSS_COMPILE) $(CFLAGS) -c main.c -o main.o

clean:
	rm -f *.o *.so hello
