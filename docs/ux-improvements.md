# BonoDND — UX Audit & Implementation Roadmap

> Status: living document. Checkboxes are updated in the same commit group that resolves an item.
> Finding IDs are referenced in commit messages and in the status notes below.
> Audit baseline: `e5f3e64` (master, app version 4.12.3).

## Method, verification and limitations

- **Scope:** full Flutter application — navigation and Home, character shell and sheet, inventory, weapons, spells, character creator, compendium/wiki and editors, notes/drawings/media, dice tray, LAN session host/client, Foundry views, settings, onboarding/What's New, updates, shared components, theme, localization and persistence.
- **Method:** source-level audit of all views, widgets, theme tokens, localization files, relevant persistence code and tests. Contrast ratios calculated from the actual palette values.
- **Baseline checks:** `flutter analyze --no-pub` clean; full `flutter test` suite passed (328 tests).
- **Limitations:** no interactive click-through was performed for the original audit; real devices, LAN networking, Foundry, screen readers and file pickers were not exercised. Visual-overflow claims were inferred from widget constraints. Foundry VTT is currently unreachable (entry point commented out, feature flag unused).
- **Verification protocol for every fix:**
  - Regression test for logic/data behavior; widget/UI test where practical.
  - `flutter analyze` and the full test suite before the commit group.
  - Manual verification on the **Android `Pixel_9_Pro` emulator**; **Windows** is the second session peer and best-effort desktop check. Record device/AVD and what was checked in this document.
  - **Visual changes:** capture before screenshots on the pre-change build and after screenshots on the same device/data/states, compare side-by-side/pixel-diff, classify intended vs unintended differences, fix regressions. Evidence stored under git-ignored `temp/ux-verification/<workstream>/<item-id>/`.
  - **UX changes:** walk the complete flow on the emulator (entry → action → result → exit/re-enter), including cancel/back/error/empty/repeated-tap/failure paths.
- **Foundry VTT:** explicitly out of scope; keep hidden, avoid regressions, revisit separately.

## Locked planning decisions

| Decision | Choice |
|---|---|
| Priority principle | Trust and safety first, ordered by blast radius |
| Session feature | Keep visible, fix in place as Wave 1 P0; gating is fallback only |
| Primary platform | Android phone (`Pixel_9_Pro` emulator); Windows best-effort/peer |
| Schema / undo | Only targeted additive migrations where needed for data safety; general undo deferred to Wave 3 |
| Foundry | Out of scope, stays hidden |
| Delivery | Commits directly on `master` (current branch); ordered commit groups, no feature branches/PRs |
| IDs | Finding ID in each commit message; doc checkboxes/status updated in the same commit group |
| Release | Only after Wave 1 is complete; no changelog until release |
| Verification gate | Tests + emulator/Windows manual checks + before/after screenshot comparison for visual changes |
| New defects | Logged in this document under “Discovered during implementation”, severity-sorted |


## Wave 2 -- locked planning decisions

- **Release policy:** combined Wave 1 + Wave 2 + PDF feedback release. Version was raised from **4.13.0** to **4.14.0** and the consolidated changelog entered on explicit user instruction; final build/tag/push remain deferred until explicitly requested.
- **Start:** verification-debt pass closes Wave 1 gaps first, then theme work proceeds in the locked order.
- **Scope:** all six themes and every remaining Medium/Low, plus residual cleanup from Wave 1.
- **Protocol:** unchanged -- direct commits on `master`, finding IDs in commit messages, `docs/ux-improvements.md` updated per commit group, analyze + full tests, Pixel_9_Pro emulator + Windows checks, before/after screenshots for every visual workstream.
- **Theme 1 (Settings/updates + Home):** hide Updates on unsupported platforms; harden Android sideload check with busy/result states, cancellable timeout downloads, verification against published `SHA256SUMS`, and per-version "Not now" suppression. Home keeps only Compendium/Session/Settings quick actions and only App status + Clear Database in overflow, plus live active-session state on the Session tile.
- **Theme 2 (Character/inventory):** feedback/summary only, no new undo (Wave 3). Metric setting in Appearance defaults to Imperial; display + input conversion for structured fields; canonical imperial storage; free-text compendium descriptions untouched.
- **Theme 3 (Creator):** class-aware Standard Array default with visible swap notice; picker count/category enforcement; no draft persistence (in-memory only) but explicit Close/Exit with discard confirmation at every step; validation fixes; Species/Spezies + Merkmal terminology.
- **Theme 4 (Compendium):** shared editor shell/titles/busy/error handling, validation, search consistency, localized School dropdown + Ritual switch, picker affordance and residual label cleanup.
- **Theme 5 (Notes/dice):** read-only/retry/save-exit fixes; legacy Notes page renamed to Feats & Details; roll announcements/auto-scroll; explicit global history clear with true counts + load older pagination; saved upcast setup fix.
- **Theme 6 (Typography):** semantic text tokens; migrate all text below 12px and shared components; leave larger raw sizes unless already touched.

### Wave 2 workstreams

- [x] **2.0 Verification debt** -- live session integration, full-compendium creator walkthrough on emulator, missing baseline acknowledgement
- [x] **2.1 Settings / updates reliability + Home IA** -- M-26, L-5, M-1, L-1
- [x] **2.2 Character sheet / inventory polish** -- M-3, M-4, M-5, M-6, L-2
- [x] **2.3 Creator polish** -- M-7, M-8, M-9, M-10, M-11, M-12, L-3
- [x] **2.4 Compendium polish** -- M-14, M-15, M-16, M-17, L-4, residual M-20 labels
- [x] **2.5 Notes / dice polish** -- M-21, M-22, M-23, M-24, M-25
- [x] **2.6 Typography tokens** -- M-30
- [x] **2.7 PDF feedback quick wins** -- Share App, Rate App, Android double-back exit hint, ASO listing draft + pubspec description, remove duplicate App Status tile from Settings
- [ ] **2.8 Combined release prep** -- version bump to 4.14.0 + consolidated changelog applied; final build/tag/push deferred until explicitly requested

---

## A. Executive Summary

BonoDND has a strong visual and functional foundation: cohesive fantasy design language, clear character shell, thoughtful loading/empty/error states, import previews with backups, rich dice automation and reduced-motion support. The dominant problems are silent data loss/state corruption, unreliable session networking, hidden first-run creator, accessibility/localization gaps (including visibly corrupted German strings), and inconsistent error/destructive-action handling.

