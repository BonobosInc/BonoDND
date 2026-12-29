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
- Folder setup is optional and explains that BonoDND manages only
  `BonoDND/Backups`; choosing `BonoDND` or `BonoDND/Backups` itself reuses that
  structure instead of nesting another `BonoDND/Backups`.
- The selected parent may be local storage, an SD card, or a cloud-backed
  provider folder exposed on Android/Windows (for example OneDrive).
- BonoDND only manages its snapshot files inside the managed subtree and never
  deletes unrelated files.
- Folder uploads run when the app is active/resumed and on manual **Sync now**.
- A missing, removed or permission-revoked folder becomes unavailable; the
  Backups screen shows a prominent **Choose folder again** action. BonoDND does
  not silently recreate the folder or delete local snapshots.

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
  continues mirroring future snapshots. If the device has no normal local
  snapshots and the chosen folder contains committed backups, BonoDND prompts
  with the newest backup and **Restore newest / Not now**.
- Local safety snapshots are shown in a collapsible **Recovery copies** section
  below normal snapshots. They are local-only, the newest three are retained,
  and they can be restored like other snapshots. Restore review and delete
  dialogs name the actual local/folder copies; the current device is shown as
  **This device**.
- Device names default to the phone's user-visible name or manufacturer/model
  (computer hostname on desktop) instead of a random `Android ABCD` label and
  can be changed in Settings → Backups. A small per-device metadata file in
  the folder updates the displayed name for that device's existing snapshots
  on other devices without modifying immutable backup packages.
- Manual backups accept an optional note. Every new snapshot records an
  automatic contents summary (characters, compendium entries and media files)
  shown on the snapshot card and in the restore review; legacy snapshots
  without these fields remain readable.
- Deleting a synced snapshot writes a tombstone in the managed folder before
  removing the remote files. Other devices remove their matching local copy
  and upload state on the next sync, show a dismissible notice, and never
  re-upload the deleted snapshot. Internal device-name and tombstone metadata
  files are excluded from snapshots, retention and restore flows.
- Each snapshot has a package `snap_<id>.dndbackup` and a small commit marker
  `snap_<id>.commit.json`. The marker is written/uploaded only after the package.
  Packages without a marker are ignored and retried; snapshots are never
  overwritten.
- Restores are full replacement. The package is validated, database dumps are
  materialized in staging and checked with `PRAGMA integrity_check`, then a
  pre-restore safety snapshot is created. Replacement is journaled through
  `pending_restore` and applied before normal managers open on the next launch.
  After staging, Android and Windows relaunch BonoDND automatically; Home shows
  a persistent, dismissible success banner or, after a rollback failure, a
  persistent error banner with an **Open Backups** action. The banner stays
  visible until dismissed. If automatic relaunch fails, the reopen instruction
  is shown. A failed startup swap rolls back to the previous data, discards the
  failed pending restore and reports the failure on Home. Interrupted rolls
  that cannot finish keep the package staged for retry.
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
- Full suite: 485 tests passed.
- Core tests cover package round-trip with notes/summary, legacy manifest
  compatibility, BLOB/sequence preservation, archive tampering, staged restore
  with safety-copy undo, local retention with pending uploads,
  commit-after-upload protocol, interrupted upload retry, download integrity
  checking, destination retention, device-name metadata publishing and
  tombstone deletion/cleanup.
- Folder tests cover local folder round-trip, unrelated-file preservation,
  non-nested BonoDND/Backups path resolution, selection/mirroring/removal flows,
  folder-destination reload, device-label migration/rename sidecar updates and
  cross-device tombstone local cleanup without resurrection.
- Adapter tests cover Google Drive folder discovery, resumable upload and
  listing using mocked HTTP.
- Widget tests cover default Folder/local visibility, optional folder helper,
  single primary backup action, backup note dialog, summary/note on cards and
  restore review, existing-folder restore prompt, expandable recovery copies,
  delete-everywhere wording, remote-deletion notice, folder-unavailable reselect
  action, persistent Home restore banners, device-name settings editing,
  "This device" labels, dormant Google controls only when explicitly enabled in
  a test, German large-text layout, 44 px touch targets and Settings
  navigation.
- Dormant cloud tests cover startup cleanup of an old Google connection,
  hard-disabled feature flag, Google Drive folder/upload/listing adapter mocks,
  and Android Google session behavior using fake auth.
- Android emulator checks cover Folder/SAF selection, persisted access,
  managed-folder creation, snapshot sync, manual backup, recovery-copy display
  and restore, persistent Home restore banner, automatic relaunch, Settings
  labels and Android device-name detection/migration.
- The default release build is built without Google defines or `.env` client
  IDs; native cloud UI and providers are not initialized.
