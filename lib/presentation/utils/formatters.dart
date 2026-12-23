import 'package:intl/intl.dart';

const List<String> _byteUnits = ['B', 'KB', 'MB', 'GB', 'TB'];

/// Formats a byte count like "101 MB", "1.6 GB" or "512 KB".
String formatBytes(int bytes, {int decimals = 1}) {
  if (bytes <= 0) return '0 B';
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < _byteUnits.length - 1) {
    value /= 1024;
    unit++;
  }
  if (unit == 0) return '${value.round()} B';
  final fixed = value.toStringAsFixed(decimals);
  final trimmed = fixed.endsWith('.0')
      ? fixed.substring(0, fixed.length - 2)
      : fixed;
  return '$trimmed ${_byteUnits[unit]}';
}

String formatCount(int value) => NumberFormat.decimalPattern().format(value);

String formatContext(int tokens) {
  if (tokens <= 0) return '—';
  if (tokens >= 1024) {
    final k = tokens / 1024;
    final text = k == k.roundToDouble()
        ? k.toStringAsFixed(0)
        : k.toStringAsFixed(1);
    return '${text}K';
  }
  return '$tokens';
}

String formatSpeed(double? bytesPerSecond) {
  if (bytesPerSecond == null || bytesPerSecond <= 0) return '—';
  return '${formatBytes(bytesPerSecond.round())}/s';
}

String formatEta(int? seconds) {
  if (seconds == null) return '';
  if (seconds <= 0) return 'Almost done';
  if (seconds < 60) return '${seconds}s left';
  final minutes = seconds ~/ 60;
  final rem = seconds % 60;
  if (minutes < 60) return '${minutes}m ${rem}s left';
  final hours = minutes ~/ 60;
  return '${hours}h ${minutes % 60}m left';
}

String formatSpeedEta(double? bytesPerSecond, int? etaSeconds) {
  final speed = formatSpeed(bytesPerSecond);
  final eta = formatEta(etaSeconds);
  if (speed == '—') return '';
  return eta.isEmpty ? speed : '$speed · $eta';
}

String formatConversationTime(int millis, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final date = DateTime.fromMillisecondsSinceEpoch(millis);
  final diff = current.difference(date);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24 && current.day == date.day) {
    return '${diff.inHours}h ago';
  }
  final yesterday = DateTime(current.year, current.month, current.day)
      .subtract(const Duration(days: 1));
  if (date.year == yesterday.year &&
      date.month == yesterday.month &&
      date.day == yesterday.day) {
    return 'Yesterday';
  }
  if (date.year == current.year) return DateFormat('MMM d').format(date);
  return DateFormat('MMM d, yyyy').format(date);
}

String formatFullDate(int millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis);
  return DateFormat('MMM d, yyyy · h:mm a').format(date);
}

String formatDate(int millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis);
  return DateFormat('MMM d, yyyy').format(date);
}

String formatClockTime(int millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis);
  return DateFormat('h:mm a').format(date);
}

String formatDurationShort(int milliseconds) {
  if (milliseconds <= 0) return '—';
  final seconds = milliseconds / 1000;
  if (seconds < 60) return '${seconds.toStringAsFixed(1)}s';
  final minutes = seconds ~/ 60;
  final rem = (seconds % 60).round();
  return '${minutes}m ${rem}s';
}

String pluralize(int count, String singular, [String? plural]) {
  return count == 1 ? singular : (plural ?? '${singular}s');
}
