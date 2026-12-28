# Backups & sync

BonoDND keeps the local SQLite databases and note media as the source of truth.
External destinations hold immutable backup snapshots. There is no automatic
merge between devices and no destination operation in the normal local
read/write path.

## What is backed up

A snapshot is a self-contained `.dndbackup` ZIP containing:

- `manifest.json` with format/app/schema metadata, device label, snapshot kind,
  allowlisted preferences and SHA-256 hashes for every entry;
- `databases/characters.json` — a transactionally read logical dump of
  `characters.db` (schema, rows including BLOBs, `user_version`, sequences);
- `databases/wiki.json` — the same for `wiki.db`;
- `media/<sha256>.<ext>` for note images and drawings.

OAuth tokens, destination selection, installation identity, window/navigation
state, sessions, update state, caches and logs are not included. Character
archives and compendium XML keep their own existing formats.

## Destinations

There is one active external destination at a time. Switching leaves snapshots
with the previous destination untouched.

### Folder (always available)

- Android uses the Storage Access Framework (SAF): the user picks a parent
  folder and BonoDND creates/uses `BonoDND/Backups` inside it.
- Windows uses a native directory picker and the same
  `BonoDND/Backups` structure.
- The selected parent may be local storage, an SD card, or a cloud-backed
  provider folder exposed on Android/Windows (for example OneDrive).
- BonoDND only manages its snapshot files inside the managed subtree and never
  deletes unrelated files.
- Folder uploads run when the app is active/resumed and on manual **Sync now**.
  They are not gated by the Wi-Fi-only setting (which is for Google Drive).
- A missing, removed or permission-revoked folder becomes unavailable; BonoDND
  does not silently recreate it or delete local snapshots. The user can choose
  the folder again.

### Google Drive (native provider)

- Visible app-created folder: `My Drive/BonoDND/Backups`.
- Narrow `drive.file` OAuth scope.
- Uploads wait for Wi-Fi/Ethernet by default, with a setting to allow mobile
  data; manual "Back up now" uses the current connection.
- Native cloud providers are disabled by default at build time. Enable them
  only in configured release builds:

  ```text
  --dart-define=CLOUD_BACKUP_ENABLED=true
  ```

  Each provider is shown only when the switch is enabled and its public client
  ID is configured. Without it, the Backups screen still provides local
  backup/restore and the Folder destination.

## Snapshots, retention and restore

- Automatic snapshots are throttled after app backgrounding and skipped when
  the content fingerprint has not changed. Manual snapshots are always created.
- Locally the newest three automatic copies and newest three safety copies are
  kept. A pending destination upload is never pruned.
- Manual snapshots stay until deleted. Each destination keeps ten automatic
  snapshots per device; each device rotates only its own automatic copies.
- Selecting Folder or connecting Google Drive mirrors retained normal local
  snapshots immediately, then continues mirroring future snapshots.
- Each snapshot has a package `snap_<id>.dndbackup` and a small commit marker
  `snap_<id>.commit.json`. The marker is written/uploaded only after the package.
  Packages without a marker are ignored and retried; snapshots are never
  overwritten.
- Restores are full replacement. The package is validated, database dumps are
  materialized in staging and checked with `PRAGMA integrity_check`, then a
  pre-restore safety snapshot is created. Replacement is journaled through
  `pending_restore` and applied before normal managers open on the next launch.
  Interrupted steps can be retried or rolled back from the safety snapshot.
- All devices using the same destination folder or Google account see committed
  snapshots, labelled by device.

## Google OAuth configuration for release maintainers

Users never enter OAuth client IDs. Release builds are configured by the app
maintainer/CI with public client IDs:

```bash
flutter run -d windows \
  --dart-define=CLOUD_BACKUP_ENABLED=true \
  --dart-define=GOOGLE_OAUTH_CLIENT_ID=<desktop-client-id>
```

- Google Cloud: enable Google Drive API, configure an External OAuth consent
  screen and publish it for release. The app requests `drive.file`, `openid`
  and `email`.
- Windows: Desktop OAuth client with loopback redirect
  (`http://localhost:<ephemeral port>/callback`).
- Play Android: the planned Android-native Google flow needs an Android OAuth
  client bound to package `com.bonobo.dnd` and the Play App Signing SHA-1, plus
  a Web client ID as `serverClientId`. The current loopback implementation is
  for Windows/local testing and is not yet the final Play sign-in path.
- No client secret is stored in the app. Client IDs are public identifiers;
  the app uses PKCE.

OneDrive/Microsoft OAuth is intentionally not part of this version. A OneDrive
folder can still be used through Folder/SAF or a desktop synced directory.

## Current scope limits

- Restore preparation asks the user to close and reopen BonoDND so the
  replacement happens at a clean startup boundary. The UI does not kill the
  process automatically.
- Android uploads run while the app is active and on resume/start. A background
  WorkManager worker is not included.
- Android-native Google authorization and the Play release guard are pending.
  Android builds without them should be treated as local/Folder-only.
- Live multi-device merging and app-managed end-to-end encryption are not part
  of this version.

## Verification

- `flutter analyze` is clean.
- Core tests cover package round-trip, BLOB/sequence preservation, archive
  tampering, staged restore with safety-copy undo, local retention with pending
  uploads, commit-after-upload protocol, interrupted upload retry, download
  integrity checking and destination retention.
- Folder tests cover local folder round-trip, unrelated-file preservation,
  selection/mirroring/removal flows and folder-destination reload.
- Adapter tests cover Google Drive folder discovery, resumable upload and
  listing using mocked HTTP.
- Widget tests cover local-only/cloud-disabled visibility, active Folder and
  Google Drive states, restore and delete confirmation, German large-text
  layout, 44 px touch targets and Settings navigation.
- Android emulator/device checks cover Folder/SAF selection, persisted access,
  managed-folder creation, snapshot sync and restore.
- Real Google sign-in and upload still require the OAuth client IDs described
  above; mocked adapter tests do not replace a real-account smoke test.
