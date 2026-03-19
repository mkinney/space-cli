import 'package:test/test.dart';

import 'package:space_cli/src/utils/utc_datetime.dart';

void main() {
  group('parseUtcDateTime', () {
    test('parses ISO string with Z as UTC', () {
      final dt = parseUtcDateTime('2024-01-15T10:30:00.000Z');
      expect(dt.isUtc, isTrue);
      expect(dt.hour, 10);
    });

    test('parses ISO string without Z as UTC', () {
      final dt = parseUtcDateTime('2024-01-15T10:30:00.000');
      expect(dt.isUtc, isTrue);
      expect(dt.hour, 10);
    });

    test('preserves milliseconds', () {
      final dt = parseUtcDateTime('2024-01-15T10:30:00.123');
      expect(dt.millisecond, 123);
    });
  });
}
