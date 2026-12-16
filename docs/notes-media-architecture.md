# Notes Media Architecture

This document records the design decisions for rich notes (ordered text,
images and vector drawings), their SQLite persistence and the self-contained
profile archive format.

## Content model

Notes use an ordered block document. Each block is one of:

- `text` — rich-free plain text content (preserved line breaks).
- `image` — references an image attachment and stores a display width factor
  (`0.5`, `0.75` or `1.0`). An image attachment may also carry an optional
  non-destructive vector annotation.
- `drawing` — references a vector drawing attachment.

The existing `notes.content` column is kept as derived plain text (text blocks
joined by a blank line). It remains the source for note list previews, search,
legacy XML readers and the old `addNote`/`updateNote` APIs. Notes created before
this feature have no block rows and are loaded lazily as a single text block.

## SQLite storage

Schema changes are additive in `DatabaseSchema` and are applied by
`DatabaseMigrations.ensureSchema`, so existing note rows are never rewritten or
deleted. New tables:

- `note_blocks` — ordered content (`noteId`, `charId`, `position`, `blockType`,
  `text`, `attachmentId`, `widthFactor`).
- `note_attachments` — media metadata (`noteId`, `charId`, `kind`, `mimeType`,
  `width`, `height`, `byteSize`, `sha256`, `storageKey`, `fileName`, timestamps).
- `note_drawings` — editable vector documents (`attachmentId`, `noteId`,
  `charId`, `version`, `canvasWidth`, `canvasHeight`, `documentJson`,
  `updatedAt`).

### Images: external content-addressed files

Image binaries are stored as files in the app support directory under
`note_media/<sha256>.<ext>`, not as SQLite BLOBs. SQLite stores the relative
storage key plus metadata.

Why not BLOBs:

- Keeps `characters.db` small; profile backups, migrations and `VACUUM` do not
  copy media blobs.
- Note reads stay cheap because image bytes are never loaded unless an image
  block is rendered.
- Files can be decoded and cached by Flutter's image cache without reading
  through SQLite.

Trade-off: files require orphan handling. Files are written atomically through
a temporary file and renamed into place; identical bytes share one file
(deduplication by SHA-256). Deletion happens after the DB transaction commits
and only when no `note_attachments` row still references the key.
`cleanupNoteMedia()` runs at app startup to remove unreferenced files and
orphan attachment rows left by crashes.

### Drawings: vector JSON in SQLite

Drawings are stored as versioned JSON (`NoteDrawingDocument`) in
`note_drawings`. Each document contains logical canvas dimensions and an ordered
list of strokes (pen or eraser, ARGB color, width as a fraction of canvas width,
points in logical coordinates). This preserves editability: saved drawings can
be reopened, extended, partially erased later with vector eraser operations,
undone/redone, and rendered crisply at any size.

Raster previews are not persisted; the note view paints the vector document
directly with `CustomPainter`. That avoids a second cache/cleanup pipeline while
keeping files small.

### Image annotations reuse `note_drawings`

Drawing over an image stores the annotation as a `note_drawings` row keyed by
the image attachment's `ID` instead of adding another table. The annotation is
never flattened into the image file: note blocks, the full-screen viewer and the
annotation editor composite the original image with the vector overlay. Removing
the annotation deletes only that drawing row; removing or replacing the image
deletes the attachment and its drawing row together. Existing databases gain
annotation support with no schema change.

## Image sources and processing

Images come from the gallery/file picker, or from the device's system camera on
Android and iOS. On mobile, tapping Image or Replace image opens a chooser sheet
(Choose from gallery / Take photo); desktop continues to open the file picker
directly. Before launching the camera, pending note edits are saved; if saving
fails the camera is not opened. Camera permission is requested through
`permission_handler`, with an Open Settings snackbar action after denial or
permanent denial. Captured photos use the same normalization pipeline below.

Images are read, decoded and normalized in a background isolate with the
pure-Dart `image` package:

- EXIF orientation is baked in.
- Long edge is capped at 2560 px using linear resampling.
- Images with transparency are written as PNG; others are re-encoded as JPEG at
  quality 85.
- The processed bytes are hashed with SHA-256 and stored content-addressed.
- Unsupported/corrupt inputs fail with an inline retry/remove state; no broken
  empty media block is persisted.

