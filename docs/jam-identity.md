# Jam identity rollout

**Decision:** Keep Authelia for OIDC and Nginx forward-auth. Manage users and group membership in Authelia's writable YAML file on Jam, not in Git. Nix still manages service configuration, backups, and access policy. Users use Authelia's portal for self-service password resets.

The LLDAP pilot is removed from the Jam configuration. The next activation stops the service. This does not drop the PostgreSQL database or role, migrate LLDAP users, or edit `secrets/jam.yaml`. The existing database is still covered by the cluster dump. Keep the LLDAP key seed with the database if you might restore the pilot. Its configuration is in Git history, starting at `2142b4cf`.

Revisit Kanidm only for a broader identity redesign. A future pilot should verify mobile OIDC, group-based access, email recovery, and a replacement for existing Nginx `auth_request` routes.

## Stage 1: Writable user database and SMTP

Authelia seeds `/var/lib/authelia-main/users_database.yml` from the existing SOPS-managed `AUTHELIA_USERS_DATABASE` on its first start if the destination does not exist. The seed is not the live source of truth after that. Subsequent restarts, rebuilds, and edits to SOPS do not overwrite the live file. The file is owned by `authelia` with mode `0600`. The existing PostgreSQL database still holds Authelia's other persistent state, not its users. The daily Restic job now includes the live users file alongside the PostgreSQL cluster dump.

The notifier submits mail to Jam's own Postfix at `127.0.0.1:25` as `Authelia <admin@thym.it>`. Only that loopback hop is unauthenticated and unencrypted. No new SMTP credentials or public listener are needed.

1. On Jam, run `sudo nixos-rebuild dry-activate --flake .#jam` and review the service changes before switching. Check Postfix is active and listens on loopback port 25. If a live users file already exists at the destination, back it up and verify it is the intended source before switching. Do not remove it to retry migration.
2. After switching, confirm `authelia-main.service` is active, `lldap.service` is stopped or absent, and the users file has owner `authelia` and mode `0600`. Check existing login before testing reset.
3. Test resetting a non-admin account with a mailbox you control. Confirm the email arrives, the new password works, the old one fails, and the reset survives a service restart. Then verify the next Restic snapshot includes the live users file and test restoring it into a private scratch location. Keep existing Authelia SOPS keys available for recovery, including its storage encryption key.

For user administration, back up the live file before editing it. Edit it on Jam, not in the repo. Use Authelia's CLI to generate password hashes when needed and reload by restarting Authelia after a manual edit. Don't overlap manual edits with password resets. Never send or commit the file or plaintext passwords. If rolling back to an older generation that uses SOPS directly, preserve the writable file first. The older generation will use the old account data and will not reflect resets or edits made since migration.

## Stage 2: Group policy before onboarding

Jam currently defaults to `one_factor`. Do not add real family or client accounts until explicit group rules and a deny default are in place and tested. Keep access rules in Nix and group membership in the live users file. Test both allowed and denied access for each group before onboarding.

| Application | Proposed access |
| --- | --- |
| `photos.thym.it` (Immich) | `family` via native OIDC, with auto-registration off for the first linking tests. No forward-auth on the API. |
| Nextcloud | `family` via native OIDC after testing existing account and data mapping. |
| `besucherinnen.<jam-domain>` (Plausible) | `clients` and designated operators. Plausible must still enforce per-site grants. Keep the public analytics script and event ingestion paths working. |
| Administrative dashboards | `admins` with MFA. Confirm the intended access for each existing host before switching. |

Review the existing forward-auth hosts: `anzeigen`, `festplatten`, `grafana`, `loki`, `papier`, `prometheus`, `status`, `website`, `zugriffs` and `besucherinnen` on Jam's primary domain, plus `ausm-keller.thym.it`, `delivery.thym.it` and `ntfy.thym.it`. Preserve the existing native-client and public-path exceptions for ntfy, Plausible and the Windshift API. Test Immich mobile sign-in and existing account linking before disabling any login method. Keep Immich media disposable until its independent backup and restore test are complete.
