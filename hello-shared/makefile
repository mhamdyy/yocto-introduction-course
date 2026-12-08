CROSS_COMPILE ?= aarch64-linux-gcc
CFLAGS ?= -Wall -Wextra -fPIC
OBJ ?= build/obj
OUT ?= build
LIB ?= build/lib

libmessage.so: message.o
	mkdir -p $(LIB)
	$(CROSS_COMPILE) $(OBJ)/message.o -shared -o $(LIB)/libmessage.so

all: main.o libmessage.so
	$(CROSS_COMPILE) $(OBJ)/main.o -L$(LIB) -lmessage -Wl,-rpath,'$$ORIGIN/lib' -o $(OUT)/hello

message.o: message.c message.h
	mkdir -p $(OUT)
	mkdir -p $(OBJ)
	$(CROSS_COMPILE) $(CFLAGS) -c message.c -o $(OBJ)/message.o

main.o: main.c message.h
	mkdir -p $(OUT)
	mkdir -p $(OBJ)
	$(CROSS_COMPILE) $(CFLAGS) -c main.c -o $(OBJ)/main.o

clean:
	rm -r -f $(OUT)
