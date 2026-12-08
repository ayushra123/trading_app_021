import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/models/money.dart';
import 'package:trading_app_021/core/utils/formatters.dart';

void main() {
  group('Money exact paise arithmetic', () {
    test('avoids IEEE-754 floating-point drift', () {
      final a = Money.fromRupees(0.10);
      final b = Money.fromRupees(0.20);
      final sum = a + b;

      expect(sum.paise, 30);
      expect(Formatters.formatInr(sum), '₹0.30');

      final price = Money.fromRupees(19.99);
      final total = price * 3;
      expect(total.paise, 5997);
      expect(Formatters.formatInr(total), '₹59.97');
    });

    test('formats Indian Rupee grouping correctly', () {
      expect(
        Formatters.formatInr(const Money.fromPaise(100000000)),
        '₹10,00,000.00',
      );
      expect(
        Formatters.formatInr(const Money.fromPaise(12345678)),
        '₹1,23,456.78',
      );
      expect(
        Formatters.formatInr(const Money.fromPaise(-125050), showSign: true),
        '-₹1,250.50',
      );
      expect(
        Formatters.formatInr(const Money.fromPaise(4500), showSign: true),
        '+₹45.00',
      );
    });
  });
}
