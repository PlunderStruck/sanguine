# Contributing

Report bugs as an [issue](https://github.com/PlunderStruck/sanguine/issues). Give the smallest script or command that shows it, what you expected, and the whole message.

Do not write about a security problem in a public issue. Use **Report a vulnerability** in the tab **Security** of the [repository](https://github.com/PlunderStruck/sanguine/security).

What you contribute is under the same [licence](LICENSE) as the rest, GPL-3.0-or-later.

## Build and test

[Build the programs](docs/README.md#build-the-programs) says what you need. While you work:

```bash no-run
blood pkg fetch                  # once
blood check                      # names and types
blood test                       # all tests
blood test pkg/cli/words.blood   # the tests next to one file, and those of its callers
blood lint
blood run sc.cli.main -- eval part.sang
```

`blood guide` explains the language. Read its topics `traps` and `testing` first. [How it is built](docs/explanation/architecture.md) shows where things are.

## Random tests

Many bugs only show with odd shapes. These look for them:

```bash no-run
blood run --release fuzz.main -- 1 300     # 300 short sessions of random scripts, from number 1
blood test --fuzz 30s                      # the readers of files, with broken input
```

Each prints what you need to repeat a case. Set a memory limit before the first one, such as `ulimit -v 8000000`, because one bad script can take all the memory of the machine. When a session never ends, add `show`: it prints each script before it runs.

## Rules for the code

- A change of behaviour comes with a test. A mistake in the geometry comes with the smallest shape that shows it. Never make a test weaker so that it passes.
- Test rules, not only examples: `verify.property(seed:, trials:) { mut t => ... }` compares with a slow and simple version, or checks that a skin is closed and a volume is right. Let it make the nasty cases: touching, flat, repeated, tiny and huge.
- A reader of files must not crash or hang on any input. Check every length and count from a file before you use it, and give the reader a `--fuzz` target.
- The answer must not depend on the number of threads.
- Write each job once, in small functions. Delete what nothing uses. A file has one subject and at most about 700 lines.
- Comments say why, or what a unit or a rule is. Each `pub` item has one short `///` line.
- Only the programs read environment variables. They pass them down as values.
- A new helper goes into the namespace that needs it, not into the root `sc`.

## Add an operation

1. Add a row to `pkg/lang/rows_*.blood`: the names, and for each argument its type, default, range and one line of help. Checks, help, suggestions and the grammar all come from this row.
2. Add a case to `Op`. The compiler then shows you where the work is missing.
3. Write the work in `pkg/script`. The arguments arrive checked and converted. Say only what is wrong in an error, because the line and the operation are put in front.
4. Add it to the text in `pkg/lang/spec.blood`, and to `made_by` in `pkg/fuzz/any_script.blood` so that random scripts use it.

## Documents

```bash no-run
tools/build_all.sh
python3 tools/check_docs.py dist
```

This runs every `bash`, `sh`, `sanguine`, `js` and `python` block of the documents, unless the block says `no-run`. It compares the output with the page and follows all links. After a change that is meant to print something else, `--write` puts the new output in. Read it before you commit it.

Write short, plain sentences. Many readers are not native speakers. Give only numbers that you measured.
