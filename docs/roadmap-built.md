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

## B. Small improvements

## C. Bigger improvements

## D. New features (last)

## E. Lower priority for now

## Loose ends
