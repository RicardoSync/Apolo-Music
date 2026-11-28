import 'package:flutter/cupertino.dart';

/// Apple Music visual design tokens & CupertinoThemeData.
class AppleMusicTheme {
  /// Signature Apple Music pink-red accent (#FA243C).
  static const Color accent = Color(0xFFFA243C);
  static const Color accentSoft = Color(0x33FA243C);

  static const Color backgroundDark = Color(0xFF000000);
  static const Color surfaceDark = Color(0xFF1C1C1E);
  static const Color surfaceElevatedDark = Color(0xFF2C2C2E);
  static const Color separatorDark = Color(0x33FFFFFF);
  static const Color labelPrimaryDark = Color(0xFFFFFFFF);
  static const Color labelSecondaryDark = Color(0x99EBEBF5);
  static const Color labelTertiaryDark = Color(0x4DEBEBF5);

  static const CupertinoThemeData darkTheme = CupertinoThemeData(
    brightness: Brightness.dark,
    primaryColor: accent,
    primaryContrastingColor: CupertinoColors.white,
    scaffoldBackgroundColor: backgroundDark,
    barBackgroundColor: Color(0xD9161618),
    textTheme: CupertinoTextThemeData(
      primaryColor: accent,
      textStyle: TextStyle(
        inherit: false,
        color: labelPrimaryDark,
        fontSize: 16,
        letterSpacing: -0.2,
      ),
      actionTextStyle: TextStyle(
        inherit: false,
        color: accent,
        fontSize: 17,
        letterSpacing: -0.41,
      ),
      navActionTextStyle: TextStyle(
        inherit: false,
        color: accent,
        fontSize: 17,
        letterSpacing: -0.41,
      ),
      navLargeTitleTextStyle: TextStyle(
        inherit: false,
        color: labelPrimaryDark,
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      navTitleTextStyle: TextStyle(
        inherit: false,
        color: labelPrimaryDark,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      tabLabelTextStyle: TextStyle(
        inherit: false,
        fontSize: 10,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}

