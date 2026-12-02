import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/core/config/environment_values.dart';

void main() {
  group('readFirstEnvironmentValue', () {
    test('prefers canonical Flutter variable names', () {
      expect(
        readFirstEnvironmentValue(
          const {
            'SUPABASE_URL': ' https://flutter.example ',
            'VITE_SUPABASE_URL': 'https://vite.example',
          },
          const ['SUPABASE_URL', 'VITE_SUPABASE_URL'],
        ),
        'https://flutter.example',
      );
    });

    test('falls back to shared Vite variable names', () {
      expect(
        readFirstEnvironmentValue(
          const {
            'SUPABASE_URL': '  ',
            'VITE_SUPABASE_URL': ' https://dev.example ',
          },
          const ['SUPABASE_URL', 'VITE_SUPABASE_URL'],
        ),
        'https://dev.example',
      );
    });

    test('returns null when all supported names are absent or empty', () {
      expect(
        readFirstEnvironmentValue(
          const {'SUPABASE_URL': ' '},
          const ['SUPABASE_URL', 'VITE_SUPABASE_URL'],
        ),
        isNull,
      );
    });
  });
}