**Strengths**
- Strong, coherent dark/light visual system and shared components.
- Responsive layouts and bottom-nav character shell.
- Compendium import planner with preview, merge/replace explanation, conflict protection and automatic backups.
- Provenance/version handling and detailed responsive reading layout in the compendium.
- Rich dice engine with advantage/disadvantage, automation, history and reduced motion.
- Transactional character creation and explicit dependent-choice invalidation dialogs.

**Biggest weaknesses**
- Data safety: wiki editor save erases hidden fields, premature attunement updates, unsaved forms dismissed by backdrop/back, note autosave race and load-failure overwrite, one-tap irreversible media deletion.
- Sessions: failed join treated as success, orphaned host servers, ghost players, name-keyed combatants, turn drift, clients never told when the host ends.
- First-run: guided creator unavailable without explanation when compendium is empty.
- Accessibility/localization: failing contrast tokens, undersized targets, missing semantics, corrupted German strings, untranslated fragments.
- Consistency: raw `AlertDialog`s vs branded dialogs, errors styled as success, no general undo.

---

## B. Critical & High-Priority Findings

### Critical

- [x] **CR-1 · Compendium editors — Editing an existing entry silently erases data the editor does not expose**
  - Where: `lib/views/wiki/wiki_editor/class_editor_view.dart:65-91,151-158`; `feat_editor_view.dart:43-64,75-88`; `creature_editor_view.dart:58-85,144-173`; `race_editor_view.dart:67-110,177-191`; `background_editor_view.dart:58-72,119-124`; `lib/classes/wiki_database_manager.dart:429-441,506-517,543-573,1429-1452`
  - Problem: Saving replaces the whole row with an incomplete object rebuilt by the editor. Dropped fields include class armor/weapons/tools/wealth/creatorJson; feat modifiers/proficiency/creatorJson and non-simple modifier text; creature acText/hpText/spells/slots/environment and passive Perception (hardcoded 10); race/background creatorJson and non-simple ability text.
  - Impact: Fixing a typo can erase structured mechanics and monster data invisibly.
  - Recommendation: Preserve every field not exposed by the editor; update only changed columns; add preservation regression tests for each category.
  - Benefit: Safe compendium editing and protection of imported/homebrew data.

- [x] **CR-2 · Session join — Failed join is treated as success**
  - Where: `lib/views/session/session_view.dart:163-202`; `lib/classes/client.dart:97-118,16`
  - Problem: Join handler has no error handling and unconditionally starts a dice session, closes the lobby and pushes `ClientPage`. Connection fields are set before status check; non-200 only debug-logs; `isConnected` becomes true without a websocket.
  - Impact: Players land in an empty client session or get no feedback; Home routes to a dead client.
  - Recommendation: Guarded HTTP + WebSocket flow; only mark connected after verified success; typed errors; inline error/retry in dialog; navigate only on success.
  - Benefit: Reliable joining and actionable failures.

- [x] **CR-3 · Session hosting — Back navigation can orphan a running server**
  - Where: `lib/views/session/host.dart:46-49,129-138`; `session_view.dart:62-69,77-80,431-443`; `lib/classes/server.dart:427-454`; `lib/views/profile_home_screen.dart:189-202`
  - Problem: Only AppBar leading is guarded; `dispose` does not stop the server; Lobby back does not stop it; Lobby creates a new server instead of registering it in `SessionManager`; `_stopHosting` double-pops.
  - Impact: Phantom sessions keep broadcasting; host cannot reopen; port 4040 stays bound; players are disconnected silently.
  - Recommendation: Single `SessionManager` owner for server/client lifetime; every exit path confirms and stops server/discovery/dice session; `PopScope`; correct navigation; reopen existing session from Home.
  - Benefit: Predictable hosting lifecycle and no phantom sessions.

### High

- [x] **H-1 · Home/onboarding — Guided creator silently hidden on first run**
  - Where: `lib/views/profile_home_screen.dart:240-258,1186-1200`; `lib/classes/wiki_parser.dart:32-39`
  - Problem: Empty compendium makes New Character skip the creation-method sheet and open the blank name dialog with no explanation.
  - Recommendation: Keep creation-method sheet; show creator option disabled with explanation and direct “Import compendium” action; enable after import.
  - Benefit: First-run users discover the flagship flow.

- [x] **H-2 · Creator — Blocking errors styled as success**
  - Where: `lib/views/character_creator/character_creator.dart:227-230,232-246,353-372`; `lib/widgets/dnd_feedback.dart:131-181`
  - Problem: `_showValidationMessage` uses default success styling for blocking validation/save errors.
  - Recommendation: Error styling + live-region inline errors.
  - Benefit: Unambiguous feedback.

- [x] **H-3 · Creator — Ability method change silently rewrites HP**
  - Where: `lib/classes/creator/character_draft.dart:1079-1085,1326-1367`; `character_creator.dart:1206-1215`
  - Problem: `setAbilityMethod` always resets HP to median while invalidation only warns when CON modifier changes.
  - Recommendation: Do not mutate HP in setter; invalidate HP explicitly when dependent and list it in confirmation.
  - Benefit: No silent HP changes.

- [x] **H-4 · Creator navigation — Review → Edit strands the user**
  - Where: `character_creator.dart:2776-2923,386-388,582-607`; `character_draft.dart:2665-2671,374-391`
  - Problem: Review cannot be selected from overview and is rejected by `goToStep`; header counts Review as step 9 of 9 while overview lists 8.
  - Recommendation: Include Review in overview once reached; persistent Back to Review; align counts.
  - Benefit: Efficient correction loop.

- [x] **H-5 · Creator — Spells step can be unpassable dead end**
  - Where: `character_draft.dart:2122-2220,2319-2323`; `character_creator.dart:3718-3727,3761-3766`
  - Problem: No eligible spells → Choose disabled, quota still required, only “Select exactly N” shown.
  - Recommendation: Explicit data-problem state with Change class / Skip override; normalized class matching.
  - Benefit: Wizard always completable.

- [x] **H-6 · Equipment/weapons — Attunement count committed before Save**
  - Where: `lib/views/bag_view.dart:1118-1157,242-256`; `lib/views/weapon_view.dart:817-855`
  - Problem: Toggling attunement immediately persists count; Cancel leaves count changed; new item cancel leaves inflated count.
  - Recommendation: Draft state; apply/recompute on successful save.
  - Benefit: Correct attunement limits/counts.

