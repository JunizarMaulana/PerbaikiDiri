import 'package:flutter/material.dart';

class AppTheme {
  // Palet Warna Orange Lembayung Hitam (Kontras tinggi & elegan)
  static const Color lembayungHitam = Color(0xFF140E0C); // Latar utama gelap hangat
  static const Color cardLembayung = Color(0xFF211714);  // Permukaan kartu & form
  static const Color orangeLembayung = Color(0xFFD84315);// Orange lembayung utama
  static const Color orangeGlow = Color(0xFFFF6E40);    // Pendar cahaya hidup & bagian penting
  static const Color textWhite = Color(0xFFFFFFFF);     // Semua teks utama & input
  static const Color textWhiteMuted = Color(0xFFD7CCC8); // Subteks & hint yang tetap terbaca jelas

  // Kompatibilitas alias
  static const Color primaryOrange = orangeLembayung;
  static const Color deepOrange = Color(0xFF9A2B0A);
  static const Color lembayungDark = lembayungHitam;
  static const Color cardDark = cardLembayung;
  static const Color softOrange = cardLembayung;
  static const Color softDarkOrange = cardLembayung;
  static const Color accentWarm = orangeGlow;
  static const Color backgroundLight = lembayungHitam;
  static const Color surfaceColor = cardLembayung;
  static const Color textColor = textWhite;

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: lembayungHitam,
      colorScheme: const ColorScheme.dark(
        primary: orangeLembayung,
        secondary: orangeGlow,
        surface: cardLembayung,
        onSurface: textWhite,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: textWhite),
        displayMedium: TextStyle(color: textWhite),
        displaySmall: TextStyle(color: textWhite),
        headlineLarge: TextStyle(color: textWhite),
        headlineMedium: TextStyle(color: textWhite),
        headlineSmall: TextStyle(color: textWhite),
        titleLarge: TextStyle(color: textWhite),
        titleMedium: TextStyle(color: textWhite),
        titleSmall: TextStyle(color: textWhite),
        bodyLarge: TextStyle(color: textWhite),
        bodyMedium: TextStyle(color: textWhiteMuted),
        bodySmall: TextStyle(color: textWhiteMuted),
        labelLarge: TextStyle(color: textWhite),
        labelMedium: TextStyle(color: textWhiteMuted),
        labelSmall: TextStyle(color: textWhiteMuted),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: lembayungHitam,
        foregroundColor: textWhite,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(color: textWhite, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardLembayung,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: orangeLembayung, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: orangeLembayung.withValues(alpha: 0.4), width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: orangeGlow, width: 1.8),
        ),
        labelStyle: const TextStyle(color: orangeGlow, fontWeight: FontWeight.w600),
        floatingLabelStyle: const TextStyle(color: orangeGlow, fontWeight: FontWeight.bold),
        hintStyle: const TextStyle(color: textWhiteMuted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: orangeLembayung,
          foregroundColor: textWhite,
          elevation: 4,
          shadowColor: orangeGlow.withValues(alpha: 0.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textWhite,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: cardLembayung,
        elevation: 4,
        shadowColor: orangeGlow.withValues(alpha: 0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: orangeLembayung.withValues(alpha: 0.3), width: 1.0),
        ),
      ),
    );
  }

  static ThemeData get lightTheme => darkTheme;
}

class PerbaikiDiriLogo extends StatelessWidget {
  final double size;
  const PerbaikiDiriLogo({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/images/logo_perbaikidiri.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

/// Widget reusable dengan efek cahaya hidup (breathing glow) dan efek tekan 1.5 detik
class GlowingOrangeInteractive extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final double? width;
  final double? height;

  const GlowingOrangeInteractive({
    super.key,
    required this.child,
    this.onPressed,
    this.onTap,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.width,
    this.height,
  });

  @override
  State<GlowingOrangeInteractive> createState() => _GlowingOrangeInteractiveState();
}

class _GlowingOrangeInteractiveState extends State<GlowingOrangeInteractive>
    with TickerProviderStateMixin {
  late AnimationController _glowController;
  late AnimationController _pressController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 4.0, end: 15.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500), // 1.5 detik sesuai ketentuan
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    _pressController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (_pressController.isAnimating) return;
    _pressController.forward(from: 0.0).then((_) {
      if (mounted) _pressController.reverse();
    });

    if (widget.onTap != null) widget.onTap!();
    if (widget.onPressed != null) widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_glowAnimation, _pressController]),
      builder: (context, child) {
        final pressVal = _pressController.value;
        final baseColor = widget.backgroundColor ?? AppTheme.orangeLembayung;
        
        // Warna bergradasi dari orangeLembayung ke #2B150E saat ditekan
        final currentBgColor = Color.lerp(
          baseColor,
          const Color(0xFF2B150E),
          pressVal,
        )!;

        final glowBlur = _glowAnimation.value + (pressVal * 10.0);
        final glowSpread = 2.0 + (pressVal * 8.0);

        return GestureDetector(
          onTap: _handleTap,
          child: Container(
            width: widget.width,
            height: widget.height,
            padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: currentBgColor,
              borderRadius: widget.borderRadius ?? BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.orangeGlow.withValues(alpha: 0.45 + (pressVal * 0.45)),
                  blurRadius: glowBlur,
                  spreadRadius: glowSpread,
                  offset: const Offset(0, 0),
                ),
              ],
            ),
            child: Center(
              child: DefaultTextStyle(
                style: const TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.bold),
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}
