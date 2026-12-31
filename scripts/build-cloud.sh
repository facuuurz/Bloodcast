#!/bin/sh
set -eu
# libsecret is dynamically loaded. Only its headers are needed to compile.
${BLOOD_CC:-cc} -O2 -fPIC -Wall -Werror $(pkg-config --cflags libsecret-1) -c scripts/cloud.c -o cloud.o
