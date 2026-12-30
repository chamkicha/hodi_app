import 'package:flutter/material.dart';

/// Native progress display; the WebView form remains the source of truth.
class CardCreationProgress extends StatelessWidget {
  final int step;
  const CardCreationProgress({super.key, required this.step})
      : assert(step == 1 || step == 2);

  static const _red = Color(0xFFC62828);
  static const _muted = Color(0xFF737780);

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 320);
    return Semantics(
      label: 'Card creation progress',
      value: 'Step $step of 2: ${step == 1 ? 'Design' : 'Settings'}',
      liveRegion: true,
      child: ExcludeSemantics(
        child: Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Step $step of 2', style: const TextStyle(
                color: _muted, fontSize: 12, fontWeight: FontWeight.w600,
              )),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.5, end: step / 2),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 5,
                    backgroundColor: const Color(0xFFECEEF1),
                    color: _red,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _label(1, 'Design')),
                  const SizedBox(width: 8),
                  Expanded(child: Align(
                    alignment: Alignment.centerRight,
                    child: _label(2, 'Settings'),
                  )),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(int number, String label) {
    final completed = step > number;
    final active = step == number;
    final fg = active ? Colors.white : completed ? _red : _muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 23, height: 23,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? _red : completed
                ? const Color(0xFFFBE9E9) : const Color(0xFFF0F1F3),
          ),
          alignment: Alignment.center,
          child: completed
              ? Icon(Icons.check_rounded, size: 15, color: fg)
              : Text('$number', style: TextStyle(
                  color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 6),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
            color: completed ? _red : active ? const Color(0xFF22252A) : _muted),
        )),
      ],
    );
  }
}
