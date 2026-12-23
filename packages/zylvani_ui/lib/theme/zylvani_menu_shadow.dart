import 'package:flutter/material.dart';

/// The e2 shadow for Material menus (popup, MenuAnchor, dropdown menus).
///
/// A theme can't give a Material menu a box shadow list, only an elevation
/// and a shadow colour, so the theme maps e2's main shadow onto them: its
/// y offset becomes the elevation and its colour is scaled up 4x, because
/// Material's spot shadow paints at a quarter of the colour's alpha. With
/// the 1px border token and the md radius, that gives every menu the
/// standard popover look (#328). [ZylvaniPopoverPanel] still paints e2
/// exactly, for anchors that draw their own surface.
({double elevation, Color shadowColor}) zylvaniMenuShadow(
  List<BoxShadow> e2,
) {
  if (e2.isEmpty) return (elevation: 0, shadowColor: Colors.transparent);
  final main = e2.reduce(
    (a, b) => b.blurRadius > a.blurRadius ? b : a,
  );
  final alpha = (main.color.a * 4).clamp(0.0, 1.0);
  return (
    elevation: main.offset.dy,
    shadowColor: main.color.withValues(alpha: alpha),
  );
}
