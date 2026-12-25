# MacSweep, in Blood

A native macOS disk cleaner written in [Blood](https://blood-lang.org) with its `ui` package. It's a rebuild of
an app I first wrote in Swift, then in Rust with Tauri, styled after Blood's own site. Blood is pre-alpha, so treat
this as an experiment and look in the Trash before you empty it.

    ./build.sh            build "build/MacSweep Blood.app"
    ./build.sh install    also put it in /Applications and open it
    blood test            unit and window tests
    scripts/engine-e2e.sh the real engine on throwaway files (Trash, links, clones, quitting mid-sweep)
    scripts/shots.sh out "0,1240,820,none"   draw a page into a PNG without a window
    scripts/check.sh      typecheck with short errors

Needs Blood 0.0.22 and Xcode's command line tools. Give the app Full Disk Access to see everything; without it, app
caches, logs and leftovers are skipped so macOS doesn't ask about each app.

## How it's built

One binary is both the window and the engine. Every job (`macsweep scan`, `junk`, `twins`, `apps`, `find`, `sweep`,
`back`) runs as a child process that prints progress and saves its result in
`~/Library/Application Support/MacSweep Blood`. A crash or a stop never takes the window down, and each job works from a
terminal too (`macsweep help`).

| File | What's in it |
|---|---|
| `src/rules.blood` | what may be removed and what counts as rebuildable. Pure and tested. |
| `src/sweep.blood` | the only code that removes anything; checks every path again |
| `src/scan.blood`, `tree.blood` | parallel disk walk and the saved tree |
| `src/junk.blood`, `twins.blood`, `apps.blood`, `find.blood`, `trends.blood` | the other jobs |
| `src/state.blood` | what the window knows and how messages change it; no drawing, no system calls |
| `src/draw.blood`, `theme.blood`, `squarify.blood` | the window |
| `src/app.blood` | event loop and the child process |
| `native/shim.m` | Trash, APFS clone ids, disk capacity, Full Disk Access check, app info |

## Rules it keeps

- Everything goes to the Trash. Only things directly in the Trash are deleted for good.
- macOS, essential folders, keys, and anything inside an app or a git repository's `.git` are refused by the engine, not just hidden.
- `node_modules` and friends count as rebuildable only inside your own projects, never in apps or hidden tool folders.
- Nothing is ever downloaded from iCloud: files that live only there are skipped.
- Duplicates never come from repositories, apps or photo libraries, and the last copy can't be chosen.

## Fonts

Anton and OpenMono (converted from the subsets on Blood's site), both under the SIL Open Font License; see `assets/fonts`.
