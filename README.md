# Yarden-zamir's tap
`brew tap yarden-zamir/tap`

Browse, filter and copy install commands at **[brew.yarden-zamir.com](https://brew.yarden-zamir.com)**.

<!-- project_table_start -->
| Project                                                                  | Description                                                             | Install                           |
| ------------------------------------------------------------------------ | ----------------------------------------------------------------------- | --------------------------------- |
| [aism](https://github.com/Yarden-zamir/aism)                             | Browse, search, and resume Claude Code and opencode sessions with fzf   | `brew install aism`               |
| [bookmarkctl](https://github.com/Yarden-zamir/bookmarkctl)               | Control Chrome bookmarks through a local FastAPI queue and CLI          | `brew install bookmarkctl`        |
| [claude-mcp-call](https://github.com/Yarden-zamir/claude-mcp-call)       | Call and watch MCP tools through Claude Code, with no model call        | `brew install claude-mcp-call`    |
| [gh-source](https://github.com/Yarden-zamir/gh-source)                   | Plugin manager for people who don't like plugin managers                | `brew install gh-source`          |
| [issuegator](https://github.com/Yarden-zamir/issuegator)                 | Rust TUI GitHub issue explorer for the current repository               | `brew install issuegator`         |
| [kitshn1](https://github.com/Yarden-zamir/kitshn-1)                      | Small VPS deployment system for GitHub repos                            | `brew install kitshn1`            |
| [navgator](https://github.com/Yarden-zamir/navgator)                     | Everything you can open, one key away                                   | `brew install navgator`           |
| [sessiongator](https://github.com/Yarden-zamir/sessiongator)             | Rust TUI browser for AI coding sessions                                 | `brew install sessiongator`       |
| [watch-slack](https://github.com/Yarden-zamir/watch-slack)               | Wait for Slack replies, reactions, DMs and mentions with no model calls | `brew install watch-slack`        |
| [wrap](https://github.com/Yarden-zamir/WRAP)                             | Generates 'wraps' for functions in any language using 'processors'      | `brew install wrap`               |
| [zsh-act-completion](https://github.com/Yarden-zamir/zsh-act-completion) | Zsh completions for act (for github)                                    | `brew install zsh-act-completion` |
<!-- project_table_end -->

## How do I install these formulae?

```sh
brew trust --formula yarden-zamir/tap/<formula>
brew install yarden-zamir/tap/<formula>
```

Homebrew installs from a tap only after you trust it. To trust all of it, run `brew tap yarden-zamir/tap` and `brew trust --tap yarden-zamir/tap`, and then `brew install <formula>`.

## Tinycast for Apple silicon

[Tinycast Fork](https://github.com/Yarden-zamir/biggercast) adds native key remapping on macOS 26 and newer.
It uses the same app path and preferences as Tinycast. Quit Tinycast and back up the app before switching.
If Homebrew manages the original, run `brew uninstall --cask tinycast` without `--zap` to keep preferences.

```sh
brew trust --cask yarden-zamir/tap/tinycast-fork
brew install --cask yarden-zamir/tap/tinycast-fork
brew upgrade --cask yarden-zamir/tap/tinycast-fork
```

The fork is self-signed. macOS may ask for permissions again. iCloud sync is unavailable.
Use Homebrew for updates. Run `brew livecheck --cask yarden-zamir/tap/tinycast-fork` to compare the tap with fork releases.

## Checks

Each pull request that changes a formula or a cask is audited, built from source and tested [on a Mac](docs/mac-check.md) and on Linux before it merges.

## Documentation

`brew help`, `man brew` or check [Homebrew's documentation](https://docs.brew.sh).
