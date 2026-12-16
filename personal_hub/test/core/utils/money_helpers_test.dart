import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';

void main() {
  group('MoneyHelpers', () {
    test('formats Indian rupee grouping using en_IN', () {
      expect(MoneyHelpers.formatPaise(0), '₹0');
      expect(MoneyHelpers.formatPaise(50000), '₹500');
      expect(MoneyHelpers.formatPaise(10000000), '₹1,00,000');
      expect(MoneyHelpers.formatPaise(1250050), '₹12,500.50');
      expect(MoneyHelpers.formatPaise(-25000), '-₹250');
    });

    test('formats signed amounts with + or - prefix', () {
      expect(
        MoneyHelpers.formatSignedPaise(50000, isPositive: true),
        '+₹500',
      );
      expect(
        MoneyHelpers.formatSignedPaise(50000, isPositive: false),
        '-₹500',
      );
    });

    test('parses rupee strings to integer paise without double precision loss', () {
      expect(MoneyHelpers.parseRupeesToPaise('500'), 50000);
      expect(MoneyHelpers.parseRupeesToPaise('1,250.5'), 125050);
      expect(MoneyHelpers.parseRupeesToPaise('₹99.99'), 9999);
      expect(MoneyHelpers.parseRupeesToPaise('abc'), isNull);
    });
  });
}
