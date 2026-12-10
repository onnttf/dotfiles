#!/bin/bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
export HOME="$scratch/home with spaces"
export PATH="$scratch/bin:/usr/bin:/bin:/usr/sbin:/sbin"
unset XDG_CONFIG_HOME GIT_CONFIG_GLOBAL

bootstrap() {
    /bin/bash "$repo/bootstrap.sh" "$@"
}

contains() {
    if ! grep -Fq -- "$2" <<<"$1"; then
        printf 'Expected output to contain %s\n%s\n' "$2" "$1" >&2
        exit 1
    fi
}

expect_failure() {
    local result
    if result="$(bootstrap "$@" 2>&1)"; then
        printf 'Expected bootstrap to fail\n%s\n' "$result" >&2
        exit 1
    fi
    printf '%s\n' "$result"
}

mkdir -p "$HOME/.config/fish/functions" "$HOME/.config/fish/conf.d" "$HOME/.config/git" "$HOME/.config/nvim/lua" "$scratch/bin"
git_config="$HOME/.config/git/config"
local_git="$HOME/.gitconfig"
local_function="$HOME/.config/fish/functions/.local-example.fish"
local_fish="$HOME/.config/fish/config.fish"
local_snippet="$HOME/.config/fish/conf.d/90-local.fish"
shared_snippet="$HOME/.config/fish/conf.d/40-shortcuts.fish"
printf '[user]\n    name = Legacy Shared Fixture\n' >"$git_config"
cp "$git_config" "$scratch/original"
cp "$repo/git/gitconfig" "$local_git"
printf '\n[core]\n    editor = local-editor\n[includeIf "gitdir:~/work/"]\n    path = ~/.gitconfig-work\n' >>"$local_git"
cp "$local_git" "$scratch/local-git"
mkdir -p "$HOME/work/project"
git -C "$HOME/work/project" init -q
printf '[user]\n    name = Work Fixture\n' >"$HOME/.gitconfig-work"
printf 'function local_example\nend\n' >"$local_function"
printf 'abbr --add workstation cd\n' >"$local_fish"
printf 'set -gx LOCAL_FIXTURE yes\n' >"$local_snippet"
printf 'abbr --add old_shortcut cd\n' >"$shared_snippet"
cp "$shared_snippet" "$scratch/old-shortcuts"
local_nvim="$HOME/.config/nvim/lua/local-fixture.lua"
nvim_init="$HOME/.config/nvim/init.lua"
printf 'return {}\n' >"$local_nvim"
cp "$local_nvim" "$scratch/local-nvim"
printf 'vim.g.fixture = true\n' >"$nvim_init"
cp "$nvim_init" "$scratch/old-nvim"

/bin/bash -n "$repo/bootstrap.sh"
plan="$(bootstrap)"
contains "$plan" "preview only"
if [[ -x /opt/homebrew/bin/brew && "$(uname -m)" == "arm64" ]]; then
    contains "$plan" "Homebrew already installed at /opt/homebrew/bin/brew"
fi
[[ ! -e "$HOME/.ssh" && ! -e "$HOME/.zprofile" ]]
plan="$(bootstrap --config)"
contains "$plan" "$git_config"
contains "$plan" "$shared_snippet"
if [[ "$plan" == *"Legacy Shared Fixture"* || "$plan" == *"==> homebrew"* ||
      "$plan" == *"$local_function"* || "$plan" == *"$local_git"* || "$plan" == *"$local_nvim"* ]]; then
    printf 'Unexpected contents in the config-only preview\n%s\n' "$plan" >&2
    exit 1
fi
cmp "$git_config" "$scratch/original"
[[ -f "$local_function" ]]
cmp "$nvim_init" "$scratch/old-nvim"

cat >"$scratch/bin/ditto" <<'EOF'
#!/bin/bash
printf 'partial copy\n' >"$2"
exit 1
EOF
chmod +x "$scratch/bin/ditto"
contains "$(expect_failure --config --yes)" "could not stage configuration"
cmp "$git_config" "$scratch/original"
rm "$scratch/bin/ditto"

