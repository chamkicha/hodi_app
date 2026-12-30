import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum AppNotificationType { success, error, warning, info, loading }

/// Shared, non-blocking notification overlay for every HODI screen.
/// A loading notification stays until dismissed or replaced.
class AppNotification {
  AppNotification._(this.context);
  final BuildContext context;
  static OverlayEntry? _entry;
  static String? _fingerprint;
  static VoidCallback? _animateDismiss;
  static Timer? _fallback;

  static AppNotification of(BuildContext context) => AppNotification._(context);

  static void show(BuildContext context, {
    required String message,
    required AppNotificationType type,
    String? title,
    IconData? customIcon,
    Duration? displayDuration,
  }) {
    if (!context.mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null || !overlay.mounted) return;
    final duration = displayDuration ??
      (type == AppNotificationType.loading ? null : const Duration(milliseconds: 3500));
    final fingerprint = '$type|$title|$message';
    if (_entry != null && _fingerprint == fingerprint) return;
    dismiss();
    late final OverlayEntry entry;
    void finish() {
      if (_entry == entry) dismiss();
    }
    entry = OverlayEntry(builder: (_) => _Island(
      key: ObjectKey(entry), message: message, title: title, type: type,
      icon: customIcon, duration: duration,
      onReady: (callback) { if (_entry == entry) _animateDismiss = callback; },
      onClosed: finish,
    ));
    overlay.insert(entry);
    _entry = entry;
    _fingerprint = fingerprint;
    if (type != AppNotificationType.loading) {
      unawaited(HapticFeedback.selectionClick().catchError((Object _) {}));
    }
    if (duration != null) {
      _fallback = Timer(duration + const Duration(seconds: 2), finish);
    }
  }

  static void dismiss() {
    _fallback?.cancel();
    _fallback = null;
    final entry = _entry;
    _entry = null;
    _fingerprint = null;
    _animateDismiss = null;
    if (entry != null) {
      entry.remove();
      entry.dispose();
    }
  }

  // Compatibility adapter for existing SnackBar call sites. No page-specific UI.
  void showSnackBar(SnackBar snackBar) {
    final content = snackBar.content;
    final message = content is Text ? (content.data ?? content.textSpan?.toPlainText() ?? '') : '';
    final color = snackBar.backgroundColor;
    final lower = message.toLowerCase();
    AppNotificationType type = AppNotificationType.info;
    if (snackBar.duration >= const Duration(minutes: 1)) {
      type = AppNotificationType.loading;
    } else if (color != null && color.red > color.green * 1.35 && color.red > color.blue * 1.35) {
      type = AppNotificationType.error;
    } else if (color != null && color.green > color.red * 1.2 && color.green > color.blue * 1.1) {
      type = AppNotificationType.success;
    } else if (RegExp(r'error|failed|unable|invalid|unavailable|could not|cannot').hasMatch(lower)) {
      type = AppNotificationType.error;
    } else if (RegExp(r'success|copied|recorded|saved|added|deleted|updated').hasMatch(lower)) {
      type = AppNotificationType.success;
    } else if (RegExp(r'please|warning|required|enter |select ').hasMatch(lower)) {
      type = AppNotificationType.warning;
    }
    show(context, message: message, type: type);
  }

  void clearSnackBars() => dismiss();
  void removeCurrentSnackBar() => dismiss();
  void hideCurrentSnackBar() {
    if (_animateDismiss != null) { _animateDismiss!(); } else { dismiss(); }
  }
}

class _Island extends StatefulWidget {
  const _Island({super.key, required this.message, required this.title,
    required this.type, required this.icon, required this.duration,
    required this.onReady, required this.onClosed});
  final String message;
  final String? title;
  final AppNotificationType type;
  final IconData? icon;
  final Duration? duration;
  final ValueChanged<VoidCallback> onReady;
  final VoidCallback onClosed;
  @override
  State<_Island> createState() => _IslandState();
}

class _IslandState extends State<_Island> with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  Timer? _timer;
  bool _closing = false;
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 480),
      reverseDuration: const Duration(milliseconds: 220));
    widget.onReady(_close);
    _animation.forward();
    if (widget.duration != null) {
      _timer = Timer(widget.duration!, _close);
    }
  }
  Future<void> _close() async {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    try { await _animation.reverse().orCancel; } on TickerCanceled { return; }
    if (mounted) widget.onClosed();
  }
  @override
  void dispose() {
    _timer?.cancel();
    _animation.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final (color, icon, label) = switch (widget.type) {
      AppNotificationType.success => (const Color(0xFF5BE5A4), Icons.check_circle_outline_rounded, 'Success'),
      AppNotificationType.error => (const Color(0xFFFF777B), Icons.error_outline_rounded, 'Error'),
      AppNotificationType.warning => (const Color(0xFFFFCD70), Icons.warning_amber_rounded, 'Warning'),
      AppNotificationType.info => (const Color(0xFF8ABEFF), Icons.info_outline_rounded, 'Information'),
      AppNotificationType.loading => (const Color(0xFF8ABEFF), Icons.info_outline_rounded, 'Please wait'),
    };
    final reduced = MediaQuery.of(context).disableAnimations;
    return Positioned(
      left: 12, right: 12, top: MediaQuery.of(context).padding.top + 10,
      child: Align(alignment: Alignment.topCenter,
        child: AnimatedBuilder(animation: _animation, builder: (_, child) {
          final t = _animation.value;
          final spring = reduced ? 1.0 : Curves.easeOutBack.transform(t);
          return Opacity(opacity: t.clamp(0.0, 1.0).toDouble(),
            child: Transform.translate(offset: Offset(0, (1 - spring) * -48),
              child: Transform.scale(scale: 0.93 + 0.07 * spring, child: child)));
        }, child: GestureDetector(
          onVerticalDragStart: (_) => _drag = 0,
          onVerticalDragUpdate: (d) => _drag += d.delta.dy,
          onVerticalDragEnd: (_) { if (_drag.abs() > 18) _close(); },
          onHorizontalDragEnd: (d) { if ((d.primaryVelocity ?? 0).abs() > 100) _close(); },
          child: Semantics(liveRegion: true, container: true,
            child: Material(color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                padding: const EdgeInsets.fromLTRB(15, 11, 17, 11),
                decoration: BoxDecoration(
                  color: const Color(0xFF17191D),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: Colors.white12),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 24, offset: Offset(0, 8))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (widget.type == AppNotificationType.loading)
                    SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.2, color: color))
                  else Icon(widget.icon ?? icon, color: color, size: 25),
                  const SizedBox(width: 12),
                  Flexible(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title ?? label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(widget.message, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.35, fontWeight: FontWeight.w500)),
                    ])),
                ]),
              ),
            ),
          ),
        )),
      ),
    );
  }
}
