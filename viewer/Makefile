CFLAGS ?= -O2 -g
CFLAGS += -std=gnu11 -Wall -Wextra -Werror

build/fake-app: fake-app/main.c link/simlink.c link/simlink.h
	mkdir -p build
	$(CC) $(CFLAGS) -o $@ fake-app/main.c link/simlink.c $$(pkg-config --cflags --libs cairo) -lm

# The real renderer. SIMRENDER is a folder with simrender.h and libsimrender.so.
SIMRENDER ?= build/simrender
build/render-app: render-app/main.c link/simlink.c link/simlink.h
	mkdir -p build
	$(CC) $(CFLAGS) -I$(SIMRENDER) -o $@ render-app/main.c link/simlink.c \
		-L$(SIMRENDER) -lsimrender -Wl,-rpath,$(abspath $(SIMRENDER)) -lm

clean:
	rm -f build/fake-app build/render-app

.PHONY: clean
