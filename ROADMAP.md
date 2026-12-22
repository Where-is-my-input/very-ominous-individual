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
- N6 (S) - a second thing on a button doesn't undo it (being built: Claude)
- N26 (S) - starting a run in the browser doesn't freeze (after N23)

**Tier B**
- N11 (S) - credits and licences in a file (built; what is left goes with N23)
- N23 (M) - our own sounds, and nothing by third parties (being built: Claude)
- N24 (M) - settings: louder, a volume for the ambience, Erase progress (after N23)
- N25 (S) - the main character in pure grey (being built: Claude)

**Tier C**
- N13 (M) - a UI that is easier to use and looks better (built; waiting for you to look at each screen)
- N18 (L) - the whole visuals reworked (all built; waiting for you to see every area and accept it)

**Tier D**

**Tier E**

- N27 (S) - version 1.0.0, ready for its itch.io page (last)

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

**Added 22 December 2026, found by N8's tests:** N21, in tier A.

**Added 22 December 2026, from the dashboard:** N22 (the main character), beside N18 in tier C.

**Your answers, 22 December 2026:** the main character goes in (N22); a lamp stays off until both things have left
its button (N6); every sound is made again and third-party content goes (N23, in tier B, from N11).

**Added 22 December 2026, from your answers:** N24 (settings: louder, ambience, Erase progress) and N25 (the character in
pure grey) in tier B; N26 (the freeze in the browser, from the Loose ends) in tier A, as the browser game is what
goes on itch.io; N27 (1.0.0 and its page) last.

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
  - **Your answer (22 December 2026):** should the lamp stay off until both have left? "Stay off".
  - **Done when:** a button stays pressed until the last body leaves.

- N7. Light detection costs less per frame. ✅ Built 21 December 2026
  ([notes](docs/roadmap-built.md#n7-light-detection-costs-less-per-frame)).

- N19. No hanging on walls, and no returning to a checkpoint that isn't there. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n19-no-hanging-on-walls-and-no-returning-to-a-checkpoint-that-isnt-there)).

- N20. Return to checkpoint in every run, and only in the pause menu. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n20-return-to-checkpoint-in-every-run-and-only-in-the-pause-menu)).

- N21. A new run starts with the corridor lit. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n21-a-new-run-starts-with-the-corridor-lit)).

- <a id="n26"></a>N26. **Starting a run in the browser doesn't freeze (S).** Added 22 December 2026, from the Loose ends:
  the browser game is what goes on itch.io (N27).
  - The first Start Game freezes the page for 1 to 1.5 s, partly while Godot unpacks the music (from N17).
  - **Done when:** measured in a browser, no freeze a player would notice: at most a short one hidden behind a fade.

#### B. Small improvements

- N8. Automated tests. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n8-automated-tests)).

- N9. Clearer effects when the player is getting hurt. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n9-clearer-effects-when-the-player-is-getting-hurt)).

- N10. The project moves to Godot 4.8. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n10-the-project-moves-to-godot-48)).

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

- <a id="n23"></a>N23. **Our own sounds, and nothing by third parties (M).** Added 22 December 2026, from your
  answers to N11: "Just recreate every sound and remove third party content" and, on the music, "Prompt a new
  song to suno".
  - Every sound is made again by a script (`wimi_audio`): the button's click, the winds, the lever, the burning,
    the spider, the bite and the dash.
  - The music: a prompt for Suno waits for you in QUESTIONS.md. Until your track is in, a quiet drone made by
    the same script plays, so Endless Void can go now.
  - Kenney's tiles, the old sprites, the jam's pictures and every sound that isn't ours leave the repo. The
    spider, drawn after Redshrike's, gets a design of its own.
  - What stays: Godot and the letters (Open Sans, Noto Sans CJK), whose licences allow a paid game. Your own
    drawings stay too.
  - The Credits and Licences screens, `CREDITS.md` and the release's page say the same.
  - **Done when:** the build has nothing by third parties but the engine and the letters, and the sounds fit.

- N12. Leftover files out of the repo and the build. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n12-leftover-files-out-of-the-repo-and-the-build)).

- <a id="n24"></a>N24. **Settings: a louder game, its own volume for the ambience, and Erase progress (M).** Added
  22 December 2026, from your answers to N14 and N15.
  - "make it louder": 100% is louder than today, without distorting when everything sounds at once.
  - "add ambient sound settings": an Ambience row beside Music and Effects; the winds follow it.
  - "yes, add the erase progress option": a row that forgets New Game+ and what came with it, after asking once
    more. Settings and language stay.
  - All 12 languages, and playable on a controller.
  - **Done when:** the three work and are kept after closing the game.

