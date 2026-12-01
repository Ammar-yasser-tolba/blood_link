/// Joins meta-line parts (e.g. "hospital · city · time") with ' · ',
/// skipping null and empty parts. Returns '' when nothing remains.
String joinMeta(List<String?> parts) => parts
    .where((String? p) => p != null && p.isNotEmpty)
    .join(' · ');
