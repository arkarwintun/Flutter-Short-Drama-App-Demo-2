import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/core/utils/formatters.dart';

void main() {
  group('formatPrice', () {
    test('formats cents as USD dollars', () {
      expect(formatPrice(cents: 199, currency: 'USD'), r'$1.99');
      expect(formatPrice(cents: 299, currency: 'USD'), r'$2.99');
      expect(formatPrice(cents: 0, currency: 'USD'), r'$0.00');
    });
  });

  group('formatClock', () {
    test('formats mm:ss under one hour', () {
      expect(formatClock(Duration.zero), '00:00');
      expect(formatClock(const Duration(seconds: 9)), '00:09');
      expect(formatClock(const Duration(minutes: 1, seconds: 5)), '01:05');
    });

    test('formats hh:mm:ss at one hour and above', () {
      expect(
        formatClock(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '01:02:03',
      );
    });
  });

  group('formatCompactDuration', () {
    test('uses milliseconds below one second', () {
      expect(
        formatCompactDuration(const Duration(milliseconds: 450)),
        '450 ms',
      );
    });

    test('uses seconds at one second and above', () {
      expect(
        formatCompactDuration(const Duration(milliseconds: 1500)),
        '1.5 s',
      );
    });
  });
}