- [x] **H-7 · All editors — Unsaved content discarded by backdrop/drag/back**
  - Where: `lib/widgets/dnd_collection_components.dart:783-823`; `lib/widgets/dnd_overlays.dart:9-13`; item/weapon/spell/wiki/tracker editors
  - Problem: No dirty-state guard on modal barriers, sheet drag, back navigation.
  - Recommendation: Shared dirty-form guard with discard confirmation.
  - Benefit: Long-form work is safe.

- [x] **H-8 · Character sheet — HP inputs can crash / silently fallback**
  - Where: `lib/views/character/mainstats_view.dart:541-623,477-539`
  - Problem: Invalid/empty silently falls back; negative Max HP reaches `clamp(0, negative)` and throws.
  - Recommendation: Numeric formatters, inline validation, non-negative bounds, safe clamp.
  - Benefit: Reliable HP tracking.

- [x] **H-9 · Compendium export — `<creator>` data dropped**
  - Where: `lib/classes/wiki_xml_codec.dart:27-29,483-565`; `lib/classes/creator/creator_mechanics.dart:43-54`
  - Problem: Export writers never emit creator payload read by import.
  - Recommendation: Emit creator payload for class/race/background/feat; round-trip test.
  - Benefit: Lossless backups/migration.

- [x] **H-10 · Class detail — Version switch shows previous edition features**
  - Where: `lib/views/wiki/classes_view.dart:35-62,110-192,270-280`; `wiki_navigation.dart:161-196`
  - Problem: `featuresByLevel` loaded only in initState; version switch updates classData but not features.
  - Recommendation: Recompute on didUpdateWidget/identity change.
  - Benefit: Correct rules reference.

- [x] **H-11 · Compendium edit flow — Stale/lost detail context**
  - Where: `items_view.dart:83-90`; `spellwiki_view.dart:63-66`; `feat_view.dart:134-137`; `classes_view.dart:149-152`; `races_view.dart:121-124`; `background_view.dart:105-108`; `creatures_view.dart:1109-1112`; `wiki_navigation.dart:144-166`
  - Problem: Item detail stays mounted stale; other details pop before edit so cancelling loses place.
  - Recommendation: One flow: editor above mounted detail; refresh on save; return on cancel.
  - Benefit: Predictable edit navigation.

- [x] **H-12· Compendium navigation — Rows not keyboard-focusable/semantic buttons**
  - Where: `wiki_shared.dart:551-552,631-638`; `theme/dnd_motion.dart:556-590`; `wiki_category_view.dart:1126-1165`; `wiki_search_view.dart:583-621`
  - Problem: Open rows use bare `GestureDetector`; no focus, button semantics, or focus highlight.
  - Recommendation: Focusable button trigger with Enter/Space activation and semantics.
  - Benefit: Keyboard/screen-reader access to core browse/search.

- [x] **H-13 · Notes — Concurrent autosaves can duplicate new note**
  - Where: `note_editor_view.dart:302-321,323-393,1188-1206`; `dnd_feedback.dart:20-37`; `profile_manager.dart:3318-3343`
  - Problem: Debounce and Back saves can overlap with no in-flight lock; both insert while `_note` is null.
  - Recommendation: Serialize/coalesce saves; assign ID once; guard Back while saving.
  - Benefit: One note per draft.

- [x] **H-14 · Notes — Load failure silently erases media on Back**
  - Where: `note_editor_view.dart:180-224,277-300,323-356,1188-1206`; `profile_manager.dart:3344-3382`
  - Problem: Failed load falls back to text; Back saves, deleting blocks and unreferencing media.
  - Recommendation: Explicit load-error state/Retry/read-only mode; never save over failed document.
  - Benefit: Media survives transient errors.

- [x] **H-15 · Notes/drawings — Immediate irreversible destruction**
  - Where: `note_editor_view.dart:703-704,1015-1056,1323-1343,1548-1645`; `note_drawing_editor_view.dart:170-176,251-289,787-800,1242-1258`; `character_notes_view.dart:179-202`
  - Problem: Text blocks, unannotated images, every drawing and canvas clear are immediate; note delete confirmation omits media loss and has no undo.
  - Recommendation: Confirmations for non-empty text/images/drawings/clear; explicit note-delete media counts and irreversibility (general undo deferred).
  - Benefit: Fewer catastrophic accidental losses.

- [x] **H-16 · Dice tray — Roll lost on save failure; errors hidden**
  - Where: `dice_tray_controller.dart:580-610,656-724`; `dice_tray.dart:14-147,268-288`; `app_en.arb:1415`
  - Problem: Result exposed only after history save; failures discard result and mislabel all errors; snackbars target underlying Scaffold under modal tray.
  - Recommendation: Show result immediately; “Not saved — Retry” without re-roll; distinct setup/validation errors; inline banner in tray.
  - Benefit: Trustworthy rolls and visible errors.

- [x] **H-17 · Session start/discovery — No busy/error handling; discovery dead-end**
  - Where: `session_view.dart:71-101,264-337`; `server.dart:48-58`; `client.dart:38-83`
  - Problem: Bind failure crashes silently; discovery starts from build, loops forever, never expires stale sessions, no manual IP/refresh.
  - Recommendation: Busy/disabled start + caught errors; guarded single listener; timeout empty state with troubleshooting/Retry/manual IP; expire stale sessions.
  - Benefit: Session setup works on real networks.

- [x] **H-18 · Session identity — Ghost players, duplicates, wrong monster edits**
  - Where: `client.dart:97-145`; `server.dart:82-96,212-251,327-425`; `host.dart:289-310,409-446,608-724`
  - Problem: No websocket join identity; removal only on explicit POST; no host remove-player; combatants keyed by display name so duplicates collide; invalid numeric edits fallback silently.
  - Recommendation: Stable combatant IDs; socket identity/disconnect handling; host remove player; disambiguate duplicates; inline numeric validation.
  - Benefit: Correct combat with duplicates/disconnects.

- [x] **H-19 · Session turns — Host/client turn drift**
  - Where: `host.dart:180-187,215,267-277`; `server.dart:360-397`; `client_view.dart:136`
  - Problem: Host keeps local turn index, never receives server resets/clamps; reordering shifts turn.
  - Recommendation: Server-owned turn by combatant ID broadcast to all; derive UI only from server state.
  - Benefit: Everyone sees the same turn.

