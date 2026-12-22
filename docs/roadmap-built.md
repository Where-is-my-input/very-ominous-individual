# Roadmap: built items

The finished items of [ROADMAP.md](../ROADMAP.md), each word for word as it stood, in the
roadmap's order. In the roadmap each leaves a one-line stub that links here. The questions still
open in these notes are gathered in [QUESTIONS.md](../QUESTIONS.md).

## A. Top priority: performance, bugs and broken controls

### N1. The whole game is playable on a controller

- N1. **The whole game is playable on a controller (M).** Added 21 December 2026, from
  the survey.
  - `left`, `right`, `jump`, `dash`, `grab` and `respawn` have no controller binding at all.
  - Controls, Credits and the ending screen focus no button, so a controller can't leave them
    (checked: d-pad and A do nothing there).
  - Prompts and the Controls screen name only keys.
  - `wimi_input` for the device in use and its prompts.
  - **Done when:** a run from the menu to the ending, and back to the menu, needs no keyboard.
  - ✅ **Built (21 December 2026).** Every action, menu and screen answers to a controller, and the
    prompts name the buttons of the device used last, changing live.
    - **The buttons:** left stick or d-pad moves, A jumps, X or RB dashes, B or RT grabs, Y or Back
      returns to the checkpoint (New Game+). In menus A accepts and B goes back. Start is kept for
      the pause menu (N4). The keyboard keys are unchanged.
    - The stick counts as a d-pad: always full speed. Dropping through a platform takes a push
      that is more down than sideways, once per push.
    - **Tests:** four suites (bindings, screens, player, prompts), 24 tests, all passing. Built by
      an Opus agent at high effort, with `wimi_input` 1.2.0 and `wimi_test` 1.9.0 installed.
    - **Not verified:** a real controller (only simulated presses), a full run on one, the Web build.
    - **Try by hand:** a run from the menu to the ending on a pad; walk with the stick held a
      little low over one-way platforms; carry a box with RT.
    - **For you to decide:** Y returns to the checkpoint in one press, next to jump and dash; the
      stick has no slow walk; the ending's button waits 1 second before a press can leave the
      screen.

### N2. Walking between areas stops filling the log with physics errors

- N2. **Walking between areas stops filling the log with physics errors (S).** Added 21
  December 2026, from the survey.
  - The chunk triggers add areas during a physics callback: "Can't change this state while
    flushing queries", 90 errors in three loads. The ending changes scene the same way ("Removing
    a CollisionObject node during a physics callback").
  - Defer both.
  - **Done when:** crossing every trigger and reaching the ending logs no error.
  - ✅ **Built (21 December 2026).** Crossing between areas and reaching the ending logs no error.
    Areas load, free and set the camera once the physics step is over, in the order asked, and the
    ending counts New Game+ once.
    - **The numbers:** walking from area 1 to 2 and back, then into the void: 100 errors before, 0
      now. The new suite: 933 errors on the old code, 0 now.
    - **Tests:** `chunks_test.gd`, 9 tests over all 40 loading triggers, 20 camera triggers and the
      void. All 33 of the game's tests pass. Built by an Opus agent at medium effort; no new module.
    - **Not verified:** a full run on foot, the Web build.
    - **Try by hand:** cross between areas back and forth; nothing should look different.

### N3. The same cooldowns and light damage on every monitor

- N3. **The same cooldowns and light damage on every monitor (M).** Added 21 December
  2026, from the survey.
  - Jump cooldown (35), dash cooldown (100), light damage and healing all count rendered frames.
    A full health bar under one lamp lasted 123 frames: about 2 s at 60 Hz, 0.85 s at 144 Hz.
  - Move them to seconds or the physics tick, keeping the 60 Hz feel.
  - **Done when:** the numbers are the same at 30, 60 and 144 frames a second.
  - ✅ **Built (21 December 2026).** Cooldowns, the dash, light damage and healing take the same time
    on every monitor: what a 60 Hz player has always had.
    - **The numbers:** 0.58 s between jumps, 1.67 s between dashes, 1.67 s to die in the brightest
      light or to heal. Under the first lamp, with real light: 4.18 s at 30 fps, 2.08 at 60 and
      about 0.93 at 144 before; 2.07 to 2.10 s at all three now. One long frame costs at most 8
      health.
    - Dying refills the health bar and stops the fire sound at once.
    - **Tests:** the same checks at a simulated 30, 60 and 144 fps, and one 1.5 s frame. All 58 of
      the game's tests pass. A test from N1 that failed now and then is fixed. Built by an Opus
      agent at high effort; no new module.
    - **Not verified:** a real 144 Hz monitor, the Web build.
    - **Try by hand:** stand in a light, dash and double jump on your usual monitor.
    - **For you to decide:** on a fast monitor the light is now gentler and the cooldowns longer
      than they were there. The rates are at the top of `player.gd`.
    - **Your answer (21 December 2026):** "Fine."

