# Publishing on itch.io: your steps

A free game, played in the browser, that can take donations. Nothing is sold. What itch.io says here was read on its own
pages on 22 December 2026 (links at the end). Nothing was uploaded, and no account was touched.

## 1. Before the page

- [ ] **The pictures that look like yours:** `Art/title.png`, `light.png`, `Art/Player.png` and `playerGameOver.png` (the character is drawn
      after the last two). Did you draw all of them? And which font is the title lettered in: may it be used in a logo? The
      title is on the cover too.
- [ ] **The music, only if you put in a track from Suno:** a game that takes donations needs that allowed by Suno's terms and by the plan you
      had when you made it. Not checked here: read them, and note the plan and the day. Without a track, a drone made by a
      script plays, and there is nothing to do.
- [ ] **The build:** version 1.0.1, `build/release/1.0.1/very-ominous-individual-web-1.0.1.zip`. After any later change, make it again with
      `bash tools/release.sh`. Never upload anything from `build/release/check/`: those have the tests inside.

Everything else is settled: only Godot and the letters are by others, and their notices are in the game, under Credits, Licences.
The whole list is in [CREDITS.md](../../CREDITS.md).

## 2. The account

- [ ] An itch.io account with your e-mail confirmed (yours to make: Claude never signs up or in).
- [ ] **Only to take donations,** choose in the account's settings how you are paid. One of the two:
  - **Collected by itch.io, paid later:** itch.io is the seller and handles VAT. US dollars, paid by PayPal or Payoneer, from 5
    dollars on. It asks for a tax interview, with your tax number and a one-time fee of 3 dollars. For someone outside the US it
    holds back up to 30%, less if there is a treaty.
  - **Direct to you:** your own PayPal or Stripe account. VAT and chargebacks are yours to handle.
- itch.io's share of a donation is yours to choose, 10% if you change nothing. The payment service takes about 0.30 dollars + 2.9%.

To publish first and think about money later, choose **No payments** below: it can be changed afterwards.

## 3. The page

Texts to paste are in [page-draft.md](page-draft.md), in this order.

- [ ] **Title and short description.**
- [ ] **Kind of project: HTML.**
- [ ] **Pricing: $0 or donate** (or No payments). itch.io's browser games can only take donations.
- [ ] **Uploads:** `very-ominous-individual-web-1.0.1.zip`. Tick **This file will be played in the browser**.
- [ ] **Embed options:**
  - Embed in page, viewport **1152 x 648**.
  - **Fullscreen button:** on.
  - **Click to play:** leave it on. Without a click, a browser may keep the music silent.
  - **Mobile friendly:** off. There are no touch controls.
  - **SharedArrayBuffer support:** off, if the page offers it. The game doesn't need it.
- [ ] **Description, genre, tags, languages and inputs.**
- [ ] **AI disclosure: Yes,** for code, text, graphics and sound (section 4).
- [ ] **Cover:** `docs/release/cover.png`, 630 x 500.
- [ ] **Screenshots:** the seven in `docs/marketing/screenshots/`. itch.io advises 3 to 5: 02, 04, 05, 06 and 07 if you want fewer.
- [ ] **Adult content:** no. Cartoon spiders that bite and a figure that burns; no blood, words or gambling.
- [ ] **Visibility: Draft.** Save.

## 4. The AI disclosure

itch.io asks whether the project contains what generative AI made, and which kinds. Your answer is **yes, to all four**:

- **Code:** much of it, since the jam, was written by an AI (Claude).
- **Text:** the translations, not yet read by native speakers.
- **Graphics:** no image generator was used, but the main character (after your drawing), the world, the objects, the menus and the cover are
  drawn by scripts that the AI wrote.
- **Sound:** every sound, and the drone, is made by scripts that the AI wrote. A track from Suno is made by a generator: still yes.

The description ends with the same, in one line. If your track goes in, use the line that names it (page-draft.md has both).

## 5. The last look

- [ ] Open the draft and play it there, with sound and with your pad: start a run, try the fullscreen button, change a volume in Settings, reload
      the page and see that it is kept.
- [ ] Look at the cover small, as it is in a list.
- [ ] **Visibility: Public.**

## Optional: a Windows download

Not decided: should the same page also offer the Windows build, free? Its documentation doesn't say how a browser game's page
shows one; the page's editor will tell. If you want it:

- [ ] Upload `very-ominous-individual-windows-1.0.1.zip`, marked **Windows**, and play it once yourself.
- [ ] Paste the Windows lines of page-draft.md. The `.exe` is not signed, so Windows shows "Windows protected your PC" to the first players.

## Where this comes from

- [HTML5 games](https://itch.io/docs/creators/html5): the kind, the viewport, donations. Its limits are far: 1,000 files, 200 MB each,
  500 MB in all.
- [Pricing](https://itch.io/docs/creators/pricing) and [payments](https://itch.io/docs/creators/payments).
- [Getting started](https://itch.io/docs/creators/getting-started): cover, screenshots, tags.
- [Quality guidelines](https://itch.io/docs/creators/quality-guidelines#accurately-tag-your-use-of-generative-ai) and
  [the announcement](https://itch.io/t/4309690/generative-ai-disclosure-tagging): the AI disclosure.

Not in their documentation, as far as was read: SharedArrayBuffer, whether a free page needs any payment set-up at all, and the exact
words of the boxes, which may differ from those here.
