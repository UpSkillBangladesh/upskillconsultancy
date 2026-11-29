import 'package:google_fonts/google_fonts.dart';
import '../../imports/core_imports.dart';

/// Reusable brand logo widget supporting both vertical (centered) and horizontal (app bar) layouts.
///
/// Usage:
/// ```dart
/// // Vertical for Auth screens
/// const AppBrandLogo(
///   logoSize: 56,
///   fontSize: 24,
/// )
///
/// // Horizontal for AppBars
/// const AppBrandLogo(
///   orientation: Axis.horizontal,
///   logoSize: 34,
///   fontSize: 20,
/// )
/// ```
class AppBrandLogo extends StatelessWidget {
  const AppBrandLogo({
    super.key,
    this.orientation = Axis.vertical,
    this.logoSize,
    this.fontSize,
    this.subtitleFontSize,
    this.spacing,
    this.showSubtitle = true,
    this.crossAxisAlignment,
    this.mainAxisAlignment = MainAxisAlignment.center,
    this.upSkillColor,
    this.subtitleColor,
    this.useOfficialImageLogo = true,
  });

  final Axis orientation;
  final double? logoSize;
  final double? fontSize;
  final double? subtitleFontSize;
  final double? spacing;
  final bool showSubtitle;
  final CrossAxisAlignment? crossAxisAlignment;
  final MainAxisAlignment mainAxisAlignment;
  final Color? upSkillColor;
  final Color? subtitleColor;
  final bool useOfficialImageLogo;

  @override
  Widget build(BuildContext context) {
    final isDark = context.theme.brightness == Brightness.dark;
    final isHorizontal = orientation == Axis.horizontal;

    final double effectiveLogoSize = logoSize ?? (isHorizontal ? 36.0 : 56.0);
    final double effectiveFontSize = fontSize ?? (isHorizontal ? 20.0 : 24.0);
    final double effectiveSubtitleSize = subtitleFontSize ?? (effectiveFontSize * 0.40);
    final double effectiveSpacing = spacing ?? (isHorizontal ? 10.0 : 6.0);

    final CrossAxisAlignment effectiveCrossAxis = crossAxisAlignment ??
        (isHorizontal ? CrossAxisAlignment.start : CrossAxisAlignment.center);

    final Color effectiveUpSkillColor = upSkillColor ?? UCColors.primary;
    final Color effectiveSubtitleColor =
        subtitleColor ?? (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B));

    final logoWidget = Image.asset(
      isDark ? AppAssets.ucIconDark : AppAssets.logo,
      height: effectiveLogoSize,
      width: effectiveLogoSize,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Container(
        width: effectiveLogoSize,
        height: effectiveLogoSize,
        decoration: BoxDecoration(
          color: UCColors.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Text(
            'UC',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );

    final typographyWidget = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: effectiveCrossAxis,
      children: [
        Text(
          'UpSkill',
          style: GoogleFonts.poppins(
            fontSize: effectiveFontSize,
            fontWeight: FontWeight.w800,
            color: effectiveUpSkillColor,
            letterSpacing: -0.4,
            height: 1.15,
          ),
        ),
        if (showSubtitle)
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              'CONSULTANCY',
              style: GoogleFonts.poppins(
                fontSize: effectiveSubtitleSize,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
                color: effectiveSubtitleColor,
                height: 1.1,
              ),
            ),
          ),
      ],
    );

    if (isHorizontal) {
      if (useOfficialImageLogo) {
        final logoAsset = isDark ? AppAssets.ucOfficialLogoDark : AppAssets.ucOfficialLogoLight;
        return Image.asset(
          logoAsset,
          height: effectiveLogoSize,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Image.asset(
            AppAssets.ucOfficialLogoJpg,
            height: effectiveLogoSize,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: mainAxisAlignment,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                logoWidget,
                SizedBox(width: effectiveSpacing),
                typographyWidget,
              ],
            ),
          ),
        );
      }

      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: mainAxisAlignment,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          logoWidget,
          SizedBox(width: effectiveSpacing),
          typographyWidget,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: effectiveCrossAxis,
      children: [
        logoWidget,
        SizedBox(height: effectiveSpacing),
        typographyWidget,
      ],
    );
  }
}
