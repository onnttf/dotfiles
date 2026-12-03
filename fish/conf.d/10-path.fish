set -l brew_prefix /usr/local
if test (uname -m) = arm64
    set brew_prefix /opt/homebrew
end
fish_add_path -g -m "$brew_prefix/bin" "$brew_prefix/sbin"

set -gx BUN_INSTALL "$HOME/.bun"
fish_add_path -g "$HOME/.local/bin" "$HOME/go/bin" "$BUN_INSTALL/bin"

fish_add_path -g -a "$HOME/.docker/bin"