### N4. A pause menu, so a run can be left

- N4. **A pause menu, so a run can be left (S).** Added 21 December 2026, from the
  survey.
  - Nothing answers Esc or Start during a run: the only way out is closing the window. Returning
    to a checkpoint exists only in New Game+, so a player stuck in the first run has no way back.
  - Pause with Continue, Return to checkpoint and Main Menu, on keyboard and pad.
  - **Your answer to N1 (21 December 2026):** Y returning to the checkpoint: "move it to the pause menu".
  - **Done when:** a run can be paused, resumed and left from either.
  - ✅ **Built (21 December 2026).** Esc or Start pauses a run: Continue, Return to checkpoint (New
    Game+) and Main Menu, by keyboard, pad or mouse. Everything stops but the music, the run's timer
    included.
    - What is pressed in the menu doesn't reach the game: no jump, dash or grab on closing it. A box
      let go of in the menu falls.
    - The pad's Y and Back no longer return to the checkpoint. R still does, in New Game+.
    - The menu also opens when the window loses focus or the pad in use disconnects. The Controls
      screen has a Pause row.
    - Returning to a checkpoint, or dying, no longer burns you with the light of the place you left.
    - **Tests:** `pause_test.gd`, 12 tests; the bindings, screens and prompts suites follow the new
      buttons. All 70 of the game's tests pass. Built by an Opus agent at medium effort on `wimi_ui`
      1.12.0, now installed.
    - **Not verified:** a real pad being unplugged, really switching windows, the Web build (in a
      browser's fullscreen, Esc probably also leaves fullscreen).
    - **Try by hand:** pause in mid-air, in a light and holding a box; leave for the menu and start
      again.
    - **For you to decide:** whether the checkpoint row also shows in the first run; whether R stays.
    - **Your answers (21 December 2026):** the row in the first run: "Yes"; R: "only on the pause menu" (N20).

### N5. The final time is right

- N5. **The final time is right (S).** Added 21 December 2026, from the survey.
  - Hours are computed as `time / 60 / 60 / 60`, so an hour shows as 00.
  - Hundredths are printed with three digits, so 0.84 s reads as `.084`.
  - `wimi_debug`'s timer may replace the game's own.
  - **Done when:** 3725.84 s reads `01:02:05.840`.
  - ✅ **Built (21 December 2026).** The ending and the in-game timer show the right hours and
    thousandths of a second: 3725.84 s reads `01:02:05.840`.
    - The fix is two lines in `stats.gd`, so `wimi_debug`'s timer wasn't needed.
    - **Tests:** `final_time_test.gd`, six times on both screens. All 72 of the game's tests pass.
      Built by Claude (Opus).
    - **Try by hand:** finish a run and read the time.

### N7. Light detection costs less per frame

- N7. **Light detection costs less per frame (M).** Added 21 December 2026, from the
  survey.
  - The player renders the world a second time into a SubViewport, reads it back from the GPU and
    resizes it to one pixel, every frame. This is usually expensive, more so on the Web build.
    The cost is not measured yet.
  - Measure first; then read a small region, or work out the light from the lamps themselves,
    keeping shadows from walls and boxes.
  - **Done when:** the before and after frame times are in the notes, and the same spots burn.
  - ✅ **Built (21 December 2026).** The light that burns is worked out from the lamps and what gives
    shade, once per physics tick. The player no longer draws the world a second time.
    - **The numbers:** a frame with every lamp of the area on, before and now, against no light
      reading at all. Desktop (RTX 4070), area 1: 6.5 ms, now 4.3 (4.2 without). Area 4: 2.7, now
      1.5 (1.6). Area 6: 3.6, now 2.1 (2.5). In Chrome: 22.8, now 14.6 (14.2); 10.6, now 6.0 (5.7);
      12.8, now 8.8 (8.8). Medians on a shared PC, so the last decimals are noise.
    - **The same spots burn:** compared every 6 px in all 8 areas, 0.07% of 615,572 spots differ,
      all within 3 px of a shadow's edge.
    - The Loose end from N2 is gone too: off camera, the old reading froze, so a dark spot could go on
      burning.
    - The small dot at the player's feet is gone: it was the old reading's picture. Something drawn
      over the player no longer changes how much the light burns.
    - **Tests:** `light_test.gd`; all 79 of the game's tests pass. `tests/light_picture.tscn` compares
      the burning light with the one on screen, in a window. Built by an Opus agent at high effort.
    - **Not verified:** a full run on foot, weaker graphics cards, browsers other than Chrome.
    - **Try by hand:** stand at the edge of a light, behind a box and under a moving platform.

### N19. No hanging on walls, and no returning to a checkpoint that isn't there

- N19. **No hanging on walls, and no returning to a checkpoint that isn't there (S).** Added 21
  December 2026, from two Loose ends of N2.
  - Jumping while pushing against a wall can leave the player hanging in the air, even after letting go:
    seen in area 1 near (3846, 146).
  - Dying, or returning to a checkpoint, moves the player but loads no area and sets no camera limits. If
    the checkpoint's area was freed, the player may drop into nothing. Read in the code, not reproduced.
  - **Done when:** both are reproduced in a test, and fixed.
  - ✅ **Built (22 December 2026).** A wall no longer holds the player up, and the checkpoint's area is
    always there on coming back.
    - **The hang had two causes.** Pushing against a wall as the floor under you went (a platform, or a
      dash into a gap) counted the wall as a floor: you sank slowly with every jump back. And in the
      shaft between areas 1 and 6, one stands a pixel out of line, enough to stand on.
    - The sighting at (3846, 146) was a false alarm: the tool that saw it looked at the same moment of
      each jump.
    - **Coming back to a freed area** dropped the player for ever, never dying. A checkpoint now remembers
      its area and the areas loaded around it, and coming back restores them and the camera.
    - What you'll notice: areas entered since the checkpoint start over (boxes, buttons, spiders; levers
      and power-ups are kept), and a fall, knockback or dash no longer goes on after coming back.
      Clinging to a wall gives no jumps back.
    - **The numbers:** 1,817 wall faces in all 8 areas tried in 51,554 runs: nobody stays in the air.
    - **Tests:** `walls_test.gd` and `checkpoint_test.gd` (all 23 checkpoints and the start; most fail on
      the old code). All 108 pass. Built by an Opus agent at high effort.
    - **Not verified:** a run on foot, a browser, how the camera looks gliding back from far away.
    - **Try by hand:** in area 7, dash down and left into the gap in the floor; die far from a checkpoint.

