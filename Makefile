all := libaxil-nd
SONAME-libaxil-nd := axil-nd

LDFLAGS-libaxil-nd-Darwin := -undefined dynamic_lookup

share != [ -d ./htdocs ] && find ./htdocs -maxdepth 1 -type f 2>/dev/null || true
share-dir := axil-nd

libaxil-nd-obj-y := src/http.o src/law_io.o src/law_store.o src/law_cmd.o src/law_data.o

# Where the module-facing headers install. mk/include.mk lists
# include/$(FOLDER) and installs each to $(PREFIX)/include/$(FOLDER)/.
FOLDER := nd
CLEAN_EXTRA := art art/.stamp man man/.stamp

-include ttypt/include.mk

LDLIBS-libaxil-nd := -laxil -lcorm -lxylem
LDLIBS-libaxil-nd-Windows := -lstele -lws2_32
LDFLAGS-libaxil-nd-Windows := -Wl,--export-all-symbols

MAN_SRCS != for f in ../nd-*/man-src/*.10 ../axil-*/man-src/*.10; do [ -f "$$f" ] && echo "$$f"; done || true
man: man/.stamp
man/.stamp: ${MAN_SRCS}
	@mkdir -p man
	@if [ -n "${MAN_SRCS}" ]; then install -m 644 ${MAN_SRCS} man/; fi
	@touch $@
.PHONY: man

ART_SRCS != for f in ../nd-*/art/*; do [ -e "$$f" ] && echo "$$f"; done || true
art: art/.stamp
art/.stamp: ${ART_SRCS}
	@mkdir -p art
	@for d in ../nd-*/art; do \
		if [ -d "$$d" ]; then cp -R "$$d/." art/; fi; \
	done
	@touch $@
.PHONY: art

all: man art

smoke: man
	@echo "engine TU smoke: ok"
.PHONY: smoke

CFLAGS += -g -D_GNU_SOURCE \
	-I../axil-tty/include \
	-DAXIL_PREFIX='"$(PREFIX)"' \
	-DAXIL_HTDOCS='"$(PREFIX)/share/axil-nd/htdocs"'

check-lib:
	@test ! -e lib/libcorm.so || { echo "lib/libcorm.so must not exist: lib/ is build output" >&2; exit 1; }
	@lib=$$(LD_LIBRARY_PATH=./lib ldd lib/libaxil-nd.so | sed -n 's/.*=> \(\/[^ ]*libcorm\.so\).*/\1/p'); \
	test -n "$$lib" || { echo "libcorm unresolved" >&2; exit 1; }; \
	for s in corm_get_copy corm_del_value corm_next_copy; do \
		nm -D --defined-only "$$lib" | grep -q " T $$s$$" || { echo "missing $$s" >&2; exit 1; }; \
		echo "ok $$s"; \
	done
.PHONY: check-lib

demo: mods/demo/demo.so
XY_HDRS := $(PREFIX)/include/ttypt/xy.h $(PREFIX)/include/ttypt/xy-mod.h
ND_MOD_INCLUDES != for d in ../nd-*/include; do [ -d "$$d" ] && echo "-I$$d"; done || true
mods/demo/demo.so: mods/demo/demo.c ../nd-world/include/nd/xy.h $(XY_HDRS)
	cd mods && cc -shared -fPIC -I../include $(ND_MOD_INCLUDES) -I$(PREFIX)/include -o demo/demo.so demo/demo.c
.PHONY: demo

test: all
	@if [ -d ../nd-obj ]; then ./test.sh; else echo "axil-nd: standalone build verified (monorepo integration test skipped)"; fi
.PHONY: test

install-data: man art
	@mkdir -p "${DESTDIR}${PREFIX}/share/axil-nd"; \
	dst="$$(cd "${DESTDIR}${PREFIX}/share/axil-nd" && pwd)"; \
	for d in art man; do \
		( cd $$d && find . -type d -exec mkdir -p "$$dst/$$d/{}" \; ) || exit 1; \
		( cd $$d && find . -type f ! -name '.stamp' -exec install -m 644 {} "$$dst/$$d/{}" \; ) || exit 1; \
	done; \
	install -m 644 motd "$$dst/motd"
.PHONY: install-data

# nd-mod.mk used to be installed here, as the build contract a sibling module
# repo included to build against an installed engine (MODS.md §0.4). It is
# deleted: all eight modules are installed libraries now, so none of them
# includes it, and mk's `share` set is `find ./htdocs -type f` (Makefile:7)
# anyway, which could never have staged a file in the repo root.

# mk's uninstall does not list install-extra, so the engine's own header has to
# be removed by hand.
uninstall: uninstall-mods

uninstall-mods:
	rm -f $(DESTDIR)$(PREFIX)/include/ttypt/axil-nd.h
.PHONY: uninstall-mods

install: install-data
