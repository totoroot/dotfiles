# Sourced into the generated glab launcher before it execs glab.
unset DOTFILES_GLAB_PRIVATE
private_root=$(cd -- "$HOME/Development/private" 2>/dev/null && pwd -P) || private_root=
current_dir=$(pwd -P) || exit 1
if [[ -n $private_root && ( $current_dir == "$private_root" || $current_dir == "$private_root/"* ) ]]; then
  export GLAB_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/gitlab-cli-private"
  export DOTFILES_GLAB_PRIVATE=1
  # Ambient tokens override the selected profile. Do not use them here.
  unset GITLAB_TOKEN GITLAB_ACCESS_TOKEN OAUTH_TOKEN GLAB_IS_OAUTH2
elif [[ -z ${GLAB_CONFIG_DIR:-} && -f $HOME/.config/glab-cli/config.yml ]]; then
  # Keep glab's legacy path precedence without probing for duplicate configs.
  export GLAB_CONFIG_DIR="$HOME/.config/glab-cli"
fi
umask 077
