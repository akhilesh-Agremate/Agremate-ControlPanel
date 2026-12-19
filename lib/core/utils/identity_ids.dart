class IdentityIds {
  static const zeroGuid = '00000000-0000-0000-0000-000000000000';

  static String norm(String? value) => (value ?? '').trim().toLowerCase();

  static bool isPresent(String? value) {
    final n = norm(value);
    return n.isNotEmpty && n != 'null' && n != 'undefined' && n != zeroGuid;
  }

  static bool same(String? a, String? b) {
    if (!isPresent(a) || !isPresent(b)) return false;
    return norm(a) == norm(b);
  }

  static Set<String> collect(Iterable<String?> values) {
    final out = <String>{};
    for (final value in values) {
      if (isPresent(value)) out.add(norm(value));
    }
    return out;
  }

  static bool anyMatch(Iterable<String?> left, Iterable<String?> right) {
    final needles = collect(left);
    if (needles.isEmpty) return false;
    for (final value in right) {
      if (isPresent(value) && needles.contains(norm(value))) return true;
    }
    return false;
  }

  static String pick(Map json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      final text = value.toString().trim();
      if (isPresent(text)) return text;
    }
    return '';
  }
}
