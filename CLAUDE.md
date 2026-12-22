# Very Ominous InDividual: notes for working in this repo

A monochrome 2D platformer where light burns you and darkness heals. Made for Godot Wild Jam #69
(May 2024; theme "Void", wildcards "Give Me a Minute": cooldown timers, and "Memory Lane": an
earlier part of the game near the end). The project has a Web export preset. Current goal: a small
full release (saves, settings, translations), not new areas; the queue is in
[ROADMAP.md](ROADMAP.md), the owner's open questions in
[QUESTIONS.md](QUESTIONS.md).

## How it plays

- Standing in light drains health (by how bright the player's spot is); in the dark it refills.
  Death returns you to the last checkpoint.
- Floor buttons, held by the player, a box or a spider, toggle lamps. Boxes can be grabbed and
  thrown at spiders.
- Double jump and dash are picked up on the way. Jump and dash have cooldowns; dash costs health.
- Four levers turn off the four lamps of the starting corridor, which opens the way left to the
  void: the ending.
- Finishing once starts New Game+ (one more jump and dash, an in-game timer toggle).
  New Game+ and the toggle are kept in `user://progress.json` until Settings > Erase progress
  (`stats.gd`); a run in progress is not.

## Where things are

- `stats.gd` (autoload `Stats`): run state, what is kept of it, and every global signal.
- `loading.gd` (autoload `Loading`): how a run starts without freezing a browser (N26). `prepare()`, from the menu: the shaders and the music
  behind the page's loading bar, the rest a little a frame. `start()`: the black into the run, which stands still until it is seen.
  **A shader new to the levels goes in `Scenes/shaders.tscn`,** or a browser freezes when it is first seen; loops in it: see `void.gdshader`.
- `prompts.gd` (autoload `Prompts`): the device used last (keyboard or pad) and the names of its
  buttons, read from the Input Map (`list(action)`). `WimiKeyLine` (`wimi_ui`) draws a sentence with them as keys;
  what shows one listens to `changed`.
- The bindings, keyboard and pad, are in the Input Map (`project.godot`). A stick counts as a d-pad
  (`player.gd`): never a fraction of the speed. Esc and Start are `pause`; the pad's Y and Back are free.
  In a browser Ctrl grabs nothing (`prompts.gd`): with W it would close the page.
- `settings.gd` (autoload `Settings`, on `wimi_settings`): music, effects and ambience volume and fullscreen, saved at
  once in `user://settings.cfg`. `Scenes/settings_rows.tscn` is its screen, in the main menu and the pause menu.
  A sound names its bus, `Music`, `Sfx` or `Ambience` (the winds, `Scenes/sfx_background.tscn`), never Master; 100% is the bus's level in
  `default_bus_layout.tres`: as loud as it can be with everything at once under full scale (`tests/mix_test.gd` adds it up). Master has a
  limiter for the rest, but in a browser only the winds go through it: a louder sound or bus has to pass that test, not lean on it.
  Its Erase progress (`canErase`, in the main menu only) calls `Stats.eraseProgress()`.
  In a browser, fullscreen waits for a key or a click.
- `languages.gd`: the 12 languages, which one a player starts in, and the font of each (Open Sans, and `Fonts/<code>.otf` for
  Chinese, Japanese and Korean, with only the letters the game uses). `settings.gd` keeps the choice; the list is
  `Scenes/language_rows.tscn`. No font borrows letters from the system: a browser has none.
- `Scenes/world.tscn` + `world.gd`: the game. The map is eight chunks (`world_1.tscn` to
  `world_8.tscn`), loaded and freed by `loadder.tscn` triggers at positions fixed in `world.gd`.
  `world_1` is the start hub and the ending.
  A checkpoint keeps its area and the areas loaded there: dying or returning loads those, frees the others
  and sets the camera to it (`backToCheckpoint()`), after whatever the triggers asked for in that tick.
- `Scenes/pause_menu.tscn` (in the world): pauses the tree, so everything in a run stops but the music.
  Also opened by losing the window or the pad in use. On `wimi_ui`'s menu stack: a new row is a button in
  `Rows`. What is pressed in it must not reach the game: `backFromPause()` in `player.gd`.
- `Scenes/player.gd`: movement, and `isLit` and `luminance`, told anew in every physics tick.
  `floor_block_on_wall` is off and `slipOffLedge()` drops the player past the pixel where areas are out of
  line: either one, undone, lets a wall hold the player up in the air (`tests/walls_test.gd`).
- `Scenes/light_meter.gd`: how bright a spot is, worked out from the lamps and what gives shade; nothing
  is drawn or read back. It finds them by group: `lamps` (the light in `light_bulb.tscn`), `shades`
  (`LightOccluder2D`s) and `walls` (the `TileMapLayer`s). Something new that shines or gives shade joins its group.
  The darkness (`AMBIENT`) and the player's brightness (`SKIN`) are constants there. `AMBIENT` goes with the
  world's DirectionalLight2D. `SKIN` is the game's rule for what burns, not how the player looks: leave it.
- `Scenes/tile_map.gd` (on `tile_map.tscn`): the shade the walls give, drawn as a few long lines instead of tile by tile (N28), so the tiles' own is
  off (`occlusion_enabled`; the meter still reads the tiles, and the editor shows no shade from walls). Each lamp on screen draws each occluder near one four times, in every frame: that,
  and `draw_polyline(..., true)` many times in one `_draw()` (each line is a buffer of its own: use `pen_strokes.gd`), is what slows a browser.
- `Scenes/figure.tscn` + `figure.gd` (in the player): the main character, a girl of long pale hair, animated
  (N22). It follows the player's state and says her pose (`POSES`); `figure_drawing.gd` draws her (her shapes,
  traced over `Art/Player.png`, and her springing hair); `pen_strokes.gd` puts every stroke in one draw call.
  Drawn unlit: as bright as the player's own `luminance`, white exactly while she burns. Physics ticks only.
  Added to what the player does? Give it a `Doing` and a pose there; `player.gd` knows nothing of her.
