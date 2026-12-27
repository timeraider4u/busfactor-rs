# Commands and options

`busfactor-rs --help` and `busfactor-rs <command> --help` show the same
options as this page.

## Examples
```bash
# Clone a URL into a temporary directory and analyze its default branch
busfactor-rs analyze -o out/ https://github.com/pytest-dev/pytest.git
# Same depth and branch as the old tool's pytest baseline, weighted metric
busfactor-rs analyze -o out/ --depth 500 --ref origin/9.2.x \
    --metric weighted-distinct-changes https://github.com/pytest-dev/pytest.git
# A local repository, read in place, with the old tool's quirks corrected
busfactor-rs --mode fixed analyze -o out/ path/to/repo
# Open the result
xdg-open out/report.html
# Or explore it live in the browser: change mode, metric, X and Y, or open
# another history file, which the page sends to the server
busfactor-rs serve path/to/repo
busfactor-rs serve --history django.json.gz
# Or start empty and enter repositories in the page
busfactor-rs serve
```

## Commands
| Command | Reads | Writes |
| --- | --- | --- |
| `analyze <URL_OR_PATH> -o DIR` | a git repository | the old tool's JSON files and `report.html` in DIR |
| `compute --history FILE -o DIR` | a history file of `export --history` | the same as `analyze` |
| `compute --legacy-json FILE -o DIR` | Gitana's `repo_data.json` | the same as `analyze` |
| `report DIR [-o FILE]` | a directory of the old tool's JSON files, such as its own output | `report.html` (default: in DIR) |
| `export <URL_OR_PATH> --history FILE` | a git repository | its history file: every branch and tag, so it serves both modes; gzip-compressed JSON |
| `export <URL_OR_PATH> --legacy-json FILE` | a git repository | its history as Gitana's `repo_data.json` |
| `serve [<URL_OR_PATH>]` or `serve --history FILE` | a git repository (every branch and tag), a history file, or nothing | nothing: serves a page on `http://127.0.0.1:8730/` that shows the bus factor, recomputed by the server as the page's settings change, and reads further repositories and history files entered there; Ctrl+C or SIGTERM stops it ([details](#serve)) |
| `evaluate <URL_OR_PATH>` | a git repository | Markdown on stdout: what each [fixed-mode](./fixed-mode.md) correction changes |

The JSON files keep the old tool's names and format: `files.json`,
`dirs.json`, `exts.json`, `user_relevance.json`, `extension_relevance.json`,
`project_info.json` and `.references.json`.

## Options
| Option | Environment variable | Default | Meaning |
| --- | --- | --- | --- |
| `--mode legacy\|fixed` | `BUSFACTOR_MODE` | `legacy` | `legacy` gives the old tool's numbers exactly; `fixed` corrects its quirks and reads one ref ([fixed mode](./fixed-mode.md)). For `serve`, like `--metric`, `-x` and `-y`: the page's initial setting |
| `--metric M` | `BUSFACTOR_METRIC` | `last-change` | How changes turn into knowledge: `last-change`, `multiple-changes`, `distinct-changes` or `weighted-distinct-changes` |
| `-x, --primary X` | `BUSFACTOR_X` | 1/D | Share (0–1) an author needs to be a primary expert; D is the number of authors of the file, directory or extension |
| `-y, --secondary Y` | `BUSFACTOR_Y` | `0.5` | Share (0–1) of the primary experts' mean an author needs to be in the bus factor |
| `-o, --output DIR` | `BUSFACTOR_OUTPUT` | – | Output directory, created if missing |
| `<URL_OR_PATH>` | `BUSFACTOR_REPO` | – | `https://`, `ssh://` or `file://` URL to clone, or a local repository read in place |
| `--ref REF` | `BUSFACTOR_REF` | legacy: `origin/HEAD`'s target; fixed: `HEAD` | Ref to analyze. Legacy takes a remote-tracking branch (`origin/main`) or a tag, and reads all branches and tags as the old tool did. Fixed takes any revision. Cloning with `--ref origin/<branch>` fetches only that branch |
| `--depth N` | `BUSFACTOR_DEPTH` | full history | Clone only N commits per ref (URLs only) |
| `--clone-dir DIR` | `BUSFACTOR_CLONE_DIR` | a temporary directory | Keep the clone in this new directory |
| `--history FILE` | `BUSFACTOR_HISTORY` | – | `compute` and `serve`: the history file to read (gzip or plain JSON); `export`: the file to write |
| `--legacy-json FILE` | `BUSFACTOR_LEGACY_JSON` | – | `compute`: Gitana's file to read; `export`: the file to write |
| `--listen ADDRESS` | `BUSFACTOR_LISTEN` | `127.0.0.1` | `serve`: address to listen on; warns when it is not a loopback address. The container image sets `0.0.0.0` |
| `--port PORT` | `BUSFACTOR_PORT` | `8730` | `serve`: port to listen on; `0` picks a free one. The container image sets `8080` |
| `--no-open` | `BUSFACTOR_NO_OPEN` | off | `serve`: do not open the page in the default browser |
| `--clones DIR` | `BUSFACTOR_CLONES` | a temporary directory | `serve`: keep each URL's clone in a sub-folder of DIR and read it from there, also after a restart, until "Read again". `compose.yaml` sets `/clones` |
| `--examples N` | – | `3` | `evaluate`: changed results listed per step and level |
| `--env-file FILE` | `BUSFACTOR_ENV_FILE` | `./.env` if present | Read settings from this file |
| `-q, --quiet` | – | off | Print only errors (no progress) |

## `.env`
Settings can also go in a `.env` file of `BUSFACTOR_*` lines
([`.env.example`](../.env.example) lists them all). The command line wins over
the environment, the environment over `.env`:
```bash
# .env
BUSFACTOR_MODE=fixed
BUSFACTOR_METRIC=distinct-changes
BUSFACTOR_OUTPUT=out
```

## `serve`
### Who can use it
`serve` listens on `127.0.0.1` by default, under a plain URL without a
token. It answers only requests whose `Host` is `127.0.0.1` or `localhost`,
at any port (against DNS rebinding), and refuses requests that could change
something unless their `Origin` is `http://` and that same `Host`, so other
sites and pages on other localhost ports cannot post to it.

Other users of the same machine can still open the page, and since they can
send any origin, they can also make the server clone a URL with your git
credentials and SSH keys, or read any repository your account can read; the
[container image](./container.md) limits that to the folders you mount.
`--listen` takes another address and warns when it is not a loopback one:
then anyone who can reach the port can do the same.

### What it keeps
The server keeps every history it read in memory until it stops: a URL is
read again only on "Read again", a local repository when its branches, tags
or `HEAD` moved. URLs are cloned into a temporary directory, removed after
reading; with `--clones DIR`, each clone stays in a sub-folder of DIR, named
after the URL, ref and depth (such as
`github.com_pytest-dev_pytest@origin_9.2.x+depth500/pytest`), and a later
server reads it from there instead of cloning; "Read again" clones it anew.
