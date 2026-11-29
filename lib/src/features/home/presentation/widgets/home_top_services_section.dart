import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:upskill_consultancy/src/features/services/data/models/service_model.dart';
import 'package:upskill_consultancy/src/shared/helpers/wix_media_helper.dart';

/// Home Featured Services & Solutions Section
/// Displays live SaaS platforms & ITES solutions with product badge, preview action, and demo booking.
class HomeTopServicesSection extends StatelessWidget {
  final String title;
  final List<ServiceModel> services;
  final VoidCallback onViewAll;
  final ValueChanged<ServiceModel>? onServiceTap;
  final bool isLoading;
  final String? emptyMessage;
  final String? emptyDescription;

  const HomeTopServicesSection({
    super.key,
    required this.title,
    required this.services,
    required this.onViewAll,
    this.onServiceTap,
    this.isLoading = false,
    this.emptyMessage,
    this.emptyDescription,
  });

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty && !isLoading && emptyMessage == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header (Matching Courses Section)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onViewAll,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View All',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0D9488),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        IconsaxPlusLinear.arrow_right_3,
                        size: 13,
                        color: Color(0xFF0D9488),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Horizontal Product Cards or Empty State
        if (services.isEmpty && !isLoading && emptyMessage != null)
          _buildEmptyStateCard(isDark, colorScheme)
        else
          SizedBox(
            height: 275,
            child: isLoading
                ? ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: 3,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, __) => _buildShimmerServiceCard(isDark),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: services.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final service = services[index];
                      return _ItesProductCard(
                        service: service,
                        isDark: isDark,
                        index: index,
                        onTap: () {
                          if (onServiceTap != null) {
                            onServiceTap!(service);
                          } else {
                            onViewAll();
                          }
                        },
                      );
                    },
                  ),
          ),
      ],
    );
  }

  Widget _buildEmptyStateCard(bool isDark, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E252B) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0D9488).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              IconsaxPlusLinear.box_1,
              size: 26,
              color: Color(0xFF0D9488),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            emptyMessage ?? 'No services available right now',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          if (emptyDescription != null) ...[
            const SizedBox(height: 4),
            Text(
              emptyDescription!,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShimmerServiceCard(bool isDark) {
    final baseColor = isDark ? const Color(0xFF1E252B) : Colors.white;
    final highlightColor = isDark ? const Color(0xFF28323B) : const Color(0xFFF1F5F9);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Container(
      width: 205,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            height: 88,
            width: double.infinity,
            decoration: BoxDecoration(
              color: highlightColor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 12, width: 130, decoration: BoxDecoration(color: highlightColor, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 4),
          Container(height: 10, width: 80, decoration: BoxDecoration(color: highlightColor, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 6),
          Container(height: 1.2, width: 24, decoration: BoxDecoration(color: highlightColor, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 6),
          Container(height: 10, width: 90, decoration: BoxDecoration(color: highlightColor, borderRadius: BorderRadius.circular(4))),
          const Spacer(),
          Container(height: 30, width: double.infinity, decoration: BoxDecoration(color: highlightColor, borderRadius: BorderRadius.circular(6))),
        ],
      ),
    );
  }
}

class _ItesProductCard extends StatelessWidget {
  final ServiceModel service;
  final bool isDark;
  final int index;
  final VoidCallback onTap;

  const _ItesProductCard({
    required this.service,
    required this.isDark,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final imageUrl = (service.imageUrl != null && service.imageUrl!.isNotEmpty)
        ? service.imageUrl!
        : WixMediaHelper.getRelevantFallback(
            category: service.category,
            title: service.title,
          );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 205,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B222A) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. Clean, Full-Focus Graphic Canvas
            Container(
              height: 88,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141920) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
              ),
              clipBehavior: Clip.antiAlias,
              child: Builder(
                builder: (context) {
                  final localAsset = WixMediaHelper.getLocalProductAssetPath(
                    service.id,
                    title: service.title,
                  ) ?? 'assets/images/products/${service.id}.png';

                  return Image.asset(
                    localAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, __, ___) => CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      placeholder: (context, url) => ColoredBox(
                        color: isDark ? const Color(0xFF141920) : const Color(0xFFF1F5F9),
                        child: const Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF0D9488),
                            ),
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => _buildPlaceholder(),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 8),

            // 2. Service Title (Centered, bold)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 30),
              child: Center(
                child: Text(
                  service.title,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 2),

            // 3. Category / Subtitle
            Text(
              service.category,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),

            const SizedBox(height: 5),

            // 4. Subtle Minimal Divider
            Container(
              width: 24,
              height: 1.2,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            const SizedBox(height: 5),

            // 5. Price / Access Tag
            Text(
              service.formattedPrice,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),

            const Spacer(),

            // 6. View Details Button (Full Width Basic Brand Gradient Button)
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: double.infinity,
                height: 30,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF0D9488),
                      Color(0xFF0F766E),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.25),
                      blurRadius: 4,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    'View Details',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Icon(
        IconsaxPlusBold.box,
        size: 30,
        color: Color(0xFF0D9488),
      ),
    );
  }
}
