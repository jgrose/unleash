---
layout: default
title: Security — unleash
---

# Security & Safety

## Design Principles

### Accounts and optional persistence
`bypass` creates a local administrator; `admin` additionally hides that account.
Neither account is removed automatically. Change the default password and remove
temporary accounts when no longer needed. Password prompts treat input literally,
hide terminal input, and do not print the password at completion.

`persist` and `monitor-install` install root LaunchDaemons. They execute protected
copies under `/Library/Application Support/Unleash/`, not the original checkout.
Refresh each installed daemon after updating the source, then reboot. Removing
both daemons removes their installed runtime copies.

### GPG-signed releases
The current updater downloads from the repository's `main` branch. Signature
verification is not mandatory: missing GPG skips verification and failed
verification can be overridden interactively. Do not treat `update` as an
authenticated release installer.

### Opt-in telemetry
Telemetry is **OFF by default**. The sender currently has no callers in the
command dispatcher; toggling the setting does not start a background sender.
Monitoring alerts stay local through macOS notifications and log files.

### No internet dependency
Core commands (`bypass`, `suppress`, `heal`) work entirely offline.
Diagnostics, updates, and selective firewall DNS lookups may access the network.

---

## Safety Guarantees

- **No SSV writes** — all changes target the Data volume
- **Partial rollback** — `backup` includes hosts, profile settings (including hidden
  DEP records), and launchd overrides. It does not save user homes, removed
  LaunchAgents, all installed profiles, or every system preference.
- **No disk erase** — does not run disk-erasure commands, but account replacement
  deletes that account's home directory and cleanup commands delete matching files.
- **Dry-run previews** — `--dry-run` does not run mutating command handlers or
  write log files. Account deletion still requires confirmation; other cleanup
  commands can remove files without a separate confirmation.

---

## Risk Levels

| Level | Description | Commands |
|-------|-------------|----------|
| Safe | Read-only, no changes | `status`, `check`, `doctor`, `audit`, `predict`, `report` |
| Low | Writes hosts file only | `suppress`, `heal` |
| Medium | Creates/modifies system files | `bypass`, `dualboot`, `persist`, `whitelist` |
| High | Kernel-level firewall | `firewall`, `vpn-kill` |
| Destructive | Full removal | `uninstall`, `reinstall` |

---

## Responsible Disclosure

Found a security issue?
See the [Security Policy](https://github.com/mateussiqueira/unleash/blob/main/SECURITY.md).
