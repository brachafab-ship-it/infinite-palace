# CLAUDE.md: infinite-palace

A browser zombie FPS built with three.js. All the code is one file, `index.html`; the images are in `assets/` (built by `tools/build_assets.ps1`, see the ART section in the spec). The game is live at
https://brachafab-ship-it.github.io/infinite-palace/ (GitHub Pages, branch `main`, root).

## Working with the owner

- Reply in **Hebrew**, and use gender-neutral wording. Never assume the user's gender.
- **Free tools only.** Do not use any paid service without explicit approval.
- **GitHub: use the personal account.** This repo belongs to the personal account **brachafab-ship-it**, not to the work
  account bracha-gold. Before you push, switch to the personal account with `gh auth switch -u brachafab-ship-it`.
- Commit and push only when asked. A push to `main` publishes the change to the live site within about a minute.

## Read first

- `README.md`: what the game is, the controls, the levels, the project structure, and how to run it.
- `docs/CONTINUE.md`: where the work stands and what comes next.
- `docs/PROMPT_REBUILD.md`: the full technical spec, with every system, constant and test hook. It still refers to the
  file by its old name, `game/palace.html`. That file is now `index.html`.

## How to change the game

- **Edit method:** `index.html` is about 310KB and 4,200 lines. Edit it with exact-string replace patches: a small Python
  script that asserts `s.count(old) == 1` before it calls `replace`. Write the patch script to a file with the Write tool
  and do not use a heredoc, because Python `'''` breaks bash heredocs.
- **Keep the gameplay constants** listed in `docs/PROMPT_REBUILD.md`.
- **Keep both platforms in mind.** Any input or UI change must work on desktop (keyboard and mouse) and on touch
  (`MOBILE`, `body.mobile`, `#touchUI`).
- **Run the tests after every change.** `bash tools/run_tests.sh` runs them all; pass a name to run a subset. Every line
  must return a result that matches its `expect`.
  - If you add a feature, add a test hook for it: a `#name` option in the URL hash that writes `document.body.dataset.x`.
    Add the new hook to `tools/run_tests.sh`.
- **Look at the result.** Take a screenshot with
  `chrome --headless=new --window-size=1280,720 --virtual-time-budget=7000 --screenshot=out.png "file:///…/index.html#auto&shot&…"`
  (older Chrome versions needed `--use-angle=swiftshader --enable-unsafe-swiftshader` too; current versions hang indefinitely
  with those flags instead — if a headless run ever hangs, that combination is the first thing to suspect and drop)
  and check it visually.
- **Update the docs.** If a feature changes, update `README.md` and `docs/PROMPT_REBUILD.md`.
