#!/usr/bin/env bash
# Builds every program that is shipped, and the web library, into dist/, and checks them:
#
#     tools/build_all.sh [NAME...]        such as `tools/build_all.sh sanguine sanguine-mcp web`
#
# Each program must answer --version and --help, and must end quietly when nobody reads on. For each one its size and
# the time from start to end of `--version` are printed, the best of 20. dist/ then holds the seven programs and web/,
# a folder with the JavaScript of lib/ and the WebAssembly it loads.
#
# The programs need a processor with AVX2, as nearly all since 2013 have. `BLOOD_CPU=generic tools/build_all.sh` makes
# them for any, a little slower.
set -euo pipefail
cd "$(dirname "$0")/.."
PROGRAMS=(sanguine=sc.cli.main sanguine-cad=sc.cad.cli.main sanguine-print=sc.print.cli.main sanguine-fem=sc.fem.cli.main
    sanguine-sheet=sc.sheet.cli.main sanguine-mcp=sc.mcp.main sanguine-server=sc.server.main)
mkdir -p dist
wanted() { [ ${#only[@]} -eq 0 ] || printf '%s\n' "${only[@]}" | grep -qxF -- "$1"; }
only=("$@")
for name in "${only[@]}"; do
    [ "$name" = web ] || printf '%s\n' "${PROGRAMS[@]}" | grep -q "^$name=" || { echo "there is no program '$name'" >&2; exit 2; }
done
fail() { echo "$name: $1" >&2; exit 1; }

# A fresh checkout has no packages yet.
blood pkg fetch >&2

# Built under another name first, so that a program that is running is replaced and never half written.
for pair in "${PROGRAMS[@]}"; do
    name=${pair%%=*}
    wanted "$name" || continue
    blood build "${pair#*=}" --release --lto thin -o "dist/.$name.new" >&2
    mv "dist/.$name.new" "dist/$name"
done
printf '%-15s %9s %9s  %s\n' program size start version
for pair in "${PROGRAMS[@]}"; do
    name=${pair%%=*}
    wanted "$name" || continue
    version=$("dist/$name" --version </dev/null) || fail "--version ended with $?"
    [[ $version == "$name "[0-9]* ]] || fail "--version says '$version'"
    help=$("dist/$name" --help </dev/null) || fail "--help ended with $?"
    [[ $help == *"${version#* }"* && $help == *"$name --version"* ]] || fail "--help names neither the version nor --version"
    set +e
    "dist/$name" --help </dev/null 2>"dist/.said" | true
    ended=${PIPESTATUS[0]}
    set -e
    [ "$ended" -eq 0 ] && [ ! -s dist/.said ] || fail "ended with $ended when nobody read its help: $(cat dist/.said)"
    rm dist/.said
    start=-
    # The clock of macOS may not know nanoseconds.
    if [[ $(date +%N) =~ ^[0-9]+$ ]]; then
        best=999999999
        for _ in {1..20}; do
            from=$(date +%s%N); "dist/$name" --version >/dev/null </dev/null; took=$(($(date +%s%N) - from))
            if [ $took -lt $best ]; then best=$took; fi
        done
        start="$((best / 1000000)).$((best / 100000 % 10)) ms"
    fi
    printf '%-15s %6d kB %9s  %s\n' "$name" $(($(wc -c < "dist/$name") / 1000)) "$start" "$version"
done

if wanted web; then
    name=web
    mkdir -p wasm
    blood build sc.wasm --target wasm32-unknown-unknown --emit cdylib --release --lto thin -o wasm/sanguine.wasm >&2
    mkdir -p dist/web/lib dist/web/wasm
    cp lib/* dist/web/lib/
    cp wasm/sanguine.wasm dist/web/wasm/
    printf '%-15s %6d kB, %d kB packed' web $(($(wc -c < dist/web/wasm/sanguine.wasm) / 1000)) $(($(gzip -9c dist/web/wasm/sanguine.wasm | wc -c) / 1000))
    if command -v node >/dev/null; then
        node -e '
            const from = performance.now();
            import(process.argv[1]).then(async ({ evalPipe }) => {
                const made = await evalPipe("b = box(1, 2, 3)");
                if (Math.abs(made.parts.b.volume - 6) > 1e-9) throw new Error(JSON.stringify(made).slice(0, 400));
                console.log(`, loaded and used in ${(performance.now() - from).toFixed(0)} ms`);
            }).catch(e => { console.error(String(e)); process.exit(1); })' "$PWD/dist/web/lib/index.mjs" || fail "the web library does not work"
    else echo; fi
fi
