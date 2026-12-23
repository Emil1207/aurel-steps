import 'package:material_ui/material_ui.dart';

class FinishSpec {
  final String key;
  final String label;
  final Color accent;
  final Color bright;
  final Color deep;

  const FinishSpec({
    required this.key,
    required this.label,
    required this.accent,
    required this.bright,
    required this.deep,
  });

  String get accentHex => '#${accent.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  String get brightHex => '#${bright.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  String get deepHex => '#${deep.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
}

const Map<String, FinishSpec> kFinishes = {
  'champagne': FinishSpec(
    key: 'champagne',
    label: 'Champagne Gold',
    accent: Color(0xFFD4AF6A),
    bright: Color(0xFFEAD2A0),
    deep: Color(0xFF9E7A3D),
  ),
  'rose': FinishSpec(
    key: 'rose',
    label: 'Rose Gold',
    accent: Color(0xFFC98A7A),
    bright: Color(0xFFF0C8BA),
    deep: Color(0xFF8D5547),
  ),
  'platinum': FinishSpec(
    key: 'platinum',
    label: 'Warm Platinum',
    accent: Color(0xFFCBC7BE),
    bright: Color(0xFFEFECE6),
    deep: Color(0xFF8A867E),
  ),
  'bronze': FinishSpec(
    key: 'bronze',
    label: 'Antique Bronze',
    accent: Color(0xFFC09062),
    bright: Color(0xFFDFBA94),
    deep: Color(0xFF7A5230),
  ),
};

class AurelColors {
  static const obsidian0 = Color(0xFF070709);
  static const obsidian1 = Color(0xFF0D0D10);
  static const obsidian2 = Color(0xFF141419);
  static const obsidian3 = Color(0xFF1C1C23);

  static const ivory = Color(0xFFF5F0E6);
  static const ivoryMuted = Color(0xFFB6AFA2);
  static const ivoryDim = Color(0xFF7B756A);

  static Color hairline(FinishSpec f, [double alpha = 0.18]) =>
      f.accent.withValues(alpha: alpha);
}

TextStyle luxurySerif({
  double fontSize = 24,
  FontWeight fontWeight = FontWeight.w400,
  Color color = AurelColors.ivory,
  double letterSpacing = 0.4,
  double height = 1.1,
}) {
  return TextStyle(
    fontFamily: 'serif',
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

TextStyle luxurySans({
  double fontSize = 13,
  FontWeight fontWeight = FontWeight.w400,
  Color color = AurelColors.ivory,
  double letterSpacing = 0.2,
  double height = 1.3,
}) {
  return TextStyle(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
