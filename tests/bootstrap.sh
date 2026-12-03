#!/bin/bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
export HOME="$scratch/home with spaces"
export PATH="$scratch/bin:/usr/bin:/bin:/usr/sbin:/sbin"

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

mkdir -p "$HOME/.config/fish/functions" "$scratch/bin"
git_config="$HOME/.gitconfig"
local_function="$HOME/.config/fish/functions/.local-example.fish"
printf '[user]\n    name = Local Fixture\n' >"$git_config"
cp "$git_config" "$scratch/original"
printf 'function local_example\nend\n' >"$local_function"

/bin/bash -n "$repo/bootstrap.sh"
plan="$(bootstrap)"
contains "$plan" "preview only"
if [[ -x /opt/homebrew/bin/brew && "$(uname -m)" == "arm64" ]]; then
    contains "$plan" "homebrew already installed at /opt/homebrew/bin/brew"
fi
[[ ! -e "$HOME/.ssh" && ! -e "$HOME/.zprofile" ]]
plan="$(bootstrap --config)"
contains "$plan" "backup-only"
contains "$plan" "$local_function"
if [[ "$plan" == *"Local Fixture"* || "$plan" == *"==> homebrew"* ]]; then
    printf 'Unexpected contents in the config-only preview\n%s\n' "$plan" >&2
    exit 1
fi
diff_plan="$(bootstrap --config --diff)"
contains "$diff_plan" "-    name = Local Fixture"
cmp "$git_config" "$scratch/original"
[[ -f "$local_function" && ! -e "$HOME/.config/nvim" ]]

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

mkdir "$HOME/..gitconfig.dotfiles-lock"
contains "$(expect_failure --config --yes)" "could not lock"
cmp "$git_config" "$scratch/original"
rmdir "$HOME/..gitconfig.dotfiles-lock"
if [[ -n "$(find "$HOME" \( -name '*.bak.*' -o -name '.dotfiles-stage.*' -o -name '*.dotfiles-lock' \) -print)" ]]; then
    printf 'Unexpected backup, stage, or lock after a failed deployment\n' >&2
    exit 1
fi

bootstrap --config --yes >/dev/null
cmp "$git_config" "$repo/git/gitconfig"
cmp "$HOME/.config/nvim/init.lua" "$repo/nvim/init.lua"
[[ ! -e "$local_function" && ! -e "$HOME/.ssh" && ! -e "$HOME/.zprofile" ]]
shopt -s nullglob
git_backups=("$git_config".bak.*)
fish_backups=("$HOME/.config/fish/functions".bak.*)
[[ "${#git_backups[@]}" -eq 1 && "${#fish_backups[@]}" -eq 1 ]]
cmp "${git_backups[0]}" "$scratch/original"
[[ -f "${fish_backups[0]}/${local_function##*/}" ]]
contains "$(bootstrap --config --yes)" "nothing to change"

ghostty_config="$HOME/.config/ghostty/config.ghostty"
mv "$ghostty_config" "$scratch/ghostty-original"
ln -s "$scratch/ghostty-original" "$ghostty_config"
contains "$(expect_failure --config --yes)" "configuration path is a symlink"
[[ -L "$ghostty_config" ]]

mkdir "$scratch/incomplete"
cp "$repo/bootstrap.sh" "$scratch/incomplete/"
if incomplete_plan="$(/bin/bash "$scratch/incomplete/bootstrap.sh" --config --yes 2>&1)"; then
    printf 'Expected an incomplete checkout to fail\n' >&2
    exit 1
fi
contains "$incomplete_plan" "configuration source missing"
cmp "$git_config" "$repo/git/gitconfig"

printf 'Bootstrap regression checks passed.\n'
