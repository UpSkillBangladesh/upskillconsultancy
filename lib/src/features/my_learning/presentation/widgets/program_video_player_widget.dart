import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';

/// Clean, Modern Video Player Widget with:
/// - Thumbnail poster preview before playback
/// - Smooth pulsing loading animation while buffering
/// - Clean overlay controls (Play/Pause, 10s skip/rewind, speed, volume)
/// - One-tap Fullscreen mode with landscape rotation and immersive controls
class ProgramVideoPlayerWidget extends StatefulWidget {
  final String videoUrl;
  final String title;
  final String durationText;
  final String? thumbnailUrl;
  final bool showFooter;
  final VoidCallback? onVideoCompleted;

  const ProgramVideoPlayerWidget({
    super.key,
    required this.videoUrl,
    required this.title,
    this.durationText = '',
    this.thumbnailUrl,
    this.showFooter = false,
    this.onVideoCompleted,
  });

  @override
  State<ProgramVideoPlayerWidget> createState() => _ProgramVideoPlayerWidgetState();
}

class _ProgramVideoPlayerWidgetState extends State<ProgramVideoPlayerWidget>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _isLoading = false;
  bool _hasError = false;
  bool _hasStartedPlaying = false;
  bool _showControls = true;
  Timer? _controlsTimer;
  double _playbackSpeed = 1;
  bool _isMuted = false;

  late AnimationController _loadingAnimController;

  @override
  void initState() {
    super.initState();
    _loadingAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant ProgramVideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposePlayer();
      setState(() {
        _hasStartedPlaying = false;
        _isInitialized = false;
        _hasError = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _startPlayback() async {
    if (widget.videoUrl.trim().isEmpty) return;

    setState(() {
      _hasStartedPlaying = true;
      _isLoading = true;
      _hasError = false;
    });

    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl.trim()),
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );

      _controller = controller;

      await controller.initialize();
      controller.addListener(_videoListener);
      await controller.setPlaybackSpeed(_playbackSpeed);

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _isLoading = false;
          _hasError = false;
        });
        await controller.play();
        _startControlsHideTimer();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
          _isInitialized = false;
        });
      }
    }
  }

  void _videoListener() {
    if (!mounted || _controller == null) return;
    final pos = _controller!.value.position;
    final dur = _controller!.value.duration;

    if (dur > Duration.zero && pos >= dur) {
      widget.onVideoCompleted?.call();
    }
    setState(() {});
  }

  void _togglePlayPause() {
    if (_controller == null || !_isInitialized) return;
    if (_controller!.value.isPlaying) {
      _controller!.pause();
      _showControlsTemporarily();
    } else {
      _controller!.play();
      _startControlsHideTimer();
    }
  }

  void _seekRelative(int seconds) {
    if (_controller == null || !_isInitialized) return;
    final current = _controller!.value.position;
    final target = current + Duration(seconds: seconds);
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > _controller!.value.duration ? _controller!.value.duration : target);
    _controller!.seekTo(clamped);
    _showControlsTemporarily();
  }

  void _toggleMute() {
    if (_controller == null || !_isInitialized) return;
    setState(() {
      _isMuted = !_isMuted;
      _controller!.setVolume(_isMuted ? 0.0 : 1.0);
    });
    _showControlsTemporarily();
  }

  void _changeSpeed(double speed) {
    if (_controller == null || !_isInitialized) return;
    setState(() {
      _playbackSpeed = speed;
      _controller!.setPlaybackSpeed(speed);
    });
    _showControlsTemporarily();
  }

  void _showControlsTemporarily() {
    setState(() => _showControls = true);
    _startControlsHideTimer();
  }

  void _startControlsHideTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && (_controller?.value.isPlaying ?? false)) {
        setState(() => _showControls = false);
      }
    });
  }

  Future<void> _openFullscreen() async {
    if (_controller == null || !_isInitialized) return;

    _controlsTimer?.cancel();

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => FullscreenVideoScreen(
          controller: _controller!,
          title: widget.title,
          durationText: widget.durationText,
          formatDuration: _formatDuration,
        ),
      ),
    );

    if (mounted) {
      setState(() => _showControls = true);
      _startControlsHideTimer();
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  void _disposePlayer() {
    _controlsTimer?.cancel();
    _controller?.removeListener(_videoListener);
    _controller?.dispose();
    _controller = null;
  }

  @override
  void dispose() {
    _loadingAnimController.dispose();
    _disposePlayer();
    super.dispose();
  }

  /// Resolves a logical thumbnail: checks YouTube/Vimeo ID or explicit thumbnail,
  /// avoiding un-related generic stock images.
  String? _getLogicalThumbnailUrl() {
    if (widget.thumbnailUrl != null && widget.thumbnailUrl!.trim().isNotEmpty) {
      return widget.thumbnailUrl!.trim();
    }
    // YouTube video thumbnail
    final ytMatch = RegExp(
      r'(?:youtu\.be\/|youtube\.com\/(?:embed\/|v\/|watch\?v=|watch\?.+&v=))([\w-]{11})',
      caseSensitive: false,
    ).firstMatch(widget.videoUrl);
    if (ytMatch != null && ytMatch.group(1) != null) {
      return 'https://img.youtube.com/vi/${ytMatch.group(1)}/hqdefault.jpg';
    }
    // Vimeo video thumbnail
    final vimeoMatch = RegExp(r'vimeo\.com\/(?:video\/)?([0-9]+)').firstMatch(widget.videoUrl);
    if (vimeoMatch != null && vimeoMatch.group(1) != null) {
      return 'https://vumbnail.com/${vimeoMatch.group(1)}.jpg';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final posterUrl = _getLogicalThumbnailUrl();

    return ClipRRect(
      borderRadius: BorderRadius.circular(6), // Sleek, modern, minimal border radius
      child: ColoredBox(
        color: const Color(0xFF0F172A),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          // 1. 16:9 Video Canvas
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Case A: Initial Video Thumbnail Poster
                if (!_hasStartedPlaying)
                  _buildThumbnailPoster(posterUrl)

                // Case B: Video Loading Animation
                else if (_isLoading)
                  _buildAnimatedLoading()

                // Case C: Video Error
                else if (_hasError)
                  _buildErrorPlaceholder()

                // Case D: Live Video Player Canvas
                else if (_isInitialized && _controller != null) ...[
                  GestureDetector(
                    onTap: () {
                      if (_showControls) {
                        setState(() => _showControls = false);
                      } else {
                        _showControlsTemporarily();
                      }
                    },
                    child: VideoPlayer(_controller!),
                  ),
                  if (_controller!.value.isBuffering)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox(
                          width: 34,
                          height: 34,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(UCColors.primary),
                          ),
                        ),
                      ),
                    ),
                ]
                else
                  _buildThumbnailPoster(posterUrl),

                // Controls Dim Overlay
                if (_hasStartedPlaying && _isInitialized && _showControls)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.45),
                    ),
                  ),

                // Center Big Play/Pause & 10s Rewind / Forward Controls
                if (_hasStartedPlaying && _isInitialized && _showControls)
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // -10s Rewind
                        IconButton(
                          iconSize: 32,
                          color: Colors.white,
                          onPressed: () => _seekRelative(-10),
                          icon: const Icon(Icons.replay_10_rounded),
                          tooltip: 'Rewind 10s',
                        ),
                        const SizedBox(width: 20),

                        // Play / Pause Circle Button
                        GestureDetector(
                          onTap: _togglePlayPause,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: UCColors.primary.withValues(alpha: 0.95),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: UCColors.primary.withValues(alpha: 0.5),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Icon(
                              (_controller?.value.isPlaying ?? false)
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),

                        // +10s Fast Forward
                        IconButton(
                          iconSize: 32,
                          color: Colors.white,
                          onPressed: () => _seekRelative(10),
                          icon: const Icon(Icons.forward_10_rounded),
                          tooltip: 'Forward 10s',
                        ),
                      ],
                    ),
                  ),

                // Top Control Bar: Speed, Mute & FULLSCREEN Button
                if (_hasStartedPlaying && _isInitialized && _showControls)
                  Positioned(
                    top: 8,
                    left: 10,
                    right: 8,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            // Playback Speed
                            PopupMenuButton<double>(
                              tooltip: 'Playback Speed',
                              onSelected: _changeSpeed,
                              color: const Color(0xFF1E293B),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${_playbackSpeed}x',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              itemBuilder: (ctx) => [
                                _speedItem(0.75),
                                _speedItem(1),
                                _speedItem(1.25),
                                _speedItem(1.5),
                                _speedItem(2),
                              ],
                            ),
                            const SizedBox(width: 6),

                            // Mute Volume
                            IconButton(
                              icon: Icon(
                                _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              onPressed: _toggleMute,
                              visualDensity: VisualDensity.compact,
                            ),

                            // FULLSCREEN BUTTON
                            IconButton(
                              icon: const Icon(
                                Icons.fullscreen_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                              tooltip: 'Fullscreen',
                              onPressed: _openFullscreen,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                // Bottom Scrubbing Bar with Fullscreen trigger
                if (_hasStartedPlaying && _isInitialized && _showControls)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Colors.black87],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SliderTheme(
                            data: const SliderThemeData(
                              trackHeight: 3.5,
                              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
                              overlayShape: RoundSliderOverlayShape(overlayRadius: 10),
                              activeTrackColor: UCColors.primary,
                              inactiveTrackColor: Colors.white24,
                              thumbColor: UCColors.primary,
                            ),
                            child: Slider(
                              value: _controller!.value.position.inMilliseconds
                                  .clamp(0, _controller!.value.duration.inMilliseconds)
                                  .toDouble(),
                              min: 0,
                              max: _controller!.value.duration.inMilliseconds.toDouble() > 0
                                  ? _controller!.value.duration.inMilliseconds.toDouble()
                                  : 1,
                              onChanged: (val) {
                                _controller!.seekTo(Duration(milliseconds: val.toInt()));
                                _showControlsTemporarily();
                              },
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_formatDuration(_controller!.value.position)} / ${_formatDuration(_controller!.value.duration)}',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    (_controller?.value.isPlaying ?? false) ? 'Playing' : 'Paused',
                                    style: GoogleFonts.inter(
                                      color: Colors.white70,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: _openFullscreen,
                                    child: const Icon(
                                      Icons.fullscreen_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

            // 2. Video Footer Metadata Bar (Only if requested)
            if (widget.showFooter)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E293B),
                ),
                child: Row(
                  children: [
                    const Icon(IconsaxPlusBold.play_circle, color: UCColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (widget.durationText.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          widget.durationText,
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Initial Video Thumbnail Poster with Centered Video Play Icon (No text overlay)
  Widget _buildThumbnailPoster(String? posterUrl) {
    final hasValidPoster = posterUrl != null && posterUrl.isNotEmpty;

    return GestureDetector(
      onTap: _startPlayback,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image or Logical Tech Canvas
          if (hasValidPoster)
            CachedNetworkImage(
              imageUrl: posterUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => const ColoredBox(color: Color(0xFF0F172A)),
              errorWidget: (_, __, ___) => _buildLogicalPosterFallback(),
            )
          else
            _buildLogicalPosterFallback(),

          // Dark Vignette Overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.25),
                  Colors.black.withValues(alpha: 0.55),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // Center Tap-to-Play Button with Video Icon
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: UCColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: UCColors.primary.withValues(alpha: 0.45),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      IconsaxPlusBold.video_play, // Video icon on thumbnail
                      size: 28,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12, width: 0.6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.play_arrow_rounded, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        'Tap to play',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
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
    );
  }

  /// Logical Poster Fallback when no image is available (Clean color, no text)
  Widget _buildLogicalPosterFallback() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF0F2B48), Color(0xFF0369A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  /// Animated Loading Canvas with Center Video Icon & Glowing Spinner (No text)
  Widget _buildAnimatedLoading() {
    return AnimatedBuilder(
      animation: _loadingAnimController,
      builder: (context, child) {
        final scale = 1.0 + (_loadingAnimController.value * 0.08);

        return ColoredBox(
          color: const Color(0xFF0F172A),
          child: Center(
            child: Transform.scale(
              scale: scale,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const SizedBox(
                    width: 58,
                    height: 58,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(UCColors.primary),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: UCColors.primary.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        IconsaxPlusBold.video_play, // Video icon shown on click!
                        size: 22,
                        color: Colors.white,
                      ),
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

  Widget _buildErrorPlaceholder() {
    return Container(
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.amber, size: 36),
            const SizedBox(height: 8),
            Text(
              'Unable to load video stream',
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _startPlayback,
              icon: const Icon(Icons.refresh, size: 15, color: Colors.white),
              label: Text(
                'Retry Playback',
                style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: UCColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<double> _speedItem(double speed) {
    final isSelected = _playbackSpeed == speed;
    return PopupMenuItem<double>(
      value: speed,
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${speed}x',
            style: GoogleFonts.poppins(
              color: isSelected ? UCColors.primary : Colors.white,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
          if (isSelected) const Icon(Icons.check, size: 16, color: UCColors.primary),
        ],
      ),
    );
  }
}

/// Fullscreen Immersive Video Screen with Auto Landscape Rotation
class FullscreenVideoScreen extends StatefulWidget {
  final VideoPlayerController controller;
  final String title;
  final String durationText;
  final String Function(Duration) formatDuration;

  const FullscreenVideoScreen({
    super.key,
    required this.controller,
    required this.title,
    this.durationText = '',
    required this.formatDuration,
  });

  @override
  State<FullscreenVideoScreen> createState() => _FullscreenVideoScreenState();
}

class _FullscreenVideoScreenState extends State<FullscreenVideoScreen> {
  bool _showControls = true;
  Timer? _controlsTimer;
  double _playbackSpeed = 1;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    // Switch to Landscape & Immersive Mode
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    widget.controller.addListener(_listener);
    _startControlsHideTimer();
  }

  void _listener() {
    if (!mounted) return;
    setState(() {});
  }

  void _startControlsHideTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && widget.controller.value.isPlaying) {
        setState(() => _showControls = false);
      }
    });
  }

  void _showControlsTemporarily() {
    setState(() => _showControls = true);
    _startControlsHideTimer();
  }

  void _togglePlayPause() {
    if (widget.controller.value.isPlaying) {
      widget.controller.pause();
      _showControlsTemporarily();
    } else {
      widget.controller.play();
      _startControlsHideTimer();
    }
  }

  void _seekRelative(int seconds) {
    final current = widget.controller.value.position;
    final target = current + Duration(seconds: seconds);
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > widget.controller.value.duration
            ? widget.controller.value.duration
            : target);
    widget.controller.seekTo(clamped);
    _showControlsTemporarily();
  }

  void _exitFullscreen() {
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _controlsTimer?.cancel();
    widget.controller.removeListener(_listener);
    // Restore Portrait Orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (_, __) {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          onTap: () {
            if (_showControls) {
              setState(() => _showControls = false);
            } else {
              _showControlsTemporarily();
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Fullscreen Video Surface
              Center(
                child: AspectRatio(
                  aspectRatio: widget.controller.value.aspectRatio > 0
                      ? widget.controller.value.aspectRatio
                      : 16 / 9,
                  child: VideoPlayer(widget.controller),
                ),
              ),

              // Buffering Animation Overlay
              if (widget.controller.value.isBuffering)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        valueColor: AlwaysStoppedAnimation<Color>(UCColors.primary),
                      ),
                    ),
                  ),
                ),

              // 2. Dim Overlay for Controls
              if (_showControls)
                Container(
                  color: Colors.black.withValues(alpha: 0.45),
                ),

              // 3. Top Action Bar: Title, Speed, Volume & Exit Fullscreen
              if (_showControls)
                Positioned(
                  top: 16,
                  left: 20,
                  right: 20,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                        onPressed: _exitFullscreen,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        icon: Icon(
                          _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            _isMuted = !_isMuted;
                            widget.controller.setVolume(_isMuted ? 0.0 : 1.0);
                          });
                          _showControlsTemporarily();
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.fullscreen_exit_rounded, color: Colors.white, size: 28),
                        onPressed: _exitFullscreen,
                        tooltip: 'Exit Fullscreen',
                      ),
                    ],
                  ),
                ),

              // 4. Center Controls: Rewind, Big Play/Pause, Forward
              if (_showControls)
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        iconSize: 42,
                        color: Colors.white,
                        onPressed: () => _seekRelative(-10),
                        icon: const Icon(Icons.replay_10_rounded),
                      ),
                      const SizedBox(width: 32),
                      GestureDetector(
                        onTap: _togglePlayPause,
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: UCColors.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: UCColors.primary.withValues(alpha: 0.5),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: Icon(
                            widget.controller.value.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 44,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 32),
                      IconButton(
                        iconSize: 42,
                        color: Colors.white,
                        onPressed: () => _seekRelative(10),
                        icon: const Icon(Icons.forward_10_rounded),
                      ),
                    ],
                  ),
                ),

              // 5. Bottom Scrubbing Controls Bar
              if (_showControls)
                Positioned(
                  bottom: 16,
                  left: 24,
                  right: 24,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SliderTheme(
                        data: const SliderThemeData(
                          trackHeight: 4,
                          thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
                          overlayShape: RoundSliderOverlayShape(overlayRadius: 12),
                          activeTrackColor: UCColors.primary,
                          inactiveTrackColor: Colors.white30,
                          thumbColor: UCColors.primary,
                        ),
                        child: Slider(
                          value: widget.controller.value.position.inMilliseconds
                              .clamp(0, widget.controller.value.duration.inMilliseconds)
                              .toDouble(),
                          min: 0,
                          max: widget.controller.value.duration.inMilliseconds.toDouble() > 0
                              ? widget.controller.value.duration.inMilliseconds.toDouble()
                              : 1,
                          onChanged: (val) {
                            widget.controller.seekTo(Duration(milliseconds: val.toInt()));
                            _showControlsTemporarily();
                          },
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${widget.formatDuration(widget.controller.value.position)} / ${widget.formatDuration(widget.controller.value.duration)}',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            children: [
                              // Speed Selector in Fullscreen
                              PopupMenuButton<double>(
                                tooltip: 'Playback Speed',
                                onSelected: (speed) {
                                  setState(() {
                                    _playbackSpeed = speed;
                                    widget.controller.setPlaybackSpeed(speed);
                                  });
                                  _showControlsTemporarily();
                                },
                                color: const Color(0xFF1E293B),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${_playbackSpeed}x',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                itemBuilder: (ctx) => const [
                                  PopupMenuItem(value: 0.75, child: Text('0.75x', style: TextStyle(color: Colors.white))),
                                  PopupMenuItem(value: 1, child: Text('1.0x', style: TextStyle(color: Colors.white))),
                                  PopupMenuItem(value: 1.25, child: Text('1.25x', style: TextStyle(color: Colors.white))),
                                  PopupMenuItem(value: 1.5, child: Text('1.5x', style: TextStyle(color: Colors.white))),
                                  PopupMenuItem(value: 2, child: Text('2.0x', style: TextStyle(color: Colors.white))),
                                ],
                              ),
                              const SizedBox(width: 14),
                              IconButton(
                                icon: const Icon(Icons.fullscreen_exit_rounded, color: Colors.white, size: 24),
                                onPressed: _exitFullscreen,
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
