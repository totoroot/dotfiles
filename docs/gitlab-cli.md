# GitLab CLI accounts

Only `ATGRZMBP43` opts into directory-aware `glab`. On `thistle`, use stock `glab` and log in as `totoroot` from any directory. Other hosts that enable `glab` also keep the unmodified package.

On `ATGRZMBP43`:

| Working directory | GitLab.com account | Configuration |
| --- | --- | --- |
| `~/Development/private` and its subdirectories | `totoroot` | `${XDG_CONFIG_HOME:-$HOME/.config}/gitlab-cli-private` |
| Everywhere else | `mattthym` | The normal `glab` config and Keychain entry |

The wrapper uses the physical working directory. It ignores inherited GitLab token variables and `GLAB_CONFIG_DIR` in the private tree so they cannot silently select the work account there. Outside that tree, explicit environment overrides still work as usual.

If `~/.config/glab-cli/config.yml` exists, the wrapper selects it explicitly for the work profile unless `GLAB_CONFIG_DIR` is set. This preserves glab's normal precedence and avoids a duplicate-config warning when the macOS Application Support copy also exists. Otherwise glab discovers its work config normally.

## First login on ATGRZMBP43

Sign into the matching GitLab.com account in your browser before approving each OAuth login. Use separate browser profiles or sign out of the other account first.

```sh
cd ~/Development/private
glab auth login --hostname gitlab.com --web --git-protocol ssh
glab api --hostname gitlab.com user | jq -r .username  # expect totoroot

cd ~
glab auth login --hostname gitlab.com --web --git-protocol ssh
glab api --hostname gitlab.com user | jq -r .username  # expect mattthym
```

Skip the second login if the verification command already shows `mattthym`. On `thistle`, run the same login and verification commands from any directory and expect `totoroot`.

On macOS the logins are stored in Keychain, with separate entries for the two profiles on `ATGRZMBP43`. Do not use `--insecure-storage` or place a token in the repo. This changes `glab` API authentication, not the SSH identity used by ordinary Git commands.

Run `bash tests/glab-profile.sh` after editing the routing script. The test does not contact GitLab or read real credentials.

## Pipeline dashboard on ATGRZMBP43

`gt` opens `glab-tui` on this Mac. `glab` remains the CLI, and `glab-tui` also works by its original name. The TUI replaces Invocra and calls the same directory-aware `glab`, so it reuses the active account and needs no separate token. Open it from the local checkout of the project you want to monitor:

```sh
gt
```

Select **Pipelines** in the TUI.

Home Manager sets the built-in Dracula theme in `~/.config/glab-tui/config.toml`. Change global settings in `home/modules/gitlab-cli.nix` rather than saving them from the TUI. Per-repository settings can still be saved in the checkout.

Unlike Invocra with a `read_api` token, this uses your existing `glab` permissions. The UI can retry or cancel jobs and make other changes. Update it through Nix rather than the in-app updater. Invocra's local configuration and Keychain entries are preserved.
