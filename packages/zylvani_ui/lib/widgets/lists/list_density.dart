import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';

/// One table density for desktop and tablet list rows.
///
/// Header is [headerHeight] ([ZylvaniSpacing.rowCompact] 36). Rows are
/// [rowCompact] 36 (single-line) or [feedRow] 56 (two-line). Phone cards
/// use at least [phoneCardMin] ([ZylvaniMeasure.sheetRow] 48).
abstract final class ZylvaniListDensity {
  /// Dense single-line row / header height ([ZylvaniSpacing.rowCompact]).
  static const double rowCompact = 36;

  /// Two-line feed row ([ZylvaniMeasure.feedRow]).
  static const double feedRow = ZylvaniMeasure.feedRow;

  /// Default row height when density is not specified (single-line).
  static const double rowHeight = rowCompact;

  static const double selectedBarWidth = 2;

  /// Header row matches [rowCompact].
  static const double headerHeight = rowCompact;

  /// Phone / compact card floor ([ZylvaniMeasure.sheetRow]).
  static const double phoneCardMin = ZylvaniMeasure.sheetRow;

  static const double refreshLine = 2;

  static const double bodySize = 13;
  static const double bodyHeight = 20 / 13;
  static const double headerSize = 12;
  static const double headerLineHeight = 16 / 12;

  /// Row min height: compact 36, otherwise [feedRow] 56.
  static double rowHeightFor({required bool dense}) =>
      dense ? rowCompact : feedRow;

  static TextStyle body(ZylvaniTextStyles t) => t.label.copyWith(
    fontSize: bodySize,
    height: bodyHeight,
    fontWeight: FontWeight.w400,
  );

  /// Quiet header: caption at w500; caller paints [ZylvaniColors.fgMuted].
  static TextStyle header(ZylvaniTextStyles t) => t.caption.copyWith(
    fontSize: headerSize,
    height: headerLineHeight,
    fontWeight: FontWeight.w500,
  );
}
