# Cloud backup

BonoDND keeps the local SQLite databases and note media as the source of truth.
Cloud providers only hold immutable backup snapshots. There is no automatic
merge between devices and no cloud operation in the normal read/write path.

## What is backed up

A snapshot is a self-contained `.dndbackup` ZIP containing:

- `manifest.json` with format/app/schema metadata, device label, snapshot kind,
  allowlisted preferences and SHA-256 hashes for every entry;
- `databases/characters.json` — a transactionally read logical dump of
  `characters.db` (schema, rows including BLOBs, `user_version`, sequences);
- `databases/wiki.json` — the same for `wiki.db`;
- `media/<sha256>.<ext>` for note images and drawings.

OAuth tokens, provider selection, installation identity, window/navigation
state, sessions, update state, caches and logs are not included. Character
archives and compendium XML keep their own existing formats.

## Local creation, retention and restore

- Automatic snapshots are throttled after app backgrounding and skipped when
  the content fingerprint has not changed. Manual snapshots are always created.
- Locally the newest three automatic copies and newest three safety copies are
  kept. A pending cloud upload is never pruned.
- Manual snapshots stay until deleted. The cloud keeps ten automatic snapshots
  per device; each device rotates only its own automatic copies.
- Restores are full replacement. The package is validated, database dumps are
  materialized in staging and checked with `PRAGMA integrity_check`, then a
  pre-restore safety snapshot is created. Replacement is journaled through
  `pending_restore` and applied before normal managers open on the next launch.
  Interrupted steps can be retried or rolled back from the safety snapshot.

## Cloud layout

| Provider | Folder | Scope |
| --- | --- | --- |
| Google Drive | `My Drive/BonoDND/Backups` | `drive.file` |
| OneDrive | `OneDrive/Apps/BonoDND/Backups` | `Files.ReadWrite.AppFolder` |

Each snapshot has a package `snap_<id>.dndbackup` and a small commit marker
`snap_<id>.commit.json`. The marker is uploaded only after the package. Packages
without a marker are ignored and retried; snapshots are never overwritten.
Uploads resume on the next sync/launch when connectivity returns. Automatic
uploads wait for Wi-Fi/Ethernet by default; "Back up now" may use the current
connection.

One active provider is connected at a time. All installations using the same
provider account see all committed snapshots, labelled by device. Disconnecting
removes the stored token and pauses uploads but does not delete remote backups.

## Provider configuration

OAuth uses the system browser with PKCE and a loopback redirect
(`http://localhost:<ephemeral port>/callback`). Create public/desktop OAuth
clients and pass their client IDs at build time:

```bash
flutter run -d windows \
  --dart-define=GOOGLE_OAUTH_CLIENT_ID=... \
  --dart-define=MICROSOFT_OAUTH_CLIENT_ID=...
```

- Google Cloud: enable Drive API and Google Picker/Drive access as required;
  create a Desktop OAuth client and add the signed-in test accounts while the
  consent screen is in testing.
- Microsoft Entra ID: register a public client app supporting personal and/or
  work accounts, add a mobile/desktop redirect URI for `http://localhost`, and
  grant delegated `Files.ReadWrite.AppFolder` and `User.Read`. `offline_access`
  is requested for refresh tokens.

No client secret is stored in the application. Without these defines the
Backups screen reports that sign-in is not configured; local bulk backup and
restore still work.

## Current scope limits

- Restore preparation asks the user to close and reopen BonoDND so the
  replacement happens at a clean startup boundary. The UI does not kill the
  process automatically.
- Android uploads run while the app is active and on resume/start. A background
  WorkManager worker is not yet included.
- Live multi-device merging and app-managed end-to-end encryption are not part
  of this version.

## Verification

- `flutter analyze` is clean.
- Core tests cover package round-trip, BLOB/sequence preservation, archive
  tampering, staged restore with safety-copy undo, local retention with pending
  uploads, commit-after-upload protocol, interrupted upload retry, download
  integrity checking and cloud retention.
- Adapter tests cover Google Drive folder discovery, resumable upload and
  listing, and OneDrive app-folder resolution, Graph upload and listing using
  mocked HTTP.
- Widget tests cover empty/populated/connected states, restore and delete
  confirmation, German large-text layout, 44 px touch targets and navigation
  from Settings.
- Android 16 (API 36) device evidence from the implementation run:
  `temp/ux-verification/cloud-backup/android-settings.png`,
  `android-backups-empty.png`, `android-backups-populated.png` and
  `android-restore-review.png`. The checks found and fixed an Android-only
  restore bug: Android creates an `android_metadata` table on every database,
  which must be excluded from logical dumps rather than recreated.
- Real provider sign-in and upload still require the OAuth client IDs described
  above; mocked adapter tests do not replace a real-account smoke test.
