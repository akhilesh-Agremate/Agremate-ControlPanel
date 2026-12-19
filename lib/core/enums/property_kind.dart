enum PropertyKind {
  individual(0),
  pg(7);

  const PropertyKind(this.value);
  final int value;

  String get label {
    switch (this) {
      case PropertyKind.individual:
        return 'Individual';
      case PropertyKind.pg:
        return 'PG';
    }
  }

  static PropertyKind fromValue(dynamic raw) {
    final n = raw is num ? raw.toInt() : int.tryParse('${raw ?? ''}');
    if (n == PropertyKind.pg.value) return PropertyKind.pg;
    return PropertyKind.individual;
  }

  static PropertyKind fromName(dynamic raw) {
    final s = (raw ?? '').toString().trim().toLowerCase();
    if (s.isEmpty) return PropertyKind.individual;
    if (s == '${PropertyKind.pg.value}' ||
        s == 'pg' ||
        s.contains('pg')) {
      return PropertyKind.pg;
    }
    if (s == '${PropertyKind.individual.value}' ||
        s == 'individual' ||
        s == 'residential') {
      return PropertyKind.individual;
    }
    return fromValue(raw);
  }

  static PropertyKind parse(dynamic raw) {
    if (raw is num) return fromValue(raw);
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty) return PropertyKind.individual;
    if (int.tryParse(s) != null) return fromValue(s);
    return fromName(s);
  }
}
