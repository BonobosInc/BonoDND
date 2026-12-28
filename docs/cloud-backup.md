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

The Folder destination is the only external destination available in this
release. Local backups and folder sync work without any cloud account.

### Folder / SAF

- Android uses the Storage Access Framework (SAF): the user picks a parent
  folder and BonoDND creates/uses `BonoDND/Backups` inside it.
- Windows uses a native directory picker and the same
  `BonoDND/Backups` structure.
- The selected parent may be local storage, an SD card, or a cloud-backed
  provider folder exposed on Android/Windows (for example OneDrive).
- BonoDND only manages its snapshot files inside the managed subtree and never
  deletes unrelated files.
- Folder uploads run when the app is active/resumed and on manual **Sync now**.
- A missing, removed or permission-revoked folder becomes unavailable; BonoDND
  does not silently recreate it or delete local snapshots. The user can choose
  the folder again.

### Google Drive (dormant for now)

The native Google Drive provider code and adapter tests remain in the codebase
for a future release, but native cloud providers are hard-disabled in the
current product. No build flag exposes Google Drive, and the Backups screen
shows only local backups and the Folder destination. If an older install has a
saved Google connection, startup clears the saved destination and stored token;
existing backup files in Google Drive are left untouched.

## Snapshots, retention and restore

- Automatic snapshots are throttled after app backgrounding and skipped when
  the content fingerprint has not changed. Manual snapshots are always created.
- Locally the newest three automatic copies and newest three safety copies are
  kept. A pending destination upload is never pruned.
- Manual snapshots stay until deleted. Each destination keeps ten automatic
  snapshots per device; each device rotates only its own automatic copies.
- Selecting Folder mirrors retained normal local snapshots immediately, then
  continues mirroring future snapshots.
- Each snapshot has a package `snap_<id>.dndbackup` and a small commit marker
  `snap_<id>.commit.json`. The marker is written/uploaded only after the package.
  Packages without a marker are ignored and retried; snapshots are never
  overwritten.
- Restores are full replacement. The package is validated, database dumps are
  materialized in staging and checked with `PRAGMA integrity_check`, then a
  pre-restore safety snapshot is created. Replacement is journaled through
  `pending_restore` and applied before normal managers open on the next launch.
  After staging, Android and Windows relaunch BonoDND automatically; Home then
  shows a one-time success message. If automatic relaunch fails, the existing
  reopen instruction is shown. A failed startup swap rolls back to the previous
  data, discards the failed pending restore and reports the failure on Home.
  Interrupted rolls that cannot finish keep the package staged for retry.
- All devices using the same destination folder see committed snapshots,
  labelled by device.

## Dormant cloud architecture

- Native cloud provider implementations (Google Drive), OAuth code and their
  unit tests are retained for future work, but dormant. `CloudFeatureFlags` is
  hard-disabled, so no release build or `.env` value can expose them.
- OneDrive/Microsoft OAuth is intentionally not part of this version. A
  OneDrive folder can still be used through Folder/SAF or a desktop synced
  directory.

## Current scope limits

- Android uploads run while the app is active and on resume/start. A background
  WorkManager worker is not included.
- Google Drive, Microsoft OneDrive and other native cloud providers are not
  offered in this release. Keep internal setup notes in
  `temp/CLOUD_BACKUP_OAUTH_SETUP.md` for future work.
- Windows automatic relaunch and real Google Drive account/API operations still
  require smoke verification if native cloud is re-enabled later.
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
- Widget tests cover default Folder/local visibility, dormant Google controls
  only when explicitly enabled in a test, active Folder state, restore and
  delete confirmation, German large-text layout, 44 px touch targets and
  Settings navigation.
- Dormant cloud tests cover startup cleanup of an old Google connection,
  hard-disabled feature flag, Google Drive folder/upload/listing adapter mocks,
  and Android Google session behavior using fake auth.
- Android emulator checks cover Folder/SAF selection, persisted access,
  managed-folder creation, snapshot sync, manual backup, restore and automatic
  relaunch.
- The default release build is built without Google defines or `.env` client
  IDs; native cloud UI and providers are not initialized.
