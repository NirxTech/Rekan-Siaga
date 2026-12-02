import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

final ValueNotifier<double> fontSizeFactorNotifier = ValueNotifier<double>(1.0);

@immutable
class AppTextScaler extends TextScaler {
  const AppTextScaler(this.platformScaler, this.appScaleFactor);

  final TextScaler platformScaler;
  final double appScaleFactor;

  @override
  double scale(double fontSize) =>
      platformScaler.scale(fontSize) * appScaleFactor;

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is AppTextScaler &&
      other.platformScaler == platformScaler &&
      other.appScaleFactor == appScaleFactor;

  @override
  int get hashCode => Object.hash(platformScaler, appScaleFactor);
}
