import 'package:google_fonts/google_fonts.dart';
import '../../imports/imports.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.actions,
    this.centerTitle = true,
    this.onPressed,
    this.isTransparent = false,
    this.showBackButton,
    this.backgroundColor,
    this.bottom,
    this.borderRadius = 16.0,
  });

  final String title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final VoidCallback? onPressed;
  final bool? centerTitle;
  final bool isTransparent;
  final bool? showBackButton;
  final Color? backgroundColor;
  final PreferredSizeWidget? bottom;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final isDark = theme.brightness == Brightness.dark;

    final bool canPop = context.canPop();
    final bool effectiveShowBack = showBackButton ?? canPop;

    void handleBack() {
      if (onPressed != null) {
        onPressed!();
      } else if (canPop) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    final effectiveBgColor = backgroundColor ??
        (isTransparent
            ? Colors.transparent
            : (isDark ? UCColors.surfaceDark : Colors.white));

    final shape = isTransparent
        ? null
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(borderRadius),
            ),
            side: BorderSide.none,
          );

    return AppBar(
      centerTitle: centerTitle,
      elevation: isTransparent ? 0 : 2,
      shape: shape,
      backgroundColor: effectiveBgColor,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
      title: titleWidget ??
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
              letterSpacing: -0.2,
            ),
          ),
      automaticallyImplyLeading: false,
      leadingWidth: effectiveShowBack ? 56 : 0,
      leading: effectiveShowBack
          ? Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Center(
                child: InkWell(
                  onTap: handleBack,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Icon(
                        IconsaxPlusLinear.arrow_left_2,
                        size: 18,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
      actions: actions != null
          ? [
              ...actions!,
              const SizedBox(width: 8),
            ]
          : null,
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
      kToolbarHeight + (bottom?.preferredSize.height ?? 0));
}
