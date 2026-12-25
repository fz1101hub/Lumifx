/// A child of the family, with their own routines, stars and star shop.
class Child {
  const Child({required this.id, required this.name, String? uid})
      : uid = uid ?? id;

  /// Stable; the first child's is empty, so the stars earned before there
  /// were profiles become theirs.
  final String id;
  final String name;

  /// The same on every phone of the family, and no other child's: the
  /// first child of each phone has the same (empty) [id].
  final String uid;

  /// Null when [name] is empty.
  Child? renamed(String name) => fromJson({'id': id, 'name': name, 'uid': uid});

  static const maxChildren = 6;
  static const maxName = 30;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'uid': uid};

  static Child? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final id = json['id'];
    final name = json['name'];
    final uid = json['uid'] ?? id;
    if (uid is! String || uid.length > 30 || uid.contains('|')) {
      return null;
    }
    if (id is! String ||
        id.length > 30 ||
        id.contains('|') ||
        name is! String ||
        name.trim().isEmpty) {
      return null;
    }
    final trimmed = name.trim();
    return Child(
      id: id,
      uid: uid,
      name: trimmed.length > maxName
          ? String.fromCharCodes(trimmed.runes.take(maxName))
          : trimmed,
    );
  }
}
