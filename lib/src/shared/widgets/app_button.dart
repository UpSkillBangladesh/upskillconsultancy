import '../../imports/imports.dart';

/// A fully customizable modern button supporting gradients, rounded corners, icons, and variants.
///
/// Usage:
/// ```dart
/// // Gradient Button
/// AppButton(
///   label: 'Sign In',
///   gradient: LinearGradient(colors: [UCColors.primary, UCColors.primaryDark]),
///   isFullWidth: true,
///   onPressed: _handleLogin,
///   isLoading: isLoading,
/// )
///
/// // Primary / Variant Button
/// AppButton(
///   label: 'Save',
///   variant: ButtonVariant.primary,
///   onPressed: _save,
/// )
/// ```
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.gradient,
    this.borderRadius,
    this.boxShadow,
    this.color,
    this.textColor,
    this.height = ButtonSize.medium,
    this.customHeight,
    this.width,
    this.customWidth,
    this.isLoading = false,
    this.isFullWidth = false,
    this.prefixIcon,
    this.suffixIcon,
    this.padding,
    this.fontSize,
    this.fontWeight = FontWeight.w600,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final Gradient? gradient;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final Color? color;
  final Color? textColor;
  final ButtonSize height;
  final double? customHeight;
  final ButtonSize? width;
  final double? customWidth;
  final bool isLoading;
  final bool isFullWidth;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final EdgeInsetsGeometry? padding;
  final double? fontSize;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    final cs = context.theme.colorScheme;
    final appColors = context.theme.extension<AppColorsExtension>()!;
    final isDisabled = onPressed == null || isLoading;

    final double effectiveHeight = customHeight ?? switch (height) {
      ButtonSize.small  => 38.0,
      ButtonSize.medium => 48.0,
      ButtonSize.large  => 54.0,
    };

    final double? effectiveWidth = customWidth ?? switch (width) {
      ButtonSize.small  => 100.0,
      ButtonSize.medium => 150.0,
      ButtonSize.large  => 200.0,
      null              => null,
    };

    final double horizontalPadding = switch (height) {
      ButtonSize.small  => 14.0,
      ButtonSize.medium => 20.0,
      ButtonSize.large  => 24.0,
    };

    final double effectiveFontSize = fontSize ?? switch (height) {
      ButtonSize.small  => 13.0,
      ButtonSize.medium => 14.5,
      ButtonSize.large  => 15.5,
    };

    final BorderRadius effectiveBorderRadius = borderRadius ?? BorderRadius.circular(10);

    // Determine colors and styling
    final bool hasGradient = gradient != null || variant == ButtonVariant.gradient;
    final Gradient? effectiveGradient = hasGradient
        ? (gradient ??
            const LinearGradient(
              colors: [UCColors.primary, UCColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ))
        : null;

    final (bg, fg, border) = switch (variant) {
      ButtonVariant.primary   => (color ?? cs.primary, color ?? cs.onPrimary, null),
      ButtonVariant.secondary => (cs.secondaryContainer, cs.onSecondaryContainer, null),
      ButtonVariant.outline   => (Colors.transparent, cs.primary, BorderSide(color: cs.outlineVariant, width: 1.2)),
      ButtonVariant.ghost     => (Colors.transparent, cs.primary, null),
      ButtonVariant.danger    => (cs.error, cs.onError, null),
      ButtonVariant.success   => (appColors.success, appColors.onSuccess, null),
      ButtonVariant.gradient  => (Colors.transparent, Colors.white, null),
    };

    final effectiveFg = hasGradient ? (textColor ?? Colors.white) : (textColor ?? fg);

    final child = AnimatedSwitcher(
      duration: AppDurations.fast,
      switchInCurve: AppCurves.decelerate,
      child: isLoading
          ? SizedBox(
              key: const ValueKey('loader'),
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: effectiveFg,
              ),
            )
          : Row(
              key: const ValueKey('content'),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (prefixIcon != null) ...[
                  prefixIcon!,
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: effectiveFontSize,
                    fontWeight: fontWeight,
                    color: isDisabled ? effectiveFg.withValues(alpha: 0.5) : effectiveFg,
                    letterSpacing: 0.2,
                  ),
                ),
                if (suffixIcon != null) ...[
                  const SizedBox(width: 8),
                  suffixIcon!,
                ],
              ],
            ),
    );

    // Gradient or Custom container button
    if (hasGradient) {
      return AnimatedOpacity(
        duration: AppDurations.fast,
        opacity: isDisabled ? 0.6 : 1.0,
        child: Container(
          width: isFullWidth ? double.infinity : effectiveWidth,
          height: effectiveHeight,
          decoration: BoxDecoration(
            gradient: isDisabled
                ? LinearGradient(
                    colors: [
                      (effectiveGradient as LinearGradient).colors.first.withValues(alpha: 0.6),
                      effectiveGradient.colors.last.withValues(alpha: 0.6),
                    ],
                  )
                : effectiveGradient,
            borderRadius: effectiveBorderRadius,
            boxShadow: isDisabled
                ? null
                : (boxShadow ??
                    [
                      BoxShadow(
                        color: (effectiveGradient as LinearGradient).colors.first.withValues(alpha: 0.28),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isDisabled ? null : onPressed,
              borderRadius: effectiveBorderRadius,
              child: Padding(
                padding: padding ?? EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      );
    }

    // Standard button variant
    return AnimatedOpacity(
      duration: AppDurations.fast,
      opacity: isDisabled ? 0.6 : 1.0,
      child: SizedBox(
        width: isFullWidth ? double.infinity : effectiveWidth,
        height: effectiveHeight,
        child: TextButton(
          onPressed: isDisabled ? null : onPressed,
          style: TextButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            padding: padding ?? EdgeInsets.symmetric(horizontal: horizontalPadding),
            shape: RoundedRectangleBorder(
              borderRadius: effectiveBorderRadius,
              side: border ?? BorderSide.none,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
