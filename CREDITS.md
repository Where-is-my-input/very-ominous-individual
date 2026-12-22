# Credits and licences

Every asset in the repo, where it comes from and what its licence asks for. The game's Credits
screen (`Scenes/credits.tscn`) carries the short version: change both together. The game will be
sold, so each licence has to allow a paid game. This is what the licences say, not legal advice.

**How this was checked (21 to 22 December 2026).** OpenGameArt, kenney.nl and apricot.blender.org
refuse automated reading (error 403), so **no OpenGameArt page was read directly**. The licences
marked "listing" come from web search results describing the page: good enough to work with, but
each page still has to be opened once by a person before the release. "Not verified" means not even
that. The files were not compared with the originals: they are matched by name, and by the tags
inside them where it says so.

"Used" means a scene or script loads the file. Files marked as not used stay in the repo and out of the
build (`exclude_filter` in `export_presets.cfg`; `tests/export_test.gd` checks it).

## Sounds and music

| File | Title | Author | Source | Licence | Changes made |
|---|---|---|---|---|---|
| `SFX/zipclick.wav` (used: buttons) | Zippo click sound | dawith (submitted by qubodup) | [OpenGameArt](https://opengameart.org/content/zippo-click-sound) | CC0 (listing) | converted from `zipclick.flac` |
| `SFX/Wind.wav`, `Wind2.wav`, `Wind3.ogg` (used: background) | Wind | IgnasD | [OpenGameArt](https://opengameart.org/content/wind) | CC0 (listing) | two converted from `.m4a` |
| `SFX/switch_strength_stove_01.wav` (used: levers) | stove switch | TinyWorlds; the file's own tag says kddekadenz | [OpenGameArt](https://opengameart.org/content/stove-switch) | CC0 (listing, and the tag inside the file) | converted to WAV |
| `SFX/qubodupFireLoop.ogg` (used: burning) | Fire Loop | Iwan "qubodup" Gabovitch | [OpenGameArt](https://opengameart.org/content/fire-loop) | CC BY 3.0 (listing) | none known |
| `SFX/Spider Chattering.wav` (used: spiders) | Spider Chattering | spookymodem | [OpenGameArt](https://opengameart.org/content/spider-chattering) | CC BY 3.0 (listing) | none known |
| `SFX/TailWhip.wav` (used: hit) | Fire Whip Hit (Yo Frankie!) | Blender Foundation (submitted by Lamoot) | [OpenGameArt](https://opengameart.org/content/fire-whip-hit-yo-frankie) | CC BY 3.0 (listing) | converted from `TailWhip.flac` |
| `SFX/sfx_dash.wav` (used: dash) | probably Jump Sound Effect (Yo Frankie!), `sfx_jump.flac`: see Open questions | Blender Foundation (submitted by Lamoot) | [OpenGameArt](https://opengameart.org/content/jump-sound-effect-yo-frankie) | CC BY 3.0 (listing), if it is that sound | converted to WAV, renamed |
| `SoundTracks/endless_void_loop.wav` (used: music) | Endless Void | Tsorthan Grove | probably [OpenGameArt](https://opengameart.org/content/endless-void) | **not verified** | none known |
| `SFX/short wind sound.wav` (not used) | Short wind sound | remaxim | [OpenGameArt](https://opengameart.org/content/short-wind-sound) | CC0 (listing) | none known |
| `SFX/fall.wav` (not used) | unknown | unknown | unknown | **not verified** | unknown |

Copies: `SFX/zipclick.flac` holds the same audio as `zipclick.wav`, and
`TailWhip.flac` the same as `TailWhip.wav`. `Wind.m4a` and `Wind2.m4a` go with the two `.wav` files
of the same names. None of these is used.

## Letters

| File | Title | Author | Source | Licence | Changes made |
|---|---|---|---|---|---|
| `Fonts/zh_CN.otf`, `zh_TW.otf`, `ja.otf`, `ko.otf` (used: Chinese, Japanese and Korean) | Noto Sans CJK 2.004 | Copyright 2014-2021 Adobe | [notofonts/noto-cjk](https://github.com/notofonts/noto-cjk) | SIL Open Font License 1.1, in `Fonts/OFL.txt`, which ships with the game | only the letters the game uses, each language's own shapes, under another name ("Ominous CJK"), by `tools/fonts.gd` |

## Art

| File | Title | Author | Source | Licence | Changes made |
|---|---|---|---|---|---|
| `Art/tileset/tiles_spritesheet_BW.png`, `tiles_spritesheet_BW32x32.png`, `tiles_spritesheetBW16x16.png` (used: tiles) | Platformer Art Complete Pack (often updated) | Kenney (kenney.nl) | [OpenGameArt](https://opengameart.org/content/platformer-art-complete-pack-often-updated) | CC0 (listing) | black and white, two of them resized |
| `Art/box.png`, `platform.png`, `switchLeft.png`, `switchRight.png` (not used any more: N18 redrew them) | the same pack, by their look | Kenney | the same | CC0 (listing) | black and white |
| `Art/dashUpgrade.png`, `jumppowerup.png` (not used any more: N18) | the box looks like the same pack's; the symbols look drawn for this game | Kenney; Ikkisoad? | the same | CC0 for Kenney's part (listing) | black and white, symbols added |
| `Art/spider/spider1.png` to `spider3.png` (not used any more: N18 drew a new one, after them) | Platformer Bugs from Last Escape | Stephen Challener (Redshrike) and Poss (death animations) | [OpenGameArt](https://opengameart.org/content/platformer-bugs-from-last-escape) | CC BY 3.0, the one this game uses; CC BY-SA 3.0 and OGA-BY 3.0 also offered (listing) | black and white, cut into frames |

The Credits screen goes on naming the authors of the spiders: the new one (`tools/objects_art.gd`) is drawn after theirs.

`Art/tileset/tiles_spritesheet.png` is the coloured sheet the black and white ones come from. It is
not used.

## Made for this game, to be confirmed

The Credits screen says "Code and some art: Ikkisoad", without saying which art. These look like it:

- `Art/Player.png` and `playerGameOver.png`, the first main character (N22 redrew her, from these): not used.

- `title.png`, `light.png` (both used).
- `Art/void.png`, `button.png`, `buttonPressed.png`: not used any more (N18 redrew them).
- `Art/Player.psd`, `playerGameOver.psd`, `title.psd`, `void.psd` and `button.psd` (their sources)
  and `player.png` (an earlier player drawing). Not used.

## Made for this game, by a script

`tools/ink_art.gd` draws these, the same every time (N18). No outside art, font or AI image went into them.

- `Art/ink/edges.png` (the outlines of the walls), `hatch.png` (what fills them), `shapes.png` (what
  stands far off), `watcher.png` (one who stands in the level), `mist.png` and `clouds.exr` (the fog) and
  `lamp.png` (all used, in every area).

`tools/player_art.gd` draws this one, with the strokes the game draws her with (N22), after the first
`Art/playerGameOver.png`. No outside art, font or AI image went into it.

- `Art/figureGameOver.png`: the main character on the ending, in the menus and as the icon (used).

The main character herself is drawn as the game runs, by `Scenes/figure_drawing.gd`, traced over the first
`Art/Player.png`: no files.

`tools/ui_art.gd` draws these, the same every time (N13): the menus and what shows in play. No outside art or font.

- `Art/ui/swash.png` (under the row in use), `panel.png`, `key.png`, `line.png`, `bar.png` (the scroll bar),
  `gauge.png` (the health), `switch.png` and `symbols.png` (all used).

`tools/objects_art.gd` draws these, the same way (N18). The spider is a new drawing of the same creature as
Redshrike's, which it takes the place of: a round body in rings, four pale dots, small legs.

- `Art/objects/box.png`, `button.png`, `lever.png`, `platform.png` and `platform_short.png`, `jump.png` and
  `dash.png` (the power-ups), `spider.png` and `void_hair.png` (the hair around the void) (all used).

The modules in `addons/wimi_*` are Where Is My Input's own.

The flames, smoke and strokes on a hurt player are drawn as the game runs, by `Scenes/hurt_fx.gd`: no files.

## Godot Wild Jam

`Art/GWJ/69-All-Cards.png` (a red cross was drawn over one card), `69-Void.png` and
`GWJ-Full-Logo-tag-4k.png` belong to [Godot Wild Jam](https://godotwildjam.com/). **Not used** since N13, and out of
the build; the Credits screen names the jam. Licence: **not verified**. The jam's
[branding page](https://godotwildjam.com/branding/) says how its logo should look, but states no
licence, and neither it nor the [jam's page](https://itch.io/jam/godot-wild-jam-69) gives terms for
the cards.

## Engine

| What | Author | Source | Licence |
|---|---|---|---|
| Godot Engine | Copyright (c) 2014-present Godot Engine contributors. Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur. | [godotengine.org/license](https://godotengine.org/license/) | MIT |
| Open Sans, Godot's default font (all the text but the Chinese, Japanese and Korean) | The Open Sans Project Authors | [Godot's COPYRIGHT.txt](https://github.com/godotengine/godot/blob/master/COPYRIGHT.txt) | SIL Open Font License 1.1 |
| `icon.svg`, the Godot logo (not used) | Andrea Calabró | [godotengine.org/press](https://godotengine.org/press/) | CC BY 4.0 |

## What the licences ask for

| Licence | Paid game | Credit | Edits |
|---|---|---|---|
| [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | yes | none required (given anyway) | free |
| [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) | yes | author, title, the licence or its address, and the link the author gives | must be marked as changed; need not be shared |
| MIT (Godot) | yes | the copyright lines and the licence text; Godot's site accepts a link to its licence page in the credits | free |
| OFL 1.1 (Open Sans, Noto Sans CJK) | yes, as part of a game | its copyright notice and licence go with the font | under another name if the font reserves its own, and under the same licence; Open Sans is not edited here |

- **CC BY 3.0 and DRM:** section 4(a) forbids technological measures that stop people using the work
  as the licence allows. Upload the game without DRM, and look at this again before any store that
  adds it. OGA-BY 3.0 is described on OpenGameArt as CC BY 3.0 without that clause, but only the
  spiders offer it, so choosing it for them alone would not settle the matter.
- **CC BY-SA 3.0** asks for edits to be shared under the same licence. It is only one of the
  choices for the spiders, and the game doesn't use it.
- **Credit lines the authors ask for:** the Blender Foundation, "(c) copyright Blender Foundation |
  apricot.blender.org"; the spiders' page, a link back to opengameart.org. Both are on the screen.
- **Still missing for the release (N17):** the notices of the third-party parts inside Godot
  (`Engine.get_copyright_info()`, `Engine.get_license_info()`), Open Sans among them, and the full
  text of Godot's own licence (`Engine.get_license_text()`). The screen has Godot's copyright lines
  and the link. This file should ship next to the game: it holds the links and the changes made.

## Open questions

- **Endless Void:** the licence has to be read on its page before the game is sold. If it doesn't
  allow a paid game, the music has to be replaced.
- **`sfx_dash.wav`:** is it "Jump Sound Effect (Yo Frankie!)"? Jumping plays no sound, but the
  credit was there, and the file carries the same "Processed by SoX" tag as the other Yo Frankie!
  sound. The credit stays because of that.
- **`fall.wav`:** where is it from? Nothing uses it, and it stays out of the build.
- **The art listed under "Made for this game":** is all of it Ikkisoad's own? Which font is
  `title.png` lettered in, and may it be used in a logo?
