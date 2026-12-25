# Jam identity rollout

**Decision:** Keep Authelia for OIDC and Nginx forward-auth. Manage users and group membership in Authelia's writable YAML file on Jam, not in Git. Nix still manages service configuration, backups, and access policy. Users use Authelia's portal for self-service password resets.

The LLDAP pilot is removed from the Jam configuration. The next activation stops the service. This does not drop the PostgreSQL database or role, migrate LLDAP users, or edit `secrets/jam.yaml`. The existing database is still covered by the cluster dump. Keep the LLDAP key seed with the database if you might restore the pilot. Its configuration is in Git history, starting at `2142b4cf`.

Revisit Kanidm only for a broader identity redesign. A future pilot should verify mobile OIDC, group-based access, email recovery, and a replacement for existing Nginx `auth_request` routes.

## Stage 1: Writable user database and SMTP

Authelia reads `/var/lib/authelia-main/users_database.yml` as its live writable user database. It is not managed by SOPS or Nix. The file is owned by `authelia` with mode `0600`, and the daily Restic job includes it alongside the PostgreSQL cluster dump. PostgreSQL holds Authelia's other persistent state, not its users. The file must exist before Authelia starts; restore it from a verified Restic snapshot before recovery if it is lost.

The notifier submits mail to Jam's own Postfix at `127.0.0.1:25` as `Authelia <admin@thym.it>`. Only that loopback hop is unauthenticated and unencrypted. No new SMTP credentials or public listener are needed.

1. On Jam, run `sudo nixos-rebuild dry-activate --flake .#jam` and review the service changes before switching. Check Postfix is active and listens on loopback port 25. If a live users file already exists at the destination, back it up and verify it is the intended source before switching. Do not remove it to retry migration.
2. After switching, confirm `authelia-main.service` is active, `lldap.service` is stopped or absent, and the users file has owner `authelia` and mode `0600`. Check existing login before testing reset.
3. Test resetting a non-admin account with a mailbox you control. Confirm the email arrives, the new password works, the old one fails, and the reset survives a service restart. Then verify the next Restic snapshot includes the live users file and test restoring it into a private scratch location. Keep existing Authelia SOPS keys available for recovery, including its storage encryption key.

### Add a user or set a temporary password

Run these commands on Jam, in this order:

```sh
authelia crypto hash generate argon2
sudoedit /var/lib/authelia-main/users_database.yml
sudo systemctl restart authelia-main.service
```

The first command prompts for a password and confirmation, then prints a `Digest`. Put only the digest in the user's `password` field; deliver the chosen password through a secure channel. The `argon2` command uses Argon2id by default. In the YAML, add or update the user's entry under `users:`, with `disabled: false`, `displayname`, `email`, and a `groups` list. Use Authelia's existing YAML layout as the reference. Restart Authelia after the edit, then verify the user's login. Don't pass the password with `--password`, since command-line arguments can expose it.

Don't overlap manual edits with password resets. Never send or commit the users file or plaintext passwords. Rollbacks must preserve the writable file. A fresh host must restore it from a verified Restic snapshot before starting Authelia.

## Stage 2: Group policy before onboarding

Jam currently defaults to `one_factor`. Do not add real family or client accounts until explicit group rules and a deny default are in place and tested. Keep access rules in Nix and group membership in the live users file. Test both allowed and denied access for each group before onboarding.

| Application | Proposed access |
| --- | --- |
| `photos.thym.it` (Immich) | `family` via native OIDC, with auto-registration off for the first linking tests. No forward-auth on the API. |
| Nextcloud | `family` via native OIDC after testing existing account and data mapping. |
| `besucherinnen.<jam-domain>` (Plausible) | Native Plausible accounts and per-site grants only. Public registration is disabled. Clients do not need an Authelia account for Plausible. |
| Administrative dashboards | `admins` with MFA. Confirm the intended access for each existing host before switching. |

Review the existing forward-auth hosts: `anzeigen`, `festplatten`, `grafana`, `loki`, `papier`, `prometheus`, `status`, `website` and `zugriffs` on Jam's primary domain, plus `ausm-keller.thym.it`, `delivery.thym.it` and `ntfy.thym.it`. Preserve the existing exceptions for ntfy and the Windshift API. Keep Plausible’s public tracker scripts and event ingestion reachable without sign-in. Test Immich mobile sign-in and existing account linking before disabling any login method. Keep Immich media disposable until its independent backup and restore test are complete.
