import 'package:flutter/material.dart';

import '../theme/bon_colors.dart';

class SpotlightStep {
  const SpotlightStep({
    required this.targetKey,
    required this.title,
    required this.description,
  });

  final GlobalKey targetKey;
  final String title;
  final String description;
}

class SpotlightGuide {
  SpotlightGuide._();

  static OverlayEntry? _activeEntry;

  static void dismissActive() {
    _activeEntry?.remove();
    _activeEntry = null;
  }

  static void show(
    BuildContext context, {
    required List<SpotlightStep> steps,
    VoidCallback? onCompleted,
    VoidCallback? onSkipAll,
  }) {
    if (steps.isEmpty) {
      onCompleted?.call();
      return;
    }
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismissActive();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _SpotlightOverlay(
        steps: steps,
        onFinish: () {
          if (_activeEntry == entry) {
            entry.remove();
            _activeEntry = null;
          }
          onCompleted?.call();
        },
        onSkipAll: () {
          if (_activeEntry == entry) {
            entry.remove();
            _activeEntry = null;
          }
          onSkipAll?.call();
        },
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
  }
}

class _SpotlightOverlay extends StatefulWidget {
  const _SpotlightOverlay({
    required this.steps,
    required this.onFinish,
    required this.onSkipAll,
  });

  final List<SpotlightStep> steps;
  final VoidCallback onFinish;
  final VoidCallback onSkipAll;

  @override
  State<_SpotlightOverlay> createState() => _SpotlightOverlayState();
}

class _SpotlightOverlayState extends State<_SpotlightOverlay> {
  int _index = 0;

  Rect? _findTargetRect(int stepIndex) {
    if (stepIndex < 0 || stepIndex >= widget.steps.length) return null;
    final ctx = widget.steps[stepIndex].targetKey.currentContext;
    if (ctx == null) return null;
    final renderObj = ctx.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize || !renderObj.attached) {
      return null;
    }
    final offset = renderObj.localToGlobal(Offset.zero);
    return (offset & renderObj.size).inflate(6);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ensureValidOrAdvance();
    });
  }

  void _ensureValidOrAdvance() {
    var idx = _index;
    while (idx < widget.steps.length && _findTargetRect(idx) == null) {
      idx++;
    }
    if (idx >= widget.steps.length) {
      widget.onFinish();
    } else if (idx != _index) {
      setState(() => _index = idx);
    }
  }

  void _nextStep() {
    var next = _index + 1;
    while (next < widget.steps.length && _findTargetRect(next) == null) {
      next++;
    }
    if (next >= widget.steps.length) {
      widget.onFinish();
    } else {
      setState(() => _index = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final rect = _findTargetRect(_index);
    final size = MediaQuery.of(context).size;
    final safeTop = MediaQuery.of(context).padding.top + 12;
    final safeBottom = MediaQuery.of(context).padding.bottom + 12;

    if (rect == null) {
      return const SizedBox.shrink();
    }

    final showBelow = rect.center.dy < size.height * 0.54;
    final topPos = showBelow
        ? (rect.bottom + 14).clamp(safeTop, size.height - 230)
        : null;
    final bottomPos = showBelow
        ? null
        : (size.height - rect.top + 14).clamp(safeBottom, size.height - 230);

    final isLast = _index >= widget.steps.length - 1;
    final cardColor = BonColors.cardOf(context);
    final textSecondary = BonColors.textSecondaryOf(context);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              onTap: _nextStep,
              child: CustomPaint(
                painter: _SpotlightPainter(
                  targetRect: rect,
                  highlightColor: BonColors.emeraldEnd,
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: topPos,
            bottom: bottomPos,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: BonColors.emeraldStart, width: 1.5),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: BonColors.emeraldStart.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Panduan ${_index + 1} / ${widget.steps.length}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: BonColors.emeraldStart,
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: widget.onSkipAll,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Lewati Semua'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    step.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: _nextStep,
                      child: Text(isLast ? 'Selesai' : 'Lanjut'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({
    required this.targetRect,
    required this.highlightColor,
  });

  final Rect targetRect;
  final Color highlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    final backdropPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.62)
      ..style = PaintingStyle.fill;

    final rrect = RRect.fromRectAndRadius(
      targetRect,
      const Radius.circular(14),
    );
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(rrect);

    canvas.drawPath(path, backdropPaint);

    final borderPaint = Paint()
      ..color = highlightColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.highlightColor != highlightColor;
  }
}
