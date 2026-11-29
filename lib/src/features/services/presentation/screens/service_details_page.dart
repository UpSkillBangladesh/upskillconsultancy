import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/session_bloc.dart';
import 'package:upskill_consultancy/src/features/services/data/models/service_model.dart';
import 'package:upskill_consultancy/src/features/services/data/repositories/services_repository_impl.dart';
import 'package:upskill_consultancy/src/features/services/domain/repositories/services_repository.dart';
import 'package:upskill_consultancy/src/shared/helpers/wix_media_helper.dart';

/// Service / ITES Product Details Screen
/// Displays full details for a Wix Bookings Appointment Service or ITES SaaS Product:
/// GET https://www.upskillconsultancy.com/_functions/appointmentService/:id
class ServiceDetailsPage extends StatefulWidget {
  final String serviceId;
  final ServiceModel? initialService;

  const ServiceDetailsPage({
    super.key,
    required this.serviceId,
    this.initialService,
  });

  @override
  State<ServiceDetailsPage> createState() => _ServiceDetailsPageState();
}

class _ServiceDetailsPageState extends State<ServiceDetailsPage> with SingleTickerProviderStateMixin {
  final ServicesRepository _repository = ServicesRepositoryImpl();
  ServiceModel? _service;
  bool _isLoading = true;
  String? _errorMessage;

  // 60fps Shimmer Animation Controller
  late final AnimationController _shimmerController;

  // Embedded Live Web Demo Controller State
  WebViewController? _webViewController;
  bool _isWebViewLoading = true;
  int _webViewProgress = 0;
  bool _isWebViewSupported = true;
  int _previewMode = 0; // 0: Live Interactive, 1: High-Res Snapshot
  bool _isDesktopMode = true; // Default to full desktop website layout
  final ScrollController _snapshotScrollController = ScrollController();

  // Selected booking slot state
  final DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  int _selectedSlotIndex = 0;

  final List<String> _timeSlots = [
    '10:00 AM - 11:00 AM',
    '12:00 PM - 01:00 PM',
    '02:30 PM - 03:30 PM',
    '04:00 PM - 05:00 PM',
    '06:30 PM - 07:30 PM',
  ];

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    if (widget.initialService != null) {
      _service = widget.initialService;
      _isLoading = false;
      _initWebView();
    } else {
      _fetchDetails();
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _snapshotScrollController.dispose();
    super.dispose();
  }