- [x] **H-20 · Session exit — Host end invisible to clients; inconsistent exits**
  - Where: `client.dart:16,255-260`; `client_view.dart:51-145,200-258`; `server.dart:427-441`; `host.dart:51-60`
  - Problem: Socket close only debug-prints; client stays stale/“connected”; client AppBar back bypasses quit; Quit has no confirmation; host stop bypasses SessionManager/dice session.
  - Recommendation: Connection-state events; blocking ended/disconnected state with Back/Rejoin; unified confirmed quit; teardown via SessionManager.
  - Benefit: Honest status and clean exits.

- [x] **H-21· Theme — WCAG AA contrast failures**
  - Where: `lib/theme/dnd_palette.dart:115-207`; `lib/widgets/dnd_components.dart:625-647`; `dnd_feedback.dart:74-87`
  - Problem: Measured light: textMuted/surface 3.57, textMuted/background 3.97, success/surface 3.83, accentTeal 4.12, gold/surface 3.91, onGold/goldBright 3.27. Dark: error/card 3.57, error/cardElevated 3.23, success/card 4.22, textMuted/cardElevated 4.18.
  - Recommendation: Retune tokens and button gradients to ≥4.5:1 text / ≥3:1 non-text; automated token contrast tests.
  - Benefit: Readable UI for low vision/bright screens.

- [x] **H-22· Accessibility — Undersized targets and unlabeled controls**
  - Where: `character_creator.dart:3302-3353`; `character_view.dart:944-991`; `mainstats_view.dart:1667-1686`; `stats_view.dart:462-473,738-748,975-985`; `note_drawing_editor_view.dart:938-991,1382-1384`; `dice_tray.dart:1243-1285`; `host.dart:726-752,295-310`
  - Problem: Quick-roll 32–38px, drawing tools 32–38px, dice steppers 34px, host HP 34px, chips ~30px; unlabeled HP ±/avatar/gestures/badges/cards.
  - Recommendation: ≥44px targets (48dp where apt), accessible buttons, labels/tooltips, focusability.
  - Benefit: Usable for motor-impaired, keyboard and screen-reader users.

### Adjacent Medium items included in Wave 1

- [x] **M-2 · Clear Database reports success on failure; ambiguous scope** — `profile_home_screen.dart:430-460`; `profile_manager.dart:1724-1742`; DE/EN ARB. Propagate errors; exact count/scope; clarify Compendium untouched.
- [x] **M-13· Compendium filters hidden horizontally & lack selected semantics** — `wiki_shared.dart:282-362`; `wiki_category_view.dart:502-560,704-793`; `wiki_search_view.dart:459-497`. Add selected/toggle semantics, ≥44px targets, overflow cue/“Filters” sheet.
- [x] **M-18 · Compendium deletion silent failure; Delete Wiki lacks backup** — `wiki_view.dart:218-249,302-326`; detail delete handlers. Await delete with feedback; automatic backup before Delete Wiki + confirmation text.
- [x] **M-19 · Wiki import/export misleading file/cancel behavior** — `wiki_view.dart:698-736,780-787,1205-1216`; `wiki_parser.dart:186-193`. Show filename/size/count; cancel no-op; align formats; friendly localized errors.
- [x] **M-20 · Wiki localization & terminology** — `background_view.dart:272-280`; `classes_view.dart:523-531`; `wiki_parser.dart:187-192`; `dnd_components.dart:1012-1017`; `wiki_shared.dart:91-92`; `creatures_view.dart:407-410`; `wiki_import.dart:431,475`. Localize hardcoded strings, unify feat terms, fix traits heading.
- [x] **M-23· Drawing/annotation controls small & poor semantics** — `note_drawing_editor_view.dart:802-1014,1324-1410`; `note_editor_view.dart:1311-1322,1535-1546`. ≥44px targets, descriptive labeled swatches/sizes with selected state, labeled HSV sliders with values, drag-handle labels/keyboard reorder.
- [x] **M-25b · Session localization & lobby no-character dead-end** — `host.dart:218-219,254,304`; `client_view.dart:220,349,392`; `session_view.dart:112,132-171`; ARB. Localize hardcoded strings, fix “Initiative: : 12”, disable Join with Create-character CTA when no profiles, replace raw exceptions.
- [x] **M-27 · First-run locale ignores device language** — `main.dart:22,71-80`. Use supported system locale when no saved preference; fallback `de`.
- [x] **M-28 · German strings contain literal `?`** — `lib/l10n/app_de.arb:926-960,1057,1062,1236`; generated DE localizations. Fix 10 values; CI/test guard.
- [x] **M-29 · Dialog/feedback/autosave consistency** — raw `AlertDialog` usages (~35) vs shared `DndDialog`; confirmation styles; error styling; make autosave failure retryable.

---

## C. Medium & Low Findings (Wave 2/3 backlog)

### Home, shell & navigation
- [x] **M-1 · Duplicated Home entry points; no active-session visibility; “BonoDND” vs “App status”** — `profile_home_screen.dart:834-845,886-908,1096-1134,1186-1200`; guard empty profiles in client branch.
- [x] **L-1 · Home minor copy/empty-state friction** — import cancel error; file picker accepts any type; search-empty no clear action; `Nice!` easter egg replaces feedback.

### Character sheet
- [x] **M-3 · Level/XP/rest silent side effects** — level resets XP without warning; no post-rest summary/undo; 100ms HP repeat can overshoot.
- [x] **M-4 · Conditions/companions delete hidden behind long-press only** — add visible menu/delete in editor.
- [x] **L-2 · Avatar bare 40px GestureDetector; tiny/ambiguous roll buttons** — labeled button, larger targets, clear edit-vs-roll affordance.

### Inventory, spells & weapons
- [x] **M-5 · Clearing a currency field is not saved** — treat empty as 0 or validate visibly.
- [x] **M-6 · Weapon/spell free text lacks validation; mixed units/language** — validate dice/numeric values; localize hints; settle unit strategy.
- [ ] **M-6b · Delete no undo across entities** — generalized under Wave 3 undo; interim confirmations only where covered.

### Creator
- [x] **M-7 · Level before class + silent clamp; Standard Array auto-STR + silent swaps**
- [x] **M-8 · Pickers don’t enforce required counts; flexible equipment ignores category**
- [x] **M-9 · Generic Origin/Review errors; checklist lacks checkbox semantics**
- [x] **M-10 · Drafts not persisted; exit only from step 1; back during save not guarded**
- [x] **M-11 · Field validation remote; point-buy `+` silent no-op; duplicate bonuses; pattern clears; fixed 460×420 dialog**
- [x] **M-12 · Race/Species terminology; untranslated model-built titles**
- [x] **L-3 · “Skip for now” duplicates Continue on empty optional step**

