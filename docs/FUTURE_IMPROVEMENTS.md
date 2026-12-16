# BonoDND — Future Improvements Backlog

> Captured from the visual redesign and UX-improvement passes on branch `redesign/fantasy-ui`.
> These are intentionally **not implemented yet**; they are follow-up opportunities that extend beyond the scope of a UI/UX pass.

## Current state reference

- Design system: `lib/theme/`, shared components in `lib/widgets/`.
- UX feedback/autosave primitives: `lib/widgets/dnd_feedback.dart`.
- Persisted preferences: theme (`isDarkMode`), locale (`locale`), last-played character (`last_profile_id`), Foundry URL (`foundry_url`).
- Foundry VTT integration is currently hidden behind compile-time flag `ENABLE_FOUNDRY_VTT` (default `false`); see `lib/configs/feature_flags.dart` and README → Configuration → Foundry VTT Integration.
- Tests: 15 widget/unit tests covering theme, shared components, home, stats, dialogs, autosave states, search, validation and text scaling.

---

## 1. Undo for destructive deletions

**Why:** Deletes currently require confirmation, then permanently remove DB rows. The UX brief called out “provide undo options for suitable actions”.

**Ideas**
- Add deferred-delete/soft-delete support (e.g. `deletedAt`) or keep deleted row snapshots for a short Undo snackbar window.
- Prioritize low-risk, frequent deletes first: conditions, trackers, inventory items, weapons, spells, feats, notes.
- Character deletion should likely stay confirmation-only or use a stronger grace period.
- Make Undo reachable and screen-reader labelled; show a clear countdown if the window is short.
- Requires schema/migration review — preserve existing databases.

**Priority:** High

---

## 2. Dice roller and roll history

**Why:** The app has no dice rolling, a core D&D companion need, especially during sessions. Do **not** fake it with static UI — needs real random rolling and persistence.

**Ideas**
- d4/d6/d8/d10/d12/d20/d100 roller with count, modifier, advantage/disadvantage.
- Recent roll history (session-scoped or persisted via SharedPreferences/DB).
- Link rolls to the active character and show results in session views where relevant.
- Optional: quick-roll buttons beside abilities, skills, saving throws, weapons and spells.
- Reuse D&D icon set (`dice/*.svg`) and design-system components.

**Priority:** High

---

## 3. Campaign / party dashboard

**Why:** The brief mentions active campaigns, recent activity and campaign management. The app currently has wiki entities and sessions, but no campaign/party management screen.

**Ideas**
- Define what a “campaign” is in this app: local campaign record + linked characters, notes, session recaps, party roster.
- Dashboard sections: active campaign, party members, recent characters/sessions, upcoming reminders (manual).
- Avoid duplicating existing wiki/notes; link into them instead.
- New tables require schema versioning and migration tests.

**Priority:** Medium–High (larger feature)

---

## 4. Mobile, web and live-service verification

**Why:** Visual verification was performed on Windows desktop (1280×800 and 400×700) only, per earlier scope decisions.

**Remaining checks**
- Android emulator/device (available AVDs: `S20_Clone_API_34`, `Television_1080p`; Android toolchain requires SDK cmdline-tools/license setup).
- iOS/macOS behavior.
- Chrome/web responsive layouts and keyboard behavior.
- Real connected Session flows (host + client over LAN) and live Foundry VTT flows with a test server.
- Check safe areas/notches on real devices, system back gestures, and soft keyboard resizing.

**Priority:** Medium

---

## 5. Secondary editor and data-entry UX

**Why:** Primary workflows got validation/feedback and localization, but some legacy wiki editors/detail dialogs remain basic.

**Ideas**
- Localize remaining hardcoded strings in secondary wiki editors/dialogs (some German-only success messages, “None”, type names, etc.).
- Apply the same inline validation, disabled/spinner save states, and keyboard flow to all wiki editor forms.
- Replace remaining raw `AlertDialog` editors/confirms with `DndDialog`/`showDndConfirmDialog` for consistent destructive styling.
- Add drag/reorder or quick-add for class levels, spell classes and creature traits if editors are used frequently.
- Audit remaining icon-only buttons for tooltips/semantics and ≥44px touch targets.

