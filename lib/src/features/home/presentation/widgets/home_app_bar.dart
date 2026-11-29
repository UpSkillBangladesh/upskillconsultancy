import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/session_bloc.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';
import 'package:upskill_consultancy/src/features/home/data/models/announcement_model.dart';
import 'package:upskill_consultancy/src/features/home/presentation/widgets/announcement_modal_sheet.dart';
import 'package:upskill_consultancy/src/shared/widgets/app_brand_logo.dart';

/// Step 11: Home App Bar
/// Features:
/// - Official UC logo
/// - UpSkill brand typography ("Up" in Charcoal/White, "Skill" in vibrant UC Blue)
/// - Announcement action button with badge indicator
/// - Dynamic Authentication: "Sign In" when logged out, Avatar + Profile/Sign Out Menu when logged in
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final List<AnnouncementModel> announcements;
  final VoidCallback? onNotificationTap;

  const HomeAppBar({
    super.key,
    required this.announcements,
    this.onNotificationTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(66);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor = isDark ? UCColors.surfaceDark : colorScheme.surface;
    final borderColor = isDark ? const Color(0xFF2D3748) : const Color(0xFFE2E8F0);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: BorderSide(color: borderColor, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              // Reusable Brand Logo & Typography
              const AppBrandLogo(
                orientation: Axis.horizontal,
                logoSize: 28,
                fontSize: 18,
              ),

              const Spacer(),

              // Action 1: Announcement Icon with badge
              _ActionButton(
                icon: Icons.campaign_rounded,
                hasBadge: announcements.isNotEmpty,
                badgeColor: const Color(0xFFF59E0B), // Amber badge
                tooltip: 'Announcements',
                onTap: () {
                  AnnouncementModalSheet.show(context, announcements);
                },
              ),

              const SizedBox(width: 10),

              // Action 2: Dynamic Auth (Sign In button OR Profile Avatar with Sign Out popup)
              BlocBuilder<SessionBloc, SessionState>(
                builder: (context, state) {
                  final isAuthenticated = state.status == SessionStatus.authenticated && state.user != null;
                  final user = state.user;

                  if (isAuthenticated && user != null) {
                    final initial = (user.name?.isNotEmpty ?? false)
                        ? user.name![0].toUpperCase()
                        : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U');

                    return PopupMenuButton<String>(
                      offset: const Offset(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      elevation: 8,
                      onSelected: (value) {
                        if (value == 'dashboard') {
                          context.go(AppRoutes.dashboard);
                        } else if (value == 'edit_profile') {
                          context.push(AppRoutes.editProfile);
                        } else if (value == 'logout') {
                          context.read<SessionBloc>().add(const SessionLogoutRequested());
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Signed out successfully',
                                style: GoogleFonts.inter(fontSize: 13),
                              ),
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        // User info header
                        PopupMenuItem<String>(
                          enabled: false,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                user.displayName,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              const Divider(height: 1),
                            ],
                          ),
                        ),
                        // Dashboard menu item
                        PopupMenuItem<String>(
                          value: 'dashboard',
                          child: Row(
                            children: [
                              const Icon(IconsaxPlusLinear.category, size: 18, color: UCColors.primary),
                              const SizedBox(width: 10),
                              Text(
                                'My Dashboard',
                                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        // Edit Profile menu item
                        PopupMenuItem<String>(
                          value: 'edit_profile',
                          child: Row(
                            children: [
                              const Icon(IconsaxPlusLinear.user_edit, size: 18, color: UCColors.primary),
                              const SizedBox(width: 10),
                              Text(
                                'Edit Profile',
                                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        // Sign out menu item
                        PopupMenuItem<String>(
                          value: 'logout',
                          child: Row(
                            children: [
                              const Icon(IconsaxPlusLinear.logout, size: 18, color: Colors.red),
                              const SizedBox(width: 10),
                              Text(
                                'Sign Out',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [UCColors.primary, UCColors.primaryDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(
                            color: UCColors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            initial,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  // Unauthenticated State -> "Log In" Button in AppBar
                  return InkWell(
                    onTap: () => context.push(AppRoutes.login),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7.5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2BA2DD), Color(0xFF1E88C7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2BA2DD).withValues(alpha: 0.25),
                            blurRadius: 4,
                            offset: const Offset(0, 1.5),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            IconsaxPlusLinear.login,
                            size: 15,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Log In',
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _ActionButton extends StatelessWidget {
  final IconData icon;
  final bool hasBadge;
  final Color badgeColor;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.hasBadge,
    required this.badgeColor,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isDark
                ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.4)
                : UCColors.backgroundLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: isDark ? 0.2 : 0.4),
              width: 1,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: colorScheme.onSurface,
              ),
              if (hasBadge)
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? UCColors.surfaceDark : Colors.white,
                        width: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
