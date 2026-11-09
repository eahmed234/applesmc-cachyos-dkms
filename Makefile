# SPDX-License-Identifier: GPL-2.0-only
obj-m := applesmc.o

KVER ?= $(shell uname -r)
KDIR ?= /lib/modules/$(KVER)/build
LLVM_FLAG := $(if $(shell grep -s '^CONFIG_CC_IS_CLANG=y' $(KDIR)/.config),LLVM=1)

all: module keys

module:
	$(MAKE) -C $(KDIR) M=$(CURDIR) $(LLVM_FLAG) modules

keys: smckbd-keys

smckbd-keys: smckbd-keys.c
	$(CC) $(CFLAGS) $(LDFLAGS) -O2 -Wall -o $@ $<

clean:
	$(MAKE) -C $(KDIR) M=$(CURDIR) clean 2>/dev/null || true
	rm -f smckbd-keys

.PHONY: all module keys clean
