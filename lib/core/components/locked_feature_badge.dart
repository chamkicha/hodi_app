import 'package:flutter/material.dart';

/// A small, non-interactive badge that does not change the underlying artwork.
class LockedFeatureBadge extends StatelessWidget {
  const LockedFeatureBadge({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFED1924), width: .7),
        ),
        child: Icon(Icons.lock_rounded, size: size * .62, color: const Color(0xFFED1924)),
      ),
    ),
  );
}
