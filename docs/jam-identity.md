# Jam identity rollout

**Decision:** Keep Authelia for OIDC and Nginx forward-auth, and use LLDAP for web-based directory administration. This rollout starts with a private directory only. Authelia still uses its existing SOPS-backed users database. Application logins and access stay unchanged in this stage.

| Managed in Nix | Managed in the LLDAP web UI |
| --- | --- |
| Service configuration, loopback listeners, secrets wiring, and backups | User accounts, group definitions, and membership |
| Authelia rules that decide which groups may access each application | Which people belong to those groups |

Directory entries are state in PostgreSQL, not Nix configuration. The NixOS LLDAP module does not provision users or groups, and we won't add a custom provisioner. Kanidm's NixOS module can declare those entries, but that's not a reason to migrate when we want to manage them in the web UI. Revisit Kanidm during a broader identity redesign, not as part of this rollout. A future pilot should verify mobile OIDC, group-based access, self-service and admin-triggered email recovery, and a replacement for existing Nginx `auth_request` routes. Kanidm's LDAP interface is read-only, so don't assume Authelia can write password resets to it.

## Stage 1: Private directory

On Jam, add three independent values to the existing `secrets/jam.yaml` following the [secret provisioning runbook](secret-provisioning.md):

| SOPS key | Value |
| --- | --- |
| `LLDAP_ADMIN_PASSWORD` | Strong random password for the initial `admin` login. Subsequent UI changes are not overwritten on restart. |
| `LLDAP_KEY_SEED_ENV` | An environment-file line of the form `LLDAP_KEY_SEED=<32 random alphanumeric characters>`. Preserve the seed with database recovery material. Changing it is not a routine rotation and will make existing stored credentials unreadable. |
| `LLDAP_JWT_SECRET` | Separate high-entropy random string for LLDAP sessions. |

Keep recovery copies in Vaultwarden. Don't reuse Authelia's secrets or put any of these values in command arguments. LLDAP receives the admin password and JWT secret as systemd credentials, and reads the key seed from a root-owned systemd environment file. Both listeners bind to loopback and there is no Nginx route.

Review `sudo nixos-rebuild dry-activate --flake .#jam` before switching. This adds an `lldap` PostgreSQL database and role. After activation, verify both were created and LLDAP started:

```sh
sudo -u postgres psql -d lldap -Atc 'SELECT current_database()'
systemctl is-active lldap.service
sudo journalctl -u lldap.service -b -n 40 --no-pager
sudo ss -ltn '( sport = :3890 or sport = :17170 )'
```

If the database or role is missing, inspect `postgresql-setup.service` and its journal before retrying setup. Confirm both listeners are on `127.0.0.1`. From your workstation, open a tunnel with `ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:17170:127.0.0.1:17170 jam`, then visit `http://127.0.0.1:17170` and sign in as `admin`.

In the LLDAP web UI, create `family`, `clients` and `admins` as application access groups. `admins` is not LLDAP's built-in directory administrator group. Start with test accounts. Do not copy Argon2 hashes into LLDAP or remove the current Authelia accounts. Use matching email addresses for existing Immich users and verify app account linking before disabling any existing login method.

The `lldap` database is covered by Jam's PostgreSQL backup-all dump, which Restic snapshots. Before cutover, verify a fresh dump and snapshot contain the database, then test recovery into an isolated instance using the same key seed. The dump alone is not sufficient recovery material.

## Stage 2: Policies before changing the backend

Jam currently defaults to `one_factor`. Do not point the live Authelia at LLDAP with that policy. Explicitly approve the access map, prepare group rules with a deny default, and test the policies and LDAP integration before switching together. Keep the existing backend and administrator recovery credentials available for rollback.

| Application | Proposed access |
| --- | --- |
| `photos.thym.it` (Immich) | `family` via native OIDC, with auto-registration off for the first linking tests. No forward-auth on the API. |
| Nextcloud | `family` via native OIDC after testing existing account and data mapping. |
| `besucherinnen.<jam-domain>` (Plausible) | `clients` and designated operators. Plausible must still enforce per-site grants. Keep the public analytics script and event ingestion paths working. |
| Administrative dashboards | `admins` with MFA. Confirm the intended access for each existing host before switching. |

The current forward-auth hosts to review are `anzeigen`, `festplatten`, `grafana`, `loki`, `papier`, `prometheus`, `status`, `website`, `zugriffs` and `besucherinnen` on Jam's primary domain, plus `ausm-keller.thym.it`, `delivery.thym.it` and `ntfy.thym.it`. Confirm who needs the non-dashboard applications rather than assigning them by guesswork. Preserve the existing native-client and public-path exceptions for ntfy, Plausible and the Windshift API.

Password recovery is unresolved and must be designed and tested before switching Authelia to LLDAP. Jam's current Authelia notifier is filesystem-based, not SMTP, and its SOPS-managed file backend is not a writable password store. LLDAP's LDAP interface is read-only, so Authelia cannot be assumed to change LLDAP passwords either. Keep the LLDAP UI private; do not promise self-service reset until a user-facing, email-capable flow is verified without exposing the admin UI. An admin reset through the private UI may be a fallback. Test allowed and denied access for each group, including an Immich mobile sign-in and a client account constrained to its Plausible sites. Enforce group access at the OIDC client policy for native OIDC applications.
