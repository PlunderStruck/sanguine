#!/usr/bin/env python3
"""Runs the examples of the documents and checks their links: `python3 tools/check_docs.py [--write] [FOLDER] [NAME...]`.

FOLDER holds the programs, `dist` by default. NAME limits the run to documents whose path contains it.

What runs: every fenced block in RUN whose language is `bash`, `sh`, `sanguine`, `js` or `python`. A block that must not run
has `no-run` after the language, as in "```bash no-run". `sanguine` blocks run with `sanguine eval`. The blocks of one document
run in order, in one shell and one empty folder, so a block can use files and variables of the blocks before it. That
folder has links to the folders of the repository, and to the repository itself as `sanguine`. So a block can read
`examples/frog.sang`, as in the repository, or `sanguine/lib`, as in the folder beside it, and must not write there.
Port 8080 in a block stands for any free port. An error ends the document.

What is compared: "```text output" is the output of the block before it. Times are ignored, and a line `...` stands for
any lines. `--write` puts the real output into those that differ.

`js` blocks load `wasm/sanguine.wasm`, which `tools/build_all.sh` makes.

In LINKS too, every relative link and anchor must exist, and no private path or e-mail address may appear.
"""
import os, re, shutil, signal, socket, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUN = ['docs/**/*.md', 'skills/**/*.md', 'CONTRIBUTING.md']
LINKS = ['README.md', 'examples/README.md']
COMMANDS = {'bash': '. "$BLOCKS/{0}"', 'sh': '. "$BLOCKS/{0}"', 'sanguine': 'sanguine eval "$BLOCKS/{0}"', 'js': 'cp "$BLOCKS/{0}" . && node {0}',
            'python': 'python3 "$BLOCKS/{0}"'}
PRIVATE = re.compile(r'/(?:home|Users|tmp|root)/\S*|[\w.+-]+@[\w-]+\.[a-z]{2,}\b')
LIMIT = 120


def blocks_of(text):
    """(line, language, other words, code) of each fenced block, and the text without them."""
    found, rest, fence = [], [], None
    for at, line in enumerate(text.split('\n'), 1):
        if fence is None and (m := re.match(r'(\s*)(`{3,})(.*)', line)):
            words = m[3].split()
            fence = (m[1], m[2]); found.append((at, words[0] if words else '', words[1:], []))
        elif fence and line.strip() == fence[1]:
            fence = None
        elif fence:
            found[-1][3].append(line.removeprefix(fence[0]))
        else:
            rest.append(line)
    return [(at, lang, more, '\n'.join(code) + '\n') for at, lang, more, code in found], '\n'.join(rest)


def anchors_of(path):
    seen, out = {}, set()
    for title in re.findall(r'^#{1,6}\s+(.+?)\s*$', blocks_of(path.read_text())[1], re.M):
        title = re.sub(r'\[([^\]]*)\]\([^)]*\)', r'\1', title).lower()
        slug = re.sub(r'[^\w\- ]', '', title).replace(' ', '-')
        n = seen.get(slug, 0); seen[slug] = n + 1
        out.add(f'{slug}-{n}' if n else slug)
    return out


def wrong_links(doc):
    blocks, text = blocks_of(doc.read_text())
    wrong = [f'private text: {m[0]}' for m in PRIVATE.finditer(doc.read_text())]
    text = re.sub(r'`[^`\n]*`', '', text)
    for target in re.findall(r'\]\(([^)\s]+)\)', text) + re.findall(r'(?:src|href)="([^"]+)"', text):
        if re.match(r'[a-z]+:', target): continue
        name, _, anchor = target.partition('#')
        path = (doc.parent / name).resolve() if name else doc
        if not path.exists(): wrong.append(f'no such file: {target}')
        elif anchor and path.suffix == '.md' and anchor not in anchors_of(path): wrong.append(f'no such heading: {target}')
    return wrong


def same(said, wanted):
    """Whether the output is the one in the document."""
    def lines(t): return [re.sub(r'\d+(\.\d+)? ?ms\b', 'ms', l.rstrip()) for l in t.strip('\n').split('\n')]
    pattern = ''.join('(?:.*\n)*?' if l.strip() == '...' else re.escape(l) + '\n' for l in lines(wanted))
    return re.fullmatch(pattern, '\n'.join(lines(said)) + '\n') is not None


def free_port():
    with socket.socket() as s:
        s.bind(('127.0.0.1', 0)); return str(s.getsockname()[1])