Image blocks default to full width and preserve aspect ratio. Users can pick
Small (50%), Medium (75%) or Full width from the block menu. Tap opens a
zoomable full-screen viewer with Annotate/Edit annotation and close actions; the
viewer shows the image composite and refreshes when returning from annotation.

## Drawing editor

The drawing editor is a full-screen page with a fixed parchment paper canvas so
ink colors remain readable in both app themes. It supports touch and stylus
pointer input, fixed pen sizes, a curated color palette (including a light cream
swatch for dark photos) plus an HSV custom color dialog, vector partial eraser,
undo/redo (pen, eraser and clear), and Clear canvas/Clear annotations. Canvas
dimensions default to the editor viewport aspect at creation and are stored in
the document; note rendering scales the document to block width while preserving
aspect ratio.

The same page also drives image annotation when opened with an image background.
The canvas matches the image aspect and logical pixel dimensions, and strokes
are stored as vector data on the image attachment. On touch devices one finger
draws and two fingers pan/zoom; a second finger landing mid-stroke cancels the
partial finger stroke without an undo entry, and touches during a stylus stroke
are ignored for palm rejection. On desktop, mouse wheel/trackpad pinch zooms
around the pointer and Space+drag or middle-mouse drag pans. Zoom always starts
fit-to-screen per open and panning is clamped so the image cannot be lost. A
dismissible gesture hint appears only in annotation mode, is shown once per app
install, and is hidden by drawing, zooming or a short timeout. Annotations are
also auto-removed when cleared to empty.

Edits autosave incrementally (debounced 450 ms) and also save on app
lifecycle pause and on back navigation. New drawings from a new note create a
placeholder note; if the user leaves without drawing anything, the placeholder
is removed. Clearing a saved drawing and leaving removes its block/attachment.

## Profile export format (`<profile>.bdnd.zip`)

Every profile export is a ZIP archive containing:

- `profile.xml` — the existing profile XML with additive versioned note
  elements.
- `media/<sha256>.<ext>` — each referenced image once (content-addressed, shared
  across notes).

Notes with media (or multiple blocks or multi-line content) are written as
`<note format="2">`. Existing `<title>`, `<content>`, `<category>`, `<pinned>`,
`<createdAt>` and `<updatedAt>` elements remain for backwards compatibility, and
new optional sections are ignored by old app versions:

```xml
<note format="2">
  ...
  <blocks>
    <block type="text" position="0"><text>...</text></block>
    <block type="image" position="1" attachment="a1" width="0.75"/>
    <block type="drawing" position="2" attachment="a2"/>
  </blocks>
  <attachments>
    <attachment id="a1" kind="image" mime="image/jpeg" width="..." height="..."
                size="..." sha256="..." file="media/<sha256>.jpg">
      <!-- optional annotation for an annotated image -->
      <drawing format="1">{"v":1,...}</drawing>
    </attachment>
    <attachment id="a2" kind="drawing" width="..." height="..." size="...">
      <drawing format="1">{"v":1,...}</drawing>
    </attachment>
  </attachments>
</note>
```

Legacy notes without `format` are parsed exactly like before and imported as a
single text block. Import accepts `.bdnd.zip`, `.zip` and legacy `.xml`.

### Why ZIP instead of Base64-in-XML

Base64 XML keeps a single `.xml` file but adds ~33% overhead and forces the
whole media payload through one in-memory XML string/DOM. A ZIP keeps binary
media compact, scales to many large maps, and validates media entries without
parsing giant text nodes. The trade-off is a new archive format; old XML files
remain importable and the inner XML still carries the legacy text fields.

### Validation and atomicity

`parseProfileArchiveBytes` rejects unsafe paths, symlinks, duplicate/oversized
entries and unexpected files. XML parsing validates note/attachment ids, block
references, media keys, SHA-256 checksums, image decodeability/dimensions and
drawing/annotation JSON schema before any profile is created. Media writes use staged
atomic files; note and attachment rows are inserted in a transaction. If the
DB import fails after profile creation, the new profile, its note rows and
unreferenced media files are removed so a failed import leaves no partial
state.

## Platform limitations

- Camera capture is mobile-only and delegates to the system camera app; there is
  no live preview inside BonoDND. Desktop uses the file picker only.
- Stylus pressure is not used; pen size is fixed per stroke.
- Notes are exported per character profile (existing export scope), not as an
  all-profiles campaign archive.
- PDF export and the unused legacy `notes_view.dart` remain unchanged.
