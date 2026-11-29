import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';
import 'package:upskill_consultancy/src/theme/theme_constants.dart';
import 'package:upskill_consultancy/src/features/services/data/models/service_model.dart';
import 'package:upskill_consultancy/src/features/services/data/repositories/services_repository_impl.dart';
import 'package:upskill_consultancy/src/features/services/domain/repositories/services_repository.dart';
import 'package:upskill_consultancy/src/shared/helpers/wix_media_helper.dart';
import 'package:upskill_consultancy/src/shared/widgets/app_top_bar.dart';

class ServicesPage extends StatefulWidget {
  final String? initialCategory;
  const ServicesPage({super.key, this.initialCategory});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage>
    with SingleTickerProviderStateMixin {
  final ServicesRepository _repository = ServicesRepositoryImpl();
  late final AnimationController _shimmerController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _debounceTimer;

  List<ServiceModel> _itesProducts = [];
  List<ServiceModel> _enterpriseServices = [];
  bool _isLoading = true;

  String _selectedMainCategory = 'All Solutions';
  String _selectedSubCategory = 'All';
  String _searchQuery = '';

  final List<String> _mainCategories = [
    'All Solutions',
    'ITES Services',
    'Digital Services',
    'AI Services',
    'Enterprise Solutions',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null && widget.initialCategory!.isNotEmpty) {
      if (_mainCategories.contains(widget.initialCategory)) {
        _selectedMainCategory = widget.initialCategory!;
      }
    }
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _loadData();
  }

