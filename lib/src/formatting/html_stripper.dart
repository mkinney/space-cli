/// Strips HTML tags and decodes common HTML entities from a string.
String stripHtml(String html) {
  // Remove HTML tags
  var result = html.replaceAll(RegExp(r'<[^>]*>'), '');

  // Decode common HTML entities
  result = result
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#x27;', "'")
      .replaceAll('&#x2F;', '/');

  // Decode numeric entities (&#NNN;)
  result = result.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (m) => String.fromCharCode(int.parse(m.group(1)!)),
  );

  // Collapse whitespace
  result = result.replaceAll(RegExp(r'\s+'), ' ').trim();

  return result;
}
