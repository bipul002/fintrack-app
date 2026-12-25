import '../models/finance_models.dart';

class Formatters {
  Formatters._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String formatMonthYear(DateTime date) {
    return '${_months[date.month - 1]} ${date.year}';
  }

  static String formatShortDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${_months[date.month - 1]} ${date.year}';
  }

  static String formatTenure(int months) {
    final years = months ~/ 12;
    final rem = months % 12;
    if (years == 0) return '$months mo';
    if (rem == 0) return years == 1 ? '1 yr' : '$years yrs';
    return '${years}y ${rem}m';
  }

  static String formatPercent(double value) {
    if (value == value.roundToDouble()) {
      return '${value.toStringAsFixed(0)}%';
    }
    return '${value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')}%';
  }

  static String formatNumber(
    double value, {
    bool southAsianGrouping = true,
    int decimals = 0,
  }) {
    final negative = value < 0;
    final fixed = value.abs().toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final grouped = southAsianGrouping
        ? _groupSouthAsian(intPart)
        : _groupInternational(intPart);
    final sign = negative ? '-' : '';
    if (decimals > 0 && parts.length > 1) {
      return '$sign$grouped.${parts[1]}';
    }
    return '$sign$grouped';
  }

  static String formatCurrency(
    double value,
    CurrencyOption currency, {
    bool southAsianGrouping = true,
    int decimals = 0,
  }) {
    final formatted = formatNumber(
      value,
      southAsianGrouping: southAsianGrouping,
      decimals: decimals,
    );
    final spacer = currency == CurrencyOption.npr ? ' ' : '';
    if (formatted.startsWith('-')) {
      return '-${currency.symbol}$spacer${formatted.substring(1)}';
    }
    return '${currency.symbol}$spacer$formatted';
  }

  static String formatCompact(
    double value,
    CurrencyOption currency, {
    bool southAsianGrouping = true,
  }) {
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    final sym = currency.symbol;
    final spacer = currency == CurrencyOption.npr ? ' ' : '';
    if (southAsianGrouping) {
      if (abs >= 10000000) {
        return '$sign$sym$spacer${(abs / 10000000).toStringAsFixed(2)} Cr';
      }
      if (abs >= 100000) {
        return '$sign$sym$spacer${(abs / 100000).toStringAsFixed(2)} L';
      }
      if (abs >= 1000) {
        return '$sign$sym$spacer${(abs / 1000).toStringAsFixed(1)}K';
      }
    } else {
      if (abs >= 1000000000) {
        return '$sign$sym$spacer${(abs / 1000000000).toStringAsFixed(2)}B';
      }
      if (abs >= 1000000) {
        return '$sign$sym$spacer${(abs / 1000000).toStringAsFixed(2)}M';
      }
      if (abs >= 1000) {
        return '$sign$sym$spacer${(abs / 1000).toStringAsFixed(1)}K';
      }
    }
    return formatCurrency(
      value,
      currency,
      southAsianGrouping: southAsianGrouping,
    );
  }

  static String _groupInternational(String digits) {
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buf.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(',');
      }
    }
    return buf.toString();
  }

  static String _groupSouthAsian(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final buf = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      final posFromEnd = rest.length - i;
      buf.write(rest[i]);
      if (posFromEnd > 1 && posFromEnd % 2 == 1) {
        buf.write(',');
      }
    }
    return '${buf.toString()},$lastThree';
  }
}