### N20. Return to checkpoint in every run, and only in the pause menu

- N20. **Return to checkpoint in every run, and only in the pause menu (S).** Added 21
  December 2026, from your answers to N4: also in the first run, "Yes"; the R key, "only on the pause
  menu".
  - The row shows in every run. R does nothing, and its line leaves the Controls screen.
  - A second return within 15 s still puts the boxes back.
  - **Done when:** a player stuck in the first run gets back to the checkpoint with the menu.
  - ✅ **Built (22 December 2026).** Return to checkpoint is a row of the pause menu in every run. R does
    nothing now, and its line is gone from the Controls screen.
    - A second return within 15 s of play still puts the boxes back.
    - **Tests:** the pause, checkpoint, controls and key suites follow the new rule; all 108 pass. Built
      by Opus 5.6 in the main session.
    - **Try by hand:** in a first run, open the pause menu and go back to the checkpoint.

### N21. A new run starts with the corridor lit

- N21. **A new run starts with the corridor lit (S).** Added 22 December 2026, found while
  building N8.
  - The four lamps on the way to the void started as the last run left them. After a finished run, New
    Game+ could be won at once: go left and double jump, with 0% found.
  - **Done when:** a new run always starts with the four on.
  - ✅ **Built (22 December 2026).** The run's state is reset before the areas read it, so the lamps are on
    from the first moment.
    - **Tests:** `levers_test.gd` checks the very start of the next run, and fails on the old code. All
      126 pass. Built by Opus 5.6 in the main session.
    - **Try by hand:** finish the game, start again and go left: the corridor is lit.

### N6. A second thing on a button doesn't undo it

- N6. **A second thing on a button doesn't undo it (S).** Added 21 December 2026, from
  the survey.
  - A floor button flips its lamps once for each body that arrives or leaves. The player, boxes
    and spiders all count, so two of them on one button switch the lamps back.
  - Count the bodies: pressed while at least one is on it. Check the puzzles still solve (see the
    question about this in QUESTIONS.md).
  - **Your answer (22 December 2026):** should the lamp stay off until both have left? "Stay off".
  - **Done when:** a button stays pressed until the last body leaves.
  - ✅ **Built (22 December 2026).** A button switches when the first thing arrives and when the last one leaves.
    - A second thing arriving makes no click and draws no threads.
    - **The puzzles:** all nine buttons were checked, by script and from the levels. None starts with something on
      it, and none was found to need two things to cancel out. Area 6 is slightly easier: the spider crossing the
      button you stand on no longer flips its eight lamps.
    - Leaving an area with something on a button no longer logs an error.
    - **Tests:** five new ones; all 196 pass, and the light that burns is still the light on screen. Built by an
      Opus agent at medium effort.
    - **Try by hand:** area 4: put a box on a button, step on and off beside it, then lift the box while
      standing there.
    - **Not verified:** the puzzles played through by hand.

### N26. Starting a run in the browser doesn't freeze

