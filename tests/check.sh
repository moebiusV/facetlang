#!/bin/sh
set -eu

here=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
out="$here/tests/out"
mkdir -p "$out"

HBNF=${HBNF:-hbnf}
CC=${CC:-cc}

TMPL_FLAG=""
if [ -n "${HBNF_TEMPLATES:-}" ]; then
    TMPL_FLAG="--templates=$HBNF_TEMPLATES"
elif [ -d "$here/../status-check/hbnf/templates" ]; then
    TMPL_FLAG="--templates=$here/../status-check/hbnf/templates"
elif [ -d "$here/../hbnf/templates" ]; then
    TMPL_FLAG="--templates=$here/../hbnf/templates"
elif [ -d "$HOME/.local/share/hbnf/templates" ]; then
    TMPL_FLAG="--templates=$HOME/.local/share/hbnf/templates"
fi

echo "1. Generating C, Rust, Zig, and Ada parsers from grammars/facet0.hbnf..."
"$HBNF" "$here/grammars/facet0.hbnf" $TMPL_FLAG --backend=c > "$out/facet0.c"
"$HBNF" "$here/grammars/facet0.hbnf" $TMPL_FLAG --backend=rust > "$out/facet0.rs"
"$HBNF" "$here/grammars/facet0.hbnf" $TMPL_FLAG --backend=zig > "$out/facet0.zig"
"$HBNF" "$here/grammars/facet0.hbnf" $TMPL_FLAG --backend=ada > "$out/facet0.ada"

echo "2. Building C smoke driver..."
cat > "$out/driver.c" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include "facet0.c"

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s file.facet\n", argv[0]);
        return 2;
    }
    FILE *fp = fopen(argv[1], "rb");
    if (!fp) { perror(argv[1]); return 2; }
    fseek(fp, 0, SEEK_END);
    long sz = ftell(fp);
    fseek(fp, 0, SEEK_SET);
    char *buf = malloc((size_t)sz + 1);
    if (!buf) return 2;
    size_t n = fread(buf, 1, (size_t)sz, fp);
    fclose(fp);
    buf[n] = '\0';

    struct translation_unit_list tree = {0};
    char err[512] = {0};
    size_t line = 0, col = 0;
    if (!parse_text(buf, &tree, err, sizeof(err), &line, &col)) {
        fprintf(stderr, "PARSE FAIL (%s:%zu:%zu): %s\n", argv[1], line, col, err);
        free(buf);
        return 1;
    }
    free_translation_unit(&tree);
    printf("OK: %s (%zu bytes)\n", argv[1], n);
    free(buf);
    return 0;
}
EOF

"$CC" -std=gnu11 -Wall -Wextra -Wno-unused-function -Wno-type-limits -Wno-missing-field-initializers -I"$out" "$out/driver.c" -o "$out/driver"

if command -v rustc >/dev/null 2>&1; then
    echo "2b. Compiling generated Rust parser with rustc..."
    rustc --crate-type=lib -A warnings "$out/facet0.rs" -o "$out/libfacet0.rlib"
fi

echo "3. Running positive test cases..."
for f in "$here"/tests/*.facet; do
    "$out/driver" "$f"
done

echo "4. Checking rejected C syntax (must fail to parse)..."
for bad in \
    'fn f() { let x := a == b; }' \
    'fn f() { let x := a != b; }' \
    'fn f() { let x := a && b; }' \
    'fn f() { let x := a || b; }' \
    'fn f() { let x := a ? b : c; }' \
    'fn f() { let x := 1; x =- 4; }'
do
    printf '%s\n' "$bad" > "$out/bad.facet"
    if "$out/driver" "$out/bad.facet" >/dev/null 2>&1; then
        echo "FAIL: should have rejected: $bad" >&2
        exit 1
    fi
done
echo "OK: all forbidden C constructs rejected"
