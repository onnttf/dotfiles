# dotfiles

macOS dotfiles for Git, Ghostty, fish, and Neovim.

## Set up a new Mac

```sh
git clone https://github.com/onnttf/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./bootstrap.sh
./bootstrap.sh --yes
```

## Sync configuration

```sh
./bootstrap.sh --config
./bootstrap.sh --config --yes
```

Preview by default. Add `--yes` to apply. Run `./bootstrap.sh --help` for options.
