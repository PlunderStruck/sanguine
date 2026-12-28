# Documentation

Sanguine makes 3D models from short scripts and checks that every part is a closed solid.

| You want to | Read |
| --- | --- |
| make a first part, step by step | [Your first part](tutorials/first-part.md) |
| connect Claude Code, Cursor, Codex or a local model | [Connect AI agents](how-to/connect-ai-agents.md) |
| make a machine part with fillets and a STEP file | [Exact parts](how-to/exact-cad.md) |
| make animals, plants and soft products | [Organic shapes](how-to/organic-shapes.md) |
| make a character with bones and movements for a game | [Game characters](how-to/game-characters.md) |
| use millimetres, or clean up a mesh | [Units and existing meshes](how-to/units-and-mesh-processing.md) |
| export glass and other clear materials | [Transparent materials](how-to/transparent-glb-materials.md) |
| run an HTTP server | [HTTP server](how-to/deploy-http-server.md) |
| use it from JavaScript | [JavaScript](how-to/embed-wasm-js.md) |
| look up an option or an exit code | [Command line](reference/cli.md) |
| look up an operation, a limit or a file format | [Language, units and formats](reference/language-and-formats.md) |
| look up a tool, a function or a request | [Interfaces](reference/apis.md) |
| know how it works inside | [How it is built](explanation/architecture.md) |

Whole models with pictures are in [`examples/`](../examples/README.md). Agents find a short guide in [`skills/sanguine/SKILL.md`](../skills/sanguine/SKILL.md).

## Install

```bash no-run
curl -fsSL https://raw.githubusercontent.com/PlunderStruck/sanguine/HEAD/install.sh | sh
```

This works on Linux with an x86-64 processor and glibc 2.27 or newer (from 2018 on), in WSL on Windows, and on Macs with an Apple chip and macOS 15 or newer. It puts the programs into `~/.sanguine` with links in `~/.local/bin`, connects the [agents](how-to/connect-ai-agents.md) that it finds, and makes a small model as a test. Run the line again for a newer version.

To load the programs by hand, take the file for your computer from the [releases](https://github.com/PlunderStruck/sanguine/releases), unpack it, and run `bin/sanguine setup`. macOS stops programs that came through a browser; `xattr -dr com.apple.quarantine FOLDER` lets them run.

To remove everything:

```bash no-run
sanguine setup --remove && rm -r ~/.sanguine ~/.local/bin/sanguine*
```

## Build the programs

You can also build them from source with [Blood](https://github.com/anomalyco/blood).

1. Look at what you need:
   - Linux on x86-64 with glibc 2.27 or newer, or macOS 15 or newer on Apple Silicon.
   - `git`, `curl` and Clang 16 or newer.
   - For the web library also `wasm-ld`. It comes with LLVM, often in a package called `lld`.
2. Install Blood, when you do not have it:

   ```bash no-run
   curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh
   ```

   Then put `$HOME/.blood/bin` on your `PATH`.
3. Get the code and build:

   ```bash no-run
   git clone https://github.com/PlunderStruck/sanguine.git
   cd sanguine
   blood pkg fetch
   tools/build_all.sh
   export PATH="$PWD/dist:$PATH"
   ```

   `blood pkg fetch` gets the few Blood packages that the code uses. You need it once.

`dist/` then holds the seven programs, and `dist/web/` the web library. Name what you want to build only a part, as in `tools/build_all.sh sanguine sanguine-mcp web`. One program took between 20 and 100 seconds here with 8 threads. You can move a program to another place. It needs no other files.

The programs need a processor with AVX2, which most have since 2013. Write `BLOOD_CPU=generic tools/build_all.sh` for older ones.

**Check:**

```bash
sanguine --version
echo 'p = box(4, 2, 1) | bevel(top_rim, 0.1)' | sanguine eval -
```

```text output
sanguine 0.5.1
OK [0.29ms] parts=1
- p: V=12 F=10 WT=ok NM=0 B=0 g=0 vol=7.941 bbox=[-2.00,-1.00,-0.50]..[2.00,1.00,0.50] size=[4.00,2.00,1.00]
  tags: back(1) bevel(4) bottom(1) front(1) left(1) right(1) top(1)
diff: +p (vol=7.941)
```

## Check these documents

`tools/check_docs.py` runs the commands and scripts in these pages and compares what they print. It also follows the links. See [Contributing](../CONTRIBUTING.md#documents).
