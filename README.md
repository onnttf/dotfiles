# dotfiles

macOS configuration for Git, Ghostty, fish, and Neovim.

## Installation

```sh
git clone https://github.com/onnttf/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./bootstrap.sh                 # Preview the installation plan
./bootstrap.sh --yes            # Apply the installation plan
```

## Configuration sync

```sh
./bootstrap.sh --config         # Preview configuration changes
./bootstrap.sh --config --yes    # Apply configuration changes
```

Before replacing a file, the bootstrap script creates a backup named `<file>.bak.<timestamp>`.

## Machine-specific configuration

- **Git:** Keep machine-specific settings in `~/.gitconfig`.
- **fish:** Keep machine-specific settings in `~/.config/fish/config.fish` or `conf.d/`.
