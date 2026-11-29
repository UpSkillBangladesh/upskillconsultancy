import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';

/// Arguments passed to the Wix Hosted Checkout page
class WixCheckoutArgs {
  final String checkoutUrl;
  final String title;
  final String? planName;
  final String? planPrice;
  final String? planId;
  final String? courseId;
  final String? courseTitle;

  const WixCheckoutArgs({
    required this.checkoutUrl,
    this.title = 'Wix Secure Checkout',
    this.planName,
    this.planPrice,
    this.planId,
    this.courseId,
    this.courseTitle,
  });
}

/// In-App Secure Wix Checkout Screen
///
/// Embeds the official Wix Hosted Checkout / Plans Checkout inside an isolated
/// WebKit/Chromium WebView. Users can complete transactions securely via:
/// - Credit / Debit Cards (Visa, MasterCard, Amex)
/// - PayPal
///
/// Intercepts completion URLs (e.g. thank-you, success, payment-success)
/// or DOM order confirmation messages to notify caller and return `true`.
class WixCheckoutWebviewPage extends StatefulWidget {
  final WixCheckoutArgs args;

  const WixCheckoutWebviewPage({
    super.key,
    required this.args,
  });

  @override
  State<WixCheckoutWebviewPage> createState() => _WixCheckoutWebviewPageState();
}

