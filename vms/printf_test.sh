#!/bin/sh
# Exercise the real OpenVMS wrapper with host libc and AddressSanitizer.
set -eu

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/gawk-vms-printf.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT
trap 'exit 1' HUP INT TERM

# OpenVMS resolves these synthetic paths to its system headers. Supply the
# equivalent host headers without changing the implementation under test.
mkdir "$test_dir/vms_fake_path"
for header in ctype errno stdlib stdarg stdio string; do
    printf '#include <%s.h>\n' "$header" > "$test_dir/vms_fake_path/$header.h"
done

cat > "$test_dir/test.c" <<'EOF'
#include <assert.h>
#include "vms_printf.c"

int main(void)
{
    char output[64];
    FILE *stream;

    assert(vms_sprintf(output, "x") == 1);
    assert(strcmp(output, "x") == 0);
    assert(vms_sprintf(output, "%s: %zu %%", "size", (unsigned long) 42) == 10);
    assert(strcmp(output, "size: 42 %") == 0);

    stream = tmpfile();
    assert(stream != NULL);
    assert(vms_fprintf(stream, "%s", "file") == 4);
    rewind(stream);
    assert(fgets(output, sizeof output, stream) != NULL);
    assert(strcmp(output, "file") == 0);
    assert(fclose(stream) == 0);
    assert(vms_printf("%s\n", "stdout") == 7);

    errno = 0;
    assert(vms_reformat("") == NULL);
    assert(errno == EINVAL);
    return 0;
}
EOF

"${CC:-cc}" -g -O1 -fsanitize=address -fno-omit-frame-pointer \
    -I "$test_dir" -iquote "$source_dir" "$test_dir/test.c" -o "$test_dir/test"
"$test_dir/test"
