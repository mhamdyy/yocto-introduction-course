# Build & Linkage Notes

## Toolchain Used
- **Cross-compiler prefix:** `CROSS_COMPILE=aarch64-linux-` from bootlin

## Build Command
- `make all` to build everything
- `make clean` to clean the build directory

## Runtime-Loader Choice
- **Mechanism:** `-Wl,-rpath,'$ORIGIN/lib'`
- **Why:** Adding `$ORIGIN/lib` in `RPATH`/`RUNPATH` lets the dynamic loader find `libmessage.so` in the `lib/` subdirectory relative to the `hello` binary (`/hello` → `/lib/libmessage.so`). This keeps the artifacts portable across machines without hardcoding host paths or requiring `LD_LIBRARY_PATH` at runtime. But you have to copy the `lib` directory to the target image along with the executable in order to run properly.

## Problems Solved
- `make` commands build the first target of the makefile `libmessage.o` as it was at the top of the makefile. and it is fixed by puting `all` at the first target in the makefile*
- while executing the hello binary an error occured and the error was `error while loading shared libraries: libmessage.so: cannot open shared object file: No such file or directory `. It is fixed by using `-Wl,-rpath,'$ORIGIN/lib'` in the makefile.