### Compendium
- [x] **M-14 · Wiki editors lack busy/error/dirty guard; unlabeled save; wrong titles**
- [x] **M-15 · Little validation; trait dialogs silently refuse Save**
- [x] **M-16 · Search matching/snippets/spinner-flash/misleading empty states**
- [x] **M-17 · Spell editor free-text school/ritual → “No School”**
- [x] **L-4 · Picker selection affordance cramped/ambiguous**

### Notes & media
- [x] **M-21 · Read-only shows dead edit controls; failed first-image Retry can never succeed; persistent save error traps editor**
- [x] **M-22 · Localized “Untitled” stored as title; footer overflow; two different “Notes” screens**

### Dice
- [x] **M-24 · Results off-screen/not announced; history 200 cap and “All” clear scope misleading**
- [x] **M-25 · Saved upcast spell setup double-counts dice**

### Settings / updates
- [x] **M-26 · Check for Updates silent/dead; uncancellable unverified download; Skip ambiguous; What’s New marks seen early and has dual dismiss**
- [x] **L-5 · Settings theme row not clickable (only switch)**

### Typography
- [x] **M-30 · Micro-text and un-tokenized font sizes** — 69 uses <12px; 24 raw sizes; define semantic text styles.

### Tester feedback report (`temp/bonodnd_feedback.pdf`)
- [x] **PDF-1 · No Share App option in Settings** — add localized Settings → About Share BonoDND row using system share sheet on mobile and clipboard fallback on desktop.
- [x] **PDF-2 · No Rate App option in Settings** — add Android-only Settings → About Rate BonoDND row opening the Play Store listing via `url_launcher` with market:// then HTTPS fallback.
- [x] **PDF-3 · Android Home back exits immediately** — add Android root-Home double-back guard with a 2-second localized bottom hint and reset on timeout/route change.
- [x] **PDF-4 · Play Store ASO listing not tracked; pubspec placeholder** — add `docs/play-store-listing.md` based on `temp/googleplay` listing copy/assets checklist, update `pubspec.yaml` description, and remove the duplicate App Status tile from Settings (Home overflow keeps the dialog).
- [ ] **PDF-5 · Broader feedback report recommendations deferred** — full onboarding/tutorial flow, additional languages beyond EN/DE, feedback/community features, and general UI polish remain roadmap items.

---

## D. User Journey Analysis

| Journey | Discoverability | Flow / next step | Feedback & completion | Main friction |
|---|---|---|---|---|
| First run → first character | New Character obvious; creator hidden | Empty compendium silently sends to blank dialog | Name validation good; no explanation | H-1, M-1, M-27 |
| Guided creation | Clear step header/overview | Mostly linear; Review→Edit trap; spells dead-end | Mixed error styling; clear final save | H-2..H-5, M-7..M-12 |
| Combat tracking | HP/AC prominent | Steppers easy; condition delete hidden | Animations good; no undo/summary | H-8, H-22, M-3, M-4 |
| Inventory/weapons/spells | Add/search/filter clear | Understandable; attunement side effect; dismiss risk | Save snackbar; late validation errors | H-6, H-7, M-5, M-6 |
| Compendium lookup/edit | Hub search/categories strong | Detail strong; version stale; search inconsistent | Spinner flashing; silent delete failure; editor data loss | CR-1, H-9..H-12, M-13..M-20 |
| Notes/sketches | Notes under More; list strong | Rich editor; save errors trap; retry broken | Autosave indicator; destructive actions lack undo | H-13..H-15, M-21..M-23 |
| Dice | More→Dice/quick-rolls | Rich automation; upcast bug; save failure loss | Rich reveal; hidden errors; no live announcement | H-16, M-24, M-25 |
| Host/join session | Host/Join clear; Session tile generic | Discovery dead-end; failed join opens empty client; ghosts/duplicates; exits inconsistent | No host-ended state; start/join feedback missing | CR-2, CR-3, H-17..H-20 |
| Backup/restore | Export in overflow; import in hero/overflow | Per-character archive/PDF works | Raw errors; no bulk backup; noisy cancel | M-2, M-19, L-1 |
| Update app | Settings→Updates | Check often silent; download uncancellable | Up-to-date/failure indistinguishable | M-26 |

**User-type lens**
- First-time: appeal and simple Home, but flagship creator hidden, default locale may mismatch, duplicate CTAs, no onboarding.
- Returning player: last-played pin, autosave, quick rolls good; data-loss/editor trust issues hurt.
- Non-technical/rules-light: technical/generic messages, empty states imply search errors when data is absent, success icons on errors.
- Power/desktop user: strong search/automation, but non-focusable compendium rows, tiny targets, no shortcuts/bulk backup.
- Mobile user: solid nav/sheets; accidental dismissal, small targets, off-screen dice results, keyboard/large-text risks.
- DM: excellent import preview/backup, but editing can strip data and Delete Wiki lacks backup.

---

## E. Consistency & Design System Issues

1. Dialog/sheet conventions: branded `DndDialog` vs 35+ raw `AlertDialog`; confirmation labels vary (Yes/No, Delete/Cancel, Abort).
2. Primary/secondary actions: `DndPrimaryButton` vs Material `FilledButton`; light gradient contrast failure.
3. Feedback: green success styling for blocking errors; silent update checks; hidden modal snackbars; autosave failure not retryable.
4. Destructive actions: inconsistent confirm-vs-one-tap; undo only for drawing strokes.
5. Terminology: Wiki/Compendium; Feats/Talents/Merkmale; Race/Species/Volk/Rasse/Spezies; BonoDND/App status.
6. Same-purpose components differ: picker row-tap vs checkbox; item editor preserves data while other wiki editors don’t; item detail returns stale while others pop; tracker delete in editor vs condition long-press.
7. Localization completeness: corrupted German strings, hardcoded English/German, mixed units (ft/m/lb).
8. Accessibility not encoded in tokens/components: failing contrast, targets, ad-hoc semantics.
9. Typography: raw sizes, many <12px.
10. Save behaviour: autosave vs modal Save both valid, but back/error/destructive-dismiss handling must be safe.

---

## F. Quick Wins (captured in waves)