- N26. **Starting a run in the browser doesn't freeze (S).** Added 22 December 2026, from the Loose ends:
  the browser game is what goes on itch.io (N27).
  - The first Start Game freezes the page for 1 to 1.5 s, partly while Godot unpacks the music (from N17).
  - **Done when:** measured in a browser, no freeze a player would notice: at most a short one hidden behind a fade.
  - ✅ **Built (22 December 2026).** Start Game fades to black for a moment and the run is there. Nothing stands still on
    the menu any more.
    - Most of the freeze was the browser making the levels' shaders. They, the music and the world's parts are now made
      ready with the menu. The first sight of the void and of a lever froze too (1.65 s and 0.33 s), and no longer do.
    - During the black no press reaches the run, and its timer stays at 0.
    - **The numbers** (Chrome, this PC): the first Start froze for 2.0 to 2.2 s; now its longest frame is 0.23 to
      0.31 s, behind the black. From the page to the menu, a first visit takes 5.1 to 5.6 s (7.1 to 9.5 before); a
      later one 2.2 to 2.5 s (2.0 before). Later starts take 0.8 s with the fades (0.4 before).
    - She starts standing on the floor, not 77 px above it.
    - **Tests:** nine new ones, and the light that burns is still the light on screen. It landed with two of N24's tests
      failing: they looked for code that this item had moved. The tests were put right just after; the game had no fault.
      Both check builds
      play from the menu to the ending. Built by an Opus agent at high effort, with `wimi_scene` 1.4.0 installed.
    - **Try by hand:** in a private window, Start Game and mash jump and Esc during the black.
    - **Not verified:** Firefox, Safari, a weaker graphics card, a real pad in the browser, a long song.

### N28. Area 6 runs smoothly in the browser

