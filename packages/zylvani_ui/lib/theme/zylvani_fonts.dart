import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Loads the Inter and JetBrains Mono files shipped in this package
/// under the family names [GoogleFonts] typography uses.
///
/// Call once after [WidgetsFlutterBinding.ensureInitialized] and before
/// [runApp] so the dashboard never fetches fonts from another origin.
/// Each file is loaded once, through GoogleFonts' asset lookup.
Future<void> loadZylvaniFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  GoogleFonts.inter();
  GoogleFonts.inter(fontWeight: FontWeight.w500);
  GoogleFonts.inter(fontWeight: FontWeight.w600);
  GoogleFonts.jetBrainsMono();
  await GoogleFonts.pendingFonts();
}