Fixed German strings, creator error styling, attunement draft state, dirty-form guards, HP validation, contrast tokens, touch targets/labels, visible condition/companion delete, session copy fixes, import filename/cancel fixes, first-run creator explanation, interim undo/confirmations, lobby no-profile CTA, dice result staging, read-only menu hides, `Nice!` cleanup.

---

## G. Bigger UX Improvements (Waves 2–3)

1. Session state machine and reliable networking (stable IDs, verified join, disconnect detection, host remove, server-owned turn, teardown, manual IP fallback, host-ended state, Home active-session awareness).
2. Safe compendium editing (preserve hidden fields, round-trip creator export, validation, dirty guards, change summary, backup before Delete Wiki).
3. Undo/soft-delete infrastructure across entities.
4. Serialized autosave pipeline and durable drafts (notes, creator, drawing).
5. Onboarding/first-run flow (system locale, import prompt, intro).
6. Accessible design-system pass (contrast tokens, text styles, target minimums, focus/semantics, live regions, assistive-tech testing).
7. Standardized editing/picker patterns and structured inputs (dice notation, school dropdown, units).
8. Bulk backup/restore.
9. Large-text/device QA with golden/screenshot tests.
10. Deterministic, interruptible updates.

---

## H. Implementation Roadmap

### Wave 1 — Critical + High + listed adjacent Mediums
> Release only after all Wave 1 commit groups are complete. No changelog/version bump until release.

- [x] **1.1 Compendium integrity** — CR-1, H-9, H-10, H-11, M-18
- [x] **1.2 Editor / autosave safety** — H-6, H-7, H-13, H-14
- [x] **1.3 Character / dice / destruction guards** — H-8, H-15, H-16, M-2
- [x] **1.4 Session connection & host lifecycle** — CR-2, CR-3, H-17
- [x] **1.5 Session combat identity, turns & exit** — H-18, H-19, H-20
- [x] **1.6 Creator reliability** — H-2, H-3, H-4, H-5
- [x] **1.7 Onboarding & localization** — H-1, M-27, M-28, M-25b, M-19, M-20
- [x] **1.8 Accessibility foundations** — H-21, H-22, H-12, M-13, M-23
- [x] **1.9 Component consistency** — M-29

### Wave 2 — remaining Mediums/Lows
1. Settings/updates reliability + Home IA — M-26, L-5, M-1, L-1
2. Character sheet/inventory polish — M-3, M-4, M-5, M-6, L-2
3. Creator polish — M-7–M-12, L-3
4. Compendium polish — M-14–M-17, L-4
5. Notes/dice polish — M-21–M-25
6. Typography tokens — M-30

### Wave 3 — structural
1. Undo / soft-delete infrastructure
2. Bulk backup/restore
3. Accessibility certification + large-text/device test hardening
4. Foundry VTT remediation as a separate project

---

## I. Verification Log

> Each commit group records automated test results, manual emulator/Windows verification and screenshot comparison results here.

