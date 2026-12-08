import 'package:intl/intl.dart';

/// Shared, statically allocated formatters to avoid per-build allocations.
class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _money = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _whole = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _percent = NumberFormat('#,##0.0', 'en_US');
  static final NumberFormat _multiplier = NumberFormat('#,##0.00', 'en_US');

  static String money(double value, String symbol) {
    if (value.abs() >= 1000000) {
      return '$symbol${_whole.format(value)}';
    }
    return '$symbol${_money.format(value)}';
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
