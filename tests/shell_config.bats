#!/usr/bin/env bats

load helpers/setup

@test "zshrc has valid syntax" {
    zsh -n "${CHEZMOI_TEST_HOME}/.zshrc"
}

@test "zshrc contains history configuration" {
    grep -q "HISTSIZE" "${CHEZMOI_TEST_HOME}/.zshrc"
    grep -q "SAVEHIST" "${CHEZMOI_TEST_HOME}/.zshrc"
}

@test "zshrc contains aliases" {
    grep -q "alias ll=" "${CHEZMOI_TEST_HOME}/.zshrc"
    grep -q "alias gs=" "${CHEZMOI_TEST_HOME}/.zshrc"
}

@test "zprofile sets EDITOR" {
    grep -q "EDITOR" "${CHEZMOI_TEST_HOME}/.zprofile"
}

@test "zprofile sets LANG" {
    grep -q "LANG" "${CHEZMOI_TEST_HOME}/.zprofile"
}

@test "git config sets default branch to main" {
    grep -q "defaultBranch = main" "${CHEZMOI_TEST_HOME}/.config/git/config"
}

@test "git rewrites GitHub SSH URLs to HTTPS" {
    run git config --file "${CHEZMOI_TEST_HOME}/.config/git/config" --get-all "url.https://github.com/.insteadOf"
    [ "$status" -eq 0 ]
    [ "${lines[0]}" = "git@github.com:" ]
    [ "${lines[1]}" = "ssh://git@github.com/" ]
}

@test "git ignore includes .DS_Store" {
    grep -q ".DS_Store" "${CHEZMOI_TEST_HOME}/.config/git/ignore"
}

@test "zshrc loads machine-local settings last, when present" {
    local zshrc="${CHEZMOI_TEST_HOME}/.zshrc"
    [ "$(tail -n 3 "$zshrc" | head -n 1)" = 'if [[ -f "${HOME}/.zshrc.local" ]]; then' ]
    [ ! -e "${CHEZMOI_TEST_HOME}/.zshrc.local" ]
}

# Render the Git config with the given 1Password signing setting ("" = unset).
render_git_config() {
    local data='{"use_1password": true}'
    [ -z "$1" ] || data="{\"use_1password\": true, \"sign_with_1password\": $1}"
    HOME="${CHEZMOI_TEST_HOME}" chezmoi execute-template \
        --source "${ROOT_DIR}" --override-data "$data" \
        < "${ROOT_DIR}/home/dot_config/git/config.tmpl"
}

@test "git signs through 1Password unless the machine opts out" {
    run render_git_config ""
    [ "$status" -eq 0 ]
    [[ "$output" == *"op-ssh-sign"* ]] || return 1
    [[ "$output" == *"signingkey"* ]] || return 1
}

@test "git leaves the signing key and program to a machine that opts out" {
    run render_git_config false
    [ "$status" -eq 0 ]
    [[ "$output" != *"op-ssh-sign"* ]] || return 1
    [[ "$output" != *"signingkey"* ]] || return 1
    [[ "$output" == *"gpgsign = true"* ]] || return 1
    [[ "$output" == *"format = ssh"* ]] || return 1
}