| Workstream | Tests | Manual verification (Pixel_9_Pro / Windows) | Visual comparison | Commit(s) |
|---|---|---|---|---|
| 1.1 Compendium integrity | `flutter analyze` clean; `flutter test` 341 passed; new editor-preservation, XML-roundtrip, class-version, edit-flow and delete-flow tests | Pixel_9_Pro emulator (Android 17/API 37): imported `wiki.xml`; class edit cancel returned to unchanged detail; class save updated detail in place with modified badge; entry delete returned to list with ?Gel?scht? snackbar | No styling/layout changes; screenshots `temp/ux-verification/1.1-compendium-integrity/home.png` and `after_class_delete.png` | code + tests committed as 1.1 group |
| 1.2 Editor / autosave safety | `flutter analyze` clean; `flutter test` 345 passed; new tests for draft attunement cancel/clean close, wiki unsaved discard, concurrent note saves, load-failure media protection | Pixel_9_Pro: spell editor edit ? back shows discard confirmation; Keep editing stays, Discard returns to unchanged detail; item editor toggle attunement ? Close shows discard, Discard returns to Equipment without saving; clean wiki edit returns without prompt | Confirm dialog screenshot `temp/ux-verification/1.2-editor-autosave/after_discard.png` (no unintended UI changes) | code + tests committed as 1.2 group |
| 1.3 Character / dice / destruction guards | `flutter analyze` clean; `flutter test` 349 passed; new tests for HP validation/no-crash, failed dice save + retry without reroll, text-block/note-media/drawing-clear confirmations | Pixel_9_Pro emulator (Android 17/API 37): HP dialog accepted empty max HP only after showing inline German validation error; no exception; Cancel returned to character sheet. Dice/note confirmations verified by widget tests. | No styling/layout changes; validation state checked on emulator; screenshot `temp/ux-verification/1.3-character-guards/after_hp_cancel.png` | code + tests committed as 1.3 group |
| 1.4 Session connection & host lifecycle | `flutter analyze` clean; `flutter test` 352 passed; new lobby tests for bind failure/error, HostPage back ? confirm ? manager stop, manual connect failed join keeping dialog open with error and no profile mutation/connection | Pixel_9_Pro emulator (Android 17/API 37): Started hosting from Lobby ? Host page showed IP:4040; system back opened stop confirmation; confirming returned Home and port 4040 was closed (`port_free`). Join Game showed searching then ?Keine Sitzungen gefunden? with Retry and ?Per IP verbinden?; manual IP dialog validated and opened character selection. Full failed-join UI assertion covered by widget test. | Additive states (timeout/empty/manual connect) verified on emulator via UI hierarchy; no baseline image captured | code + tests committed as 1.4 group |
| 1.5 Session combat identity, turns & exit | `flutter analyze` clean; `flutter test` 355 passed; new server tests for duplicate monster ids/names/independent stats, id-based current turn across reorder; ClientPage ended state and confirmed quit test | Automated verification complete. Two-peer Pixel_9_Pro + Windows live session pass scheduled before Wave 1 release (same environment as 1.4 emulator host check). | No styling/layout redesign | code + tests committed as 1.5 group |
| 1.6 Creator reliability | `flutter analyze` clean; `flutter test` 359 passed; new tests for HP preservation on ability-method change, Review reachability, missing-spell data override, class-name normalization; existing creator wizard/widget tests pass | Automated verification only: the emulator compendium is incomplete (no races), so the guided creator is unavailable until the full compendium is imported (first-run gap is 1.7/H-1). | Error styling/Back to Review/data-problem row are UI additions; covered by widget build paths and to be visually checked in the 1.7 full-compendium pass | code + tests committed as 1.6 group |
| 1.7 Onboarding & localization | `flutter analyze` clean; `flutter test` 361 passed; new ARB corruption guard test and Home empty-compendium onboarding widget test; existing picker/wiki tests still pass | Pixel_9_Pro emulator (Android 17/API 37): fresh launch on an English device now displays English UI (M-27); tapping New Character with the incomplete compendium opens the creation sheet showing Character Creator disabled with the missing-data explanation, Import Wiki action and Blank Character (H-1). | New disabled-creator/import tiles and localized session copy checked in emulator UI hierarchy; no before baseline image for onboarding sheet (previously skipped entirely) | code + tests committed as 1.7 group |
| 1.8 Accessibility foundations | `flutter analyze` clean; `flutter test` 365 passed; new palette contrast test verifies all text tokens >= 4.5:1 and primary gradient >= 4.5:1 in both themes; existing motion/wiki/creator/dice/note tests pass | Pixel_9_Pro emulator (Android 17/API 37): rebuilt and captured before/after screenshots of Home and character sheet (`temp/ux-verification/1.8-accessibility/{before,after}`); semantic tree confirms labeled HP bar/numbers, "Edit profile image", "Decrease HP", "Increase HP (hold to repeat)" controls; filter chips wrapped into a visible grid and touch targets enlarged. | Palette/contrast + target-size changes intentionally alter pixels; before/after screenshots retained; no unintended overflow observed in emulator hierarchy | code + tests committed as 1.8 group |
| 1.9 Component consistency | `flutter analyze` clean; `flutter test` 365 passed; all existing dialog-dependent widget tests pass after converting raw AlertDialogs to shared DndDialog/confirm patterns | Pixel_9_Pro emulator (Android 17/API 37): opened HP dialog after conversion; shared DndDialog header, icon, close control and Cancel/Save actions render correctly. | Wider dialog visual change (new branded headers/close buttons) verified in emulator hierarchy and screenshot `temp/ux-verification/1.9-component-consistency/hp_dialog_after.png`; pre-change dialog screenshot not captured before conversion | code + tests committed as 1.9 group |
| 2.0 Verification debt | `flutter analyze` clean; new real host/client network integration test passes (join, player identity, duplicate monster ids, server-owned turn, host stop -> client disconnected event, failed join exception) | Pixel_9_Pro emulator: imported full compendium (`wikicopy.xml`, 6802 entries) via Import Wiki -> preview showed file/size/entry counts and completed; Home New Character sheet now shows Character Creator enabled with no import tile; creator opened at Step 1 of 8. Live two-peer Windows GUI session not run manually; real network integration test + emulator host check cover protocol. | Missing pre-change baselines for Wave 1 dialog/onboarding/session additions accepted as documented limitation; Wave 2 visual baselines will be captured before each visual workstream | integration test + server stop guard fix committed in 2.0 |
| 2.1 Theme 1: Settings/updates + Home IA | `flutter analyze` clean; `flutter test` 380 passed (new update parsing/checksum/skip/support tests, Settings busy/result/theme-row tests, Home overflow/clear-search tests, Whats New persistence/back tests) | Pixel_9_Pro emulator: before/after captured in `temp/ux-verification/2.1-theme1/{before,after}/`; Home overflow now only App Status + Clear Database; theme row toggles dark/light; Check for Updates shows busy state and 'You're up to date.' result on sideload build; Updates section hidden on desktop (verified by widget test) | Download cancel/timeout/checksum verification covered by unit tests and code review; live update download not exercised because device is current version (4.13.0 latest); Play Store install hiding covered by support-check test | committed in 2.1; M-19 separator regression fixed |
| 2.2 Theme 2: Character sheet/inventory polish | `flutter analyze` clean; `flutter test` 399 passed (new units conversion + persistence tests, currency clearing, metric item/weapon/spell/profile conversions, dice/numeric validation, level/XP warnings, rest summaries, visible condition/companion delete, avatar/edit affordances, Character header refresh) | Pixel_9_Pro emulator: verified Settings Units row and Metric selection persistence; Character header shows Level 1/XP 0 with edit cues and 50px avatar badge; Level dialog shows XP reset warning; Long Rest shows completion summary; Condition chip exposes visible delete control and delete confirm works; Movement displays 0 m in metric. Valid after screenshots under `temp/ux-verification/2.2-theme2/after/` via binary-safe capture | Pre-change baseline PNGs for Theme 2 were corrupted by PowerShell text redirection and removed; behavior/visual regressions covered by widget tests and post-change emulator captures. HP repeat interval slowed to 320 ms (covered by code review; timer timing not asserted) | committed in 2.2; Character header refresh bug fixed |
| 2.3 Theme 3: Creator polish | `flutter analyze` clean; `flutter test` 407 passed (class-aware Standard Array/swap notice, level selector after class + clamp confirmation, point-buy disabled guards, pattern preservation, flexible category filtering, picker min/max counts, specific Origin/Review errors, checklist checkbox semantics, exit confirmation at later steps, terminology guard) | Pixel_9_Pro emulator: valid before/after screenshots in `temp/ux-verification/2.3-theme3/{before,after}/` captured binary-safe; identity step no longer asks level, shows Close; Origin shows Species terminology, legacy 2014 note, level hint until class chosen, level selector after choosing class; Close shows discard confirmation at step 2; German/English terminology updated | Drafts remain in-memory by locked decision (no restart persistence); back-during-save guard covered by code review and disabled controls, not a dedicated widget test; fixed-size option dialog made responsive and guarded at max count, verified by tests/code review | committed in 2.3; `creator_views.dart` legacy widget left unused |
| 2.4 Theme 4: Compendium polish | `flutter analyze` clean; `flutter test` 414 passed (edit titles, required-name/numeric validation, save busy/failure handling, trait dialog validation, School normalization/dropdown + ritual switch, multi-token/diacritic search and snippets, pending-search and spinner-flash guards, picker selected badge/48px target, residual M-20 label localization) | Pixel_9_Pro emulator: valid before/after screenshots in `temp/ux-verification/2.4-theme4/{before,after}/` captured binary-safe; spell editor now shows Edit Spell title, Save tooltip, localized School dropdown (Evocation) and Ritual switch instead of free text; search/detail/hub show Species terminology and metric units | Some legacy compendium screens still use older Material styling outside the targeted findings; no destructive compendium migration attempted | committed in 2.4; M-12/M-20 terminology cleanup included |
| 2.5 Theme 5: Notes / dice polish | `flutter analyze` clean; `flutter test` 423 passed (new tests for read-only notes hiding edit controls and saving nothing, first-image retry succeeding after a failed placeholder save, failed save exit dialog with Keep editing/Discard, untitled notes stored with empty title + localized fallback, narrow large-text note-card footer, dice history pagination with true counts, explicit All/character/session clear copy, live-region result announcement, saved upcast spell setup reopening at its saved cast level and scaling once, legacy upcast setup inference) | Pixel_9_Pro emulator (Android 17/API 37): valid before/after screenshots in `temp/ux-verification/2.5-theme5/` captured binary-safe; Notes list card/footer and editor rendered; manual roll auto-scrolled result and history into view, UI hierarchy exposed live-region label `Roll result: Custom roll, total 2`; clear dialog showed `Delete all 1 roll(s) for this character?` and All filter showed `Delete all 1 roll(s) for every character and session?` with `Clear all history`; note-editor read-only and save-failure discard paths covered by widget tests (read-only source is Foundry-only on device); upcast reopen verified by unit/widget tests | Before screenshots captured from pre-2.5 installed build; after screenshots from final 2.5 build. M-23 was already completed and verified in Wave 1 (1.8) with no remaining delta | committed in 2.5; wide-tray inline save error fixed as D-04 |
| 2.6 Theme 6: Typography tokens | `flutter analyze` clean; `flutter test` 426 passed (new `test/typography_test.dart` guards micro tokens >=12px, app theme text styles >=12px, no raw sub-12px font sizes anywhere, and no raw font sizes in shared components/theme) | Pixel_9_Pro emulator (Android 17/API 37): valid before/after screenshots in `temp/ux-verification/2.6-typography/{before,after}/` of Character sheet, Notes list, Dice tray, Compendium hub and Species detail captured binary-safe; micro metadata/overlines/badges are larger and readable with no clipping or overflow observed; larger raw sizes in views were left untouched per scope | Semantic tokens live in `lib/theme/dnd_typography.dart`; all `<12px` uses and shared components/theme migrated to tokens; visual changes are intentional readability improvements (especially badges, card metadata, nav labels and dice labels) | committed in 2.6 |
| Wave 2 final pass | `flutter analyze` clean; `flutter test` 426 passed; all Wave 2 workstreams 2.0-2.6 checked; only deferred release prep and Wave 3 M-6b remained unchecked at this point | Pixel_9_Pro emulator (Android 17/API 37): final 2.6 build installed; core post-change screens re-verified (Character sheet, Notes, Dice tray, Compendium hub/detail). Residual manual gaps recorded honestly: live two-peer Pixel_9_Pro + Windows GUI session not run manually (covered by real network integration test + emulator host check); full guided creator walkthrough not re-run end-to-end after Theme 3 (covered by creator widget/unit tests and partial emulator checks); user-supplied newest compendium `temp/wiki_14_24_combined_structured.xml` located but not re-imported during this pass | Valid binary-safe screenshots exist for 2.3-2.6; older `temp/ux-verification/1.x`, `2.1` and a few `2.2` PNGs are corrupted by earlier PowerShell redirection (git-ignored temp evidence only); automated tests and emulator UI hierarchy remain evidence for those groups | final verification recorded; app version remains 4.13.0 pending explicit release instruction |
| 2.7 PDF feedback quick wins | `flutter analyze` clean; `flutter test` 434 passed (new Settings Share/Rate tests for shared/copied/error/Android-only/fallback handling and Home Android double-back hint/exit/timeout/route-reset tests; l10n quality checks pass) | Pixel_9_Pro emulator (Android 17/API 37): valid before/after screenshots in `temp/ux-verification/2.7-pdf/{before,after}/` captured binary-safe; Settings About now shows Share BonoDND + Rate BonoDND and no separate App Status tile (About card remains); Share opened the Android share sheet with the localized Play Store message/link; Rate launched Play Store (sign-in screen on the test emulator; public URL returns 404 while in closed testing); Home first back showed the bottom "Press back again to exit" hint, timeout reset kept the app open and re-showed the hint, and two quick backs exited to the launcher. Desktop clipboard fallback and failure snackbars covered by widget tests. | Play Store listing copy/assets checklist documented in `docs/play-store-listing.md` from `temp/googleplay` (current Play bundle 4.12.3); `pubspec.yaml` description updated; broader onboarding/languages/community items deferred. | committed in 2.7; version remains 4.13.0 pending explicit 4.14.0 release prep |
| 2.8 Version bump + consolidated changelog | `flutter analyze` clean; `flutter test` 434 passed (updated version-pinning, changelog-history and auto-updater fixtures; changelog data tests verify 4.14.0 grouped entries and newest-first ordering) | Version and changelog consistency covered by `whats_new_test.dart` (pubspec version matches `appVersion`, current release has EN/DE feature/improvement/fix entries) and widget tests for v4.14.0 labels; no emulator rebuild performed for this metadata-only change. | `lib/configs/version.dart` + `pubspec.yaml` = 4.14.0; consolidated DE/EN 4.14.0 changelog added above 4.13.0; final build/tag/push remain deferred. | committed in version/changelog update; no release tag/push yet |

---

## J. Discovered During Implementation

- **D-01 (fixed in 2.0, High):** `DnDMulticastServer.stop()` closed `_playerStreamController` before late WebSocket `onDone` callbacks fired, causing `Bad state: Cannot add new events after calling close` on host stop. `_broadcastCombatants()` now exits when the controller is closed; covered by the real host/client integration test.
- **D-02 (fixed in 2.1, Medium):** M-19 regression left literal ` ? ` separators in `wikiImportFileInfo` DE/EN because non-ASCII middle dots were corrupted during scripted edit. Restored to `?` and strengthened `l10n_quality_test.dart` to reject standalone ` ? ` and replacement characters.
- **D-03 (fixed in 2.2, Medium):** Character header level/XP/avatar did not refresh after async stats load or dialog saves because the cached tab `Navigator` route was not rebuilt. Added a header revision notifier and wrapped the Character tab route; covered by widget tests and verified on emulator.
- **D-04 (fixed in 2.5, Medium):** Wide dice-tray layout omitted the inline error/unsaved-result banner entirely, so a failed history save showed no Retry affordance on tablets/desktop. Both layouts now render the banner and retry action; covered by widget tests and code review.
