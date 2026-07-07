# homebrew-bash-pinyin-completion-rs

Unofficial Homebrew tap for [AOSC-Dev/bash-pinyin-completion-rs](https://github.com/AOSC-Dev/bash-pinyin-completion-rs).

This tap is independent of Anthon Open Source Community and AOSC OS.

## Install

```bash
brew tap ALLS-HX2/bash-pinyin-completion-rs
brew trust ALLS-HX2/bash-pinyin-completion-rs
brew install bash-pinyin-completion-rs
```

Load `bash-completion@2` in your Bash startup file if you have not already:

```bash
source "$(brew --prefix)/etc/profile.d/bash_completion.sh"
```

The plugin use `Quanpin` as default. If you like `Shuangpin`, please refer to [upstream's guide](https://github.com/AOSC-Dev/bash-pinyin-completion-rs#configuring-pinyin-schema) to set `PINYIN_COMP_MODE`.

## Automation

- `Tap CI` validates the formula and source build on pushes and pull requests.
- `Check upstream release` runs every day and updates the formula when AOSC-Dev publishes a new stable GitHub release.
- `Build bottles` builds macOS Intel and Apple Silicon bottles, uploads them to this tap repository's GitHub Releases, then writes the bottle block back into the formula.
