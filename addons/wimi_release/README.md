# wimi_release

Release checks for exported builds.

## WimiPackReader (static)

Reads the directory of a Godot pack: an exported `.pck`, or the pack
embedded at the end of an exported `.exe`. Pack formats 2 to 4 are
supported (Godot 4.8 writes format 4).

| Call | Returns |
|---|---|
| `read(path)` | `{files: [{path, offset, size, encrypted}]}`, or `{error}` |
| `paths(path)` | Every path in the pack |
| `find(path, patterns)` | The paths matching any wildcard pattern |
| `bytes_of(path, entry)` | One file's bytes |

Paths read as `res://...` whatever wrote the pack: Godot 4.4 and later store
them without `res://`, and the reader puts it back. So `--show` below takes
the `res://` path (`res://.godot/extension_list.cfg`), and a script reading
the CLI's lines matches `res://addons/...`, not `addons/...`.

## pack_files.gd (CLI)

```
godot --headless --path . --script res://addons/wimi_release/pack_files.gd -- build/game.pck
godot --headless --path . --script res://addons/wimi_release/pack_files.gd -- build/server.pck --forbid "*godotsteam*" "*/tests/*"
godot --headless --path . --script res://addons/wimi_release/pack_files.gd -- build/game.exe --show res://project.binary
```

`--forbid` exits 3 and lists the offenders when any path matches. Use it as
an export gate:

- the dedicated server ships no Steam plugin;
- no tests, tools or third-party sources end up in the build.

## WimiExportPaths (static)

Finds what an export ships that loads from a folder the same export leaves
out. A script that preloads `res://tools/...`, or a scene whose
`ext_resource` points into `res://tests/...`, works in the editor and
fails in the exported game once the preset's `exclude_filter` drops that
folder.

| Call | Returns |
|---|---|
| `excluded_folders(presets_path)` | Each preset's name -> the folders its `exclude_filter` leaves out whole (`tools/*` -> `tools`) |
| `problems(root, presets_path)` | Each preset's name -> `"res://<file>: <what loads>"` lines, empty when it ships none. `{}` without an `export_presets.cfg` |
| `hard_loads(path, folder)` | The text that, in a file of that kind, loads from `folder` |
| `sources(root)` | The files `problems` reads, as `res://` paths |
| `test_code_shipped(root, presets_path, own)` | Each preset's name -> the test code it ships (`res://` paths), empty when it ships none. `{}` without an `export_presets.cfg` |
| `test_code_folders(root, own)` | The folders of test code: those of `own` that exist (default `["tests"]`, the game's own), `addons/wimi_test` whole, each `addons/wimi_*/tests` and `demo` |
| `files_under(folders, root)` | Every file under those folders, of any kind, as `res://` paths (dot folders skipped) |
| `exclude_patterns(presets_path)` | Each preset's name -> its `exclude_filter`'s patterns |
| `kept(files, patterns)`, `leaves_out(path, patterns)` | What an `exclude_filter` of `patterns` ships of `files`; whether it leaves `path` out |

Only loads that happen as the file itself loads count: a script's `preload`,
a scene's or resource's `ext_resource`, a shader's `#include`. A path a script
only names, to `load()` later, may be guarded (a server skipping sounds),
so it isn't counted. Folders starting with `.` and folders holding a
`.gdignore` (build output, scratch copies) are skipped, as Godot never
exports them. Filters match in any case, as Godot's do (`Tools/*` leaves out
`tools/`).

In a game's own tests:

```gdscript
func test_exports_load_nothing_they_leave_out() -> void:
    var problems := WimiExportPaths.problems()
    for preset: String in problems:
        check((problems[preset] as PackedStringArray).is_empty(), "%s: %s" % [preset, problems[preset]])

func test_exports_ship_no_test_code() -> void:
    var shipped := WimiExportPaths.test_code_shipped()
    for preset: String in shipped:
        check((shipped[preset] as PackedStringArray).is_empty(), "%s ships %s" % [preset, shipped[preset]])
```

Every `wimi.sh install` brings `wimi_test` and the module's own `tests/` (and
often a `demo/`) into the game. Leave them out of every preset with

```
tests/*, addons/wimi_test/*, addons/wimi_*/tests/*, addons/wimi_*/demo/*
```

in its `exclude_filter`. Filters are matched as Godot's export matches them:
against the path with and without `res://`, in any case, a `*` crossing
folders (so `tests/*` leaves out `res://tests/` but not
`res://addons/wimi_x/tests/`).

`wimi_release` itself is a build tool: a game that doesn't read packs at run
time leaves it out of its exports too (`addons/wimi_release/*`).

## export_paths.gd (CLI)

```
godot --headless --path . --script res://addons/wimi_release/export_paths.gd
```

Prints `EXPORT ok <preset>` or `EXPORT FAIL <preset>` with the offending
loads, and exits 3 when any preset ships one.

Origin: UnsTRUCK `tools/pack_files.gd` (pack reader); UnsTRUCK
`tests/export_paths_test.gd` (export paths, and the test code left out of exports).
