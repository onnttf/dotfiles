# dotfiles

macOS dotfiles for Git, Ghostty, fish, and Neovim.

## Usage

```sh
git clone https://github.com/onnttf/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./bootstrap.sh
```

Bootstrap shows its plan first and applies it only after you type `yes`.

## What bootstrap does

- Installs Homebrew and the packages in `Brewfile`.
- Sets fish as the default shell.
- Creates an SSH key if none exists.
- Copies `git`, `ghostty`, `fish/conf.d`, `fish/functions`, and `nvim` into place.

Existing files are moved to a `.bak.<timestamp>` backup before being replaced. Directories are replaced as a whole, so restore any machine-only files from the backup afterwards.

## Keeping in sync

Sync is manual and copy-based:

- Edited the repository: run `./bootstrap.sh`.
- Edited the deployed files: copy the shared parts back into the repository.

Keep passwords, work settings, and other machine-specific configuration out of the repository.
