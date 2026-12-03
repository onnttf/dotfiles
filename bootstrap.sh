#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

[[ "$(uname)" == "Darwin" ]] || {
    printf "error: this script requires macOS\n" >&2
    exit 1
}

if [[ -t 1 ]]; then
    BOLD=$'\033[1m'
    BLUE=$'\033[0;34m'
    NC=$'\033[0m'
else
    BOLD=''
    BLUE=''
    NC=''
fi

info() { printf " · %s\n" "$*"; }
success() { printf " ✓ %s\n" "$*"; }
warn() { printf " ! %s\n" "$*"; }
error() { printf " ✗ %s\n" "$*" >&2; }
header() { printf "\n%s==> %s%s\n" "${BOLD}${BLUE}" "$*" "${NC}"; }

usage() {
    cat <<'EOF'
Usage: bootstrap.sh [--config] [--diff] [--yes]

By default, show the plan without applying it.

  --config    Limit the plan to configuration files from an existing checkout.
  --diff      Include content diffs for changed configuration files.
  --yes       Apply the plan without prompting.
  -h, --help  Show this help.
EOF
}

CONFIG_ONLY=0
APPLY=0
SHOW_DIFF=0
for option in "$@"; do
    case "$option" in
        --config) CONFIG_ONLY=1 ;;
        --diff) SHOW_DIFF=1 ;;
        --yes) APPLY=1 ;;
        -h|--help) usage; exit 0 ;;
        *) error "unknown option: $option"; usage >&2; exit 2 ;;
    esac
done

DOTFILES_REPO="https://github.com/onnttf/dotfiles.git"
BREW_PREFIX=$([[ "$(uname -m)" == "arm64" ]] && echo "/opt/homebrew" || echo "/usr/local")
BREW="$BREW_PREFIX/bin/brew"
FISH_PATH="${BREW_PREFIX}/bin/fish"
SSH_KEY="$HOME/.ssh/id_ed25519"

PLAN_HOME=()
PLAN_SHELL=()
PLAN_SSH=()
PLAN_CONFIG=()
CHANGE_COUNT=0

NEED_CLONE=0
NEED_INSTALL_HOMEBREW=0
NEED_ZPROFILE_BREW=0
NEED_PACKAGES=0
NEED_FISH_SHELLS=0
NEED_CHSH=0
NEED_SSH_DIR=0
NEED_SSH_KEY=0

CONFIG_SRC=()
CONFIG_DEST=()
CONFIG_ACTION=()
CONFIG_BACKUP=()

add_plan() {
    local group="$1"
    local kind="$2"
    local message="$3"
    local line

    line="$(printf "%-6s %s" "$kind" "$message")"

    case "$group" in
        homebrew) PLAN_HOME+=("$line") ;;
        shell) PLAN_SHELL+=("$line") ;;
        ssh) PLAN_SSH+=("$line") ;;
        config) PLAN_CONFIG+=("$line") ;;
        *) error "unknown plan group: $group"; exit 1 ;;
    esac

    if [[ "$kind" == "do" || "$kind" == "warn" ]]; then
        CHANGE_COUNT=$((CHANGE_COUNT + 1))
    fi
}

print_group() {
    local title="$1"
    shift

    [[ "$#" -gt 0 ]] || return 0

    header "$title"
    local line
    for line in "$@"; do
        printf " %s\n" "${line//$'\n'/$'\n '}"
    done
}

print_plan() {
    header "planned operations"
    info "dotfiles root: $DOTFILES_DIR"

    print_group "homebrew" ${PLAN_HOME[@]+"${PLAN_HOME[@]}"}
    print_group "fish shell" ${PLAN_SHELL[@]+"${PLAN_SHELL[@]}"}
    print_group "ssh key" ${PLAN_SSH[@]+"${PLAN_SSH[@]}"}
    print_group "config files" ${PLAN_CONFIG[@]+"${PLAN_CONFIG[@]}"}
}

plan_clone_or_exec() {
    if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]:-}" ]]; then
        DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
        return 0
    fi

    DOTFILES_DIR="$HOME/.dotfiles"

    if [[ -d "$DOTFILES_DIR" ]]; then
        exec bash "$DOTFILES_DIR/bootstrap.sh" "$@"
    fi

    if [[ "$CONFIG_ONLY" -eq 1 ]]; then
        error "--config requires an existing dotfiles checkout"
        exit 1
    fi

    NEED_CLONE=1
    add_plan homebrew do "clone $DOTFILES_REPO -> $DOTFILES_DIR"
}

