# Roadmap

What is planned for Very Ominous InDividual, roughly in order. This file is updated as items land.

## Done

- The Godot Wild Jam #69 game (May 2024), moved to Godot 4.4 (May 2025).

## Now

**The goal (your answer, 21 December 2026):** "Small full release": this game finished and released, with
saves, settings and translations, rather than new areas and mechanics.

What's waiting on you, then the work queue, ranked in tiers A to E.

Built items' notes are kept in [docs/roadmap-built.md](docs/roadmap-built.md), in this file's
order: each leaves a one-line stub here that links to them.

Size: **S** is up to a day, **M** a few days, **L** a week or more.

### Waiting on you
The questions for you are in [QUESTIONS.md](QUESTIONS.md). Answer there.

### Work queue (order approved 21 December 2026)
Work goes **top to bottom, up to two tasks at once** (your rule, 21 December 2026), each in its own
worktree and landed one at a time. Claude's agents and Codex's tasks count
together. An item that touches the same systems as one in flight, or builds on one, waits for it.
Fixes and improvements come first; new features come last.

**Claiming.** Before starting an item, add `(being built: <name>)` to its line under **Open
items**, commit and push. Skip items already marked.

**The version** (project.godot's `application/config/version`, added by N10) goes up with every
landing on main: a new feature raises the middle number and sets the last to 0; a fix or a small
change raises the last. Docs-only and test-only changes don't bump.

**Effort follows size.**
- **Small changes get a low-effort build** (S items, or a change kept to one or two systems):
  make the change, run the tests that cover it, update the item here, commit, and report.
- **Bigger items** (L, or ones that reach across many systems) are reviewed before they're
  reported.
- **A fresh agent for each item,** briefed with the item's text, the files and systems it
  touches, the items it must not do or make harder, these rules, and what to report.

#### Open items
The queue at a glance, in its order.

**Tier A**
- N6 (S) - a second thing on a button doesn't undo it (waiting on your answer in QUESTIONS.md)

- N19 (S) - no hanging on walls, and no returning to a checkpoint that isn't there (being built: Claude)

- N20 (S) - Return to checkpoint in every run, and only in the pause menu (after N19)

**Tier B**
- N8 (M) - automated tests
- N9 (S) - clearer effects when the player is getting hurt
- N10 (S) - the project moves to Godot 4.8
- N11 (S) - credits and licences in a file (built; the licences need you to open their pages)
- N12 (S) - leftover files out of the repo and the build (being built: Claude)

**Tier C**
- N13 (M) - a UI that is easier to use and looks better (after N1, N4)
- N14 (M) - volume and fullscreen settings that are kept (after N4)
- N18 (L) - the whole visuals reworked (after N19)

**Tier D**
- N15 (S) - New Game+ is still there after closing the game
- N16 (M) - the game in more than one language (after N13)

**Tier E**
- N17 (M) - a release build, checked and ready to upload (last, after everything above)

#### Added, by date

**Added 21 December 2026:** the first survey of the project (read through, then run on Godot 4.8
in a scratch copy), as N1 to N8, N10 to N12, N14 and N15. Your request of the same day from the
dashboard became N9 (the hurt effects) and N13 (the UI).

**Added 21 December 2026, from your answer on the goal:** N16 (translations) and N17 (the release
build). N15 (saving New Game+) is settled by it: yes.

**Your answers, 21 December 2026:** itch.io and paid (N17, N11); Return to checkpoint moves to the
pause menu (N4); the stick's full speed stays (N1); the jam logos go (N13); the languages follow
Steam's (N16).

**Added 21 December 2026, from the dashboard:** N18 (the visuals), in tier C with the UI it belongs
with. It needs your direction before it starts.

**Added 21 December 2026, from the Loose ends:** N19, two bugs found while building N2, in tier A.

**Your answers, 21 December 2026:** N3's timing stays; N20 comes from N4 (Return to checkpoint in every
run, and R no longer does it); N18 has its look, its style and who makes it.

#### A. Top priority: performance, bugs and broken controls

