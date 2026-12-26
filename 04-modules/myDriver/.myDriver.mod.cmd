savedcmd_myDriver.mod := printf '%s\n'   myDriver.o | awk '!x[$$0]++ { print("./"$$0) }' > myDriver.mod