  void _openImageLightbox({
    required BuildContext context,
    required String imagePath,
    required String title,
    bool isNetwork = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            title: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.5,
              child: isNetwork
                  ? CachedNetworkImage(
                      imageUrl: imagePath,
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const Center(
                        child: CircularProgressIndicator(color: Color(0xFF0D9488)),
                      ),
                      errorWidget: (_, __, ___) => const Center(
                        child: Icon(IconsaxPlusBold.danger, color: Colors.white, size: 40),
                      ),
                    )
                  : Image.asset(
                      imagePath,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(IconsaxPlusBold.gallery_slash, color: Colors.white, size: 40),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  void _toggleDesktopMode() {
    setState(() {
      _isDesktopMode = !_isDesktopMode;
    });

    final rawUrl = _service?.previewUrl;
    if (rawUrl == null || rawUrl.trim().isEmpty || _webViewController == null) return;

    final targetUrl = rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
        ? rawUrl.trim()
        : 'https://${rawUrl.trim()}';

    const desktopUA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36';

    try {
      if (_isDesktopMode) {
        _webViewController!.setUserAgent(desktopUA);
      } else {
        _webViewController!.setUserAgent(null);
      }
      _webViewController!.loadRequest(Uri.parse(targetUrl));
    } catch (_) {}
  }

  void _initWebView() {
    final rawUrl = _service?.previewUrl;
    if (rawUrl == null || rawUrl.trim().isEmpty) return;

    final targetUrl = rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
        ? rawUrl.trim()
        : 'https://${rawUrl.trim()}';

    const desktopUA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36';

    try {
      final controller = WebViewController();
      controller.setJavaScriptMode(JavaScriptMode.unrestricted);

      if (_isDesktopMode) {
        controller.setUserAgent(desktopUA);
      }

      controller.setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) {
              setState(() {
                _webViewProgress = progress;
                if (progress >= 100) {
                  _isWebViewLoading = false;
                }
              });
            }
          },
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _isWebViewLoading = true;
              });
            }
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                _isWebViewLoading = false;
              });
            }
            if (_isDesktopMode) {
              controller.runJavaScript('''
                var meta = document.querySelector('meta[name="viewport"]');
                if (!meta) {
                  meta = document.createElement('meta');
                  meta.name = 'viewport';
                  document.getElementsByTagName('head')[0].appendChild(meta);
                }
                meta.setAttribute('content', 'width=1180, initial-scale=0.35, user-scalable=yes');
              ''');
            }
          },
          onWebResourceError: (WebResourceError error) {
            if (mounted) {
              setState(() {
                _isWebViewLoading = false;
              });
            }
          },
        ),
      );
      controller.loadRequest(Uri.parse(targetUrl));

      if (mounted) {
        setState(() {
          _webViewController = controller;
          _isWebViewSupported = true;
          _previewMode = 0;
        });
      } else {
        _webViewController = controller;
        _isWebViewSupported = true;
        _previewMode = 0;
      }

      // Safety timeout: dismiss loading pill after 3.5s so user is never stuck
      Future.delayed(const Duration(milliseconds: 3500), () {
        if (mounted && _isWebViewLoading) {
          setState(() {
            _isWebViewLoading = false;
          });
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isWebViewSupported = false;
          _previewMode = 1;
        });
      } else {
        _isWebViewSupported = false;
        _previewMode = 1;
      }
    }
  }

  Future<void> _fetchDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await _repository.getServiceById(widget.serviceId);
    if (!mounted) return;

    res.fold(
      (failure) {
        setState(() {
          _isLoading = false;
          _errorMessage = failure.message;
        });
      },
      (service) {
        setState(() {
          _service = service;
          _isLoading = false;
        });
        _initWebView();
      },
    );
  }

  Future<void> _launchPreviewUrl(String? url) async {
    final rawUrl = (url != null && url.trim().isNotEmpty)
        ? url.trim()
        : 'https://www.upskillconsultancy.com';

    // Normalize URL
    final targetUrl = rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
        ? rawUrl
        : 'https://$rawUrl';

    final uri = Uri.parse(targetUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        // Fallback to in-app browser view
        await launchUrl(
          uri,
          mode: LaunchMode.inAppBrowserView,
        );
      }
    } catch (e) {
      try {
        // Platform default fallback
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade700,
            content: Text('Could not open preview: $targetUrl'),
          ),
        );
      }
    }
  }

  void _showBookingDialog(BuildContext context, {bool isDemo = false}) {
    final service = _service;
    if (service == null) return;

    final sessionUser = context.read<SessionBloc>().state.user;
    final initialName = (sessionUser?.name ?? sessionUser?.displayName ?? '').trim();
    final initialEmail = (sessionUser?.email ?? '').trim();
    final initialPhone = (sessionUser?.phone ?? '').trim();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _ConsultationFormBottomSheet(
        service: service,
        isDemo: isDemo,
        selectedDate: _selectedDate,
        selectedSlot: _timeSlots[_selectedSlotIndex],
        availableSlots: _timeSlots,
        initialName: initialName,
        initialEmail: initialEmail,
        initialPhone: initialPhone,
        onSlotChanged: (newDate, newSlot) {
          final slotIdx = _timeSlots.indexOf(newSlot);
          if (slotIdx >= 0) {
            setState(() => _selectedSlotIndex = slotIdx);
          }
        },
        onSubmit: ({
          required String name,
          required String email,
          required String phone,
          required String description,
          required DateTime date,
          required String slot,
        }) async {
          final dateFormatted =
              '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

          final result = await _repository.submitConsultationRequest(
            serviceId: service.id,
            serviceTitle: service.title,
            name: name,
            email: email,
            phone: phone,
            description: description,
            preferredDate: dateFormatted,
            preferredSlot: slot,
            isDemo: isDemo,
          );

          return result.fold(
            (failure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: Colors.red.shade700,
                  content: Text(
                    'Submission error: ${failure.message}',
                    style: GoogleFonts.inter(color: Colors.white),
                  ),
                ),
              );
              return false;
            },
            (data) {
              Navigator.pop(sheetCtx); // Close form bottom sheet
              final dynamic payloadData = data['data'];
              final String? nestedRef = payloadData is Map ? payloadData['referenceNumber']?.toString() : null;
              final refNum = data['referenceNumber']?.toString() ??
                  nestedRef ??
                  'UC-${100000 + DateTime.now().millisecondsSinceEpoch % 900000}';

              _showSuccessConfirmationDialog(
                context,
                isDemo: isDemo,
                serviceTitle: service.title,
                name: name,
                email: email,
                dateFormatted: dateFormatted,
                slot: slot,
                referenceNumber: refNum,
              );
              return true;
            },
          );
        },
      ),
    );
  }

  void _showSuccessConfirmationDialog(
    BuildContext context, {
    required bool isDemo,
    required String serviceTitle,
    required String name,
    required String email,
    required String dateFormatted,
    required String slot,
    required String referenceNumber,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dlgCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF0D9488).withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: const Icon(
                IconsaxPlusBold.verify,
                color: Color(0xFF0D9488),
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isDemo ? 'Live Demo Requested!' : 'Consultation Booked!',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Reference: $referenceNumber',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0D9488),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    serviceTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const Divider(height: 14),
                  Row(
                    children: [
                      const Icon(IconsaxPlusLinear.user, size: 14, color: Color(0xFF0D9488)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(IconsaxPlusLinear.sms, size: 14, color: Color(0xFF0D9488)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontSize: 11.5, color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(IconsaxPlusLinear.calendar_1, size: 14, color: Color(0xFF0D9488)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '$dateFormatted • $slot',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontSize: 11.5, color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Your request has been successfully recorded in Wix CRM. Our specialist will review your project requirements and email your session invitation shortly.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                height: 1.45,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(dlgCtx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: Text(
                  'Done',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: _buildBody(context, colorScheme, isDark),
      bottomNavigationBar: _service != null ? _buildBottomBar(context, colorScheme, isDark) : null,
    );
  }

  Widget _buildBody(BuildContext context, ColorScheme colorScheme, bool isDark) {
    if (_isLoading) {
      return _buildDetailsShimmer(isDark);
    }

    if (_errorMessage != null || _service == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(IconsaxPlusLinear.danger, size: 48, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(
                _errorMessage ?? 'Service not found',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _fetchDetails,
                icon: const Icon(IconsaxPlusLinear.refresh, size: 16),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final service = _service!;

    return CustomScrollView(
      slivers: [
        // Hero Header Cover
        SliverAppBar(
          expandedHeight: 240,
          pinned: true,
          backgroundColor: isDark ? const Color(0xFF1E252B) : Colors.white,
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: CircleAvatar(
              backgroundColor: Colors.black.withValues(alpha: 0.5),
              child: IconButton(
                icon: const Icon(IconsaxPlusLinear.arrow_left, color: Colors.white, size: 20),
                onPressed: () => context.pop(),
              ),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.5),
                child: IconButton(
                  icon: const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 20),
                  tooltip: 'View Full Cover',
                  onPressed: () {
                    _openImageLightbox(
                      context: context,
                      imagePath: WixMediaHelper.getLocalProductAssetPath(service.id, title: service.title) ??
                          'assets/images/products/${service.id}.png',
                      title: service.title,
                      isNetwork: false,
                    );
                  },
                ),
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onTap: () {
                    _openImageLightbox(
                      context: context,
                      imagePath: WixMediaHelper.getLocalProductAssetPath(service.id, title: service.title) ??
                          'assets/images/products/${service.id}.png',
                      title: service.title,
                      isNetwork: false,
                    );
                  },
                  child: Image.asset(
                    WixMediaHelper.getLocalProductAssetPath(service.id, title: service.title) ??
                        'assets/images/products/${service.id}.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, __, ___) => CachedNetworkImage(
                      imageUrl: (service.imageUrl != null && service.imageUrl!.isNotEmpty)
                          ? service.imageUrl!
                          : WixMediaHelper.getRelevantFallback(category: service.category, title: service.title),
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      placeholder: (_, __) => ColoredBox(
                        color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF1F5F9),
                      ),
                      errorWidget: (_, __, ___) => _buildFallbackHeader(isDark, category: service.category, title: service.title),
                    ),
                  ),
                ),
                // Crystal clear subtle gradient: Keeps the website cover vibrant, clear, and visible!
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.35),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.55),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.20, 0.65, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D9488),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            service.category.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(IconsaxPlusLinear.clock, color: Colors.white, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              service.duration,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Service / Product Content
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  service.title,
                  style: GoogleFonts.poppins(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),

                // Subtitle / Description
                Text(
                  service.subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 20),

                // Live Interactive Web Demo Section (Embedded Viewport)
                if (service.previewUrl != null && service.previewUrl!.trim().isNotEmpty) ...[
                  _buildLiveWebDemoSection(service, colorScheme, isDark),
                  const SizedBox(height: 24),
                ],

                // Deliverables & What's Included / Feature Modules
                if (service.modules.isNotEmpty) ...[
                  Text(
                    'Key Platform Capabilities & Modules',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...service.modules.map(
                    (module) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF2C353D)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              module.icon,
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  module.title,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                if (module.description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    module.description,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ] else if (service.features.isNotEmpty) ...[
                  Text(
                    'Key Capabilities & Deliverables',
                    style: GoogleFonts.poppins(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...service.features.map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              IconsaxPlusBold.tick_circle,
                              size: 16,
                              color: Color(0xFF0D9488),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              f,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: colorScheme.onSurface,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Consultation & Demo Slot Selection
                Text(
                  'Select Consultation / Demo Slot',
                  style: GoogleFonts.poppins(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),

                // Time Slots Grid
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _timeSlots.asMap().entries.map((entry) {
                    final index = entry.key;
                    final slot = entry.value;
                    final isSelected = _selectedSlotIndex == index;

                    return InkWell(
                      onTap: () => setState(() => _selectedSlotIndex = index),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF0D9488)
                              : (isDark ? const Color(0xFF1E252B) : const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF0D9488)
                                : colorScheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          slot,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? Colors.white : colorScheme.onSurface,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Enterprise Callout
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D9488).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        IconsaxPlusBold.info_circle,
                        color: Color(0xFF0D9488),
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Our enterprise solutions & AI platforms include custom SLA, dedicated engineers, and full cloud architecture onboarding.',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackHeader(bool isDark, {String? category, String? title}) {
    final fallbackUrl = WixMediaHelper.getRelevantFallback(category: category, title: title);
    return CachedNetworkImage(
      imageUrl: fallbackUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => ColoredBox(
        color: isDark ? const Color(0xFF1E252B) : const Color(0xFF0D9488).withValues(alpha: 0.15),
      ),
      errorWidget: (_, __, ___) => ColoredBox(
        color: isDark ? const Color(0xFF1E252B) : const Color(0xFF0D9488).withValues(alpha: 0.15),
        child: const Center(
          child: Icon(IconsaxPlusBold.briefcase, size: 50, color: Color(0xFF0D9488)),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, ColorScheme colorScheme, bool isDark) {
    final service = _service!;
    final isProduct = service.title.startsWith('Up') ||
        service.title.toLowerCase().contains('ai') ||
        service.title.toLowerCase().contains('agent') ||
        service.title.toLowerCase().contains('solution');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2228) : Colors.white,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 125),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Solution Model',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    service.formattedPrice,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0D9488),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _showBookingDialog(context, isDemo: isProduct),
                icon: Icon(isProduct ? IconsaxPlusBold.eye : IconsaxPlusBold.calendar_1, size: 16),
                label: Text(
                  isProduct ? 'Request Live Demo' : 'Book Consultation',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveWebDemoSection(
    ServiceModel service,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final rawUrl = service.previewUrl!.trim();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Browser Window Top Chrome Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
            child: Row(
              children: [
                // Window control dots
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFF59E0B), shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle)),
                  ],
                ),
                const SizedBox(width: 8),

                // Mode Switcher: Live vs Snapshot
                if (_isWebViewSupported && _webViewController != null)
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildModeTab(
                          label: 'Live',
                          icon: Icons.flash_on_rounded,
                          isSelected: _previewMode == 0,
                          onTap: () => setState(() => _previewMode = 0),
                          isDark: isDark,
                        ),
                        _buildModeTab(
                          label: 'Snapshot',
                          icon: Icons.photo_library_outlined,
                          isSelected: _previewMode == 1,
                          onTap: () => setState(() => _previewMode = 1),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),

                const Spacer(),

                // Action Controls: Desktop/Mobile View, Reload, Fullscreen, Open in external browser
                if (_isWebViewSupported && _webViewController != null && _previewMode == 0) ...[
                  InkWell(
                    onTap: _toggleDesktopMode,
                    borderRadius: BorderRadius.circular(6),
                    child: Tooltip(
                      message: _isDesktopMode ? 'Switch to Mobile View' : 'Switch to Desktop View',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                        child: Icon(
                          _isDesktopMode ? Icons.desktop_windows_rounded : Icons.phone_android_rounded,
                          size: 16,
                          color: _isDesktopMode ? const Color(0xFF0D9488) : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => _webViewController?.reload(),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      child: Icon(
                        IconsaxPlusLinear.refresh,
                        size: 16,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
                InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FullScreenWebViewScreen(
                          url: rawUrl,
                          title: service.title,
                          serviceId: service.id,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                    child: Icon(
                      IconsaxPlusLinear.maximize_4,
                      size: 16,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => _launchPreviewUrl(rawUrl),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                    child: Icon(
                      IconsaxPlusLinear.export_1,
                      size: 16,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. Loading progress line
          if (_isWebViewLoading && _previewMode == 0 && _isWebViewSupported)
            LinearProgressIndicator(
              value: _webViewProgress > 0 ? (_webViewProgress / 100.0) : null,
              backgroundColor: Colors.transparent,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0D9488)),
              minHeight: 2.5,
            ),

          // 3. Embedded Viewport (460px height)
          SizedBox(
            height: 460,
            width: double.infinity,
            child: (_previewMode == 0 && _webViewController != null && _isWebViewSupported)
                ? Stack(
                    children: [
                      // Underneath high-res screenshot base layer (Instant 0ms display!)
                      Positioned.fill(
                        child: Image.asset(
                          'assets/images/products/${service.id}.png',
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                            child: const Center(
                              child: Icon(IconsaxPlusBold.global, size: 40, color: Color(0xFF0D9488)),
                            ),
                          ),
                        ),
                      ),
                      // Top interactive live WebView
                      Positioned.fill(
                        child: WebViewWidget(
                          controller: _webViewController!,
                          gestureRecognizers: {
                            Factory<OneSequenceGestureRecognizer>(
                              () => EagerGestureRecognizer(),
                            ),
                          },
                        ),
                      ),
                      // Luminous Shimmer Wave Beam when WebView is loading or reconnecting
                      if (_isWebViewLoading)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: AnimatedBuilder(
                              animation: _shimmerController,
                              builder: (context, _) {
                                final shimmerValue = _shimmerController.value;
                                return Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment(-2.5 + shimmerValue * 4.5, -0.3),
                                      end: Alignment(-0.5 + shimmerValue * 4.5, 0.3),
                                      colors: [
                                        Colors.transparent,
                                        (isDark ? const Color(0xFF0D9488) : Colors.white).withValues(alpha: 0.12),
                                        Colors.white.withValues(alpha: isDark ? 0.30 : 0.45),
                                        (isDark ? const Color(0xFF0D9488) : Colors.white).withValues(alpha: 0.12),
                                        Colors.transparent,
                                      ],
                                      stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      // Floating sync indicator
                      if (_isWebViewLoading)
                        Positioned(
                          bottom: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFF0D9488).withValues(alpha: 0.5),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 11,
                                  height: 11,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2DD4BF)),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'Syncing live demo...',
                                  style: GoogleFonts.inter(
                                    fontSize: 10.5,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  )
                : _buildInteractiveSnapshotView(service, rawUrl, isDark),
          ),

          // 4. Quick Bottom Helper Strip (Overflow resilient)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: isDark ? const Color(0xFF0F172A).withValues(alpha: 0.6) : const Color(0xFFF8FAFC),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        (_previewMode == 0 && _isWebViewSupported)
                            ? Icons.touch_app_rounded
                            : Icons.swipe_vertical_rounded,
                        size: 15,
                        color: const Color(0xFF0D9488),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          (_previewMode == 0 && _isWebViewSupported)
                              ? 'Interact directly with the live web app above'
                              : 'Scroll vertically to explore live website UI',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FullScreenWebViewScreen(
                          url: rawUrl,
                          title: service.title,
                          serviceId: service.id,
                        ),
                      ),
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Full Screen',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0D9488),
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        IconsaxPlusLinear.arrow_right_3,
                        size: 11,
                        color: Color(0xFF0D9488),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTab({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF0D9488)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 11,
              color: isSelected
                  ? Colors.white
                  : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveSnapshotView(
    ServiceModel service,
    String rawUrl,
    bool isDark,
  ) {
    return Stack(
      children: [
        // Vertically scrollable full webpage screenshot with pinch & zoom
        Positioned.fill(
          child: Scrollbar(
            controller: _snapshotScrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _snapshotScrollController,
              physics: const BouncingScrollPhysics(),
              child: GestureDetector(
                onTap: () {
                  _openImageLightbox(
                    context: context,
                    imagePath: 'assets/images/products/${service.id}.png',
                    title: '${service.title} Preview',
                    isNetwork: false,
                  );
                },
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  clipBehavior: Clip.hardEdge,
                  child: Image.asset(
                    'assets/images/products/${service.id}.png',
                    width: double.infinity,
                    fit: BoxFit.fitWidth,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, __, ___) => SizedBox(
                      height: 380,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(IconsaxPlusBold.global, size: 48, color: Color(0xFF0D9488)),
                            const SizedBox(height: 12),
                            Text(
                              'Website Preview Ready',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tap below to launch live site',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Floating hint: Pinch or tap to inspect
        Positioned(
          top: 10,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.zoom_in_rounded, size: 14, color: Color(0xFF2DD4BF)),
                const SizedBox(width: 5),
                Text(
                  'Pinch or Tap to inspect',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Quick action: Open Live Web floating button
        Positioned(
          bottom: 12,
          right: 12,
          child: ElevatedButton.icon(
            onPressed: () => _launchPreviewUrl(rawUrl),
            icon: const Icon(IconsaxPlusLinear.export_1, size: 14),
            label: const Text('Open Live Web'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D9488),
              foregroundColor: Colors.white,
              elevation: 4,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              textStyle: GoogleFonts.poppins(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ],
    );
  }

  // 60fps Smooth Details Page Shimmer Loader
  Widget _buildDetailsShimmer(bool isDark) {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, _) {
        final shimmerValue = _shimmerController.value;
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero cover shimmer
              _shimmerBox(
                shimmerValue: shimmerValue,
                width: double.infinity,
                height: 240,
                borderRadius: 0,
                isDark: isDark,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title skeleton
                    _shimmerBox(
                      shimmerValue: shimmerValue,
                      width: double.infinity,
                      height: 24,
                      borderRadius: 6,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _shimmerBox(
                      shimmerValue: shimmerValue,
                      width: 220,
                      height: 20,
                      borderRadius: 6,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 14),

                    // Subtitle lines
                    _shimmerBox(
                      shimmerValue: shimmerValue,
                      width: double.infinity,
                      height: 12,
                      borderRadius: 4,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 6),
                    _shimmerBox(
                      shimmerValue: shimmerValue,
                      width: double.infinity,
                      height: 12,
                      borderRadius: 4,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 6),
                    _shimmerBox(
                      shimmerValue: shimmerValue,
                      width: 180,
                      height: 12,
                      borderRadius: 4,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 24),

                    // Preview section skeleton
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Browser bar skeleton
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                Row(
                                  children: [
                                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle)),
                                    const SizedBox(width: 4),
                                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFF59E0B), shape: BoxShape.circle)),
                                    const SizedBox(width: 4),
                                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle)),
                                  ],
                                ),
                                const SizedBox(width: 10),
                                _shimmerBox(
                                  shimmerValue: shimmerValue,
                                  width: 76,
                                  height: 18,
                                  borderRadius: 6,
                                  isDark: isDark,
                                ),
                                const Spacer(),
                                _shimmerBox(
                                  shimmerValue: shimmerValue,
                                  width: 105,
                                  height: 22,
                                  borderRadius: 8,
                                  isDark: isDark,
                                ),
                              ],
                            ),
                          ),
                          // Viewport skeleton
                          _shimmerBox(
                            shimmerValue: shimmerValue,
                            width: double.infinity,
                            height: 380,
                            borderRadius: 0,
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Modules skeleton
                    _shimmerBox(
                      shimmerValue: shimmerValue,
                      width: 160,
                      height: 18,
                      borderRadius: 6,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(
                      2,
                      (_) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _shimmerBox(
                          shimmerValue: shimmerValue,
                          width: double.infinity,
                          height: 72,
                          borderRadius: 12,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _shimmerBox({
    required double shimmerValue,
    required double width,
    required double height,
    double borderRadius = 6,
    required bool isDark,
  }) {
    final baseColor = isDark ? const Color(0xFF242C35) : const Color(0xFFE2E8F0);
    final highlightColor = isDark ? const Color(0xFF333D48) : const Color(0xFFF8FAFC);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment(-1.5 + shimmerValue * 3, 0),
          end: Alignment(-0.5 + shimmerValue * 3, 0),
          colors: [baseColor, highlightColor, baseColor],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}

/// Fullscreen Interactive WebView & Snapshot Screen
class FullScreenWebViewScreen extends StatefulWidget {
  final String url;
  final String title;
  final String? serviceId;

  const FullScreenWebViewScreen({
    super.key,
    required this.url,
    required this.title,
    this.serviceId,
  });

  @override
  State<FullScreenWebViewScreen> createState() => _FullScreenWebViewScreenState();
}

class _FullScreenWebViewScreenState extends State<FullScreenWebViewScreen> {
  WebViewController? _controller;
  int _progress = 0;
  bool _isLoading = true;
  bool _isSupported = true;
  int _screenMode = 0; // 0 = Live (if supported), 1 = Snapshot
  bool _isDesktopMode = true; // Default to full desktop website layout

  @override
  void initState() {
    super.initState();
    final targetUrl = widget.url.startsWith('http://') || widget.url.startsWith('https://')
        ? widget.url
        : 'https://${widget.url}';

    const desktopUA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36';

    try {
      final controller = WebViewController();
      controller.setJavaScriptMode(JavaScriptMode.unrestricted);

      if (_isDesktopMode) {
        controller.setUserAgent(desktopUA);
      }

      controller.setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageStarted: (_) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
            if (_isDesktopMode) {
              controller.runJavaScript('''
                var meta = document.querySelector('meta[name="viewport"]');
                if (!meta) {
                  meta = document.createElement('meta');
                  meta.name = 'viewport';
                  document.getElementsByTagName('head')[0].appendChild(meta);
                }
                meta.setAttribute('content', 'width=1180, initial-scale=0.35, user-scalable=yes');
              ''');
            }
          },
          onWebResourceError: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
        ),
      );
      controller.loadRequest(Uri.parse(targetUrl));

      _controller = controller;
      _isSupported = true;
      _screenMode = 0;

      Future.delayed(const Duration(seconds: 4), () {
        if (mounted && _isLoading) {
          setState(() => _isLoading = false);
        }
      });
    } catch (_) {
      _isSupported = false;
      _screenMode = 1;
    }
  }

  void _toggleDesktopMode() {
    setState(() {
      _isDesktopMode = !_isDesktopMode;
    });

    if (_controller == null) return;
    final targetUrl = widget.url.startsWith('http://') || widget.url.startsWith('https://')
        ? widget.url
        : 'https://${widget.url}';

    const desktopUA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36';

    try {
      if (_isDesktopMode) {
        _controller!.setUserAgent(desktopUA);
      } else {
        _controller!.setUserAgent(null);
      }
      _controller!.loadRequest(Uri.parse(targetUrl));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final targetUrl = widget.url.startsWith('http://') || widget.url.startsWith('https://')
        ? widget.url
        : 'https://${widget.url}';

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 1,
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        actions: [
          if (_isSupported && _controller != null) ...[
            if (_screenMode == 0)
              IconButton(
                tooltip: _isDesktopMode ? 'Switch to Mobile View' : 'Switch to Desktop View',
                icon: Icon(
                  _isDesktopMode ? Icons.desktop_windows_rounded : Icons.phone_android_rounded,
                  size: 20,
                  color: _isDesktopMode ? const Color(0xFF0D9488) : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                ),
                onPressed: _toggleDesktopMode,
              ),
            IconButton(
              tooltip: _screenMode == 0 ? 'Switch to Snapshot' : 'Switch to Live Web',
              icon: Icon(
                _screenMode == 0 ? Icons.photo_library_outlined : Icons.flash_on_rounded,
                size: 20,
                color: const Color(0xFF0D9488),
              ),
              onPressed: () {
                setState(() {
                  _screenMode = _screenMode == 0 ? 1 : 0;
                });
              },
            ),
            if (_screenMode == 0)
              IconButton(
                tooltip: 'Reload',
                icon: const Icon(IconsaxPlusLinear.refresh, size: 20),
                onPressed: () => _controller?.reload(),
              ),
          ],
          IconButton(
            tooltip: 'Open in Browser',
            icon: const Icon(IconsaxPlusLinear.export_1, size: 20),
            onPressed: () => launchUrl(Uri.parse(targetUrl), mode: LaunchMode.externalApplication),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isLoading && _screenMode == 0 && _isSupported)
            LinearProgressIndicator(
              value: _progress > 0 ? (_progress / 100.0) : null,
              color: const Color(0xFF0D9488),
              minHeight: 2.5,
            ),
          Expanded(
            child: (_screenMode == 0 && _controller != null && _isSupported)
                ? Stack(
                    children: [
                      if (widget.serviceId != null)
                        Positioned.fill(
                          child: Image.asset(
                            'assets/images/products/${widget.serviceId}.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        ),
                      Positioned.fill(
                        child: WebViewWidget(controller: _controller!),
                      ),
                    ],
                  )
                : InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 3.5,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: widget.serviceId != null
                          ? Image.asset(
                              'assets/images/products/${widget.serviceId}.png',
                              width: double.infinity,
                              fit: BoxFit.fitWidth,
                              alignment: Alignment.topCenter,
                              errorBuilder: (_, __, ___) => _buildFullscreenEmpty(targetUrl),
                            )
                          : _buildFullscreenEmpty(targetUrl),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullscreenEmpty(String targetUrl) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(IconsaxPlusBold.global, size: 54, color: Color(0xFF0D9488)),
            const SizedBox(height: 16),
            Text(
              'Interactive Web Demo',
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => launchUrl(Uri.parse(targetUrl), mode: LaunchMode.externalApplication),
              icon: const Icon(IconsaxPlusLinear.export_1),
              label: const Text('Open Live Website in Browser'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive Consultation & Demo Request Bottom Sheet Form
/// User inputs their Name, Email, Phone, Description / Requirements, and preferred slot.
/// Directly synchronizes with UpSkill Consultancy Wix CRM & CMS backend.
class _ConsultationFormBottomSheet extends StatefulWidget {
  final ServiceModel service;
  final bool isDemo;
  final DateTime selectedDate;
  final String selectedSlot;
  final List<String> availableSlots;
  final String initialName;
  final String initialEmail;
  final String initialPhone;
  final void Function(DateTime newDate, String newSlot) onSlotChanged;
  final Future<bool> Function({
    required String name,
    required String email,
    required String phone,
    required String description,
    required DateTime date,
    required String slot,
  }) onSubmit;

  const _ConsultationFormBottomSheet({
    required this.service,
    required this.isDemo,
    required this.selectedDate,
    required this.selectedSlot,
    required this.availableSlots,
    required this.initialName,
    required this.initialEmail,
    required this.initialPhone,
    required this.onSlotChanged,
    required this.onSubmit,
  });

  @override
  State<_ConsultationFormBottomSheet> createState() => _ConsultationFormBottomSheetState();
}

class _ConsultationFormBottomSheetState extends State<_ConsultationFormBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _descController;

  late DateTime _currentDate;
  late String _currentSlot;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _emailController = TextEditingController(text: widget.initialEmail);
    _phoneController = TextEditingController(text: widget.initialPhone);
    _descController = TextEditingController();
    _currentDate = widget.selectedDate;
    _currentSlot = widget.selectedSlot;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _currentDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: const Color(0xFF0D9488),
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _currentDate = picked;
      });
      widget.onSlotChanged(_currentDate, _currentSlot);
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final success = await widget.onSubmit(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      description: _descController.text.trim(),
      date: _currentDate,
      slot: _currentSlot,
    );

    if (!success && mounted) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Could not submit your request. Please check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dateFormatted =
        '${_currentDate.day.toString().padLeft(2, '0')}/${_currentDate.month.toString().padLeft(2, '0')}/${_currentDate.year}';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag Handle
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Header Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          widget.isDemo ? IconsaxPlusBold.eye : IconsaxPlusBold.calendar_tick,
                          color: const Color(0xFF0D9488),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.isDemo ? 'Request Live Product Demo' : 'Book Free Consultation',
                              style: GoogleFonts.poppins(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Direct submission to Wix website CRM',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(context),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Target Service Badge
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF0D9488).withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          IconsaxPlusLinear.category,
                          size: 15,
                          color: Color(0xFF0D9488),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.service.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Error message banner if any
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade900.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade700),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, size: 16, color: Colors.red.shade700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: GoogleFonts.inter(fontSize: 11.5, color: Colors.red.shade700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Field 1: Full Name
                  Text(
                    'Full Name *',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    style: GoogleFonts.inter(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'e.g. Michael Chen',
                      hintStyle: GoogleFonts.inter(fontSize: 13, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
                      prefixIcon: const Icon(IconsaxPlusLinear.user, size: 19, color: Color(0xFF0D9488)),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter your full name';
                      }
                      if (val.trim().length < 2) {
                        return 'Name must be at least 2 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Field 2: Email Address
                  Text(
                    'Email Address *',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: GoogleFonts.inter(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'e.g. name@company.com',
                      hintStyle: GoogleFonts.inter(fontSize: 13, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
                      prefixIcon: const Icon(IconsaxPlusLinear.sms, size: 19, color: Color(0xFF0D9488)),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter your email address';
                      }
                      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                      if (!emailRegex.hasMatch(val.trim())) {
                        return 'Please enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Field 3: Phone Number (Optional)
                  Text(
                    'Phone Number (Optional)',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: GoogleFonts.inter(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'e.g. +1 (555) 234-5678',
                      hintStyle: GoogleFonts.inter(fontSize: 13, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
                      prefixIcon: const Icon(IconsaxPlusLinear.call, size: 19, color: Color(0xFF0D9488)),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Field 4: Preferred Date & Time Slot
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Preferred Date & Time *',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      InkWell(
                        onTap: () => _pickDate(context),
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Row(
                            children: [
                              const Icon(IconsaxPlusLinear.calendar_edit, size: 14, color: Color(0xFF0D9488)),
                              const SizedBox(width: 4),
                              Text(
                                dateFormatted,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0D9488),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Time Slots Horizontal Chips
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.availableSlots.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final slot = widget.availableSlots[idx];
                        final isSelected = _currentSlot == slot;
                        return InkWell(
                          onTap: () {
                            setState(() => _currentSlot = slot);
                            widget.onSlotChanged(_currentDate, slot);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF0D9488)
                                  : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF0D9488)
                                    : (isDark ? Colors.white12 : Colors.black12),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isSelected) ...[
                                  const Icon(Icons.check, size: 13, color: Colors.white),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  slot,
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected ? Colors.white : colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Field 5: Project Description & Requirements (Multiline)
                  Text(
                    widget.isDemo ? 'Live Demo Requirements *' : 'Project Requirements / Inquiries *',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _descController,
                    minLines: 3,
                    maxLines: 5,
                    style: GoogleFonts.inter(fontSize: 13.5, height: 1.4),
                    decoration: InputDecoration(
                      hintText: widget.isDemo
                          ? 'Please describe which workflows, integrations, or specific modules you want to see demonstrated...'
                          : 'Describe your current system challenges, goals, team size, or what you would like to consult on...',
                      hintStyle: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                      ),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(bottom: 45),
                        child: Icon(IconsaxPlusLinear.document_text, size: 19, color: Color(0xFF0D9488)),
                      ),
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please provide a brief description of your requirements';
                      }
                      if (val.trim().length < 8) {
                        return 'Please provide a little more detail (at least 8 characters)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 1,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.2,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  widget.isDemo ? IconsaxPlusBold.eye : IconsaxPlusBold.send_2,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  widget.isDemo ? 'Send Live Demo Request' : 'Submit Consultation Request',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Security & Direct Sync Note
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          size: 14,
                          color: Color(0xFF0D9488),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Delivered directly into UpSkill Consultancy Wix CRM & CMS',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