apply_clone_or_exec() {
    [[ "$NEED_CLONE" -eq 1 ]] || return 0

    header "clone dotfiles"
    git clone "$DOTFILES_REPO" "$DOTFILES_DIR"
    exec bash "$DOTFILES_DIR/bootstrap.sh" "$@"
}

plan_homebrew() {
    if [[ -x "$BREW" ]]; then
        add_plan homebrew skip "homebrew already installed at $BREW"
    else
        NEED_INSTALL_HOMEBREW=1
        add_plan homebrew do "install homebrew"
    fi

    if grep -qF "brew shellenv" "$HOME/.zprofile" 2>/dev/null; then
        add_plan homebrew skip "brew shellenv already present in $HOME/.zprofile"
    else
        NEED_ZPROFILE_BREW=1
        add_plan homebrew do "append brew shellenv to $HOME/.zprofile"
    fi

    if [[ "$APPLY" -eq 0 && "$NEED_INSTALL_HOMEBREW" -eq 0 ]]; then
        add_plan homebrew check "check $DOTFILES_DIR/Brewfile and install missing packages if needed"
    elif [[ "$NEED_INSTALL_HOMEBREW" -eq 0 ]] && "$BREW" bundle check --file "$DOTFILES_DIR/Brewfile" >/dev/null 2>&1; then
        add_plan homebrew skip "Brewfile packages already installed"
    else
        NEED_PACKAGES=1
        add_plan homebrew do "run brew bundle --file $DOTFILES_DIR/Brewfile"
    fi
}

apply_homebrew() {
    header "homebrew"

    if [[ "$NEED_INSTALL_HOMEBREW" -eq 1 ]]; then
        local tmp_brew
        tmp_brew="$(mktemp -t install_brew.XXXXXX)"
        trap 'rm -f "$tmp_brew"' EXIT
        curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$tmp_brew"
        bash "$tmp_brew"
        trap - EXIT
        rm -f "$tmp_brew"
    fi

    local brew_env
    brew_env="$("$BREW" shellenv)"
    eval "$brew_env"
    success "homebrew ready at ${BREW_PREFIX}"

    if [[ "$NEED_ZPROFILE_BREW" -eq 1 ]]; then
        printf 'eval "$(%s shellenv)"\n' "$BREW" >>"$HOME/.zprofile"
    fi

    header "packages"
    if [[ "$NEED_PACKAGES" -ne 1 ]]; then
        success "packages already installed"
        return 0
    fi

    "$BREW" bundle --file "$DOTFILES_DIR/Brewfile"
}

plan_fish_shell() {
    if [[ -x "$FISH_PATH" ]]; then
        add_plan shell skip "fish exists at $FISH_PATH"
    else
        add_plan shell warn "fish not found at $FISH_PATH; apply will stop if Brewfile does not install it"
    fi

    if grep -qxF -- "$FISH_PATH" /etc/shells 2>/dev/null; then
        add_plan shell skip "$FISH_PATH already present in /etc/shells"
    else
        NEED_FISH_SHELLS=1
        add_plan shell do "append $FISH_PATH to /etc/shells"
    fi

    local current_shell
    current_shell="$(dscl . -read ~/ UserShell 2>/dev/null | awk '{print $2}' || true)"

    if [[ "$current_shell" == "$FISH_PATH" ]]; then
        add_plan shell skip "default shell already fish"
    else
        NEED_CHSH=1
        add_plan shell do "change default shell to $FISH_PATH"
    fi
}

apply_fish_shell() {
    header "fish shell"

    if [[ ! -x "$FISH_PATH" ]]; then
        error "fish not found at $FISH_PATH"
        exit 1
    fi

    if [[ "$NEED_FISH_SHELLS" -eq 1 ]]; then
        echo "$FISH_PATH" | sudo tee -a /etc/shells >/dev/null
    fi

    if [[ "$NEED_CHSH" -eq 1 ]]; then
        if chsh -s "$FISH_PATH"; then
            success "default shell set to fish"
        else
            warn "could not change default shell; run manually: chsh -s $FISH_PATH"
        fi
    else
        success "default shell already fish"
    fi
}