- <a id="n25"></a>N25. **The main character in pure grey (S).** Added 22 December 2026, from your answer to N22: "pure grey".
  - Her skin is slightly warm and her eye pale blue. Both become greys as bright as they are now, in the game, the
    menus, the ending and the icon.
  - **Done when:** no pixel of her has a colour, and what burns is unchanged.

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
  - 🔶 **Built (22 December 2026), waiting for you to look at each screen.** Every screen and bar is in the
    game's pen strokes.
    - **Menus:** one scene behind them all (the lamp, the trees, the fog); a white brush stroke marks the row
      in use. Your title lettering is unchanged, and can be read now. The jam's logo and cards are gone; the
      Credits still name the jam. Credits is the last row.
    - **In play:** a heart and a bar for health, in the top left corner; the heart breaks when health is low.
      The winged eye and the comet fill up as jump and dash come back.
    - **Notices and Controls** draw the keys, or the pad's buttons, of the device in use.
    - Back leaves the ending too. The In Game Timer row no longer vanishes when it is on.
    - **Tests:** all 161 of the game's pass, and the modules' 410. Every screen fits from 640x360 to
      1920x1080, and with texts 40% longer. Built by an Opus agent at high effort.
    - **Not verified:** a real pad, a browser, a phone or a weaker PC.

- N14. Volume and fullscreen settings that are kept. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n14-volume-and-fullscreen-settings-that-are-kept)).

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
  - 🔶 **First phase built (22 December 2026).** Area 1 in pen
    strokes: walls, lamps, bare trees and watchers behind, and a liquid fog that parts around the player,
    piles up when they run or land, and flows back.
    - Drawn by `tools/ink_art.gd`. The levels' shapes, the shadows and what burns are unchanged.
    - Frame times: about the same as before on this PC and in Chrome.
    - All 131 tests pass with `main` merged in; the light that burns is still the light on screen.
    - Still in the old style: boxes, spiders, buttons, the player. Area 2 still starts with the old tiles.
    - **Your answer (22 December 2026):** is this the look for the whole game? "Yes, use it". So the
      watchers, the amount of fog, its outline and the brighter step where burning starts stay as shown.
  - 🔶 **Second phase built (22 December 2026).** The look is in all eight areas, with no seam between them.
    - One drawing for the whole world (`stage.tscn`): the walls, the trees behind and the fog go on across
      borders, whatever loads or goes. An area brings only its lamps, and loads faster.
    - Four more watchers stand in areas 2, 6, 7 and 8, and fade away when you come near. High places
      have trees of their own.
    - A lamp in area 8 was drawn upside down; its light is as it was.
    - **The numbers:** 0 to 2 ms more a frame on this PC. In Chrome about as before; the slowest frames,
      with several areas loaded, 25 to 32 ms (20 to 30 before).
    - **Tests:** all 144 pass, and the light that burns is still the light on screen, in every area.
      Built by an Opus agent at high effort.
    - **Not verified:** a run on foot, a weaker PC, how it looks in a browser (only timed there).
  - 🔶 **Third phase built (22 December 2026).** Every object is redrawn in pen strokes: white, where the walls
    are black, so what can be used shows in the dark.
    - **Spiders:** the same striped creature, now walking, bristling as it runs at you, biting and dying.
    - **Levers and platforms** have an eye: open while the lever waits or the platform moves, shut after.
      Levers no longer hide the player.
    - **Buttons** draw a thread to each lamp and platform they switch, for half a second.
    - **Power-ups:** a winged eye (double jump) and a comet (dash).
    - **The void:** a ring of hair whose eyes open and follow you. You can walk into it now, without jumping.
    - The hidden second light in each lamp (`LightWithShadow`) is gone: it lit nothing.
    - **The numbers:** no change in frame time on this PC; area 6 takes about 1 ms more of the graphics
      card, for a reason not found.
    - **Tests:** all 153 pass, 165 with the main character (N22), and the light that burns is still the
      light on screen. Built by an Opus agent at high effort.
    - **Not verified:** a run by hand, a browser, a weaker PC, the void with the corridor lit.

- N22. The main character redrawn and animated. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n22-the-main-character-redrawn-and-animated)).

#### D. New features (last)

- N15. New Game+ is still there after closing the game. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n15-new-game-is-still-there-after-closing-the-game)).

- N16. The game in more than one language. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n16-the-game-in-more-than-one-language)).

#### E. Lower priority for now

- N17. A release build, checked and ready to upload. ✅ Built 22 December 2026
  ([notes](docs/roadmap-built.md#n17-a-release-build-checked-and-ready-to-upload)).

- <a id="n27"></a>N27. **Version 1.0.0, ready for its itch.io page (S).** Added 22 December 2026, from your answers to N17.
  - "fine, a browser game": the page is a free browser game, which can take donations. The checklist and the page's
    draft are written for that.
  - "Wrong because we'll also generate sound": the AI answer becomes yes for sound too.
  - A cover of 630x500 in the game's style ("yes"), and new screenshots.
  - The version becomes 1.0.0 ("yes"), and the builds are made and checked, the browser one played.
  - **Done when:** all you have to do is upload it and fill in the page.

### Loose ends
Bugs and gaps found while building something else, not fixed on the way.
- None.

## Later
Ideas outside the queue, not to be started until you say so.
