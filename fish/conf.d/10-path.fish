set -l brew_prefix /usr/local
test -d /opt/homebrew; and set brew_prefix /opt/homebrew
fish_add_path -g -m "$brew_prefix/bin" "$brew_prefix/sbin"

set -gx BUN_INSTALL "$HOME/.bun"
fish_add_path -g "$HOME/.local/bin" "$HOME/go/bin" "$BUN_INSTALL/bin"