plan_ssh_key() {
    if [[ -d "$HOME/.ssh" ]]; then
        add_plan ssh skip "$HOME/.ssh exists"
    else
        NEED_SSH_DIR=1
        add_plan ssh do "create $HOME/.ssh with 700 permissions"
    fi

    if [[ -f "$SSH_KEY" ]]; then
        add_plan ssh skip "ssh key exists at $SSH_KEY"
    else
        NEED_SSH_KEY=1
        add_plan ssh do "generate ed25519 ssh key at $SSH_KEY"
    fi
}

apply_ssh_key() {
    header "ssh key"

    if [[ "$NEED_SSH_DIR" -eq 1 || ! -d "$HOME/.ssh" ]]; then
        mkdir -p "$HOME/.ssh"
    fi
    chmod 700 "$HOME/.ssh"

    if [[ "$NEED_SSH_KEY" -eq 1 ]]; then
        info "generating ssh key at $SSH_KEY"

        if ssh-keygen -t ed25519 -f "$SSH_KEY" -C "$USER@$(hostname)" -N ""; then
            success "ssh key generated"
        else
            error "failed to generate ssh key"
        fi
    else
        success "ssh key exists at $SSH_KEY"
    fi

    if [[ -f "${SSH_KEY}.pub" ]]; then
        info "public key:"
        while IFS= read -r line; do
            info " $line"
        done <"${SSH_KEY}.pub"
    fi
}

config_backup_path() {
    local base="${1}.bak.$(date +%Y%m%d%H%M%S)"
    local candidate="$base"
    local suffix=0

    while [[ -e "$candidate" || -L "$candidate" ]]; do
        suffix=$((suffix + 1))
        candidate="${base}.${suffix}"
    done

    printf '%s\n' "$candidate"
}

describe_config_changes() {
    local src="$1"
    local dest="$2"
    local entry counterpart status

    if [[ ! -e "$src" && ! -L "$src" ]]; then
        printf '  %-12s %s\n' "backup-only" "$dest"
    elif [[ ! -e "$dest" && ! -L "$dest" ]]; then
        printf '  %-12s %s\n' "add" "$dest"
    elif [[ -L "$src" && -L "$dest" ]]; then
        local src_link dest_link
        src_link="$(readlink "$src")" || return 1
        dest_link="$(readlink "$dest")" || return 1
        if [[ "$src_link" != "$dest_link" ]]; then
            printf '  %-12s %s\n' "change" "$dest"
        fi
    elif [[ -L "$src" || -L "$dest" ]]; then
        printf '  %-12s %s\n' "replace type" "$dest"
    elif [[ -d "$src" && -d "$dest" ]]; then
        if [[ ! -r "$src" || ! -x "$src" || ! -r "$dest" || ! -x "$dest" ]]; then
            error "cannot read configuration directories: $src and $dest"
            return 1
        fi
        for entry in "$src"/*; do
            describe_config_changes "$entry" "$dest/${entry##*/}" || return 1
        done
        for entry in "$dest"/*; do
            counterpart="$src/${entry##*/}"
            if [[ ! -e "$counterpart" && ! -L "$counterpart" ]]; then
                printf '  %-12s %s\n' "backup-only" "$entry"
            fi
        done
    elif [[ -f "$src" && -f "$dest" ]]; then
        if cmp -s "$src" "$dest"; then
            return 0
        else
            status=$?
        fi
        if [[ "$status" -ne 1 ]]; then
            error "could not compare $src and $dest"
            return 1
        fi
        printf '  %-12s %s\n' "change" "$dest"
        if [[ "$SHOW_DIFF" -eq 1 ]]; then
            diff -u "$dest" "$src" || [[ "$?" -eq 1 ]] || return 1
        fi
    else
        printf '  %-12s %s\n' "replace type" "$dest"
    fi
}

plan_config_copy() {
    local src="$1"
    local dest="$2"
    local action="create"
    local backup=""
    local details

    if [[ ! -e "$src" ]]; then
        error "configuration source missing: $src"
        exit 1
    fi

    if [[ -L "$dest" ]]; then
        error "configuration path is a symlink: $dest; handle it manually before deploying"
        exit 1
    fi

    if [[ ! -e "$dest" ]]; then
        add_plan config do "copy $src -> $dest"
    else
        if ! details="$(shopt -s dotglob nullglob; describe_config_changes "$src" "$dest")"; then
            error "could not plan configuration deployment for $dest"
            exit 1
        fi
        if [[ -z "$details" ]]; then
            action="skip"
            add_plan config skip "$dest already matches $src"
        else
            action="replace"
            backup="$(config_backup_path "$dest")"
            add_plan config do "backup $dest -> $backup; copy $src -> $dest"
            PLAN_CONFIG+=("$details")
        fi
    fi

    CONFIG_SRC+=("$src")
    CONFIG_DEST+=("$dest")
    CONFIG_ACTION+=("$action")
    CONFIG_BACKUP+=("$backup")
}