cat >"$scratch/bin/mv" <<'EOF'
#!/bin/bash
case "${3:-}" in
    */.dotfiles-stage.*/*) exit 1 ;;
esac
exec /bin/mv "$@"
EOF
chmod +x "$scratch/bin/mv"
contains "$(expect_failure --config --yes)" "restored: $git_config"
cmp "$git_config" "$scratch/original"
rm "$scratch/bin/mv"

mkdir "$HOME/.config/git/.config.dotfiles-lock"
contains "$(expect_failure --config --yes)" "could not lock"
cmp "$git_config" "$scratch/original"
rmdir "$HOME/.config/git/.config.dotfiles-lock"
if [[ -n "$(find "$HOME" \( -name '*.bak.*' -o -name '.dotfiles-stage.*' -o -name '*.dotfiles-lock' \) -print)" ]]; then
    printf 'Unexpected backup, stage, or lock after a failed deployment\n' >&2
    exit 1
fi

bootstrap --config --yes >/dev/null
cmp "$git_config" "$repo/git/gitconfig"
cmp "$local_git" "$scratch/local-git"
[[ "$(git config --global --get core.editor)" == local-editor ]]
[[ "$(git -C "$HOME/work/project" config --get user.name)" == "Work Fixture" ]]
cmp "$HOME/.config/nvim/init.lua" "$repo/nvim/init.lua"
cmp "$local_nvim" "$scratch/local-nvim"
[[ -f "$local_function" && -f "$local_fish" && -f "$local_snippet" &&
   ! -e "$HOME/.ssh" && ! -e "$HOME/.zprofile" ]]
cmp "$shared_snippet" "$repo/fish/conf.d/40-shortcuts.fish"
shopt -s nullglob
git_backups=("$git_config".bak.*)
fish_backups=("$shared_snippet".bak.*)
nvim_backups=("$nvim_init".bak.*)
[[ "${#git_backups[@]}" -eq 1 && "${#fish_backups[@]}" -eq 1 && "${#nvim_backups[@]}" -eq 1 ]]
cmp "${git_backups[0]}" "$scratch/original"
cmp "${fish_backups[0]}" "$scratch/old-shortcuts"
cmp "${nvim_backups[0]}" "$scratch/old-nvim"
contains "$(bootstrap --config --yes)" "nothing to change"

printf 'function mkcd\nend\n' >"$HOME/.config/fish/functions/mkcd.fish"
cp "$HOME/.config/fish/functions/mkcd.fish" "$scratch/changed-mkcd"
cat >"$scratch/bin/mv" <<'EOF'
#!/bin/bash
case "${3:-}" in
    */.dotfiles-stage.*/mkcd.fish) exit 1 ;;
esac
exec /bin/mv "$@"
EOF
chmod +x "$scratch/bin/mv"
contains "$(expect_failure --config --yes)" "restored: $HOME/.config/fish/functions/mkcd.fish"
cmp "$HOME/.config/fish/functions/mkcd.fish" "$scratch/changed-mkcd"
rm "$scratch/bin/mv"
bootstrap --config --yes >/dev/null
cmp "$HOME/.config/fish/functions/mkcd.fish" "$repo/fish/functions/mkcd.fish"
contains "$(bootstrap --config --yes)" "nothing to change"

ghostty_config="$HOME/.config/ghostty/config.ghostty"
mv "$ghostty_config" "$scratch/ghostty-original"
ln -s "$scratch/ghostty-original" "$ghostty_config"
contains "$(expect_failure --config --yes)" "configuration path is a symlink"
[[ -L "$ghostty_config" ]]
mv -f "$scratch/ghostty-original" "$ghostty_config"

fish_function="$HOME/.config/fish/functions/mkcd.fish"
mv "$fish_function" "$scratch/mkcd-original"
ln -s "$scratch/mkcd-original" "$fish_function"
contains "$(expect_failure --config --yes)" "configuration path is a symlink"
[[ -L "$fish_function" ]]
mv -f "$scratch/mkcd-original" "$fish_function"

fish_dir="$HOME/.config/fish/functions"
mv "$fish_dir" "$scratch/fish-functions"
ln -s "$scratch/fish-functions" "$fish_dir"
contains "$(expect_failure --config --yes)" "configuration path is a symlink"
[[ -L "$fish_dir" ]]
rm "$fish_dir"
mv "$scratch/fish-functions" "$fish_dir"

nvim_lua="$HOME/.config/nvim/lua"
mv "$nvim_lua" "$scratch/nvim-lua"
touch "$nvim_lua"
contains "$(expect_failure --config --yes)" "configuration destination must be a directory"
rm "$nvim_lua"
mv "$scratch/nvim-lua" "$nvim_lua"

mkdir "$scratch/incomplete"
cp "$repo/bootstrap.sh" "$scratch/incomplete/"
if incomplete_plan="$(/bin/bash "$scratch/incomplete/bootstrap.sh" --config --yes 2>&1)"; then
    printf 'Expected an incomplete checkout to fail\n' >&2
    exit 1
fi
contains "$incomplete_plan" "configuration source missing"
cmp "$git_config" "$repo/git/gitconfig"

(
    export HOME="$scratch/fresh"
    export XDG_CONFIG_HOME="$scratch/xdg config"
    mkdir -p "$HOME"
    contains "$(bootstrap --config)" "$XDG_CONFIG_HOME/git/config"
    [[ ! -e "$XDG_CONFIG_HOME" ]]
    bootstrap --config --yes >/dev/null
    cmp "$XDG_CONFIG_HOME/git/config" "$repo/git/gitconfig"
    cmp "$XDG_CONFIG_HOME/git/ignore" "$repo/git/ignore"
    cmp "$XDG_CONFIG_HOME/fish/functions/mkcd.fish" "$repo/fish/functions/mkcd.fish"
    cmp "$XDG_CONFIG_HOME/ghostty/config.ghostty" "$repo/ghostty/config.ghostty"
    cmp "$XDG_CONFIG_HOME/nvim/init.lua" "$repo/nvim/init.lua"
    [[ ! -e "$HOME/.gitconfig" && ! -e "$HOME/.config" ]]
    [[ "$(git config --global --get user.name)" == "$(git config --file "$repo/git/gitconfig" --get user.name)" ]]
    contains "$(bootstrap --config --yes)" "nothing to change"
)

printf 'Bootstrap regression checks passed\n'
