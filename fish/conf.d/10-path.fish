# -g keeps PATH changes out of universal variables. -m moves an existing entry,
# so this order wins even when a parent process already set PATH.

# Homebrew ahead of /usr/bin so its git, curl, etc. are used.
fish_add_path -g -m /opt/homebrew/bin /opt/homebrew/sbin

set -gx BUN_INSTALL "$HOME/.bun"
fish_add_path -g "$HOME/.local/bin" "$HOME/go/bin" "$BUN_INSTALL/bin"

# Docker Desktop CLI tools, appended after system paths.
fish_add_path -g -a "$HOME/.docker/bin"
