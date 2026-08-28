/// Tolerant JSON readers so a missing/renamed field never crashes the sync.
DateTime? parseDate(Object? v) {
  if (v is String && v.isNotEmpty) return DateTime.tryParse(v);
  return null;
}

int? parseInt(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

String? parseString(Object? v) => v?.toString();

/// Reads the first non-null value at any of [paths] (dotted, e.g. "owner.accountId").
Object? readPath(Map<String, dynamic> json, List<String> paths) {
  for (final path in paths) {
    Object? cur = json;
    var ok = true;
    for (final part in path.split('.')) {
      if (cur is Map<String, dynamic> && cur.containsKey(part)) {
        cur = cur[part];
      } else {
        ok = false;
        break;
      }
    }
    if (ok && cur != null) return cur;
  }
  return null;
}