- N28. **Area 6 runs smoothly in the browser (S).** Added 22 December 2026, found while building N26.
  - In Chrome on this PC, area 6 takes 40 to 55 ms a frame (about 20 frames a second); the others take 20 to 33 ms
    or less. Holding its one floor button still brought the average from 30 to 22 ms.
  - The browser game is the release (N27), so this comes before 1.0.0.
  - **Done when:** area 6 is as smooth in a browser as the others, looks the same, and burns the same.
  - ✅ **Built (22 December 2026).** Every area is lighter on a browser, area 6 most of all.
    - The browser drew the shadow of each wall tile by itself, for every lit lamp: up to 16,000 pieces a frame. Tiles that
      touch now share one outline. A floor button's threads were about 180 separate lines; they are now two drawings.
    - **The numbers** (Chrome, this PC, the median frame at each area's slowest place): area 6 from 43.1 to 5.1 ms, area 1
      from 26.6 to 4.5, the others from 4 to 13 down to 3 to 5. On Windows, area 1 from about 10 to 1.9 ms.
    - It looks the same: area 6's pictures match pixel for pixel, and elsewhere at most 86 pixels of a picture differ.
    - **Tests:** five new ones; all 230 pass, and the light that burns is still the light on screen. Built by an Opus
      agent. `wimi_ui` is updated to 1.17.2.
    - **Try by hand:** in the browser, stand near area 6's button while the spider crosses it.
    - **Not verified:** other browsers, weaker PCs, a run on foot.

### N29. A run isn't lost by accident in a browser

- N29. **A run isn't lost by accident in a browser (S).** Added 22 December 2026, from a review of the code before release.
  - Holding Ctrl (grab) and pressing W closes the browser's tab, and the run with it.
  - Leaving the page for another window doesn't pause the game in a browser.
  - **Done when:** neither happens.
  - ✅ **Built (22 December 2026),** after the 1.0.0 builds were made: it is in 1.0.1.
    - In a browser, Ctrl grabs nothing, and Controls doesn't name it; C and KeyPad 1 still do. On Windows nothing changed. The page's
      text no longer names Ctrl either.
    - Losing the window pauses the run in a browser too. The builds before heard only what Windows says.
    - **Tests:** all 231 pass, with both cases in them, and the light that burns is still the light on screen. The 1.0.1 builds with the
      tests inside played from the menu to the ending, on Windows and in Chrome (34 checks each).
    - **Try by hand:** in a browser, during a run, click outside the game.
    - **In Chrome:** the build to upload pauses when the page's keyboard goes elsewhere, and its Controls name no Ctrl; 1.0.0 does neither.
    - **Not verified:** Firefox, Safari, another window coming in front.

## B. Small improvements

### N12. Leftover files out of the repo and the build

- N12. **Leftover files out of the repo and the build (S).** Added 21 December 2026,
  from the survey.
  - Editor leftovers (`Scenes/*.tmp`), sounds kept in two or three formats, unused files
    (`fall.wav`, `sfx.gd`, `sfxHandler.gd`), and `.psd` sources exported with "all resources".
  - **Done when:** the build holds only what the game loads; the sources stay in the repo.
  - ✅ **Built (22 December 2026).** The build holds only what the game loads. The Web preset leaves out
    the tests, the modules' tests, the sources (`.psd`, `.flac`, `.m4a`), the debug room and the files
    nothing uses.
    - Deleted: seven editor leftovers (old autosaves of scenes that are still here), `sfx.gd`,
      `sfxHandler.gd` and `Art/zipclick.flac`, the same file as `SFX/zipclick.flac`.
    - Kept in the repo, out of the build: every source, `fall.wav`, `short wind sound.wav`, `icon.svg`,
      the first `player.png` and the coloured tile sheet.
    - **The numbers:** the exported pack goes from 64.1 to 62.6 MB. The music is 59 MB of that (a Loose
      end, for N17).
    - **Tests:** `export_test.gd` fails when the build would ship a file nothing loads, or leave out one
      the game needs (it fails with the old settings). All 82 pass, and a real exported pack was read
      back. It uses `wimi_release`, installed from the library. Built by Opus 5.6 in the main session.
    - **Not verified:** the exported game was not played in a browser.

### N8. Automated tests

- N8. **Automated tests (M).** Added 21 December 2026, from the survey.
  - There are none. Install `wimi_test`; cover loading every area, dying in light, the levers,
    buttons and the ending. The first item built installs the module, whichever it is.
  - **Done when:** one command runs the suites and fails on any script error.
  - ✅ **Built (22 December 2026).** The game itself is covered now: the levers and the way to the void,
    all nine floor buttons, moving platforms, both power-ups, the spiders and boxes, dying, and a run
    from the menu to the ending and into New Game+.
    - One command runs everything: `bash addons/wimi_test/run_tests.sh --test=res://tests`, about a
      minute.
    - **The numbers:** 126 tests, 3,235 checks. Sixteen things were broken on purpose, one at a time, and
      the tests caught each.
    - Left out: two things on one floor button (waits for N6), and the platforming between two places, in
      which the tests put the player where the next step starts.
    - Found on the way: N21, and the void you can walk under (Loose ends).
    - Built by an Opus agent at medium effort.
    - **Not verified:** a run on foot, riding the platforms of areas 4 and 7.
    - **For you to decide:** whether one lever may be enough to reach the void.
  - **Your answer (22 December 2026):** pulling only area 7's lever is enough to reach the void: "Fine." It stays.

### N9. Clearer effects when the player is getting hurt

- N9. **Clearer effects when the player is getting hurt (S).** Added 21 December 2026,
  from the dashboard: "Make the game's UI easier to use and more visually appealing, also add
  clearer VFX for the player when they are getting hurt" (the UI half is N13).
  - Today light damage shows only as the health bar shrinking and a fire sound; a spider hit is a
    sound and a knockback. The sprite doesn't react.
  - Burning (a tint or flash, smoke or embers) and a hit (a flash, a short shake) read at a glance
    on the near-black art.
  - **Done when:** with the sound off, you can tell you're being hurt without looking at the bar.
  - ✅ **Built (22 December 2026).** Being hurt shows on the player, in the same pen strokes as the new
    look.
    - **Burning:** white flames and black smoke rise off the head, stronger in brighter light and as
      health runs low. They start and stop with the burning.
    - **A bite:** the player turns black in a jagged white star, strokes fly off and the camera jolts.
    - **Nearly dead** (below half health): the head gets scribbled over, and clears as you heal.
    - **Death:** the scribble comes apart where the player died, without delaying play.
    - The health bar now follows a bite or a dash at once (a Loose end from N3).
    - **The numbers:** 0.3 to 0.4 ms a frame at worst on this PC. At most 3 flashes a second.
    - **Tests:** `hurt_test.gd`; all 141 pass, and the light that burns is still the light on screen.
      Built by an Opus agent at high effort.
    - **Not verified:** how it feels in motion (only stills were looked at), a weaker PC, a browser.
    - **Try by hand:** stand in a light until nearly dead, then let a spider bite you.

### N10. The project moves to Godot 4.8

- N10. **The project moves to Godot 4.8 (S).** Added 21 December 2026, from the survey.
  - It imports and runs on 4.8 with no errors at startup. 4.8 rewrites the `.import` files:
    commit that alone, and set the engine feature and `config/version`.
  - Move the deprecated `TileMap` in `tile_map.tscn` to `TileMapLayer`.
    (`light_meter.gd` names the type too, since N7).
  - **Done when:** opening the project changes no file, and every area looks as before.
  - ✅ **Built (22 December 2026).** The project is a Godot 4.8 one, at version 0.1.0, and opening it
    changes no file.
    - 4.8 added nine lines to 25 `.import` files; no setting changed.
    - Every area's tiles are a `TileMapLayer` now: all 3,185 cells are the same, and 152 screenshots of
      all the areas show not one pixel changed.
    - **Tests:** all 141 pass, with N9. Built by an Opus agent at medium effort.
    - **Not verified:** the editor in a window, a browser.

### N25. The main character in pure grey

- N25. **The main character in pure grey (S).** Added 22 December 2026, from your answer to N22: "pure grey".
  - Her skin is slightly warm and her eye pale blue. Both become greys as bright as they are now, in the game, the
    menus, the ending and the icon.
  - **Done when:** no pixel of her has a colour, and what burns is unchanged.
  - ✅ **Built (22 December 2026).** She is drawn in pure greys, as bright to the eye as the old colours. Nothing
    else about her changed.
    - **Tests:** three new ones (every pose, hurt and dead, her picture); all 199 pass, and the light that burns is
      still the light on screen. Built by an Opus agent at medium effort.
    - **See it:** `build/character/grey_before_after.png`.

### N11. Credits and licences in a file

- N11. **Credits and licences in a file (S).** Added 21 December 2026, from the survey.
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
  - ✅ **Settled by N23 (22 December 2026).** Everything whose licence was in doubt is gone from the game.

### N23. Our own sounds, and nothing by third parties

- N23. **Our own sounds, and nothing by third parties (M).** Added 22 December 2026, from your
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
  - ✅ **Built (22 December 2026).** The game has nothing by others but Godot and the letters.
    - **Sounds:** nine, made from nothing by `tools/sounds.gd`, as long as the old ones and about as loud. The button
      sounds at once; the old one waited 85 ms.
    - **Music:** a quiet drone of 72 s. Your track only has to be put in `SoundTracks/` as `ominous.mp3` (or .ogg,
      .wav): the game plays it instead.
    - **The spider** is a head of long white hair on eight thin legs, with one pale eye; its teeth show when it runs
      at you. It moves and collides as before.
    - **The tiles** have a plain picture of ours. Every tile, collision and shadow is the same.
    - **Gone:** Endless Void, every old sound, Kenney's tiles and sprites, Redshrike's spiders, the jam's pictures,
      Godot's icon, and `fall.wav`, whose origin nobody knew.
    - **The numbers:** the browser game's main file goes from 20.4 to 9.5 MB.
    - **Tests:** eight new ones; all 206 pass, and the light that burns is still the light on screen. Built by an
      Opus agent at high effort, with `wimi_audio` 1.8.0 installed and `wimi_ui` updated to 1.16.1.
    - **Try by hand:** listen to `build/sounds/`; in the game, a button, a lever, burning for more than 5 s, a spider
      that chases and bites, a dash.
    - **Not verified:** how any of it sounds: nobody has listened. An .mp3 may leave a short gap where it loops.

### N24. Settings: a louder game, its own volume for the ambience, and Erase progress

- N24. **Settings: a louder game, its own volume for the ambience, and Erase progress (M).** Added
  22 December 2026, from your answers to N14 and N15.
  - "make it louder": 100% is louder than today, without distorting when everything sounds at once.
  - "add ambient sound settings": an Ambience row beside Music and Effects; the winds follow it.
  - "yes, add the erase progress option": a row that forgets New Game+ and what came with it, after asking once
    more. Settings and language stay.
  - All 12 languages, and playable on a controller.
  - **Done when:** the three work and are kept after closing the game.
  - ✅ **Built (22 December 2026).** Settings has an Ambience volume and Erase progress, and the game is louder.
    - **Louder:** 100% is 15 dB louder than before for everything, so the balance is the same. By the numbers, the worst
      moment (three spiders, burning, a bite, a lever and the rest at once) peaks at -2.2 dB, so nothing distorts. A
      saved volume keeps its percentage.
    - **Ambience:** the winds follow it. Whoever played before starts with it at their Effects volume. The winds could
      only be heard near the start; now they are heard in every area.
    - **Erase progress:** in the main menu's Settings, only when there is something to erase. It asks first, with
      Cancel in focus.
    - A browser no longer cuts the pitch of a chasing spider.
    - **Tests:** ten new ones; all 216 pass, and the light that burns is still the light on screen. Built by an Opus
      agent at high effort. Pictures in `build/settings/`.
    - **Try by hand:** 100% with headphones (start low): a lever, a bite, a chase, the winds far from the start. Erase
      New Game+, close the game and open it again.
    - **Not verified:** nobody has listened; nothing was tried in a browser.
    - **For you to decide:** whether it is loud enough, and whether Erase progress belongs in the pause menu too.

## C. Bigger improvements

### N14. Volume and fullscreen settings that are kept

- N14. **Volume and fullscreen settings that are kept (M).** Added 21 December 2026,
  from the survey.
  - There are no settings, and the game sets the Master volume to -15 dB every time the song
    loops. `wimi_settings`.
  - **Done when:** music and effects volume and fullscreen survive a restart.
  - ✅ **Built (22 December 2026).** A Settings screen, on the main menu and in the pause menu: music
    volume, effects volume and fullscreen, saved at each change.
    - 100% is how loud the game was before. The song and the effects each have their own bus, and the
      song starting over no longer resets the volume.
    - In a browser, fullscreen can only start right after a key or a click. If it was left on, it comes
      back at the first one, and the screen says so.
    - On `wimi_settings` 1.7.2 and `wimi_storage` 1.8.0, installed from the library.
    - **Tests:** `settings_test.gd`; all 91 pass. Checked in a browser too: both volumes and the switch
      are still there after a reload, and fullscreen is asked for only when the browser allows it.
      Built by an Opus agent at medium effort.
    - **Not verified:** the screen really going fullscreen (it would have covered your screen), the
      loudness by ear, a real controller.
    - **Try by hand:** both volumes during a run, fullscreen from both menus, then close the game and
      open it again.
    - **For you to decide:** whether 100% should be louder, and whether the wind counts as an effect.
  - **Your answers (22 December 2026):** 100%: "make it louder". The wind: "add ambient sound settings". Both are N24.

### N22. The main character redrawn and animated

- N22. **The main character redrawn and animated (M).** Added 22 December 2026, from the
  dashboard: "Don't forget to fully redraw and animate the main character".
  - Today it is one still picture, `Art/Player.png`, flipped to face the other way.
  - Redrawn in the pen strokes of N18, from the same character: the scribbled hair and the thin legs.
    Drawn by a script, like the rest.
  - Animated: standing, running, jumping, falling, landing, dashing, carrying a box, pulling a lever,
    being hurt and dying. The hurt effects (N9) go with it.
  - What burns must not change: the brightness of the picture is `SKIN` in `light_meter.gd`. Its size and
    collision stay. The ending's picture and the icon follow the new drawing.
  - **Done when:** you've seen it move in the game and accepted it.
  - 🔶 **Built (22 December 2026), on the branch `n22`, not in the game yet.** She is redrawn from your picture and
    drawn in pen strokes as the game runs, her hair trailing behind her.
    - She breathes, blinks, runs, turns, jumps, falls, lands, dashes, holds a box, pulls a lever, is
      bitten, burns, dies and gets up at the checkpoint. Left alone for 7 seconds, she tilts her head and
      stares.
    - She now faces the way she runs, and is brighter in the dark. How she moves and what burns her are
      unchanged.
    - The ending, the menus and the icon have a new picture, after yours.
    - **Tests:** all 156 pass. Built by an Opus agent at high effort.
    - **Not verified:** a run by hand, a browser, a weaker PC.
  - ✅ **In the game since 22 December 2026 (0.7.0).** Your answer, on whether she is ready to go in: "Yes, put her in".
    - **Tests:** all 191 of the game's pass with everything else in it, and the light that burns is still the
      light on screen.
  - **Your answers (22 December 2026):** the stare after 7 seconds: "keep it". Her colours: "pure grey" (N25).

## D. New features (last)

### N15. New Game+ is still there after closing the game

- N15. **New Game+ is still there after closing the game (S).** Added 21 December 2026,
  from the survey.
  - Nothing is saved, so New Game+ and the timer toggle are lost on quit. `wimi_storage`.
  - **Your answer (21 December 2026):** "Small full release", which was offered as one with saves.
  - **Done when:** New Game+ and the timer toggle survive a restart.
  - ✅ **Built (22 December 2026).** New Game+ and the In Game Timer switch are still there after closing
    the game. They are saved on finishing the game and on flipping the switch, which now also shows its
    real state after a run.
    - A run in progress is not saved, and a damaged file starts afresh.
    - Uses `wimi_storage`, already installed.
    - **Tests:** `progress_test.gd`; all 96 pass. Built by Opus 5.6 in the main session.
    - **Not verified:** in a browser (the settings of N14, kept the same way, do survive a reload).
    - **Try by hand:** finish the game, close it, and open it again.
    - **For you to decide:** a way to start over from a first run. Closing the game used to do that.
  - **Your answer (22 December 2026):** "yes, add the erase progress option" (N24).

### N16. The game in more than one language

- N16. **The game in more than one language (M).** Added 21 December 2026, from your answer on
  the goal ("Small full release").
  - **Your answer (21 December 2026):** which languages: "the most important ones based on steam". Take
    them from Steam's own language figures when the item starts, and check the font has their letters.
  - Steam's figures for November 2026 ([survey](https://store.steampowered.com/hwsurvey/)), all above 1%: English
    39.5, Simplified Chinese 21.9, Russian 10.2, Spanish 4.7, Brazilian Portuguese 4.3, German 2.9, French 2.4,
    Japanese 2.3, Polish 1.8, Korean 1.3, Turkish 1.3, Traditional Chinese 1.3. These 12 are picked: 94% of
    Steam's users.
  - N13 already puts the text through `tr()`.
  - **Done when:** every text shows in each language you pick, chosen in the settings (N14).
- **Built (22 December 2026):** all 51 texts in 12 languages, in `locale/`, each with a note on where it shows.
  - **Language**, a new row in Settings (main menu and pause), opens a list with each language in its own name.
    It changes everything at once and is kept. The first start takes the system's or the browser's language if
    it is one of the 12, else English.
  - Chinese, Japanese and Korean have four small fonts (95 KB together) with only the letters the game uses,
    each in its region's shapes. `tools/fonts.gd` makes them from MountainBall's Noto Sans CJK: run it after
    changing a text in those languages (a test fails if a letter is missing).
  - The movement keys show the player's own keyboard layout (ZQSD on a French one); in a browser they stay WASD.
  - **Tests:** all 172 of the game's pass, and the modules' 437: no text missing or cut off in any language.
    A web build was tried in English and Japanese. Built by an Opus agent at high effort.
  - **Not verified:** no native speaker has read the texts. Turkish, Korean, Polish and Traditional Chinese are
    the least sure. Also a real French, Russian or Dvorak keyboard.
  - **Your answers (22 December 2026):** "Dash" and "checkpoint" in Portuguese: "keep them". A native speaker reading the others before the release: "No."

## E. Lower priority for now

### N17. A release build, checked and ready to upload

- N17. **A release build, checked and ready to upload (M).** Added 21 December 2026, from your
  answer on the goal ("Small full release"). Last in the queue because it needs the rest.
  - **Your answers (21 December 2026):** where: "itch". Free or paid: "paid".
  - The only export preset is Web, never tried since the move to 4.8, and it writes outside the
    repo. Add a downloadable Windows build; check the pack with `wimi_release`.
  - Every asset's licence must allow a paid release (N11 comes first).
  - Store pages, prices and uploads are yours: this item leaves a checklist and drafts.
  - **Done when:** each build runs from the menu to the ending.
- **Built (22 December 2026):** `bash tools/release.sh` makes a Windows and a browser build, checks what is in them
  and packs both for itch.io in `build/release/<version>/`. It uploads nothing.
  - **For you:** [the checklist](release/checklist.md) of what is left to publish, and [a draft of the page](release/page-draft.md)
    in English and Brazilian Portuguese. Seven screenshots are in `build/release/screenshots/`.
  - **itch.io doesn't sell browser games:** those take donations only. A paid page sells the Windows build.
  - The music went from 59 to 12 MB (Quite OK Audio) with no difference that could be heard in the numbers, and
    loops without a tick. The browser download went from about 92 to 53 MB, 28 MB zipped; Windows is 56 MB zipped.
  - A **Licences** screen, from Credits, has the whole texts that Godot, the letters and the CC BY works ask for.
  - **Tests:** the game's own pass. Both builds were played by a script from the menu through the ending to New
    Game+, put at each spot, so without the platforming in between. Built by an Opus agent at medium effort.
  - **Not verified:** the sound by ear, a real pad on the builds, another PC or browser, Windows' warning about
    unsigned programs.
  - **Your answers (22 December 2026):** what goes on itch.io: "fine, a browser game". AI on the page: "Wrong because we'll also generate sound". Version 1.0.0: "yes". A cover drawn by Claude: "yes". All are N27.

### N27. Version 1.0.0, ready for its itch.io page

- N27. **Version 1.0.0, ready for its itch.io page (S).** Added 22 December 2026, from your answers to N17.
  - "fine, a browser game": the page is a free browser game, which can take donations. The checklist and the page's
    draft are written for that.
  - "Wrong because we'll also generate sound": the AI answer becomes yes for sound too.
  - A cover of 630x500 in the game's style ("yes"), and new screenshots.
  - The version becomes 1.0.0 ("yes"), and the builds are made and checked, the browser one played.
  - **Done when:** all you have to do is upload it and fill in the page.
  - ✅ **Built (22 December 2026).** Version 1.0.0 is ready to upload; nothing has been uploaded.
    - **The files:** `build/release/1.0.0/very-ominous-individual-web-1.0.0.zip` (17 MB) and the Windows one beside it
      (46 MB); the cover, `docs/release/cover.png`; seven screenshots in `build/release/screenshots/`.
    - **What to do:** `docs/release/checklist.md`, step by step; the page's texts are in `docs/release/page-draft.md`.
    - **Tests:** the 230 tests passed on the same game before its version was set to 1.0.0. A build with the tests inside
      played from the menu to the ending and New Game+, on Windows and in Chrome (34 checks each). The browser build to
      upload was opened in Chrome: a run starts, she walks, and the pause menu opens, without an error.
    - The browser build with the tests inside writes two errors of the engine as it quits, after its last check.
    - **Not verified:** the page on itch.io itself, Firefox, Safari, a phone, a weaker PC, a real pad in the browser, a
      whole run by hand.

## Loose ends
