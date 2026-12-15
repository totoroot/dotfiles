#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture/home" XDG_CONFIG_HOME="$fixture/config"
export GLAB_CONFIG_DIR="$fixture/explicit" DOTFILES_GLAB_PRIVATE=1
export GITLAB_TOKEN=stub GITLAB_ACCESS_TOKEN=stub OAUTH_TOKEN=stub GLAB_IS_OAUTH2=1
mkdir -p "$HOME/Development/private/nested" "$HOME/Development/private-other"
ln -s "$HOME/Development/private/nested" "$HOME/alias"

check() (
  cd "$1"
  # shellcheck source=home/modules/glab-profile.sh
  source "$root/home/modules/glab-profile.sh"
  if [[ $2 == private ]]; then
    [[ $GLAB_CONFIG_DIR == "$XDG_CONFIG_HOME/gitlab-cli-private" ]]
    [[ $DOTFILES_GLAB_PRIVATE == 1 ]]
    [[ ! ${GITLAB_TOKEN+x}${GITLAB_ACCESS_TOKEN+x}${OAUTH_TOKEN+x}${GLAB_IS_OAUTH2+x} ]]
  else
    [[ $GLAB_CONFIG_DIR == "$fixture/explicit" ]]
    [[ ! ${DOTFILES_GLAB_PRIVATE+x} && $GITLAB_TOKEN == stub ]]
  fi
  [[ $(umask) == 0077 ]]
)

check "$HOME/Development/private" private
check "$HOME/Development/private/nested" private
check "$HOME/alias" private
check "$HOME/Development/private-other" default
check "$HOME" default

unset GLAB_CONFIG_DIR
(
  cd "$HOME"
  source "$root/home/modules/glab-profile.sh"
  [[ ! ${GLAB_CONFIG_DIR+x} ]]
)
mkdir -p "$HOME/.config/glab-cli"
printf '{}\n' > "$HOME/.config/glab-cli/config.yml"
(
  cd "$HOME/Development/private-other"
  source "$root/home/modules/glab-profile.sh"
  [[ $GLAB_CONFIG_DIR == "$HOME/.config/glab-cli" ]]
)
GLAB_CONFIG_DIR="$fixture/explicit" check "$HOME" default
check "$HOME/Development/private" private
printf 'glab profile routing tests passed\n'
