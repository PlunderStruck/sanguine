# Run the HTTP server

`sanguine-server` gives other programs a small HTTP interface: send a script, get a model, a picture or a report. It does not read files of the computer it runs on. Each worker does its jobs in a separate process, so a crash or a script that runs too long ends that request and not the server.

## Build and start it

```bash no-run
blood pkg fetch
tools/build_all.sh sanguine-server
export PATH="$PWD/dist:$PATH"
```

[Build the programs](../README.md#build-the-programs) says what the build needs. Then start the server and ask whether it is up:

```bash
sanguine-server --bind 127.0.0.1:8080 --workers 4 &
sleep 1
curl -s http://127.0.0.1:8080/health
```

```text output
sanguine-server 0.8.0 listening on http://127.0.0.1:8080 (workers=4)
{"status":"ok","version":"0.8.0","workers":4}
```

| Option | Variable | Default | Meaning |
| --- | --- | --- | --- |
| `--bind`, `-b` | `SANGUINE_BIND` | `127.0.0.1:8080` | address and port |
| `--workers`, `-w` | `SANGUINE_WORKERS` | number of processors, at most 8 | requests worked on at the same time, at most 64 |
| `--timeout`, `-t` | `SANGUINE_TIMEOUT_SECS` | `120` | seconds that one request may take |

The server does not complain about an option that it does not know. Look at the line it prints at the start to see its settings.

## Get a model

`format` can be `glb`, `step`, `3mf`, `stl`, `obj`, `png`, `svg` and the other formats that `sanguine` can write. The answer is the file itself. Facts about the part are in the headers.

```bash
curl -sS -D headers.txt -o plate.glb http://127.0.0.1:8080/v1/eval -H 'Content-Type: application/json' -d '{
  "code": "p = box(40, 20, 6) | cut(cyl(5, 10)) | bevel(vertical, 1.5)",
  "unit": "mm",
  "format": "glb"
}'
grep -v Exec-Ms headers.txt
```

```text output
HTTP/1.1 200 OK
Content-Type: model/gltf-binary
Content-Length: 7148
Connection: close
X-Sanguine-Watertight: true
X-Sanguine-NonManifold: 0
X-Sanguine-Verts: 80
X-Sanguine-Faces: 120
```

`X-Sanguine-Exec-Ms` holds the time in milliseconds. It is left out here because it changes.

Without `format`, or with `"format": "json"`, the answer is a report in JSON. `"format": "text"` gives the same report as the command line:

```bash
curl -sS http://127.0.0.1:8080/v1/eval -d '{"code": "p = box(40, 20, 6)", "format": "text"}'
```

```text output
OK [0.15ms] parts=1
- p: V=8 F=6 WT=ok NM=0 B=0 g=0 vol=4800.000 bbox=[-20.00,-10.00,-3.00]..[20.00,10.00,3.00] size=[40.00,20.00,6.00]
  tags: back(1) bottom(1) front(1) left(1) right(1) top(1)
diff: +p (vol=4800.000)
```

A script with a mistake gets status 422 and a message:

```bash
curl -sS -w '\nstatus %{http_code}\n' http://127.0.0.1:8080/v1/eval -d '{"code": "p = box(40, 20"}'
```

```text output
{"error":"line 1: expected ')', got end of input","ok":false}
status 422
```

`/v1/eval` writes the part that changed last, or the one named in `part`. It cannot write a whole scene. Join the parts in the script when you need them in one file, for example with `both = merge([a, b])`.

## Send a mesh along

A script on the server can only load what the request brings, as base64 in `assets`:

```bash
MESH=$(base64 < plate.glb | tr -d '\n')
curl -sS http://127.0.0.1:8080/v1/eval -H 'Content-Type: application/json' -d "{
  \"code\": \"units(\\\"mm\\\")\\np = load(\\\"plate.glb\\\") | scale(2)\",
  \"format\": \"text\",
  \"assets\": { \"plate.glb\": \"$MESH\" }
}"
```

```text output
OK [0.77ms] parts=1 unit=mm
- p: V=80 F=120 WT=ok NM=0 B=0 g=1 vol=34438.265 bbox=[-40.00,-20.00,-6.00]..[40.00,20.00,6.00] size=[80.00,40.00,12.00]
  tags: imported(120)
diff: +p (vol=34438.265)
```

To convert or thin out one mesh, you need no script:

```bash
curl -sS -o small.stl -w 'status %{http_code}\n' http://127.0.0.1:8080/v1/process -H 'Content-Type: application/json' -d "{
  \"asset_base64\": \"$MESH\",
  \"input_format\": \"glb\",
  \"output_format\": \"stl\",
  \"unit\": \"mm\",
  \"center_z0\": true,
  \"decimate\": 0.5
}"
sanguine inspect --unit mm small.stl | head -n 2
```

```text output
status 200
OK [1.11ms]
- small: V=40 F=80 WT=ok NM=0 B=0 g=1 vol=4327.436 bbox=[-20.00,-10.00,0.00]..[20.00,10.00,6.00] size=[40.00,20.00,6.00]
```

[The reference](../reference/apis.md#http-server) lists all fields.

## Put it on a network

- The server has no TLS, no login and no limit per user. Put a proxy such as Caddy or nginx in front of it.
- Requests need a `Content-Length` header. The server answers 501 to `Transfer-Encoding: chunked`. Set your proxy so that it sends the whole body.
- When all workers are busy, up to 8 requests for each worker wait. After that the server answers 503. Try again later, or start more workers.
- One request can use much memory and time. Give the service a memory limit, and set `--timeout` to what you can accept.
- Scripts read no files of the server. [Scripts from people you do not trust](../reference/cli.md#scripts-from-people-you-do-not-trust) has the rest.
