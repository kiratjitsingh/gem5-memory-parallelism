CC ?= gcc
CFLAGS ?= -std=c11 -O2 -Wall -Wextra -Werror
.PHONY: test clean
mlp: mlp.c
	$(CC) $(CFLAGS) $< -o $@
test: mlp
	./mlp 1 1 2
	./mlp 2 1 2
	./mlp 4 1 2
# GEM5 is the absolute path to the cloned gem5 source tree.
mlp-gem5: mlp.c
	$(CC) $(CFLAGS) -static -DUSE_M5OPS -I$(GEM5)/include $< $(GEM5)/util/m5/build/x86/out/libm5.a -o $@
clean:
	rm -f mlp mlp-gem5
