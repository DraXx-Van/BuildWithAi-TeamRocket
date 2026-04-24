import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AegisTheme {
  // ── Carbon Command Palette ───────────────────────────────────────────────
  // Replaced navy-slate with true zinc blacks — premium SaaS feel
  static const Color primaryBlue   = Color(0xFF8B5CF6); // Violet-500 (replaces flat blue)
  static const Color primaryGlow   = Color(0xFFA78BFA); // Violet-400 (for glows & highlights)
  static const Color successGreen  = Color(0xFF10B981); // Emerald-500

  // Zinc backgrounds — near-black, neutral, no blue tint
  static const Color slate950 = Color(0xFF09090B); // zinc-950 — true black base
  static const Color slate900 = Color(0xFF18181B); // zinc-900 — primary surface
  static const Color slate800 = Color(0xFF27272A); // zinc-800 — card edge / dividers
  static const Color slate700 = Color(0xFF3F3F46); // zinc-700 — hover / subtle
  
  static const Color errorRed      = Color(0xFFEF4444); // red-500
  static const Color amberWarning  = Color(0xFFF59E0B); // amber-500

  // Typography
  static const Color textHighEmphasis   = Color(0xFFFAFAFA); // zinc-50 — crisp white
  static const Color textMediumEmphasis = Color(0xFFA1A1AA); // zinc-400 — muted info
  static const Color surfaceGlass       = Color(0xCC18181B); // zinc-900 with 80% opacity

  // ── Gradients ────────────────────────────────────────────────────────────
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [slate950, slate900],
  );

  static const LinearGradient violetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7C3AED), Color(0xFF8B5CF6)], // violet-600 to violet-500
  );

  // ── Theme ────────────────────────────────────────────────────────────────
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: primaryBlue,
    scaffoldBackgroundColor: slate950,
    colorScheme: const ColorScheme.dark(
      primary: primaryBlue,
      secondary: amberWarning,
      error: errorRed,
      surface: slate900,
      onSurface: textHighEmphasis,
    ),
    textTheme: TextTheme(
      // Space Grotesk for titles — sharp, tight, premium
      displayLarge: GoogleFonts.spaceGrotesk(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: textHighEmphasis,
        letterSpacing: -0.5,
      ),
      headlineMedium: GoogleFonts.spaceGrotesk(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: textHighEmphasis,
        letterSpacing: -0.3,
      ),
      headlineSmall: GoogleFonts.spaceGrotesk(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textHighEmphasis,
      ),
      // Inter for body text
      bodyLarge: GoogleFonts.inter(
        fontSize: 15,
        color: textMediumEmphasis,
        height: 1.6,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 13,
        color: textMediumEmphasis,
        height: 1.5,
      ),
      // JetBrains Mono for data/IDs
      labelLarge: GoogleFonts.jetBrainsMono(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: textHighEmphasis,
        letterSpacing: 0.5,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        elevation: 0,
      ),
    ),
    cardTheme: const CardTheme(
      color: slate900,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: slate800, width: 1),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: slate800,
      thickness: 1,
    ),
  );
}
