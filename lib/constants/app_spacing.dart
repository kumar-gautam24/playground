import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: lg,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(lg);

  static const double cardRadius = 16;
  static const double chipRadius = 12;
  static const double inputRadius = 16;

  static const double touchTarget = 48;
}