class _WixCheckoutWebviewPageState extends State<WixCheckoutWebviewPage> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasCompleted = false;
  Timer? _safetyTimeoutTimer;

  @override
  void initState() {
    super.initState();
    _initWebViewController();

    // Safety timeout: ensure loading screen NEVER blocks the user for more than 3.5 seconds
    _safetyTimeoutTimer = Timer(const Duration(milliseconds: 3500), () {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    });
  }

  @override
  void dispose() {
    _safetyTimeoutTimer?.cancel();
    super.dispose();
  }

  void _initWebViewController() {
    final uri = Uri.tryParse(widget.args.checkoutUrl);
    if (uri == null) {
      setState(() {
        _errorMessage = 'Invalid checkout URL provided.';
        _isLoading = false;
      });
      return;
    }

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
      )
      ..addJavaScriptChannel(
        'WixPaymentChannel',
        onMessageReceived: (JavaScriptMessage message) {
          if (message.message == 'SUCCESS') {
            _onPaymentSuccess();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) {
              setState(() {
                _progress = progress;
                // Once 75% loaded, dismiss initial blocker so user can see Wix rendering
                if (progress >= 75 && _isLoading) {
                  _isLoading = false;
                }
              });
            }
          },
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _errorMessage = null;
              });
            }
            _checkIfSuccessUrl(url);
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
            _checkIfSuccessUrl(url);
            _injectCleanerAndAutoCheckout(url);
          },
          onWebResourceError: (WebResourceError error) {
            // Only flag main frame failures to avoid breaking on tracking pixel errors
            if (error.isForMainFrame ?? false) {
              if (mounted) {
                setState(() {
                  _errorMessage = error.description;
                  _isLoading = false;
                });
              }
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            if (_checkIfSuccessUrl(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(uri);
  }

  Future<void> _injectCleanerAndAutoCheckout(String url) async {
    // 1. Inject CSS cleaner to remove website headers, footers, and redundant banners
    try {
      await _controller.runJavaScript('''
        (function() {
          const styleId = 'uc-checkout-theme-cleaner';
          if (!document.getElementById(styleId)) {
            const style = document.createElement('style');
            style.id = styleId;
            style.innerHTML = `
              header, #SITE_HEADER, [data-hook="header"], .site-header,
              footer, #SITE_FOOTER, [data-hook="footer"], .site-footer,
              [data-mesh-id*="header"], [data-mesh-id*="footer"],
              section[id*="header"], section[id*="banner"],
              #WIX_ADS, [data-hook="wix-ads"] {
                display: none !important;
              }
              body {
                padding-top: 10px !important;
              }
            `;
            document.head.appendChild(style);
          }
        })();
      ''');
    } catch (_) {}

    // 2. Set up order completion detection
    try {
      await _controller.runJavaScript('''
        (function() {
          function checkOrderSuccess() {
            const bodyText = (document.body ? document.body.innerText : '').toLowerCase();
            if (bodyText.includes('thank you for your purchase') || 
                bodyText.includes('payment successful') || 
                bodyText.includes('order confirmed') ||
                bodyText.includes('your order is confirmed')) {
              if (window.WixPaymentChannel) {
                window.WixPaymentChannel.postMessage('SUCCESS');
              }
            }
          }
          setInterval(checkOrderSuccess, 2000);
        })();
      ''');
    } catch (_) {}

    // 3. Auto-locate the plan, scroll it into view, and trigger Buy Now if available
    final targetPlanName = (widget.args.planName ?? '').toLowerCase().replaceAll('"', '').trim();
    if (targetPlanName.isNotEmpty) {
      try {
        await _controller.runJavaScript('''
          (function() {
            const target = "$targetPlanName".replace(/[^a-z0-9]/g, '');
            if (!target) return;

            function findAndFocusPlan() {
              const elements = document.querySelectorAll('h1, h2, h3, h4, h5, h6, span, p, div');
              for (const el of elements) {
                const text = (el.innerText || el.textContent || '').toLowerCase().replace(/[^a-z0-9]/g, '');
                if (text === target) {
                  el.scrollIntoView({ behavior: 'smooth', block: 'center' });

                  let container = el.parentElement;
                  for (let depth = 0; depth < 10 && container; depth++) {
                    const buttons = container.querySelectorAll('button, a, [role="button"]');
                    for (const btn of buttons) {
                      const btnText = (btn.innerText || btn.textContent || '').toLowerCase();
                      if (btnText.includes('buy now') || btnText.includes('select')) {
                        setTimeout(() => {
                          try { btn.click(); } catch(e){}
                        }, 500);
                        return true;
                      }
                    }
                    container = container.parentElement;
                  }
                  return true;
                }
              }
              return false;
            }

            if (!findAndFocusPlan()) {
              setTimeout(findAndFocusPlan, 1000);
            }
          })();
        ''');
      } catch (_) {}
    }
  }

  void _onPaymentSuccess() {
    if (_hasCompleted) return;
    _hasCompleted = true;
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  bool _checkIfSuccessUrl(String url) {
    if (_hasCompleted) return true;

    final lower = url.toLowerCase();
    // Wix default success patterns for pricing plans, checkout, and custom return URLs
    final isSuccess = lower.contains('payment-success') ||
        lower.contains('thank-you') ||
        lower.contains('thank_you') ||
        lower.contains('thankyou') ||
        lower.contains('order-received') ||
        lower.contains('membership-success') ||
        lower.contains('account/my-subscriptions') ||
        lower.contains('account/challenges');

    if (isSuccess) {
      _onPaymentSuccess();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final canGoBack = await _controller.canGoBack();
        if (canGoBack) {
          await _controller.goBack();
        } else {
          if (context.mounted) {
            Navigator.of(context).pop(false);
          }
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          foregroundColor: isDark ? Colors.white : Colors.black87,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Close Checkout',
            onPressed: () => Navigator.of(context).pop(false),
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  IconsaxPlusBold.lock,
                  size: 14,
                  color: Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.args.title,
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Text(
                          'upskillconsultancy.com',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: const Color(0xFF10B981),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 11,
                          color: Color(0xFF10B981),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(IconsaxPlusLinear.export_1, size: 20),
              tooltip: 'Open in Browser',
              onPressed: _launchInExternalBrowser,
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 20),
              tooltip: 'Reload Page',
              onPressed: () {
                setState(() => _isLoading = true);
                _controller.reload();
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: _isLoading
                ? LinearProgressIndicator(
                    value: _progress > 0 ? _progress / 100 : null,
                    minHeight: 2.5,
                    backgroundColor: Colors.transparent,
                    valueColor: const AlwaysStoppedAnimation<Color>(UCColors.primary),
                  )
                : const SizedBox(height: 2),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              if (_errorMessage == null)
                WebViewWidget(controller: _controller)
              else
                _buildErrorState(context, isDark),

              // Initial Loading Overlay (ONLY while page is actively loading)
              if (_isLoading && _errorMessage == null)
                Positioned.fill(
                  child: ColoredBox(
                    color: isDark ? const Color(0xFF0F172A) : Colors.white,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 38,
                            height: 38,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: UCColors.primary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Connecting to Secure Payment...',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              widget.args.planName != null
                                  ? 'Loading Wix Checkout for ${widget.args.planName} (${widget.args.planPrice ?? ''})...'
                                  : 'Preparing 256-bit SSL encrypted checkout...',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextButton.icon(
                            onPressed: () {
                              if (mounted) {
                                setState(() => _isLoading = false);
                              }
                            },
                            icon: const Icon(Icons.visibility_rounded, size: 16, color: UCColors.primary),
                            label: Text(
                              'Show Page Now',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: UCColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Bottom Security Bar with Confirmation Action
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    border: Border(
                      top: BorderSide(
                        color: isDark ? Colors.white12 : Colors.grey.shade200,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            IconsaxPlusBold.shield_security,
                            size: 14,
                            color: Color(0xFF10B981),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Wix Payments • 256-Bit SSL',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _showConfirmPaymentDialog(context),
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 14, color: Color(0xFF10B981)),
                        label: Text(
                          'Payment Done?',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showConfirmPaymentDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 24),
            const SizedBox(width: 8),
            Text(
              'Payment Completed?',
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Text(
          'Did you complete your tuition payment on the Wix checkout screen?',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not Yet'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.of(ctx).pop(true);
              _onPaymentSuccess();
            },
            child: const Text('Yes, Confirm'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Could not load checkout',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Please check your internet connection and try again.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _errorMessage = null;
                      _isLoading = true;
                    });
                    _controller.reload();
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Try Again'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: UCColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _launchInExternalBrowser,
                  icon: const Icon(IconsaxPlusLinear.export_1, size: 16),
                  label: const Text('Open in Browser'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchInExternalBrowser() async {
    final uri = Uri.tryParse(widget.args.checkoutUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

