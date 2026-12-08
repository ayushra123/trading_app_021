import '../models/money.dart';

class Formatters {
  Formatters._();

  /// Formats [money] using Indian digit grouping (e.g. ₹10,00,000.00).
  static String formatInr(Money money, {bool showSign = false}) {
    final isNeg = money.paise < 0;
    final absPaise = money.paise.abs();
    final rupeesPart = absPaise ~/ 100;
    final paisePart = (absPaise % 100).toString().padLeft(2, '0');

    final grouped = _groupIndian(rupeesPart.toString());
    final sign = isNeg ? '-' : (showSign && money.paise > 0 ? '+' : '');
    return '$sign₹$grouped.$paisePart';
  }

  /// Formats a signed change without currency symbol (e.g. +14.25 or -8.10).
  static String formatSignedAmount(Money money) {
    final isNeg = money.paise < 0;
    final absPaise = money.paise.abs();
    final rupeesPart = absPaise ~/ 100;
    final paisePart = (absPaise % 100).toString().padLeft(2, '0');
    final sign = isNeg ? '-' : (money.paise > 0 ? '+' : '');
    return '$sign${_groupIndian(rupeesPart.toString())}.$paisePart';
  }

  static String formatPercent(double percent, {bool showSign = true}) {
    final sign = showSign && percent > 0 ? '+' : '';
    return '$sign${percent.toStringAsFixed(2)}%';
  }

  static String formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    const months = [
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
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    final s = local.second.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]}, $h:$m:$s';
  }

  static String _groupIndian(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    final chunks = <String>[];
    var rem = digits.substring(0, digits.length - 3);
    while (rem.length > 2) {
      chunks.add(rem.substring(rem.length - 2));
      rem = rem.substring(0, rem.length - 2);
    }
    if (rem.isNotEmpty) {
      chunks.add(rem);
    }
    return '${chunks.reversed.join(',')},$lastThree';
  }
}