- `Art/figureGameOver.png` (ending, menus, icon) comes from `tools/player_art.gd` (its header has the command):
  run it after changing how she looks, then `--import`.
- `Scenes/stage.tscn` + `stage.gd` (in the world): the hand-drawn look (N18), one for all areas, so nothing of it
  stops at a border or changes when an area loads or goes. `land.gd` puts every area's tiles on one grid;
  `ink_walls.gd` draws the walls from it, once, and they stay when an area is freed. `backdrop.gdshader` is all that
  is behind the level, the liquid fog included, on a rectangle that follows the camera: nothing of the look is in
  front of the player. `fog_field.gd` is the fog's memory, a window around the camera worked out in the physics tick.
  Tunables: the exports of `stage.gd` and `ink_walls.gd`, the constants of `fog_field.gd`, the `tones` of the shader.
- `Scenes/look.tscn` + `look.gd` (in each area): its lamps and what is its own (how plain the trees, a watcher). The
  tile map's own tiles are invisible (its `modulate`; `Art/ink/tiles.png` is for the editor) but still collide and give shade. A new area needs one, and
  has to be in `world.tscn` when a run starts. A tile that isn't solid has to be named in `land.gd`.
- The pictures in `Art/ink/` come from `tools/ink_art.gd` (its header has the command), then `--import`.
- The objects (N18): `tools/objects_art.gd` draws their sheets into `Art/objects/` (a row is a state, a column a
  drawing), `drawn.gd` goes round them in physics ticks, `drawn.gdshader` says how bright they are in the dark and in
  the light. What can be used is white with a black outline; walls are black with white lines. An eye is open while its
  object is on: a lever not pulled, a platform that moves. Each scene's `Picture` only looks; z_index keeps them behind
  the player, boxes in front. `spider_look.gd` follows `spider.gd`, `spider_remains.gd` is a dead one, `button_threads.gd`
  the threads to what a button switched (drawn again only as they change), `void.gdshader` the void. `tests/objects_test.gd` covers them.
- `Scenes/hurt_fx.tscn` (in the player): all that shows on a hurt player, drawn in physics ticks from the player's signals
  and light; its numbers are at the top of the script. No lights in it. `tests/hurt_test.gd` covers it.
