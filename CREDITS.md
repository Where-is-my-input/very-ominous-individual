# Credits and licences

Every asset in the repo and where it comes from. The game's Credits screen (`Scenes/credits.tscn`) carries the short
version: change both together. This is what the licences say, not legal advice.

The game is made here, but for two things by others: Godot Engine, and the letters. Both licences allow a game that is
sold or takes donations.

"Used" means a scene or script loads the file. What isn't used stays out of the build (`exclude_filter` in
`export_presets.cfg`; `tests/export_test.gd` checks it). `tests/sounds_test.gd` checks that every file the game loads is
named here.

## By others

| What | Author | Source | Licence | Changes made |
|---|---|---|---|---|
| Godot Engine | Copyright (c) 2014-present Godot Engine contributors. Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur. | [godotengine.org/license](https://godotengine.org/license/) | MIT | none |
| Open Sans, Godot's default font (all the text but the Chinese, Japanese and Korean) | The Open Sans Project Authors | [Godot's COPYRIGHT.txt](https://github.com/godotengine/godot/blob/master/COPYRIGHT.txt) | SIL Open Font License 1.1 | none |
| `Fonts/zh_CN.otf`, `zh_TW.otf`, `ja.otf`, `ko.otf` (Chinese, Japanese and Korean): Noto Sans CJK 2.004 | Copyright 2014-2021 Adobe | [notofonts/noto-cjk](https://github.com/notofonts/noto-cjk) | SIL Open Font License 1.1, in `Fonts/OFL.txt`, which ships with the game | only the letters the game uses, each language's own shapes, under another name ("Ominous CJK"), by `tools/fonts.gd` |

What the licences ask for:

- **MIT (Godot):** the copyright lines and the licence text go with the game.
- **OFL 1.1 (the fonts):** its copyright notice and licence go with the font, which may not be sold by itself. An edited
  one takes another name if the font reserves its own, and keeps the licence.

Both are in the game, whole, under Credits, Licences (`Scenes/licences.gd`): Godot's and those of its third-party parts, Open
Sans among them, are read from the engine.

## Sounds and music, by a script

`tools/sounds.gd` makes these from nothing, the same every time (N23), with the synthesizer of `addons/wimi_audio`. No
recording, sample or AI audio went into them.

- `SFX/button.wav` (the floor buttons), `lever.wav`, `burning.wav` (in the light), `hit.wav` (bitten, or dead), `dash.wav`,
  `spider.wav`, and the winds: `wind_long.wav`, `wind_twice.wav` and `wind_short.wav` (all used).
- `SoundTracks/drone.wav` (used): what plays until the game has its own track (`MUSIC` in `Scenes/world.gd`).

## Pictures, by a script

No outside art, font or AI image went into these. Each tool draws the same every time.

- `tools/ink_art.gd` (N18): `Art/ink/edges.png` (the outlines of the walls), `hatch.png` (what fills them), `shapes.png`
  (what stands far off), `watcher.png` (one who stands in the level), `mist.png` and `clouds.exr` (the fog), `lamp.png`, and
  `tiles.png` (what the levels are laid out with in the editor, never shown in the game) (all used).
- `tools/objects_art.gd` (N18): `Art/objects/box.png`, `button.png`, `lever.png`, `platform.png` and `platform_short.png`,
  `jump.png` and `dash.png` (the power-ups), `spider.png` (a design of its own since N23) and `void_hair.png` (the hair around the
  void) (all used).
- `tools/ui_art.gd` (N13), the menus and what shows in play: `Art/ui/swash.png` (under the row in use), `panel.png`, `key.png`,
  `line.png`, `bar.png` (the scroll bar), `gauge.png` (the health), `switch.png` and `symbols.png` (all used).
- `tools/player_art.gd` (N22): `Art/figureGameOver.png`, the main character on the ending, in the menus and as the icon
  (used), after the first `Art/playerGameOver.png`.
- `tools/cover_art.gd` (N27): `docs/release/cover.png`, the cover of the itch.io page, with the game's own drawings and the title below (not in
  the game).

The main character in play is drawn as the game runs, by `Scenes/figure_drawing.gd`, traced over the first `Art/Player.png`. The
flames, smoke and strokes on a hurt player are too, by `Scenes/hurt_fx.gd`. Neither has files.

## The owner's own, to be confirmed

- `Art/title.png` and `light.png` (used).
- `Art/Player.png` and `playerGameOver.png` (the first main character), `Art/void.png`, `button.png`, `buttonPressed.png` and
  `player.png` (an earlier drawing): not used.
- `Art/Player.psd`, `playerGameOver.psd`, `title.psd`, `void.psd` and `button.psd`: their sources, not used.

## Open questions

- Are all the pictures just above drawn by Ikkisoad? Which font is `title.png` lettered in, and may it be used in a logo?

The modules in `addons/wimi_*` are Where Is My Input's own.
