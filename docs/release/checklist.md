# Publishing on itch.io: your steps

What itch.io says here was read on its own pages on 22 December 2026 (links at the end). Nothing was uploaded,
and no account was touched.

## Blocked: the licences

**The game can't be sold until these are settled** (N11 in [ROADMAP.md](../../ROADMAP.md); each file and link is in
[CREDITS.md](../../CREDITS.md)). OpenGameArt and Kenney refuse automated reading, so a person has to open the pages.

- [ ] **The music, Endless Void (Tsorthan Grove): no licence is known.** Open
      [its page](https://opengameart.org/content/endless-void) (probably that one). If it doesn't allow a paid game, the
      music has to be replaced.
- [ ] **The art said to be yours:** `Art/Player.png` and `playerGameOver.png` (the character now is drawn after them), `title.png`
      and `light.png`. Is all of it your own? Which font is the title lettered in, and may it be used in a logo?
- [ ] **CC BY 3.0, as search results describe them:** Fire Loop, Spider Chattering, Fire Whip Hit and Jump Sound Effect
      (both Yo Frankie!), and the spiders the new ones are drawn after. CC BY 3.0 allows a paid game with credit, which
      the Credits and Licences screens give. Open each page once and see that it is what it says.
- [ ] **`sfx_dash.wav`:** is it that Jump Sound Effect? If not, where is it from?
- [ ] **CC0, as search results describe them:** Zippo click sound, Wind, stove switch, and Kenney's tiles. Open each page
      once.

Settled: Godot (MIT) and the letters (Open Sans and Noto Sans CJK, OFL 1.1). Their notices are in the game, under Credits, Licences.

## Before uploading

- [ ] The builds of 0.7.0 are ready, the main character included. After any later change, make them again: `bash tools/release.sh`.
      `bash tools/release.sh --check` plays the Windows one from the menu to the ending.
- [ ] Decide the version: `config/version` in `project.godot`. 0.7.0 today; 1.0.0 for the release? Both builds take it
      from there.
- [ ] Look at the screenshots, taken again from 0.7.0 with the new main character.
- [ ] Play the Windows build once yourself, with sound and with your pad.

## The account

- [ ] An itch.io account with your e-mail confirmed (yours to make: Claude never signs up or in).
- [ ] In the account's settings, choose how you are paid:
  - **Collected by itch.io, paid later:** itch.io is the seller and handles VAT. US dollars only, paid by PayPal or
    Payoneer, from 5 dollars on. It asks for a tax interview, with your tax number and a one-time fee of 3 dollars. For
    someone outside the US it holds back up to 30%, less if there is a treaty.
  - **Direct to you:** your own PayPal or Stripe account. You are the seller, with VAT and chargebacks on you.
- [ ] itch.io's share: you choose it, 10% if you change nothing. The payment service takes about 0.30 dollars + 2.9% of
      each sale.

## The page

- [ ] **Title, pitch, description, tags:** ready to paste from [page-draft.md](page-draft.md).
- [ ] **Kind of project: Downloadable.** A paid game can't be of the kind HTML: itch.io says "all HTML5 games on
      itch.io are set up to only take payments as donations". See "The browser build" below.
- [ ] **Pricing: Paid,** with your minimum price. itch.io advises at least 2 dollars, because of the fees. A buyer can pay
      more.
- [ ] **Uploads:** `very-ominous-individual-windows-<version>.zip`, from `build/release/<version>/`, marked **Windows**.
      Never anything from `build/release/check/`: those have the tests inside.
- [ ] **No DRM:** CC BY 3.0 forbids it. itch.io adds none.
- [ ] **Cover:** 630 x 500 (315 x 250 at least). There is none yet: it is still to be made.
- [ ] **Screenshots:** 3 to 5 are advised. Seven are in `build/release/screenshots/`.
- [ ] **Genre and tags:** Platformer, and up to 10 tags.
- [ ] **Languages:** the 12 in the draft. itch.io asks for only those the game really has.
- [ ] **Classification:** there is no age questionnaire in what itch.io documents, only a box for adult content. Not this
      game: cartoon spiders that bite and die, a figure that burns, no blood, words or gambling.
- [ ] **AI disclosure:** below.
- [ ] Say on the page that Windows may warn. The `.exe` is **not signed**, so SmartScreen shows "Windows protected your
      PC" to the first players: More info, then Run anyway. A certificate costs money every year; without one it is only
      this warning. The draft says it.
- [ ] Look at the page as a draft first, with **Visibility: Draft**, download the game from it once and run it. Then Public.

## The browser build

`very-ominous-individual-web-<version>.zip` is ready (`index.html` at its root), but a paid page can't have it as its game. The
choices:

1. **Sell the Windows build only,** and keep this one aside. Suggested: it is what "paid" means on itch.io today.
2. **A free page with the browser game** (kind HTML, donations), and no paid one.
3. **Write to itch.io's support:** their page invites those who want to sell an HTML5 game to do so.

Whether a paid Downloadable page can also show a browser version is not in their documentation: the page's editor will tell.
If you ever use it:

- [ ] Kind of project: HTML. Upload the Web zip and tick **This file will be played in the browser**.
- [ ] Embed in page, viewport **1152 x 648**.
- [ ] **Fullscreen button:** on. The game's own switch in Settings works too.
- [ ] **Click to Play**: leave it on, or browsers may mute the music.
- [ ] **SharedArrayBuffer support:** off, if the page offers it. The build uses one thread and doesn't need it.
- [ ] **Mobile friendly:** off. There are no touch controls.
- itch.io's limits are far: at most 1,000 files, 200 MB each and 500 MB in all. This one has 9 files and 53 MB.

## The AI disclosure

itch.io asks, on the edit page, whether the project contains what generative AI made, and which kinds: graphics, sound, text and
dialogue, code. Code written by a language model counts. For assets it is enforced (undisclosed pages may leave the
listings); for games it asks for it, and a false answer costs the place in the listings.

**A draft of an honest answer: Yes.**

- **Code: yes.** Much of the code since the jam was written by an AI (Claude).
- **Text: yes.** The translations were written by it, and not yet read by native speakers.
- **Graphics: yes.** No image generator was used, but the main character (after your own drawing), walls, trees, fog, objects, spiders and menus are drawn by
  scripts that the AI wrote.
- **Sound: no.** The sounds and the music are by the people named in the credits.

You decide. The draft of the page says the same in its last lines.

## Where this comes from

- [HTML5 games](https://itch.io/docs/creators/html5): limits, viewport, payments.
- [Pricing](https://itch.io/docs/creators/pricing) and [payments](https://itch.io/docs/creators/payments).
- [Getting started](https://itch.io/docs/creators/getting-started): cover, screenshots, tags.
- [Quality guidelines](https://itch.io/docs/creators/quality-guidelines#accurately-tag-your-use-of-generative-ai) and
  [the announcement](https://itch.io/t/4309690/generative-ai-disclosure-tagging): the AI disclosure.

Not in their documentation, as far as was read: SharedArrayBuffer, the largest upload (new accounts have a limit that
support can raise), and the exact words of the boxes, which may differ from those here.
