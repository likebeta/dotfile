#!/usr/bin/env bash
set -euo pipefail

script_path=${BASH_SOURCE[0]}
while [[ -L "$script_path" ]]; do
    target=$(readlink "$script_path")
    case "$target" in
        /*) script_path=$target ;;
        *) script_path=$(dirname -- "$script_path")/$target ;;
    esac
done
repo_dir=$(CDPATH= cd -P -- "$(dirname -- "$script_path")" && pwd)

install_config() {
    local source=$1 destination=$2 mode=$3 backup

    if [[ -f "$destination" ]] && ! cmp -s "$source" "$destination"; then
        backup=$(mktemp "$destination.dotfile-backup.XXXXXX")
        cat "$destination" > "$backup"
        printf 'Backed up %s to %s\n' "$destination" "$backup"
    fi
    if [[ -d "$destination" ]]; then
        printf 'Expected a file at %s\n' "$destination" >&2
        return 1
    fi
    install -C -m "$mode" "$source" "$destination"
}

add_startup_line() {
    local file=$1 line=$2

    if [[ -f "$file" ]] && grep -Fqx -- "$line" "$file"; then
        return
    fi
    printf '\n%s\n' "$line" >> "$file"
}

pip_dir=$HOME/.pip
if [[ "$OSTYPE" == darwin* ]]; then
    pip_dir="$HOME/Library/Application Support/pip"
fi

mkdir -p "$HOME/.config/dotfile" "$pip_dir"
mkdir -p -m 700 "$HOME/.ssh"
install_config "$repo_dir/shellrc" "$HOME/.config/dotfile/shellrc" 644
install_config "$repo_dir/.colordiff" "$HOME/.colordiff" 755
install_config "$repo_dir/.dircolors" "$HOME/.dircolors" 644
install_config "$repo_dir/.gitconfig" "$HOME/.gitconfig" 644
install_config "$repo_dir/.npmrc" "$HOME/.npmrc" 644
install_config "$repo_dir/.pip/pip.conf" "$pip_dir/pip.conf" 644
install_config "$repo_dir/.ssh/config" "$HOME/.ssh/config" 600

shell_hook='if [ -f "$HOME/.config/dotfile/shellrc" ]; then . "$HOME/.config/dotfile/shellrc"; fi'
add_startup_line "$HOME/.bashrc" "$shell_hook"

# Bash reads the first available login file in this order.
bash_profile=$HOME/.bash_profile
for file in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
    if [[ -f "$file" && -r "$file" ]]; then
        bash_profile=$file
        break
    fi
done
bash_hook='if [ -n "${BASH_VERSION:-}" ] && [ -z "${dotfile_bashrc_loaded:-}" ] && [ -f "$HOME/.bashrc" ]; then . "$HOME/.bashrc"; fi'
legacy_hook='if [ -f ~/.bashrc ]; then source ~/.bashrc; fi'
if [[ -f "$bash_profile" ]] && grep -Fqx -- "$legacy_hook" "$bash_profile"; then
    backup=$(mktemp "$bash_profile.dotfile-backup.XXXXXX")
    cat "$bash_profile" > "$backup"
    printf 'Backed up %s to %s\n' "$bash_profile" "$backup"
    awk -v old="$legacy_hook" -v hook="$bash_hook" '
        $0 == old || $0 == hook { if (!seen++) print hook; next }
        { print }
    ' "$backup" > "$bash_profile"
else
    add_startup_line "$bash_profile" "$bash_hook"
fi

if [[ "$OSTYPE" == darwin* ]]; then
    zsh_dir=${ZDOTDIR:-$HOME}
    mkdir -p "$zsh_dir"
    add_startup_line "$zsh_dir/.zshrc" "$shell_hook"
fi

printf 'Dotfiles installed. Open a new terminal to load the shell configuration.\n'
