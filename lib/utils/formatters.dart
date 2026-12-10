import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Formats numeric input with `.` as the thousands separator and `,` as the
/// decimal separator (e.g. `100000` -> `100.000`, `1000,5` -> `1.000,5`),
/// preserving the user's cursor position.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter();

  static String formatDigits(String raw) {
    if (raw.isEmpty) return '';

    final parts = raw.split(',');
    final rawInt = parts[0].replaceAll(RegExp(r'[^0-9]'), '');
    final formattedInt = _groupThousands(rawInt);

    if (parts.length > 1) {
      final rawDec = parts[1].replaceAll(RegExp(r'[^0-9]'), '');
      final cappedDec = rawDec.length > 2 ? rawDec.substring(0, 2) : rawDec;
      return '$formattedInt,$cappedDec';
    }
    return formattedInt;
  }

  static String _groupThousands(String digits) {
    if (digits.isEmpty) return '';
    // Strip leading zeros unless the value is just "0"
    final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final buf = StringBuffer();
    for (int i = 0; i < normalized.length; i++) {
      final remaining = normalized.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buf.write('.');
      }
      buf.write(normalized[i]);
    }
    return buf.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    // Count meaningful characters (digits + comma) before the new cursor
    final selectionEnd = newValue.selection.end.clamp(0, text.length);
    int meaningfulBeforeCursor = 0;
    for (int i = 0; i < selectionEnd; i++) {
      final ch = text[i];
      if ((ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) || ch == ',') {
        meaningfulBeforeCursor++;
      }
    }

    // Keep only digits and at most the first comma
    final cleaned = StringBuffer();
    bool seenComma = false;
    for (int i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        cleaned.write(ch);
      } else if (ch == ',' && !seenComma) {
        seenComma = true;
        if (cleaned.isEmpty) cleaned.write('0');
        cleaned.write(',');
      }
    }

    final formatted = formatDigits(cleaned.toString());

    // Map meaningful char count back to formatted string cursor offset
    int newOffset = 0;
    int seenMeaningful = 0;
    while (newOffset < formatted.length &&
        seenMeaningful < meaningfulBeforeCursor) {
      if (formatted[newOffset] != '.') {
        seenMeaningful++;
      }
      newOffset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }
}

/// Shared, statically allocated formatters to avoid per-build allocations.
class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _money = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _whole = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _percent = NumberFormat('#,##0.0', 'en_US');
  static final NumberFormat _multiplier = NumberFormat('#,##0.00', 'en_US');

  static String money(double value, String symbol) {
    return '$symbol${_whole.format(value.round())}';
  }

  static String wholeMoney(double value, String symbol) =>
      '$symbol${_whole.format(value)}';

  static String signedPercent(double value) {
    final sign = value >= 0 ? '+' : '';
    return '$sign${_percent.format(value)}%';
  }

  static String multiplier(double value) => '${_multiplier.format(value)}x';

  /// Converts work hours (2,080 hrs/yr, 8 hrs/day, ~173.3 hrs/mo) into a readable label.
  static String workTime(double hours) {
    if (hours <= 0) return '0 mins';
    if (hours < 1.0) {
      final mins = (hours * 60).round();
      return '$mins min${mins == 1 ? '' : 's'}';
    }
    if (hours < 16.0) {
      return '${hours.toStringAsFixed(1)} hrs';
    }
    final days = hours / 8.0;
    if (days < 40.0) {
      return '${days.toStringAsFixed(1)} workdays';
    }
    final months = hours / (2080.0 / 12.0);
    if (months < 24.0) {
      return '${months.toStringAsFixed(1)} months';
    }
    final years = hours / 2080.0;
    return '${years.toStringAsFixed(2)} yrs';
  }
}
