#!/usr/bin/env bash
# Builds the download for this kind of computer into dist/release/, as install.sh expects it:
#
#     tools/release.sh
#
# On Linux the programs are made for any x86-64 processor and linked against glibc 2.27, so that they also run on systems
# from 2018. The parts of that glibc come from Ubuntu 18.04 and are checked against the sums below.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

case "$(uname -s) $(uname -m)" in
    "Linux x86_64") kind=linux-x86_64 ;;
    "Darwin arm64") kind=macos-arm64 ;;
    *) echo "there are no downloads for $(uname -s) on $(uname -m)" >&2; exit 2 ;;
esac

if [ $kind = linux-x86_64 ]; then
    old=$work/glibc
    mkdir "$old"
    while read -r sum path; do
        curl -fsSL --retry 3 -o "$work/part.deb" "https://mirrors.edge.kernel.org/ubuntu/pool/main/$path"
        echo "$sum  $work/part.deb" | sha256sum -c --quiet
        dpkg-deb -x "$work/part.deb" "$old"
    done <<'PARTS'
5b813d4512491cd8fb30b2eb9192349ee75ffe3c9f21ae136cc7b2429f70c3b2 g/glibc/libc6_2.27-3ubuntu1.6_amd64.deb
96ae7d2cf38f0547ca3cccb3344c8802fdf5bcd71c4b6d9aed09558ac8cc87db g/glibc/libc6-dev_2.27-3ubuntu1.6_amd64.deb
65b9b7817a6d103bd737fd35be5e9d462ccb9fa23076e0ae02e662404ee26694 g/gcc-7/libgcc-7-dev_7.5.0-3ubuntu1~18.04_amd64.deb
116dadf4ceaba7150eb46a6598dd3defa62b1b2a6578fb494f4c932878634994 g/gcc-8/libgcc1_8.4.0-1ubuntu1~18.04_amd64.deb
PARTS
    # Links that start at the root would lead to the files of this computer.
    find "$old" -type l -lname '/*' | while read -r link; do ln -sfn "$old$(readlink "$link")" "$link"; done
    # RELR packs relocations, which only a glibc from 2022 on can read. The last word on it is said when linking.
    cat > "$work/clang" <<CLANG
#!/bin/sh
last=-Wl,-z,nopack-relative-relocs
for word; do case \$word in -c|--) last= ;; esac; done
exec "$(command -v clang)" --sysroot="$old" --gcc-toolchain="$old/usr" "\$@" \$last
CLANG
    chmod +x "$work/clang"
    export BLOOD_CC=$work/clang BLOOD_CPU=generic
fi

tools/build_all.sh sanguine sanguine-cad sanguine-print sanguine-fem sanguine-sheet sanguine-mcp sanguine-server
if [ $kind = linux-x86_64 ]; then
    for program in dist/sanguine*; do
        needs=$(objdump -p "$program" | grep -oE 'GLIBC_(ABI_[A-Z_]+|[0-9.]+)' | sort -Vu | tail -1)
        [ "$(printf '%s\nGLIBC_2.27\n' "$needs" | sort -V | tail -1)" = GLIBC_2.27 ] || { echo "$program needs $needs" >&2; exit 1; }
    done
fi

mkdir -p "$work/all/bin" "$work/all/skills" dist/release
cp dist/sanguine dist/sanguine-* "$work/all/bin/"
cp -R skills/sanguine "$work/all/skills/"
cp LICENSE "$work/all/"
file=sanguine-$kind.tar.gz
tar -czf "dist/release/$file" -C "$work/all" .
cd dist/release
if command -v sha256sum >/dev/null; then sha256sum "$file"; else shasum -a 256 "$file"; fi | tee "$file.sha256"