- The UI (N13): `Default.tres` is the look of every control (variations: `Heading`, `Quiet`, `Key`, `Notice`, `LitButton`; `HeadingLabel` and `MutedLabel` are `WimiMenuConfirm`'s).
  `Scenes/ink_*.gd` draw in chalk with the pictures of `Art/ui/`, made by `tools/ui_art.gd` (its header has the
  command, then `--import`): `ink_focus` the stroke under the row in use (first child of a menu; the mouse moves the
  focus too), `ink_slider`, `ink_switch`, `ink_gauge` (health), `ink_symbol` (jump, dash and the other symbols).
  `Scenes/ctrl_ui.tscn` is the bars, `Scenes/hud.tscn` the timer and the notices.
  `Scenes/menu_scene.tscn` is the scene behind the main menu, Settings, Controls, Credits and the ending; its `picture` is the character.
  Texts sit in containers with room for 40% more: `tests/screens_test.gd` checks it, on every screen.
- `Scenes/main_menu.tscn` is the main scene; `controls.gd` (root) is the Controls screen's script.
- `Scenes/licences.tscn` + `licences.gd` (from Credits, whose scene and script it takes over): the licence texts, whole and in English.
  Godot's come from the engine, the fonts' from `Fonts/OFL.txt`.
- `Scenes/debug_room.tscn`: a test room, not reachable from the menu.
- `config/version` in `project.godot`: when it goes up is in ROADMAP.md.
- The sounds (N23): `tools/sounds.gd` makes them all into `SFX/` (its header has the command, then `--import`), with their lengths and
  levels in its `SOUNDS`. What goes round (`burning.wav`, `drone.wav`) says so in its `.import`; `edit/loop_begin=2` avoids a tick in
  browsers. Nothing by others: a new sound is made there too. `tests/sounds_test.gd` covers them.
- **To change the music, put a track in `SoundTracks/` as `ominous.mp3`, `.ogg` or `.wav`,** then `--import`: `Scenes/music.gd` (`MUSIC`) picks
  the first there is, and loops it. Until then it is `drone.wav`, which can be deleted once there is a track. An `.mp3` leaves a short gap where
  it goes round; the other two don't. Its level: `volume_db` of `background/AudioStreamPlayer` in `world.tscn`. Name it in `CREDITS.md`.

## Texts

The English text is the key; the others are in `locale/<code>.po`. To add or change one:

1. Write it in English, through `tr()` in a script (a `text` in a scene goes by itself), and say where it shows in
   `tools/l10n_config.gd` (`WHERE`). A name that stays as it is takes a `# l10n-skip: why`.
2. `<godot> --headless --path . --log-file build/texts.log --script res://tools/texts.gd` puts it in `game.pot` and
   every `.po`; write the 11 translations there. (`-- --table=build/texts.md` writes them all in a table.)
3. `... --script res://tools/fonts.gd -- --from="J:/GitHub Repositories/MountainBall/assets/fonts"` writes the fonts again,
   then `--import`. A letter that is missing fails `tests/languages_test.gd`.
4. Run `--test=languages` and `--test=screens`: nothing may be cut off in any language, and a Chinese, Japanese or Korean
   text stays on one line. The tests speak English unless they say otherwise (`tests/pad_case.gd`).

## Running Godot

- Godot 4.8 (Steam build), not on PATH:
  `G:\SteamLibrary\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe`.
  From Git Bash, use `"/g/SteamLibrary/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe"`.
- **Run Godot from bash only**, with `--log-file <path under build/>` and a timeout.
- Opening or importing the project changes no file: if `git status` shows one after it, find out why.
- Never kill Godot processes you didn't start. Check visual work with a windowed screenshot.

## Tests

`tests/*_test.gd`, run by `wimi_test`. They cover playing on a controller (N1), crossing between
areas (N2), starting a run (N26), what is drawn and when (N28, `drawing_cost`), timing (N3), the pause menu (N4), the light (N7), the settings (N14), New Game+ kept (N15) and erased (N24), how loud it all is together (`mix`, N24),
the look and the liquid fog (N18), the sounds and the music (N23), the screens and bars (N13), the main character's animations (N22) and that a jump, a dash and a run stay as
long, hanging on walls and returning to a checkpoint (N19), the languages (N16), what the build ships (N12: a file nothing loads
goes in `exclude_filter`, in `export_presets.cfg`), and the game itself (N8): the levers and the way to the
void, floor buttons with one thing on them or two (N6), moving platforms, power-ups, spiders and
boxes, and a run from the menu to the ending and New Game+, without the platforming in between. While the
editor has the project open, run them on a copy: `WIMI_TEST_COPY=1` before the command (made in `build/`).

```
bash addons/wimi_test/run_tests.sh  # import + compile check + every suite
bash addons/wimi_test/run_tests.sh --test=<name>  # one suite
bash addons/wimi_test/run_tests.sh --test=res://tests  # only the game's own (about 1 min; all: 2-4 min)
```

`tests/pad_case.gd` is the base with the simulated pad and keys.
`tests/run_case.gd`, on top of it, is the base for a run in the real world: every frame is one tick, and it has
helpers to load areas, put the player somewhere, pull a lever, pick up a power-up and walk to the void. Wait
with its `soon()` (ticks), not `wait_until()` (this PC's clock).

After changing a lamp, what gives shade or `light_meter.gd`, check that the light that
burns is the light on screen, everywhere. It draws, so it needs a window (1 min; imported first).
`--area=4` does one area, `--out=<dir>` saves the pictures; `--profile` keeps it off the player's settings:

```
timeout 300 "<godot>" --path . --log-file build/light.log res://tests/light_picture.tscn -- --profile=light
```

## Release

Works on a copy in `build/release/`, uploads nothing. What is left for the owner is in `docs/release/`.

```
bash tools/release.sh          # both builds, checked, and their zips: build/release/<version>/
bash tools/release.sh --check  # the same with the tests inside, played from the menu to the ending (never to upload)
```

The two presets (Web, Windows Desktop) leave out the same files: change `exclude_filter` in both.

The page's cover (`docs/release/cover.png`; `docs/` is never imported nor shipped) and its screenshots (`docs/marketing/screenshots/`), made again after a
change of the look. The screenshots are played by a script: `SHOTS` in `tools/screenshots.gd`, and `--strip` shows each place tick by tick.
Both need a window for a few seconds:

```
timeout 120 "<godot>" --path . --resolution 64x64 --audio-driver Dummy --log-file build/cover.log --script res://tools/cover_art.gd -- --profile=cover
timeout 120 "<godot>" --path . --fixed-fps 60 --audio-driver Dummy --log-file build/screenshots.log res://tools/screenshots.tscn -- --profile=screenshots --out=res://docs/marketing/screenshots
```

All marketing is listed in `MARKETING.md`; what is published is never written over: its next version is a new file.

## Shared modules

`wimi_input` (device in use, button names), `wimi_ui` (the menus' stack, screens and rows),
`wimi_scene` (only its fade),
`wimi_settings` (the settings, saved through `wimi_storage`),
`wimi_audio` (the synthesizer of `tools/sounds.gd`, never shipped),
`wimi_l10n` (finds the texts and checks the translations, never shipped),
`wimi_release` (checks on the build, never shipped) and
`wimi_test`. They come from `J:\GitHub Repositories\wimi-components`:

```
bash ../wimi-components/tools/wimi.sh status .
bash ../wimi-components/tools/wimi.sh install . wimi_x
```

## Rules

- No Python. Use GDScript, bash, awk, sed or PowerShell.
- Nothing by third parties but Godot and the letters goes into the game (N23, the owner's decision). Every asset is listed in `CREDITS.md`;
  the in-game Credits screen carries the short version (change both together).
- Git: commit and push finished, tested work to `main` without asking; ask first for experimental
  changes.

<!-- wimi-dashboard:rules {"tasks":5} -->
## Project rules

Set by the owner on this project's Rules tab in the WIMI Dashboard, which
rewrites this block: change them there. Where they differ from the shared
rules in `~/.claude/CLAUDE.md` or a skill (the `roadmap` skill's one task at a
time, for one), these win.

- **Tasks at once:** up to 5, Claude agents and Codex tasks counted together.
  Run items side by side only when they don't touch the same systems, each in
  its own worktree or branch, and land them on `main` one at a time.
<!-- /wimi-dashboard:rules -->
