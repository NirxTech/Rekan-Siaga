import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum DisasterCategoryIconType {
  earthquake,
  tsunami,
  flood,
  debrisFlow,
  landslide,
  volcano,
  fire,
  tornado,
  relief,
  unknown,
}

class DisasterCategoryIcon extends StatelessWidget {
  const DisasterCategoryIcon({
    super.key,
    required this.type,
    this.size = 20,
    this.color,
  });

  final DisasterCategoryIconType type;
  final double size;
  final Color? color;

  static DisasterCategoryIconType fromLabel(String label) {
    final normalized = label
        .toLowerCase()
        .replaceAll('é', 'e')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
    if (normalized.contains('tsunami')) return DisasterCategoryIconType.tsunami;
    if (normalized.contains('galodo') ||
        normalized.contains('banjir bandang') ||
        normalized.contains('debris flow')) {
      return DisasterCategoryIconType.debrisFlow;
    }
    if (normalized.contains('longsor') || normalized.contains('landslide')) {
      return DisasterCategoryIconType.landslide;
    }
    if (normalized.contains('gempa') || normalized.contains('earthquake')) {
      return DisasterCategoryIconType.earthquake;
    }
    if (normalized.contains('gunung') ||
        normalized.contains('volcano') ||
        normalized.contains('erupsi')) {
      return DisasterCategoryIconType.volcano;
    }
    if (normalized.contains('banjir') || normalized.contains('flood')) {
      return DisasterCategoryIconType.flood;
    }
    if (normalized.contains('api') ||
        normalized.contains('karhutla') ||
        normalized.contains('kebakaran') ||
        normalized.contains('fire')) {
      return DisasterCategoryIconType.fire;
    }
    if (normalized.contains('puting beliung') ||
        normalized.contains('tornado')) {
      return DisasterCategoryIconType.tornado;
    }
    if (normalized.contains('bantuan') || normalized.contains('relief')) {
      return DisasterCategoryIconType.relief;
    }
    return DisasterCategoryIconType.unknown;
  }

  String get _asset => switch (type) {
    DisasterCategoryIconType.earthquake => 'assets/icons/rs-earthquake.svg',
    DisasterCategoryIconType.tsunami => 'assets/icons/rs-tsunami.svg',
    DisasterCategoryIconType.flood => 'assets/icons/rs-flood.svg',
    DisasterCategoryIconType.debrisFlow => 'assets/icons/rs-debris-flow.svg',
    DisasterCategoryIconType.landslide => 'assets/icons/rs-landslide.svg',
    DisasterCategoryIconType.volcano => 'assets/icons/rs-volcano.svg',
    DisasterCategoryIconType.fire => 'assets/icons/Flame.svg',
    DisasterCategoryIconType.tornado => 'assets/icons/Tornado.svg',
    DisasterCategoryIconType.relief => 'assets/icons/Building2.svg',
    DisasterCategoryIconType.unknown => 'assets/icons/TriangleAlert.svg',
  };

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    _asset,
    width: size,
    height: size,
    colorFilter: color == null
        ? null
        : ColorFilter.mode(color!, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}
