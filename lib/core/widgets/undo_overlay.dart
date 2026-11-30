import 'package:flutter/material.dart';

import '../../providers/undo_controller.dart';
import '../theme/bon_colors.dart';

class UndoOverlay extends StatelessWidget {
  const UndoOverlay({
    super.key,
    required this.controller,
  });

  final UndoController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UndoState?>(
      valueListenable: controller.state,
      builder: (context, undoState, _) {
        if (undoState == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            color: BonColors.textPrimaryLight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: BonColors.emeraldEnd.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${undoState.remainingSeconds}',
                        style: const TextStyle(
                          color: BonColors.emeraldEnd,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      undoState.message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.triggerUndo,
                    style: TextButton.styleFrom(
                      foregroundColor: BonColors.proCrownStart,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: const Size(0, 32),
                    ),
                    child: const Text(
                      'BATALKAN',
                      style: TextStyle(fontWeight: FontWeight.w800),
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
}
