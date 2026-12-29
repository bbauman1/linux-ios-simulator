CFLAGS ?= -O2 -g
CFLAGS += -std=gnu11 -Wall -Wextra -Werror

build/fake-app: fake-app/main.c link/simlink.c link/simlink.h
	mkdir -p build
	$(CC) $(CFLAGS) -o $@ fake-app/main.c link/simlink.c $$(pkg-config --cflags --libs cairo) -lm

clean:
	rm -rf build

.PHONY: clean
