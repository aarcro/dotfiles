#include <stdlib.h>
#include <wchar.h>
#include <utf8proc.h>

/*
 * macOS libSystem's wcwidth() uses an outdated Unicode table (returning -1 for
 * emojis like ✅/⚡/🧪 and 1 for U+FE0F). GNU Screen 5.0+ calls wcwidth() for
 * utf8_isdouble / combining-char width, causing column drift on macOS.
 * Interpose wcwidth() with utf8proc_charwidth() (Unicode 16+) at load time and
 * clear DYLD_INSERT_LIBRARIES so child shells inherit a clean environment.
 */
static int utf8proc_wcwidth(wchar_t wc) {
    if (wc == 0)
        return 0;
    if (wc < 0 || wc > 0x10FFFF)
        return -1;
    if ((wc >= 0x01 && wc <= 0x1F) || (wc >= 0x7F && wc <= 0x9F))
        return -1;
    return utf8proc_charwidth((utf8proc_int32_t)wc);
}

__attribute__((used))
static struct {
    const void *replacement;
    const void *replacee;
} interposers[] __attribute__((section("__DATA,__interpose"))) = {
    { (const void *)utf8proc_wcwidth, (const void *)wcwidth },
};

__attribute__((constructor))
static void strip_dyld_insert(void) {
    unsetenv("DYLD_INSERT_LIBRARIES");
}