  @override
  void didUpdateWidget(ServicesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != null &&
        widget.initialCategory != oldWidget.initialCategory) {
      if (_mainCategories.contains(widget.initialCategory)) {
        setState(() {
          _selectedMainCategory = widget.initialCategory!;
          _selectedSubCategory = 'All';
        });
      }
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final results = await Future.wait([
      _repository.getItesProducts(),
      _repository.getServices(),
    ]);

    results[0].fold(
      (_) => _itesProducts = [],
      (list) => _itesProducts = list,
    );

    results[1].fold(
      (_) => _enterpriseServices = [],
      (list) => _enterpriseServices = list,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        setState(() {
          _searchQuery = query;
        });
      }
    });
  }

  List<ServiceModel> _getAiServices() {
    return _itesProducts.where((p) {
      final text = '${p.title} ${p.category} ${p.badge} ${p.subtitle}'.toLowerCase();
      return text.contains('ai') || text.contains('intelligent') || text.contains('smart');
    }).toList();
  }

  List<ServiceModel> _getEnterpriseServices() {
    final itesEnterprise = _itesProducts.where((p) {
      final text = '${p.title} ${p.category} ${p.badge} ${p.subtitle}'.toLowerCase();
      return text.contains('enterprise') ||
          text.contains('erp') ||
          text.contains('crm') ||
          text.contains('scm') ||
          text.contains('hrms') ||
          text.contains('board') ||
          text.contains('gov');
    }).toList();
    return [..._enterpriseServices, ...itesEnterprise];
  }

  List<String> get _currentSubCategories {
    if (_selectedMainCategory == 'Digital Services') {
      return [];
    }

    List<ServiceModel> sourceList;
    if (_selectedMainCategory == 'All Solutions') {
      sourceList = [..._itesProducts, ..._enterpriseServices];
    } else if (_selectedMainCategory == 'ITES Services') {
      sourceList = _itesProducts;
    } else if (_selectedMainCategory == 'AI Services') {
      sourceList = _getAiServices();
    } else if (_selectedMainCategory == 'Enterprise Solutions') {
      sourceList = _getEnterpriseServices();
    } else {
      sourceList = [..._itesProducts, ..._enterpriseServices];
    }

    final subCats = sourceList
        .map((s) => s.category.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return ['All', ...subCats];
  }

  List<ServiceModel> get _filteredServices {
    if (_selectedMainCategory == 'Digital Services') {
      return []; // No digital products yet as specified
    }

    List<ServiceModel> list;
    if (_selectedMainCategory == 'All Solutions') {
      list = [..._itesProducts, ..._enterpriseServices];
    } else if (_selectedMainCategory == 'ITES Services') {
      list = _itesProducts;
    } else if (_selectedMainCategory == 'AI Services') {
      list = _getAiServices();
    } else if (_selectedMainCategory == 'Enterprise Solutions') {
      list = _getEnterpriseServices();
    } else {
      list = [..._itesProducts, ..._enterpriseServices];
    }

    // Filter by Sub-Category if not 'All'
    if (_selectedSubCategory != 'All' && _selectedSubCategory.trim().isNotEmpty) {
      list = list.where((s) =>
        s.category.toLowerCase().trim() == _selectedSubCategory.toLowerCase().trim()
      ).toList();
    }

    // Deduplicate
    final seen = <String>{};
    final deduplicated = list.where((s) => s.id.isNotEmpty && seen.add(s.id)).toList();

    // Filter by Search Query
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase().trim();
      return deduplicated.where((s) =>
        s.title.toLowerCase().contains(q) ||
        s.subtitle.toLowerCase().contains(q) ||
        s.category.toLowerCase().contains(q) ||
        s.badge.toLowerCase().contains(q)
      ).toList();
    }

    return deduplicated;
  }

  int _getCountForMainCategory(String category) {
    if (category == 'All Solutions') {
      final seen = <String>{};
      return [..._itesProducts, ..._enterpriseServices]
          .where((s) => s.id.isNotEmpty && seen.add(s.id))
          .length;
    } else if (category == 'ITES Services') {
      return _itesProducts.length;
    } else if (category == 'Digital Services') {
      return 0; // Digital services list to be provided later
    } else if (category == 'AI Services') {
      final seen = <String>{};
      return _getAiServices().where((s) => seen.add(s.id)).length;
    } else if (category == 'Enterprise Solutions') {
      final seen = <String>{};
      return _getEnterpriseServices().where((s) => seen.add(s.id)).length;
    }
    return 0;
  }

  int _getCountForSubCategory(String subCategory) {
    if (subCategory == 'All') {
      return _getCountForMainCategory(_selectedMainCategory);
    }

    List<ServiceModel> sourceList;
    if (_selectedMainCategory == 'All Solutions') {
      sourceList = [..._itesProducts, ..._enterpriseServices];
    } else if (_selectedMainCategory == 'ITES Services') {
      sourceList = _itesProducts;
    } else if (_selectedMainCategory == 'AI Services') {
      sourceList = _getAiServices();
    } else if (_selectedMainCategory == 'Enterprise Solutions') {
      sourceList = _getEnterpriseServices();
    } else {
      sourceList = [..._itesProducts, ..._enterpriseServices];
    }

    final seen = <String>{};
    return sourceList
        .where((s) =>
            s.category.toLowerCase().trim() == subCategory.toLowerCase().trim() &&
            seen.add(s.id))
        .length;
  }

  IconData _getIconForMainCategory(String category) {
    switch (category) {
      case 'All Solutions':
        return IconsaxPlusBold.category;
      case 'ITES Services':
        return IconsaxPlusBold.cpu;
      case 'Digital Services':
        return IconsaxPlusBold.code_circle;
      case 'AI Services':
        return IconsaxPlusBold.magic_star;
      case 'Enterprise Solutions':
        return IconsaxPlusBold.buildings;
      default:
        return IconsaxPlusBold.category;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? UCColors.backgroundDark : const Color(0xFFF8FAFC),
      appBar: AppTopBar(
        title: 'services.title'.tr(),
        showBackButton: context.canPop(),
        actions: [
          IconButton(
            tooltip: 'Refresh Services',
            icon: const Icon(IconsaxPlusLinear.refresh, size: 20),
            onPressed: _loadData,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Pinned Search Bar & Categories Bar (Never scrolls away)
            Container(
              color: isDark ? UCColors.backgroundDark : const Color(0xFFF8FAFC),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. Clean Borderless Search Bar
                  Container(
                    height: 46,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: _searchFocusNode.hasFocus
                              ? UCColors.primary.withValues(alpha: 0.12)
                              : Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                          blurRadius: _searchFocusNode.hasFocus ? 10 : 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(width: 14),
                        Icon(
                          IconsaxPlusLinear.search_normal_1,
                          color: _searchFocusNode.hasFocus
                              ? UCColors.primary
                              : (isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B)),
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            onChanged: _onSearchChanged,
                            textInputAction: TextInputAction.search,
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search products, AI tools or solutions...',
                              hintStyle: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              filled: false,
                              fillColor: Colors.transparent,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _searchController,
                          builder: (context, value, _) {
                            if (value.text.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                _searchController.clear();
                                _debounceTimer?.cancel();
                                setState(() => _searchQuery = '');
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFE2E8F0),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // 2. High-Impact Main Categories Filter Bar
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _mainCategories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final category = _mainCategories[index];
                        final isSelected = category == _selectedMainCategory;
                        final count = _getCountForMainCategory(category);
                        final icon = _getIconForMainCategory(category);

                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedMainCategory = category;
                              _selectedSubCategory = 'All';
                            });
                          },
                          borderRadius: BorderRadius.circular(22),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? UCColors.primary
                                  : (isDark ? const Color(0xFF1E252B) : Colors.white),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: isSelected
                                    ? UCColors.primary
                                    : (isDark ? const Color(0xFF2D3748) : const Color(0xFFE2E8F0)),
                                width: isSelected ? 1.4 : 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isSelected
                                      ? UCColors.primary.withValues(alpha: 0.38)
                                      : Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                                  blurRadius: isSelected ? 8 : 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  icon,
                                  size: 14,
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  category,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155)),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.24)
                                        : (isDark ? const Color(0xFF2D3748) : const Color(0xFFF1F5F9)),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$count',
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? Colors.white
                                          : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // 3. Sub-Categories Filter Strip (Domain-specific niches)
                  if (_currentSubCategories.length > 1) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 32,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _currentSubCategories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final subCat = _currentSubCategories[index];
                          final isSubSelected = subCat == _selectedSubCategory;
                          final count = _getCountForSubCategory(subCat);

                          return InkWell(
                            onTap: () {
                              setState(() => _selectedSubCategory = subCat);
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSubSelected
                                    ? (isDark ? const Color(0xFF334155) : const Color(0xFF0F172A))
                                    : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSubSelected
                                      ? (isDark ? const Color(0xFF475569) : const Color(0xFF0F172A))
                                      : (isDark ? const Color(0xFF2C353D) : const Color(0xFFE2E8F0)),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    subCat,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: isSubSelected ? FontWeight.w600 : FontWeight.w500,
                                      color: isSubSelected
                                          ? Colors.white
                                          : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: isSubSelected
                                          ? Colors.white.withValues(alpha: 0.2)
                                          : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$count',
                                      style: GoogleFonts.inter(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: isSubSelected
                                            ? Colors.white
                                            : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // 4. Solutions Count & Active Filter Indicator Strip
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: UCColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _selectedSubCategory == 'All'
                                ? _selectedMainCategory
                                : '$_selectedMainCategory • $_selectedSubCategory',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _selectedMainCategory == 'Digital Services'
                        ? '0 Solutions'
                        : '${_filteredServices.length} ${_filteredServices.length == 1 ? "Solution" : "Solutions"}',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),

            // 5. Scrollable List of Solutions
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadData,
                color: UCColors.primary,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    if (_isLoading)
                      _buildShimmerLoader(isDark)
                    else if (_selectedMainCategory == 'Digital Services')
                      _buildDigitalServicesEmptyState(isDark)
                    else if (_filteredServices.isEmpty)
                      _buildEmptyState(isDark)
                    else
                      ..._filteredServices.map((service) {
                        return _ModernServiceCard(
                          service: service,
                          accentColor: UCColors.primary,
                          isDark: isDark,
                          onTap: () => context.push(
                            AppRoutes.serviceDetailPath(service.id),
                            extra: service,
                          ),
                        );
                      }),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDigitalServicesEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                IconsaxPlusBold.code_circle,
                size: 52,
                color: Color(0xFF0D9488),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Digital Products Available',
              style: GoogleFonts.poppins(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Digital services list will be provided soon.\nIn the meantime, feel free to explore our ITES products and AI solutions.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                height: 1.5,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _selectedMainCategory = 'ITES Services';
                  _selectedSubCategory = 'All';
                });
              },
              icon: const Icon(IconsaxPlusLinear.arrow_left_2, size: 16),
              label: const Text('Explore ITES Services'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                IconsaxPlusLinear.box,
                size: 40,
                color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No solutions found in "$_selectedMainCategory"',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Try selecting "All Solutions" or clearing search filters.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _selectedMainCategory = 'All Solutions';
                  _selectedSubCategory = 'All';
                  _searchQuery = '';
                });
              },
              icon: const Icon(IconsaxPlusLinear.refresh, size: 16, color: UCColors.primary),
              label: Text(
                'Show All Solutions',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: UCColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 60fps Smooth Shimmer Loader
  Widget _buildShimmerLoader(bool isDark) {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        final shimmerValue = _shimmerController.value;
        final baseColor = isDark ? const Color(0xFF1E252B) : const Color(0xFFE2E8F0);
        final highlightColor =
            isDark ? const Color(0xFF2D3748) : const Color(0xFFF1F5F9);

        return Column(
          children: List.generate(
            3,
            (index) => Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E252B) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? const Color(0xFF2D3748) : const Color(0xFFE2E8F0),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _shimmerBox(
                    width: double.infinity,
                    height: 155,
                    borderRadius: BorderRadius.zero,
                    shimmerValue: shimmerValue,
                    baseColor: baseColor,
                    highlightColor: highlightColor,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _shimmerBox(
                          width: 80,
                          height: 11,
                          borderRadius: BorderRadius.circular(4),
                          shimmerValue: shimmerValue,
                          baseColor: baseColor,
                          highlightColor: highlightColor,
                        ),
                        const SizedBox(height: 6),
                        _shimmerBox(
                          width: double.infinity,
                          height: 16,
                          borderRadius: BorderRadius.circular(4),
                          shimmerValue: shimmerValue,
                          baseColor: baseColor,
                          highlightColor: highlightColor,
                        ),
                        const SizedBox(height: 6),
                        _shimmerBox(
                          width: 220,
                          height: 12,
                          borderRadius: BorderRadius.circular(4),
                          shimmerValue: shimmerValue,
                          baseColor: baseColor,
                          highlightColor: highlightColor,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _shimmerBox(
                              width: 70,
                              height: 14,
                              borderRadius: BorderRadius.circular(4),
                              shimmerValue: shimmerValue,
                              baseColor: baseColor,
                              highlightColor: highlightColor,
                            ),
                            _shimmerBox(
                              width: 85,
                              height: 14,
                              borderRadius: BorderRadius.circular(4),
                              shimmerValue: shimmerValue,
                              baseColor: baseColor,
                              highlightColor: highlightColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _shimmerBox({
    required double width,
    required double height,
    required BorderRadius borderRadius,
    required double shimmerValue,
    required Color baseColor,
    required Color highlightColor,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment(-1.5 + shimmerValue * 3, 0),
          end: Alignment(-0.5 + shimmerValue * 3, 0),
          colors: [
            baseColor,
            highlightColor,
            baseColor,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}

/// Clean, Modern Service Card following Home Screen Aesthetics
class _ModernServiceCard extends StatelessWidget {
  const _ModernServiceCard({
    required this.service,
    required this.accentColor,
    required this.isDark,
    required this.onTap,
  });

  final ServiceModel service;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final imageUrl = (service.imageUrl != null && service.imageUrl!.isNotEmpty)
        ? service.imageUrl!
        : WixMediaHelper.getRelevantFallback(
            category: service.category,
            title: service.title,
          );

    final badgeText = service.badge.isNotEmpty
        ? service.badge
        : (service.title.startsWith('Up') ? 'Flagship SaaS' : 'Enterprise');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E252B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF2D3748) : const Color(0xFFE2E8F0),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Cover Thumbnail with Category Badge
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                child: SizedBox(
                  height: 155,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        WixMediaHelper.getLocalProductAssetPath(service.id, title: service.title) ??
                            'assets/images/products/${service.id}.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        errorBuilder: (_, __, ___) => CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          placeholder: (_, __) => ColoredBox(
                            color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF1F5F9),
                          ),
                          errorWidget: (_, __, ___) => ColoredBox(
                            color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF1F5F9),
                            child: Center(
                              child: Icon(
                                IconsaxPlusBold.box,
                                color: UCColors.primary.withValues(alpha: 0.5),
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.45),
                              Colors.transparent,
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      // Badge Top Left
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: UCColors.primary,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            badgeText,
                            style: GoogleFonts.poppins(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Card Body (Clean, essential info only)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.category.toUpperCase(),
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: UCColors.primary,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      service.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    if (service.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        service.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),

                    // 3. Bottom Row: Price & View Details Link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          service.formattedPrice,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: UCColors.primary,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View Details',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: UCColors.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              IconsaxPlusLinear.arrow_right_3,
                              size: 13,
                              color: UCColors.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