**Priority:** Medium

---

## 6. Smarter search, filters and favorites

**Why:** Search was added to spellbook, inventory and expanded in the wiki; further discovery improvements are optional.

**Ideas**
- Filters/sorting for inventory (category, type, attunement, equipped) and weapons.
- Filter by spell level/school/status; remember last filter/search during the screen session.
- Pin/favorite spells, items and wiki entries for quick access during sessions.
- Wiki search by description/content with category chips and result count.
- Keep search/filter state when navigating to details and back (state already persists on wiki; consider for other lists).

**Priority:** Medium

---

## 7. Character management depth

**Ideas**
- Show level/class/race summary on home character cards (requires efficient per-profile queries or cached summary fields).
- Quick character switcher from the character sheet AppBar/drawer.
- “Recently played” list/history beyond the single last-played pin.
- Reorder/customize bottom-navigation destinations (e.g., promote Notes or Wiki to the primary bar) and persist the preference.
- More contextual actions near stats (e.g., roll/modify ability/saving throw) once dice rolling exists.
- Bulk import/export improvements with clearer progress and validation summaries.

**Priority:** Medium

---

## 8. Gameplay/session enhancements

**Ideas**
- Host/client: richer round/turn banner, explicit round counter, turn history.
- Conditions/trackers: quick-add presets, inline +/- controls, keyboard shortcuts on desktop.
- Session end confirmation and clearer connection status/recovery messaging.
- If Foundry integration is re-enabled, add an in-app entry point guard/route helper, connection health info and re-auth flow.
- Consider screen wake-lock and large-text/color-blind themes for table use.

**Priority:** Low–Medium (depends on table usage needs)

---

## 9. Testing and quality hardening

**Ideas**
- More golden/screenshot tests for key light/dark layouts and compact widths.
- Widget tests for creator progress/validation, remaining German locale screens, and wiki search (requires injectable wiki data source or extracted pure helpers).
- Larger text-scale audits (1.5×/2.0×) on stats, creator and dialogs.
- Accessibility audit with TalkBack/VoiceOver/Narrator and contrast verification on real devices.
- Consider removing or cleaning pre-existing analyzer info lints in legacy `lib/classes/` business logic in a dedicated low-risk refactor PR.
- Add error-injection tests for auto-save failure and retry behavior.

**Priority:** Medium

---

## 10. Housekeeping / architecture notes

- Foundry VTT remains compiled in with `ENABLE_FOUNDRY_VTT=false` default. Revisit once the integration is ready for general availability; then either flip the default or remove the flag.
- `lib/configs/feature_flags.dart` is the central place for future hidden/temporary features.
- Shared UX primitives (`DndSaveController`, `DndAutoSaveIndicator`, `showDndSnackBar`, `showDndDialog` helpers) should be reused for new screens.
- Keep database schema compatibility in mind for any future feature; add migrations and verify backups/restores.

---

## 11. Rich notes: pictures and drawings

**Why:** Character notes currently support only plain text. Players and DMs often want to capture handouts, maps, clue photos, sketches and in-character doodles alongside session notes.

**Ideas**
- Add image attachments to the full-screen note editor: pick from gallery/camera/file picker, optionally downscale/compress, and place images inline after the note text (or in an ordered attachment strip).
- Add a simple drawing canvas (pen, color/width selection, eraser, clear, optional image background) that saves sketches as attachment images on the note.
- Store attachment files in the app-support directory (never rely on temporary picker paths), with DB metadata such as note ID, type, file name, order and timestamps; include a schema migration and preserve existing notes/databases.
- Show image/sketch thumbnails and an attachment count on note cards, with a full-screen/tap-to-zoom viewer and attachment deletion.
- Clean up attachment files when an attachment, note or character profile is deleted; consider orphan cleanup on startup.
- Extend XML export/import for attachments (e.g. base64 payloads or a bundled archive) while keeping legacy text-only XML imports working; keep Foundry notes read-only.
- Integrate with the editor's debounced autosave/draft-discard flow so new notes with images/drawings aren't lost and empty drafts don't create orphan files.

**Priority:** Medium
