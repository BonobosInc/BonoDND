# Notes Media Architecture

This document records the design decisions for rich notes (ordered text,
images and vector drawings), their SQLite persistence and the self-contained
profile archive format.

## Content model

Notes use an ordered block document. Each block is one of:

- `text` — rich-free plain text content (preserved line breaks).
- `image` — references an image attachment and stores a display width factor
  (`0.5`, `0.75` or `1.0`).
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

## Image processing

Images are selected through `image_picker` on mobile or `file_picker` on
desktop, read, decoded and normalized in a background isolate with the pure-Dart
`image` package:

- EXIF orientation is baked in.
- Long edge is capped at 2560 px using linear resampling.
- Images with transparency are written as PNG; others are re-encoded as JPEG at
  quality 85.
- The processed bytes are hashed with SHA-256 and stored content-addressed.
- Unsupported/corrupt inputs fail with an inline retry/remove state; no broken
  empty media block is persisted.

Image blocks default to full width and preserve aspect ratio. Users can pick
Small (50%), Medium (75%) or Full width from the block menu. Tap opens a
zoomable full-screen viewer.

## Drawing editor

The drawing editor is a full-screen page with a fixed parchment paper canvas so
ink colors remain readable in both app themes. It supports touch and stylus
pointer input, fixed pen sizes, a curated color palette plus an HSV custom color
dialog, vector partial eraser, undo/redo (pen, eraser and clear), and clear
canvas. Canvas dimensions default to the editor viewport aspect at creation and
are stored in the document; note rendering scales the document to block width
while preserving aspect ratio.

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
                size="..." sha256="..." file="media/<sha256>.jpg"/>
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
drawing JSON schema before any profile is created. Media writes use staged
atomic files; note and attachment rows are inserted in a transaction. If the
DB import fails after profile creation, the new profile, its note rows and
unreferenced media files are removed so a failed import leaves no partial
state.

## Platform limitations

- Gallery/file selection only; no camera capture.
- Stylus pressure is not used; pen size is fixed per stroke.
- Notes are exported per character profile (existing export scope), not as an
  all-profiles campaign archive.
- PDF export and the unused legacy `notes_view.dart` remain unchanged.
