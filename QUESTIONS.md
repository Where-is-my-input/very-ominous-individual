# Waiting on you

The questions for the owner from [ROADMAP.md](ROADMAP.md), each linked to its item, in the
roadmap's order. Answer after a question, here. Each answer becomes an item in the roadmap (or a
note that it's kept as it is), and its question comes off this list.

**This file is the owner's to edit.** Claude never writes to it while it has changes not yet
committed: the questions of items landed meanwhile wait, and are added once your answers are
taken in. So save, then say so.

**Tier A**
- [N6](ROADMAP.md#n6) (floor buttons, asked again more clearly). Today, stepping on a floor button
  turns its lamp off. If you then drop a box on the same button while you're still standing there,
  the lamp comes back on: each thing that arrives flips it again. When two things are on a button,
  should the lamp stay off until both have left?
  - **Your answer (22 December 2026):** Stay off

**Tier B**
- [N11](ROADMAP.md#n11) (licences, before the game can be sold). Those sites refuse Claude, so these need
  you:
  - The music, [Endless Void](https://opengameart.org/content/endless-void) (probably this page): which
    licence does it show?
    - **Your answer (22 December 2026):** Prompt a new song to suno
  - The other pages are linked in [CREDITS.md](CREDITS.md). Do they show the licences listed there?
  - Is `SFX/sfx_dash.wav` the "Jump Sound Effect (Yo Frankie!)" you credited?
  - Did you make all of these yourself: the player, the ending drawing, the title, the void, the
    buttons, the light and the power-up symbols? Which font is the title lettered in?
  - Where is `SFX/fall.wav` from? Nothing uses it: it stays in the repo and out of the build.
  - **Your answer (22 December 2026):** Just recreate every sound and remove third party content

- [N8](docs/roadmap-built.md#n8-automated-tests) (found while testing the way to the void). With the double
  jump, pulling only area 7's lever is enough: you reach the void hurt but alive, past three lit lamps. Is
  that a nice shortcut, or should every lamp left on kill?
  - **Your answer (22 December 2026):** Fine.

**Tier C**
- [N13](ROADMAP.md#n13) (the menus and bars: pictures in `build/ui/`):
  - Look at each screen: is the new UI accepted?
  - The character stands in the menu only once you have finished the game, as before: keep it, or show her
    from the start?
  - The rows are now Start Game, Controls, Settings, Credits: fine?

- [N14](docs/roadmap-built.md#n14-volume-and-fullscreen-settings-that-are-kept) (settings). Two choices:
  - 100% is as loud as the game was before, which is quiet: keep it, or make it louder?
    - **Your answer (22 December 2026):** make it louder
  - The wind follows the effects volume: right, or should it follow the music?
    - **Your answer (22 December 2026):** add ambient sound settings

- [N22](docs/roadmap-built.md#n22-the-main-character-redrawn-and-animated) (the main character, in the game since 0.7.0). Two details:
  - Left alone for 7 seconds, she tilts her head and stares at the player: keep it?
    - **Your answer (22 December 2026):** keep it
  - Her skin is slightly warm and her eye pale blue, as in your picture: keep them, or pure grey?
    - **Your answer (22 December 2026):** pure grey

- [N18](ROADMAP.md#n18) (the new look, now in every area):
  - Some tiles can be walked through: 15 in area 2, one in area 3 and four by area 7's lever. The old
    art drew them almost like wall; now they look like open, dark passages. Were they meant to be
    secrets? Then they should look like wall again.
  - Four watchers now stand in the level and fade away when you come near: keep them?
  - Levers, platforms and the double jump have eyes, and the void looks at the player: keep them?
  - A button draws a thread to each lamp it switches, for half a second: keep it?
  - Once you have been through every area: is the new look accepted?

**Tier D**
- [N17](docs/roadmap-built.md#n17-a-release-build-checked-and-ready-to-upload) (the release: [checklist](docs/release/checklist.md),
  [page draft](docs/release/page-draft.md)):
  - itch.io lets browser games take only donations, not a price. Sell the Windows build alone, or put a free
    browser game up as well or instead?
    - **Your answer (22 December 2026):** fine, a browser game
  - itch.io asks whether AI made any of it, code included. The draft says yes for code, texts and graphics, no
    for sound: right?
    - **Your answer (22 December 2026):** Wrong because we'll also generate sound
  - Should the release be version 1.0.0?
    - **Your answer (22 December 2026):** yes
  - The page needs a cover of 630x500: should Claude draw one in the game's style?
    - **Your answer (22 December 2026):** yes

- [N16](docs/roadmap-built.md#n16-the-game-in-more-than-one-language) (languages: every text in `build/languages/texts.md`, pictures
  beside it):
  - Read the Brazilian Portuguese. "Dash" and "checkpoint" stay in English there: keep them, or "Investida"
    and "ponto de controle"?
    - **Your answer (22 December 2026):** keep them
  - Should a native speaker read the others before the release? At least Japanese, Simplified Chinese and
    Russian would be good.
    - **Your answer (22 December 2026):** No.

- [N15](docs/roadmap-built.md#n15-new-game-is-still-there-after-closing-the-game) (New Game+ kept). Closing
  the game used to bring the first run back; now New Game+ stays for good. Should Settings have an
  "Erase progress" row, or is it fine without one?
  - **Your answer (22 December 2026):** yes, add the erase progress option
