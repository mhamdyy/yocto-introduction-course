# Homework — Kernel Modules

> **Lesson:** Kernel Modules · **Board:** Raspberry Pi 4 (or QEMU — see below)
> **Effort:** ~1.5–2 h. **No long build** — a module compiles in seconds. Most of the time goes into
> the copy → load → `dmesg` → unload loop, getting the boot-time load right, and crashing the kernel
> on purpose at the end.

---

## The goal

> ## Inspect and load a module **someone else** built. Then write, build and **autoload your own** — greeting you by name. Finally, crash the kernel with it on purpose and read the wreckage.

This document does not give you the commands. It tells you what has to be true at the end and points
at where the answers live. The reference walkthrough is published after the deadline.

> **Why this, and not a real driver?** Writing drivers is a course of its own. What you *will* do on
> a real project, often, is take a module someone else built — or a driver's source off GitHub —
> get it onto your board, and work out why it does or doesn't load. That is this homework.

**Your module:** `hello_<yourname>` · **Your parameter:** `name` (a string) · **Its value:** your own
name. That, plus the fact that your module is stamped with **your** kernel's version, is what makes
every submission different.

---

## Before you start

- **Everything from the kernel homework:** the SD card that boots your kernel, the source tree you
  built it from — **still built** — and the `~/work/rootfs` folder with your kernel's modules in it.
  Don't have that folder? Make it now, in your kernel tree and with the same `ARCH` and `CROSS_COMPILE`:
  `make INSTALL_MOD_PATH=~/work/rootfs modules_install`.
- **[`mkrootfs.sh`](./mkrootfs.sh)**, a script we give you. Your kernel stopped in a panic because it had
  no root filesystem. You need one now, and building it is the topic of the next lesson, so this script
  does it for you.
- A **serial console**.
- **[`provided/provided.ko`](./provided/provided.ko)**, a module we built for you. You need it for
  checkpoints 1 and 2. The source is next to it if you want to look, but **build nothing from it yet** —
  checkpoint 1 is about reading a binary you were handed.
- 👉 **[Mini-guide: building out-of-tree modules against your kernel](./guide-module-build-env.md)**
  *(read it first — `KDIR`, `vermagic`, and how to get a shell and your files onto the board)*.

---

## The task, as checkpoints

### 0. Get a shell on your board

- Run `mkrootfs.sh`, copy the file it makes to your card, and boot it. The mini-guide §5 has the
  commands, also for QEMU.
- ✅ You have a prompt, and `uname -r` ends with **your** marker from the kernel homework.
- ❓ In the kernel homework the same kernel panicked. What exactly did the new file give it?

### 1. Inspect the module we gave you 🔍

Before running anything, find out what it *is*. A `.ko` describes itself.

- What is its **license**, **description**, **author**, and does it take any **parameters**?
- Which **kernel** was it built for? One field tells you exactly — which one?
- Does that match the kernel running on **your** board? How would you check, in one command?
- ❓ Where does all this text physically live? It isn't a separate file — so how does one command
  read it out of a binary?

### 2. Try to load it ⚠️

Now actually load it — and **whatever happens, that is the interesting part.**

- Did it load, or did it refuse?
- **If it refused:** the loader prints one message and the kernel prints a different one. Find both.
  Which of the two actually tells you the cause? What would you have to change to make it load?
- **If it loaded:** find it in `lsmod` and under `/sys/module/`. What is its **Used by** count? Read
  anything it exposes, then unload it and confirm it's gone.
- Write down in your `notes.md` **what happened and why**. This is the checkpoint we read most
  carefully — a clear explanation of a *failure* scores better than a vague note about a success.

### 3. Write and build your own 🔑

A module is C with two entry points and some metadata.

- Which two functions form the contract, and what does the init function's **return value** decide?
- There is no `printf`. Where does your message go, and which command reads it back?
- One macro is **not optional** — leave it out and the build warns and the kernel gets "tainted".
- Add a **`name` parameter** (a string) so the greeting is set at load time, not compiled in. Give it
  a sensible default and a description, and a permission that makes it visible under
  `/sys/module/<your-module>/parameters/`.
- Build it against **your** kernel tree — not your distro's headers. Cross-compiling needs `make` to
  know three things: which tree, which architecture, which toolchain.
