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

# Only needed after a change to halve.c, because the result is in the repository. Needs clang and lld.
halve:
	mkdir -p build
	clang --target=wasm32 -msimd128 -O3 -nostdlib -ffreestanding -Wall -Wextra -Werror -Wl,--no-entry -Wl,--import-memory -Wl,--strip-all \
		-o build/halve.wasm halve/halve.c
	echo '// Made from halve/halve.c by `make halve`.' > src/halve.ts
	echo "export default \"$$(base64 -w0 build/halve.wasm)\";" >> src/halve.ts

clean:
	rm -f build/fake-app build/render-app

.PHONY: clean halve
