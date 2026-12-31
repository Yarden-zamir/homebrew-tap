# The Mac check

`kitshn / mac` audits, installs from source and tests each formula and cask that
a pull request changes, on macOS. It is a required check of `main` beside
`test-bot (ubuntu-24.04)`, which skips every formula with `depends_on :macos`.

## Where it runs

| Pull request | Where |
| --- | --- |
| A branch of this repo | bigMac, the Mac of the owner, through the subscription `mac` of `kitshn.recipe.ts` |
| The same, when bigMac is offline, low on battery, or did not get its turn in time | GitHub, `.github/workflows/mac-check.yml`, started by kitshn. The check stays the same one |
| A fork | GitHub, the same workflow. Nothing of a fork runs on bigMac |

All of them run `scripts/mac-check.sh`. A change of the subscription counts
after the next deploy of the site. A change of the script counts at once.

## What it compares

The script asks GitHub for the base commit of the pull request and compares with
the commit where both split. It does not look at `main`, because `main` can have
the change already. A pull request that changes a formula fails when the script
did not check every one of them. One that changes none passes at once. When only
the check itself changes, it tries `gh-source`.

A formula needs a `test do` block. Without one, the strict audit fails.

## What keeps bigMac safe

- **A Homebrew of its own**, on a disk image in
  `~/Library/Caches/homebrew-tap-check`. It is at `/Volumes/brew` while the check
  runs. Homebrew can move ready packages only to a path that is not longer than
  `/opt/homebrew`, so a normal folder would mean building Python and LLVM from
  source. Each run starts with an empty Homebrew and keeps only the downloads.
- **Two fences** (`sandbox-exec`). One is around Homebrew, and one, by Homebrew,
  is around each build and test. Nothing in them reads the home of the owner or
  `/opt/homebrew`, writes to `/Applications`, reads the keychain of the owner or opens an app.
  Before each check, the script tries to get out of both and stops if it can.
- **No app starts.** A cask goes into a folder on the image, and the script checks
  its signature. It never uninstalls a cask, because that would ask the running
  app of the owner to quit.
- **It gives way.** It runs with a low priority and at most 6 jobs. While the
  processors are busy it waits for up to 5 minutes, and then takes 3 jobs.
- **It takes turns with the builds of navgator**, for up to 2 hours, and lets the
  checks of its `main` and its releases go first. It holds the shared lock only
  while a formula compiles, and not for downloads, ready packages or formulae that
  only copy files.

The fences stop a formula that goes wrong. They do not stop a person who can push
to this repo, because that person can change the script too.

## By hand

```sh
scripts/mac-check.sh --only navgator   # some
scripts/mac-check.sh --all             # everything
scripts/mac-check.sh 168               # what a pull request changes, in a checkout of it
```
