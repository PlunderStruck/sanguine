#!/bin/sh
# Installs Sanguine and connects it to the agents on this computer:
#
#     curl -fsSL https://raw.githubusercontent.com/PlunderStruck/sanguine/HEAD/install.sh | sh
#
# It loads the programs for this computer from the releases on GitHub, checks them against their SHA-256, and puts them
# into ~/.sanguine, with links in ~/.local/bin. Then `sanguine setup` connects the agents it finds, gives them the skill,
# and makes a small model as a test. Run it again for a newer version. To remove everything:
#
#     sanguine setup --remove && rm -r ~/.sanguine ~/.local/bin/sanguine*
#
# SANGUINE_HOME is another place for the programs, and SANGUINE_DOWNLOAD another address for the files.
set -eu

die() { echo "sanguine: $*" >&2; exit 1; }

# All of it is in a function, so that half a download does nothing.
main() {
    [ -n "${HOME:-}" ] || die "HOME is not set"
    home=${SANGUINE_HOME:-$HOME/.sanguine}
    from=${SANGUINE_DOWNLOAD:-https://github.com/PlunderStruck/sanguine/releases/latest/download}
    source="Build it yourself: https://github.com/PlunderStruck/sanguine/blob/HEAD/docs/README.md#build-the-programs"

    case "$(uname -s) $(uname -m)" in
        "Linux x86_64") kind=linux-x86_64 ;;
        "Darwin arm64")
            kind=macos-arm64
            [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ] || die "this needs macOS 15 or newer" ;;
        *) die "there is no download for $(uname -s) on $(uname -m), only for Linux on x86-64 and for Macs with an Apple chip. $source" ;;
    esac
    command -v curl >/dev/null || die "curl is missing"

    file=sanguine-$kind.tar.gz
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    echo "Loading $file"
    curl -fsSL --retry 3 -o "$work/$file" "$from/$file" || die "cannot load $from/$file"
    curl -fsSL --retry 3 -o "$work/$file.sha256" "$from/$file.sha256" || die "cannot load $from/$file.sha256"
    if command -v sha256sum >/dev/null; then sum=$(sha256sum "$work/$file"); else sum=$(shasum -a 256 "$work/$file"); fi
    [ "${sum%% *}" = "$(cut -d' ' -f1 "$work/$file.sha256")" ] || die "$file is damaged: its SHA-256 is wrong. Nothing was installed"

    # The new version has to run before it takes the place of the old one.
    mkdir "$work/new"
    tar -xzf "$work/$file" -C "$work/new"
    version=$("$work/new/bin/sanguine" --version) || die "the program does not run on this computer. $source"
    if [ -e "$home" ]; then
        [ -x "$home/bin/sanguine" ] || die "$home is there already and is not from this installer"
        rm -rf "$home/bin" "$home/skills"
    fi
    mkdir -p "$home" "$HOME/.local/bin"
    cp -R "$work/new/." "$home/"
    for program in "$home"/bin/*; do
        link=$HOME/.local/bin/${program##*/}
        if [ -e "$link" ] && [ ! -L "$link" ]; then echo "$link is there already and stays as it is"; else ln -sf "$program" "$link"; fi
    done
    echo "$version is in $home"
    echo
    "$home/bin/sanguine" setup </dev/null || die "not everything worked, see above. The programs are in $home/bin"
    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) echo "To use the programs by hand too, put $HOME/.local/bin on your PATH." ;;
    esac
}
main
