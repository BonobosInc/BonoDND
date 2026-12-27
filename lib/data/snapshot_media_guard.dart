/// Coordinates media deletion with snapshot capture.
///
/// Media files are content-addressed and immutable. A snapshot pins the keys
/// it needs while it copies them; [NoteMediaStore] must skip pinned keys when
/// deleting or sweeping so a concurrent cleanup cannot remove a file that is
/// referenced by the captured database state.
class SnapshotMediaGuard {
  SnapshotMediaGuard._();

  static final Set<String> _pins = <String>{};

  static void pin(Iterable<String> keys) {
    _pins.addAll(keys);
  }

  static void unpin(Iterable<String> keys) {
    _pins.removeAll(keys);
  }

  static bool isPinned(String key) => _pins.contains(key);
}
