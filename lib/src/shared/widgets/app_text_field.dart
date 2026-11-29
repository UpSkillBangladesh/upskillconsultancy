import '../../imports/core_imports.dart';

/// A sleek, modern text form field with customizable border radius, smooth states, and clean borders.
///
/// Usage:
/// ```dart
/// AppTextField(
///   label: 'Email Address',
///   hint: 'you@example.com',
///   controller: _emailController,
///   keyboardType: TextInputType.emailAddress,
///   prefixIcon: const Icon(IconsaxPlusLinear.sms),
///   validator: (v) => v!.isEmpty ? 'Required' : null,
/// )
/// ```
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.labelText,
    this.hint,
    this.hintText,
    this.helperText,
    this.errorText,
    this.controller,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.prefixIcon,
    this.suffixIcon,
    this.initialValue,
    this.autofocus = false,
    this.borderRadius,
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.contentPadding,
    this.style,
    this.hintStyle,
    this.labelStyle,
  });

  final String? label;
  final String? labelText;
  final String? hint;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final int? maxLines;
  final int? minLines;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? initialValue;
  final bool autofocus;
  final BorderRadius? borderRadius;
  final Color? fillColor;
  final Color? borderColor;
  final Color? focusedBorderColor;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final isDark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;
    final tt = theme.textTheme;

    final effectiveRadius = borderRadius ?? BorderRadius.circular(10);
    final effectiveFillColor = fillColor ??
        (isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.65)
            : const Color(0xFFF8FAFC));

    final effectiveBorderColor = borderColor ??
        (isDark
            ? const Color(0xFF334155).withValues(alpha: 0.7)
            : const Color(0xFFE2E8F0));

    final effectiveFocusedBorderColor = focusedBorderColor ?? UCColors.primary;

    final effectiveLabel = labelText ?? label;
    final effectiveHint = hintText ?? hint;

    final outlineInputBorder = OutlineInputBorder(
      borderRadius: effectiveRadius,
      borderSide: BorderSide(
        color: effectiveBorderColor,
        width: 1.1,
      ),
    );

    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      onTap: onTap,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      readOnly: readOnly,
      enabled: enabled,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      autofocus: autofocus,
      style: style ??
          tt.bodyMedium?.copyWith(
            color: cs.onSurface,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
      cursorColor: UCColors.primary,
      cursorWidth: 1.8,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: effectiveFillColor,
        labelText: effectiveLabel,
        hintText: effectiveHint,
        helperText: helperText,
        errorText: errorText,
        labelStyle: labelStyle ??
            tt.bodyMedium?.copyWith(
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              fontSize: 13.5,
            ),
        floatingLabelStyle: tt.bodyMedium?.copyWith(
          color: effectiveFocusedBorderColor,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
        hintStyle: hintStyle ??
            tt.bodyMedium?.copyWith(
              color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
              fontSize: 13.5,
            ),
        prefixIcon: prefixIcon != null
            ? IconTheme(
                data: IconThemeData(
                  size: 20,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
                child: prefixIcon!,
              )
            : null,
        suffixIcon: suffixIcon != null
            ? IconTheme(
                data: IconThemeData(
                  size: 20,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
                child: suffixIcon!,
              )
            : null,
        contentPadding: contentPadding ??
            const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
        border: outlineInputBorder,
        enabledBorder: outlineInputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: effectiveRadius,
          borderSide: BorderSide(
            color: effectiveFocusedBorderColor,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: effectiveRadius,
          borderSide: BorderSide(
            color: cs.error,
            width: 1.2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: effectiveRadius,
          borderSide: BorderSide(
            color: cs.error,
            width: 1.6,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: effectiveRadius,
          borderSide: BorderSide(
            color: effectiveBorderColor.withValues(alpha: 0.4),
            width: 1,
          ),
        ),
      ),
    );
  }
}
