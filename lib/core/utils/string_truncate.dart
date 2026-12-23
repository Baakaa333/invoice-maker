/// Truncates text to [maxLength] characters, appending [ellipsis] when shortened.
String truncateText(String input, int maxLength, {String ellipsis = '...'}) {
  final trimmed = input.trim();
  if (maxLength <= 0) return '';
  if (trimmed.length <= maxLength) return trimmed;
  if (maxLength <= ellipsis.length) return trimmed.substring(0, maxLength);
  return '${trimmed.substring(0, maxLength - ellipsis.length)}$ellipsis';
}