- ✅ Load it with your name, see the greeting in `dmesg`, read the value back out of sysfs, unload it
  and see the exit message.

### 4. Make it load at boot, with your name 🚀

So far you have been loading a file by path, typing the parameter each time. Now make the board do
it for you.

- Which make target installs an out-of-tree module into the module tree, and which variable tells it to
  use your **`~/work/rootfs`** folder, not your laptop's own `/lib/modules`?
- One more command must run before the module can be loaded **by name**. Which, and what file does
  it write?
- Set the parameter in a **config file** so you never type it again. (Careful: the file is read at a
  particular moment — if your change seems to do nothing, that's why.)
- Make it load **at boot**. How depends on which init your rootfs uses — find out which one you have
  before you go hunting for the file to edit.
- ⚠️ Your root filesystem is unpacked into RAM at every boot, so change the **folder**, not the running
  board: edit `~/work/rootfs`, run `mkrootfs.sh` again, copy the file to the card.
- ✅ **Reboot, touch nothing, and your greeting is already in `dmesg` with your name in it.**

### 5. Now break it on purpose 💥

The lesson claimed that a module runs *inside* the kernel with no safety net, and that a bug there
can take the whole box down. *(Lesson slide: "Where the code runs".)* Time to prove it to yourself.

Write a **second, separate** module — call it something like `crashme` — whose only job is to contain
a bug bad enough to take the kernel down when it loads. The classic one is a single line: write
through a pointer you never pointed at anything.

> ⚠️ **Do not add this one to your boot configuration.** A module that dies on every load, loading
> automatically at every boot, is how you turn a working board into a brick you have to fix by
> pulling the SD card. Keep it a manual `insmod`.

- Load it. **What does `insmod` print, and — more interestingly — what does the board do next?** Does
  it die, or keep going? Was that what you expected?
- Capture the **whole** dump from the serial console, from the first line to the last. This is the
  deliverable; a screenshot of the last three lines is not.
- ❓ Which single line tells you **where** it died? Which block tells you **how it got there** — and
  which end of that block do you read first?
- ❓ Look at the `Tainted:` field. It has a new flag compared to before. What is it, and what is the
  kernel telling you about how much it now trusts itself?
- ❓ Your trace shows offsets like `crash_init+0x18/0x28 [crashme]`. How would you turn that offset
  back into **a line of your source**? (There is a script in the kernel tree for exactly this. It needs
  debug info in your module: `ccflags-y += -g` in the `Makefile`.)
- 🔥 **Now make it an actual panic.** What you got above probably *isn't* one — the kernel most
  likely killed the offender and carried on. There is a kernel setting whose entire job is to promote
  any such fault into a full, stop-the-world panic. Find it, turn it on, and load the module again.
  You set things in that same place during the kernel homework.
- ❓ Why would you ever *want* that setting on in a shipped product? Why would you not?

---

## What to hand in

Put your files in `04-modules/` on your fork and tag the commit `hw04-modules`.

| # | Deliverable | Why we ask |
|---|---|---|
| 1 | Your **`.c` source and `Makefile`** | The part we actually read |
| 2 | Your built **`.ko`** + its `sha256sum` | Identifies your build |
| 3 | **`modinfo`** of your `.ko` | License, author, your `parm:` line, and the `vermagic` tying it to *your* kernel |
| 4 | **Boot log** (or `dmesg` after a clean reboot) showing your module loading **by itself**, greeting you by name | Proof checkpoint 4 works |
| 5 | **`lsmod`** line + `cat /sys/module/<your-module>/parameters/name` | Proof it's live and the parameter arrived |
| 6 | Your **written answers** for checkpoints 1–2 — what our `.ko` is, and what happened when you loaded it (with the output) | Checkpoints 1–2 |
| 7 | Your **`crashme.c`**, and the **full crash trace** captured from the serial console — both the plain fault *and* the real panic | Checkpoint 5. The complete dump, not an excerpt |
| 8 | A short **`notes.md`** — what you did, what broke, how you worked it out, and your reading of the trace | See "How this is assessed" |

---

## How you'll know it worked

- You can say what our `.ko` was built for, and why it did or didn't load on your board.
- Your own `.ko`'s `vermagic` matches `uname -r` on the board, marker included.
- After a **reboot with no commands typed**, `dmesg` greets you by name and `lsmod` lists your module.
- Your crash module produces a full kernel dump on the console, and you can point at the line in it
  that names *your* function — and at the one that proves it died during module loading.

---

## Common pitfalls

| Symptom | Likely cause |
|---|---|
| The boot log ends in `Unable to mount root fs` again | U-Boot didn't pass your `rootfs.cpio.gz` to the kernel — check the `booti` line in the mini-guide §5 |
| The log appears, but no prompt: `unable to open an initial console` | The console is still `serial0`. That prints a log, but it can't run a shell. Use `console=ttyAMA0,115200` |
| A change is gone after a reboot | You changed the running board. Change `~/work/rootfs`, run `mkrootfs.sh`, copy the file |
| `insmod: … invalid module format` | Built against a different kernel. **Check `dmesg` for the real reason** |
| Builds fine, but the `.ko` is x86 | `ARCH` / `CROSS_COMPILE` not set — and `sudo` drops your exported environment |
| `make: *** No rule to make target 'modules'` | Your `KDIR` is not a configured, built kernel tree |
| `modprobe: module … not found in modules.dep` | Not installed into `/lib/modules/<release>/`, or the index was never rebuilt |
| Loads by hand, but not at boot | The autoload file belongs to a different init system than the one you're running |
| Parameter ignored | The config file is read **when the module loads** — and only by `modprobe`, never by `insmod` |
| `Invalid ELF header magic` in the log, but the module loads | Normal. Installed modules are compressed (`.ko.xz`). BusyBox hands the file to the kernel as it is, the kernel refuses, and BusyBox unpacks it and tries again |
| Loads, but nothing in `dmesg` | Look at the whole ring buffer, not just the console — the console loglevel can hide it |
| `module license 'unspecified' taints kernel` | `MODULE_LICENSE()` is missing |
| The crash module builds, loads, and… nothing happens | The compiler removed your bug. A store through a pointer it can prove is `NULL` is undefined behaviour, so it may delete it or turn it into a trap — force a real memory access |
| Crash trace shows `[<ffff…>] ? 0x…` instead of names | Symbols aren't being resolved — check you're reading the console output, not a truncated `dmesg` after the fact |
| Board now reboot-loops after checkpoint 5 | You autoloaded the crash module (and probably enabled panic-on-fault). Remove it from `~/work/rootfs`, run `mkrootfs.sh` and copy the file to the card |

> ⚠️ **After any kernel fault the machine is not trustworthy** — memory may already be corrupted.
> Reboot before you carry on with anything that matters.

---

## No Raspberry Pi 4 on hand?

**QEMU is a fully acceptable route** — say which one you took in `notes.md`, you are not penalised.

- **QEMU**, with the same kernel and the same `rootfs.cpio.gz`. Everything applies, including the
  boot-time load and the crash. The mini-guide §5 has the command.
- **Natively on your host** — build against `/lib/modules/$(uname -r)/build` and load it on your own
  machine. That is fine for checkpoints 3 and 4. For the others, use QEMU: `provided.ko` is an arm64 file, so your
  laptop refuses it for that reason alone, and the real panic in checkpoint 5 stops *your* machine.

---

## Questions you'll be asked afterwards

Short answers in your own words — this is the part that can't be copied.

1. Describe what you did to get a module built for your board. What would change for a *different* board?
2. You're handed a `.ko` and a device, and it won't load. How do you find out why — first, second, third?
3. Why does a module have to be built against one exact kernel, when ordinary programs don't care?
4. A user-space program with the same bug gets a segfault and the machine shrugs. Your module took
   the kernel with it. In your own words, why — and what does that mean for how you'd review driver
   code?

---

## How this is assessed

Not on whether it compiled first try — it will, it's twenty lines. We look at:

- Does your module **autoload at boot with your name**, and is it demonstrably built against **your** kernel?
- **Checkpoint 2** — can you explain what our `.ko` did on your board, and why?
- **Checkpoint 5** — can you *read* the trace you captured, rather than just paste it? Naming the
  function that faulted and the call path that got there is the whole point.
- **Your `notes.md`** and the answers above.

If you follow the lesson and the pointers here, this is doable. **If you get stuck, bring the
question to the next session** — we open with exactly these, and the full walkthrough is published
afterwards so you can compare it against what you did.
