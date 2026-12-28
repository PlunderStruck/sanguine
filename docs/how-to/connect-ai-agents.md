# Connect AI agents

The [install line](../README.md#install) connects Claude Code, Claude Desktop, Codex, Cursor, Copilot, Gemini CLI and opencode when it finds them, and gives them the skill. Start the agent anew and ask it for a model. For anything else, take MCP for agents that know it, and the shell for the others.

`sanguine setup` does the same again later, for example after you installed another agent. `sanguine setup --dry-run` only says what it would do, and `sanguine setup --remove` takes it all back.

## Connect over MCP

`sanguine-mcp` is an MCP server that talks over standard input and output. An agent can do everything through its six tools:

| Tool | What it does |
| --- | --- |
| `eval` | runs a script, says what it changed, and writes files |
| `look` | shows the model from any side and from near, tells what is at a point of the picture, and compares with before |
| `inspect` | tells sizes, features and problems of the scene, or explains a part of the language |
| `check` | says if a model can be printed, milled or bent and if it holds a load, and works out fits |
| `tx` | sets a checkpoint, goes back to one, undoes the last change, or empties the scene |
| `export` | writes model files, pictures and drawings |

To connect it by hand, add it to the settings of your client. The file is `.mcp.json` in the project for Claude Code and `.cursor/mcp.json` for Cursor.

```json
{
  "mcpServers": {
    "sanguine": {
      "command": "/path/to/sanguine-mcp",
      "args": ["--root", "/path/to/project"]
    }
  }
}
```

With `--root` the server reads and writes only inside that folder, and relative paths start there. You can give it more than once. Without it, as after `sanguine setup`, the server can use every file that you can use. [Scripts from people you do not trust](../reference/cli.md#scripts-from-people-you-do-not-trust) says what else to look at.

Test the server without a client:

```bash
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"eval","arguments":{"code":"plate = box(4, 2, 0.4)","inline":false}}}' \
  | sanguine-mcp --root . | cut -c 1-200
```

```text output
{"id":1,"jsonrpc":"2.0","result":{"capabilities":{"prompts":{},"resources":{},"tools":{}},"instructions":"Makes 3D models from short scripts: machine parts, products, animals, characters, props. The s
{"id":2,"jsonrpc":"2.0","result":{"content":[{"text":"OK [0.16ms] parts=1\n- plate: V=8 F=6 WT=ok NM=0 B=0 g=0 vol=3.200 bbox=[-2.00,-1.00,-0.20]..[2.00,1.00,0.20] size=[4.00,2.00,0.40]\n  tags: back(
```

### What an agent gets back

The server tells a new agent in a few lines how to work. After that, each answer says what the call did, so the agent need not ask:

- **`eval`** names each part that changed, how far its skin went out or in and where, and how many holes it has now. It tells a new flaw once, then only counts it, and says when it is solved. One small picture shows the change in red and blue, and that place before and after. It costs a model about 600 tokens. `"inline": false` leaves it out.
- **`look`** goes on from the last picture: `zoom` and `pick` take its pixels. `"before": "last"` compares with the state before the last change, or give the tag of a checkpoint.
- **Bones, poses and movements** are told in the same way. `eval` shows new poses at once and says what is wrong in them, such as a wrist that bends too far or a foot below the ground. `look` with `"pose": ["walk"]` checks a whole movement, and `"game": true` puts the light version for a game beside the full model.
- **`tx`** says what came back.
- **`export`** and `inspect` end with `unfinished:` when there are parts that nobody has looked at from near, sides that nobody has seen, poses and movements that nobody has seen, or flaws that are open.

### Work well with the tools

1. **Make a whole part in one or two calls of `eval`.** Numbers, functions and parts stay known for the next call. When a call fails, the scene goes back to what it was before, so there is nothing to clean up.
2. **Then correct it in small steps, and look at each.** `inspect` with `{"topic": "look"}` explains how.
3. **Set checkpoints only for experiments.** `tx` with `{"action": "checkpoint", "tag": "base"}` keeps a state. `{"action": "rollback", "tag": "base"}` goes back to it, and `{"action": "undo"}` takes back the last change.
4. **Read more of the language only when you need it.** `inspect` with `{"topic": "forms"}` explains exact shapes. The other topics are `patterns`, `look`, `deform`, `curves`, `hair`, `rig`, `uv`, `remesh`, `scene`, `stdlib` and `limits`.
5. **Make a photo at the end.** `"mode": "photo"` takes longer than the other pictures.

`--log calls.jsonl` writes every call to a file. `sanguine ledger calls.jsonl` sums it up.

## Use the shell

Agents with a terminal need no server. `sanguine setup` gives them the skill. By hand, copy [`skills/sanguine/SKILL.md`](../../skills/sanguine/SKILL.md) to the folder where your agent looks for skills, for example `.claude/skills/sanguine/`.

The agent reads the language once with `sanguine spec`, writes a script, and runs it:

```bash
sanguine spec > spec.txt
sanguine eval --scene --out scene.glb --render scene.png - <<'END'
units("mm")
base = box(60, 40, 5, z0=0) | mat("aluminium", (0.8, 0.8, 0.82), metallic=1, roughness=0.35)
knob = cyl(8, 12, z0=5) | bevel(top_rim, 1, segs=3) | mat("rubber", (0.05, 0.05, 0.06), roughness=0.8)
END
```

```text output
OK [4.04ms] parts=2 unit=mm
- base: V=8 F=6 WT=ok NM=0 B=0 g=0 vol=12000.000 bbox=[-30.00,-20.00,0.00]..[30.00,20.00,5.00] size=[60.00,40.00,5.00]
  tags: back(1) bottom(1) front(1) left(1) right(1) top(1)
- knob: V=160 F=130 WT=ok NM=0 B=0 g=0 vol=2385.165 bbox=[-8.00,-8.00,5.00]..[8.00,8.00,17.00] size=[16.00,16.00,12.00]
  tags: bevel(96) bottom(1) side(32) top(1)
diff: +base (vol=12000.000); +knob (vol=2385.165)
```

Look at the exit code: `0` is good, `1` is a mistake in the script or a file, `2` is a wrong option, and `3` is a part that is not a closed solid.

## Hold a local model to the grammar

`sanguine spec --gbnf` writes a grammar for `llama.cpp`, vLLM and XGrammar. With it, a model can only write scripts with the right syntax. The names and numbers in them can still be wrong.

```bash
sanguine spec --gbnf > sanguine_pipe.gbnf
```

In `llama-cli` and `llama-server`, use it with `--grammar-file sanguine_pipe.gbnf`.

## See also

- [Tools, functions and endpoints](../reference/apis.md)
- [Language and formats](../reference/language-and-formats.md)
