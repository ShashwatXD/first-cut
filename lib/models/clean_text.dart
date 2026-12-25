/// Puts text from the user or the AI on one line and limits its length.
String cleanText(String text, int maxLength) {
  final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return String.fromCharCodes(line.runes.take(maxLength)).trim();
}
