import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/core/accessibility/accessibility_settings.dart';

void main() {
  test('app text setting preserves platform scaling', () {
    const scaler = AppTextScaler(TextScaler.linear(1.5), 1.2);

    expect(scaler.scale(10), 18);
  });
}
