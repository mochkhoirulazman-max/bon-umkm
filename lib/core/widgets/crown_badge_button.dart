import 'package:flutter/material.dart';

import '../theme/bon_colors.dart';

class CrownBadgeButton extends StatefulWidget {
  const CrownBadgeButton({
    super.key,
    required this.isPro,
    required this.onTap,
  });

  final bool isPro;
  final VoidCallback onTap;

  @override
  State<CrownBadgeButton> createState() => _CrownBadgeButtonState();
}

class _CrownBadgeButtonState extends State<CrownBadgeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (!widget.isPro) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant CrownBadgeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPro && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    } else if (!widget.isPro && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ScaleTransition(
        scale: _scale,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              gradient: BonColors.crownGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.workspace_premium_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                Text(
                  widget.isPro ? 'PRO' : 'UPGRADE',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