- N1. The whole game is playable on a controller. ✅ Built 21 December 2026
  ([notes](docs/roadmap-built.md#n1-the-whole-game-is-playable-on-a-controller)).

- N2. Walking between areas stops filling the log with physics errors. ✅ Built 21 December 2026
  ([notes](docs/roadmap-built.md#n2-walking-between-areas-stops-filling-the-log-with-physics-errors)).

- N3. The same cooldowns and light damage on every monitor. ✅ Built 21 December 2026
  ([notes](docs/roadmap-built.md#n3-the-same-cooldowns-and-light-damage-on-every-monitor)).

- N4. A pause menu, so a run can be left. ✅ Built 21 December 2026
  ([notes](docs/roadmap-built.md#n4-a-pause-menu-so-a-run-can-be-left)).

- N5. The final time is right. ✅ Built 21 December 2026
  ([notes](docs/roadmap-built.md#n5-the-final-time-is-right)).

- <a id="n6"></a>N6. **A second thing on a button doesn't undo it (S).** Added 21 December 2026, from
  the survey.
  - A floor button flips its lamps once for each body that arrives or leaves. The player, boxes
    and spiders all count, so two of them on one button switch the lamps back.
  - Count the bodies: pressed while at least one is on it. Check the puzzles still solve (see the
    question about this in QUESTIONS.md).
  - **Done when:** a button stays pressed until the last body leaves.

- N7. Light detection costs less per frame. ✅ Built 21 December 2026
  ([notes](docs/roadmap-built.md#n7-light-detection-costs-less-per-frame)).

- <a id="n19"></a>N19. **No hanging on walls, and no returning to a checkpoint that isn't there (S).** Added 21
  December 2026, from two Loose ends of N2.
  - Jumping while pushing against a wall can leave the player hanging in the air, even after letting go:
    seen in area 1 near (3846, 146).
  - Dying, or returning to a checkpoint, moves the player but loads no area and sets no camera limits. If
    the checkpoint's area was freed, the player may drop into nothing. Read in the code, not reproduced.
  - **Done when:** both are reproduced in a test, and fixed.

- <a id="n20"></a>N20. **Return to checkpoint in every run, and only in the pause menu (S).** Added 21
  December 2026, from your answers to N4: also in the first run, "Yes"; the R key, "only on the pause
  menu".
  - The row shows in every run. R does nothing, and its line leaves the Controls screen.
  - A second return within 15 s still puts the boxes back.
  - **Done when:** a player stuck in the first run gets back to the checkpoint with the menu.

#### B. Small improvements

- <a id="n8"></a>N8. **Automated tests (M).** Added 21 December 2026, from the survey.
  - There are none. Install `wimi_test`; cover loading every area, dying in light, the levers,
    buttons and the ending. The first item built installs the module, whichever it is.
  - **Done when:** one command runs the suites and fails on any script error.

- <a id="n9"></a>N9. **Clearer effects when the player is getting hurt (S).** Added 21 December 2026,
  from the dashboard: "Make the game's UI easier to use and more visually appealing, also add
  clearer VFX for the player when they are getting hurt" (the UI half is N13).
  - Today light damage shows only as the health bar shrinking and a fire sound; a spider hit is a
    sound and a knockback. The sprite doesn't react.
  - Burning (a tint or flash, smoke or embers) and a hit (a flash, a short shake) read at a glance
    on the near-black art.
  - **Done when:** with the sound off, you can tell you're being hurt without looking at the bar.

- <a id="n10"></a>N10. **The project moves to Godot 4.8 (S).** Added 21 December 2026, from the survey.
  - It imports and runs on 4.8 with no errors at startup. 4.8 rewrites the `.import` files:
    commit that alone, and set the engine feature and `config/version`.
  - Move the deprecated `TileMap` in `tile_map.tscn` to `TileMapLayer`.
    (`light_meter.gd` names the type too, since N7).
  - **Done when:** opening the project changes no file, and every area looks as before.

- <a id="n11"></a>N11. **Credits and licences in a file (S).** Added 21 December 2026, from the survey.
  - The Credits screen names the authors (OpenGameArt sounds, Kenney's and Redshrike's art,
    Tsorthan Grove's song), with no licence or link. There is no `CREDITS.md`.
  - It credits a jump sound, but jumping plays none.
  - The release is paid (your answer to N17, 21 December 2026): check that each licence allows selling
    the game, and name any asset that has to be replaced.
  - **Done when:** every asset has its source and licence in `CREDITS.md`, and the screen matches.
  - 🔶 **Partly built (22 December 2026).** `CREDITS.md` lists every asset with its source, licence and
    what the licence asks for. The Credits screen shows each licence, and Godot's, which was missing.
    - The jump sound stays credited: it is probably the dash sound.
    - **Not verified:** OpenGameArt, Kenney and the Blender Foundation refuse automated reading, so the
      licences come from search results describing the pages: CC0 or CC BY 3.0, both of which allow a
      paid game. **The music (Endless Void) has no known licence yet.** The questions are in
      QUESTIONS.md.
    - **Tests:** the screens suite passes. Built by an Opus agent at medium effort.

- <a id="n12"></a>N12. **Leftover files out of the repo and the build (S).** Added 21 December 2026,
  from the survey.
  - Editor leftovers (`Scenes/*.tmp`), sounds kept in two or three formats, unused files
    (`fall.wav`, `sfx.gd`, `sfxHandler.gd`), and `.psd` sources exported with "all resources".
  - **Done when:** the build holds only what the game loads; the sources stay in the repo.

#### C. Bigger improvements

- <a id="n13"></a>N13. **A UI that is easier to use and looks better (M).** Added 21 December 2026,
  from the dashboard: "Make the game's UI easier to use and more visually appealing, also add
  clearer VFX for the player when they are getting hurt" (the effects are N9).
  - **Your answer (21 December 2026):** the Godot Wild Jam logo and theme cards on the main menu: "they go".
  - What the screenshots show: the title is barely readable on black; the menu buttons are placed
    by a fixed offset; the health and cooldown bars are thin white lines with no label; Credits and
    the ending screen are crowded or off balance; default Godot buttons throughout.
  - One look for all screens, readable bars, controller focus, text through `tr()`. `wimi_ui`,
    `wimi_scene` (fades) and `wimi_input` (prompts).
  - **Done when:** you've looked at each screen and accepted it.

- <a id="n14"></a>N14. **Volume and fullscreen settings that are kept (M).** Added 21 December 2026,
  from the survey.
  - There are no settings, and the game sets the Master volume to -15 dB every time the song
    loops. `wimi_settings`.
  - **Done when:** music and effects volume and fullscreen survive a restart.

- <a id="n18"></a>N18. **The whole visuals reworked (L).** Added 21 December 2026, from the dashboard:
  "Rework the whole visuals".
  - What is there now: Kenney's tiles in near-black greys, a hand-drawn player with no animation, three
    spider frames, flat grey light cones, a plain dark background, and large areas that read as one
    black mass.
  - **Your answers (21 December 2026):**
    - The look: "Keep the color scheme, make the vibe of the game very eeary and mysterious, with a lot of
      fog and a kind of "liquid fog" that retracts when the player moves through the stage".
    - The style: "Something with the hand drawn vibe of the main character".
    - Who makes it: "Just like Winged Worlds, generate it".
  - In phases, the first shown to you before the rest: the look and the liquid fog tried in area 1; then
    the tiles and backgrounds everywhere; the player, spiders and objects; the lights.
  - The light must stay readable: what burns is what looks lit. The player's brightness and the darkness
    are constants in `light_meter.gd` (N7), and `tests/light_picture.tscn` checks them.
  - The UI (N13) and the hurt effects (N9) should share the look.
  - **Done when:** you've seen every area in the new look and accepted it.

#### D. New features (last)

- <a id="n15"></a>N15. **New Game+ is still there after closing the game (S).** Added 21 December 2026,
  from the survey.
  - Nothing is saved, so New Game+ and the timer toggle are lost on quit. `wimi_storage`.
  - **Your answer (21 December 2026):** "Small full release", which was offered as one with saves.
  - **Done when:** New Game+ and the timer toggle survive a restart.

- <a id="n16"></a>N16. **The game in more than one language (M).** Added 21 December 2026, from your answer on
  the goal ("Small full release").
  - **Your answer (21 December 2026):** which languages: "the most important ones based on steam". Take
    them from Steam's own language figures when the item starts, and check the font has their letters.
  - N13 already puts the text through `tr()`.
  - **Done when:** every text shows in each language you pick, chosen in the settings (N14).

#### E. Lower priority for now

- <a id="n17"></a>N17. **A release build, checked and ready to upload (M).** Added 21 December 2026, from your
  answer on the goal ("Small full release"). Last in the queue because it needs the rest.
  - **Your answers (21 December 2026):** where: "itch". Free or paid: "paid".
  - The only export preset is Web, never tried since the move to 4.8, and it writes outside the
    repo. Add a downloadable Windows build; check the pack with `wimi_release`.
  - Every asset's licence must allow a paid release (N11 comes first).
  - Store pages, prices and uploads are yours: this item leaves a checklist and drafts.
  - **Done when:** each build runs from the menu to the ending.

### Loose ends
Bugs and gaps found while building something else, not fixed on the way.
- The movement row on the Controls screen says WASD on every keyboard layout (from N1).
- `tests/` and the modules' own tests would ship in the Web build, which exports everything (from N1;
  for N12 or N17).

- A spider hit or a dash takes health without telling the bar, which catches up a moment later (from
  N3).

- `LightWithShadow` in `light_bulb.tscn` is hidden, so it lights nothing, though it looks meant to
  cast the player's shadow (from N7; for N18).

## Later
Ideas outside the queue, not to be started until you say so.
