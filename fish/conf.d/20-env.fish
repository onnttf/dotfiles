set -gx HOMEBREW_NO_ENV_HINTS 1

if command -q nvim
    set -gx EDITOR nvim
    set -gx VISUAL nvim
    set -gx MANPAGER 'nvim +Man!'
    set -gx MANWIDTH 999
end