plan_config_files() {
    plan_config_copy "$DOTFILES_DIR/git/gitconfig" "$HOME/.gitconfig"
    plan_config_copy "$DOTFILES_DIR/git/ignore" "$HOME/.config/git/ignore"
    plan_config_copy "$DOTFILES_DIR/ghostty/config.ghostty" "$HOME/.config/ghostty/config.ghostty"
    plan_config_copy "$DOTFILES_DIR/fish/conf.d" "$HOME/.config/fish/conf.d"
    plan_config_copy "$DOTFILES_DIR/fish/functions" "$HOME/.config/fish/functions"
    plan_config_copy "$DOTFILES_DIR/nvim" "$HOME/.config/nvim"
}

apply_config_copy() (
    local src="$1" dest="$2" action="$3" backup="$4"
    local parent stage staged lock
    parent="$(dirname "$dest")"

    mkdir -p "$parent"
    stage="$(mktemp -d "$parent/.dotfiles-stage.XXXXXXXX")"
    lock="$parent/.${dest##*/}.dotfiles-lock"
    trap 'rm -rf -- "$stage"' EXIT
    staged="$stage/${dest##*/}"

    if ! ditto "$src" "$staged"; then
        error "could not stage configuration for $dest"
        return 1
    fi

    if ! mkdir "$lock"; then
        error "could not lock $dest for deployment"
        return 1
    fi
    trap 'rmdir -- "$lock"; rm -rf -- "$stage"' EXIT

    if [[ "$action" == "replace" ]]; then
        if [[ ! -e "$dest" || -L "$dest" || -e "$backup" || -L "$backup" ]]; then
            error "configuration or backup path changed since planning: $dest; rerun bootstrap"
            return 1
        fi
        mv -n -- "$dest" "$backup"
        if [[ -e "$dest" || -L "$dest" ]]; then
            error "could not back up $dest"
            return 1
        fi
        info "backed up: $dest -> $backup"
    fi

    if mv -n -- "$staged" "$parent/" && [[ ! -e "$staged" && ! -L "$staged" ]]; then
        success "copied: $dest"
        return 0
    fi

    error "could not install configuration at $dest"
    if [[ "$action" == "replace" && ! -e "$dest" && ! -L "$dest" ]]; then
        if mv -n -- "$backup" "$dest" && [[ ! -e "$backup" && ! -L "$backup" ]]; then
            info "restored: $dest"
        else
            error "restore the previous configuration from $backup"
        fi
    fi
    return 1
)

apply_config_files() {
    header "config files"

    local i
    for ((i = 0; i < ${#CONFIG_SRC[@]}; i++)); do
        if [[ "${CONFIG_ACTION[$i]}" == "skip" ]]; then
            success "already up to date: ${CONFIG_DEST[$i]}"
        else
            apply_config_copy "${CONFIG_SRC[$i]}" "${CONFIG_DEST[$i]}" \
                "${CONFIG_ACTION[$i]}" "${CONFIG_BACKUP[$i]}"
        fi
    done
}

plan_all() {
    plan_clone_or_exec "$@"

    if [[ "$NEED_CLONE" -eq 1 ]]; then
        return 0
    fi

    if [[ "$CONFIG_ONLY" -eq 0 ]]; then
        plan_homebrew
        plan_fish_shell
        plan_ssh_key
    fi
    plan_config_files
}

apply_all() {
    apply_clone_or_exec "$@"
    if [[ "$CONFIG_ONLY" -eq 0 ]]; then
        apply_homebrew
        apply_fish_shell
        apply_ssh_key
    fi

    apply_config_files

    header "bootstrap complete"
    info "open a new terminal to apply shell changes"
}

plan_all "$@"
print_plan

if [[ "$CHANGE_COUNT" -eq 0 ]]; then
    success "nothing to change"
    exit 0
fi

if [[ "$APPLY" -eq 0 ]]; then
    info "preview only; use --yes to apply"
    exit 0
fi

apply_all "$@"