def run(doc, programs, scratch):
    name = str(doc.relative_to(ROOT)); base = Path(scratch) / re.sub(r'\W', '_', name)
    work, code = base / 'work', base / 'blocks'
    work.mkdir(parents=True); code.mkdir(); (work / 'sanguine').symlink_to(ROOT)
    for entry in ROOT.iterdir():
        if entry.is_dir() and not entry.name.startswith('.') and entry.name != 'dist': (work / entry.name).symlink_to(entry)
    (work / 'dist').symlink_to(programs)
    port = free_port()
    blocks = blocks_of(doc.read_text())[0]
    script, skipped, runs = ['set -euo pipefail', "trap 'kill $(jobs -p) 2>/dev/null || true' EXIT"], 0, []
    for n, (at, lang, more, text) in enumerate(blocks):
        if lang not in COMMANDS: continue
        if 'no-run' in more: skipped += 1; continue
        file = f'block{n}.{"mjs" if lang == "js" else lang}'
        (code / file).write_text(text.replace('8080', port))
        script.append(f'echo {n} > "$BLOCKS/at"\n{COMMANDS[lang].format(file)} > "$BLOCKS/{n}.out" 2>&1')
        runs.append(n)
    if not runs: return name, 0, skipped, 0, []
    (code / 'all.sh').write_text('\n'.join(script) + '\n')
    env = {**os.environ, 'BLOCKS': str(code), 'PATH': f'{programs}{os.pathsep}{os.environ["PATH"]}', 'PYTHONDONTWRITEBYTECODE': '1'}
    from_ = time.time()
    shell = subprocess.Popen(['bash', str(code / 'all.sh')], cwd=work, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    try: ended = f'ended with {shell.wait(LIMIT)}'
    except subprocess.TimeoutExpired: ended = f'not finished after {LIMIT} s'; os.killpg(shell.pid, signal.SIGKILL); shell.wait()
    wrong, last = [], int((code / 'at').read_text())
    def said(n): return (code / f'{n}.out').read_text(errors='replace').replace(port, '8080')
    if ended != 'ended with 0': wrong.append(f'line {blocks[last][0]}: {ended}\n{blocks[last][3]}--- said\n{said(last)}')
    for n in runs:
        if n > last or n + 1 >= len(blocks) or blocks[n + 1][1:3] != ('text', ['output']): continue
        if not same(said(n), blocks[n + 1][3]): wrong.append((n + 1, said(n)))
    return name, len(runs), skipped, time.time() - from_, wrong


def put(doc, n, said):
    """Puts the real output into block `n`."""
    lines = doc.read_text().split('\n')
    at, _, _, code = blocks_of('\n'.join(lines))[0][n]
    indent = re.match(r'\s*', lines[at - 1])[0]
    lines[at:at + code.count('\n') - (code == '\n')] = [indent + l if l else l for l in said.strip('\n').split('\n')]
    doc.write_text('\n'.join(lines))


def main():
    write = '--write' in sys.argv
    if write: sys.argv.remove('--write')
    programs = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / 'dist').resolve()
    names = sys.argv[2:]
    if not (programs / 'sanguine').is_file(): sys.exit(f"there is no program 'sanguine' in '{programs}'; build it with tools/build_all.sh")
    def files(patterns): return [p for g in patterns for p in sorted(ROOT.glob(g)) if not names or any(n in str(p.relative_to(ROOT)) for n in names)]
    failed = 0
    for doc in files(RUN + LINKS):
        for wrong in wrong_links(doc): failed += 1; print(f'WRONG {doc.relative_to(ROOT)}: {wrong}')
    scratch = tempfile.mkdtemp(prefix='sanguine-docs-')
    try:
        with ThreadPoolExecutor(4) as pool:
            for name, count, skipped, took, wrong in pool.map(lambda d: run(d, programs, scratch), files(RUN)):
                print(f'{name}: {count} blocks run, {skipped} skipped, {took:.1f} s')
                for w in reversed(wrong):
                    if isinstance(w, tuple) and write: put(ROOT / name, *w); print(f'wrote the output of block {w[0]} of {name}'); continue
                    if isinstance(w, tuple): w = f'block {w[0]} is not what the block before it prints now (--write puts that in):\n{w[1]}'
                    failed += 1; print(f'WRONG {name}: {w}')
    finally: shutil.rmtree(scratch)
    print('FAILED' if failed else 'ok', failed or '')
    sys.exit(1 if failed else 0)


if __name__ == '__main__': main()
