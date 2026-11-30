import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/bon_colors.dart';
import '../theme/bon_theme.dart';
import '../utils/currency_formatter.dart';
import '../utils/math_evaluator.dart';

class CalculatorNumpad extends StatefulWidget {
  const CalculatorNumpad({
    super.key,
    required this.initialAmount,
    required this.accentColor,
    required this.onAmountChanged,
  });

  final int initialAmount;
  final Color accentColor;
  final ValueChanged<int> onAmountChanged;

  @override
  State<CalculatorNumpad> createState() => _CalculatorNumpadState();
}

class _CalculatorNumpadState extends State<CalculatorNumpad> {
  late String _expression;

  @override
  void initState() {
    super.initState();
    _expression = widget.initialAmount > 0
        ? widget.initialAmount.toString()
        : '';
  }

  int get _evaluatedAmount {
    final val = MathEvaluator.evaluateToInt(_expression);
    if (val == null || val < 0) return 0;
    return val;
  }

  bool get _hasPendingOperation {
    return _expression.contains('+') ||
        _expression.contains('-') ||
        _expression.contains('×') ||
        _expression.contains('÷');
  }

  void _notify() {
    widget.onAmountChanged(_evaluatedAmount);
  }

  void _appendDigit(String digit) {
    setState(() {
      if (_expression == '0') {
        _expression = digit == '000' ? '0' : digit;
      } else if (_expression.isEmpty && digit == '000') {
        _expression = '0';
      } else {
        _expression += digit;
      }
    });
    _notify();
  }

  void _appendOperator(String op) {
    if (_expression.isEmpty) return;
    setState(() {
      final last = _expression[_expression.length - 1];
      if (MathEvaluator.isOperator(last)) {
        _expression = _expression.substring(0, _expression.length - 1) + op;
      } else {
        _expression += op;
      }
    });
    _notify();
  }

  void _backspace() {
    if (_expression.isEmpty) return;
    setState(() {
      _expression = _expression.substring(0, _expression.length - 1);
    });
    _notify();
  }

  void _clear() {
    setState(() {
      _expression = '';
    });
    _notify();
  }

  void _evaluateEquals() {
    final result = _evaluatedAmount;
    setState(() {
      _expression = result > 0 ? result.toString() : '';
    });
    _notify();
  }

  void _addQuickChip(int addAmount) {
    final current = _evaluatedAmount;
    final next = current + addAmount;
    setState(() {
      _expression = next.toString();
    });
    _notify();
  }

  String _formatExpressionPreview(String expr) {
    if (expr.isEmpty) return '';
    final buffer = StringBuffer();
    final numBuf = StringBuffer();

    void flushNumber() {
      if (numBuf.isEmpty) return;
      final parsed = int.tryParse(numBuf.toString());
      if (parsed != null) {
        buffer.write(CurrencyFormatter.formatNumber(parsed));
      } else {
        buffer.write(numBuf.toString());
      }
      numBuf.clear();
    }

    for (var i = 0; i < expr.length; i++) {
      final ch = expr[i];
      if (MathEvaluator.isOperator(ch)) {
        flushNumber();
        buffer.write(' $ch ');
      } else {
        numBuf.write(ch);
      }
    }
    flushNumber();
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final amount = _evaluatedAmount;
    final border = BonColors.borderOf(context);
    final textSecondary = BonColors.textSecondaryOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: widget.accentColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.accentColor.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (_hasPendingOperation)
                Text(
                  _formatExpressionPreview(_expression),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BonTheme.moneyStyle(
                    TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ),
              Row(
                children: <Widget>[
                  Text(
                    'Nominal',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        CurrencyFormatter.formatRp(amount),
                        style: BonTheme.moneyStyle(
                          TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: widget.accentColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: _backspace,
                    icon: const Icon(Icons.backspace_outlined, size: 20),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Hapus 1 digit',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: AppConstants.quickChipAmounts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final chipVal = AppConstants.quickChipAmounts[index];
              final label = '+${chipVal ~/ 1000}rb';
              return ActionChip(
                label: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: widget.accentColor,
                  ),
                ),
                backgroundColor: widget.accentColor.withValues(alpha: 0.08),
                side: BorderSide(
                  color: widget.accentColor.withValues(alpha: 0.25),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                visualDensity: VisualDensity.compact,
                onPressed: () => _addQuickChip(chipVal),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          padding: const EdgeInsets.all(6),
          child: Column(
            children: <Widget>[
              _buildRow(<_PadKey>[
                _PadKey('7', () => _appendDigit('7')),
                _PadKey('8', () => _appendDigit('8')),
                _PadKey('9', () => _appendDigit('9')),
                _PadKey('÷', () => _appendOperator('÷'), isOp: true),
              ]),
              const SizedBox(height: 6),
              _buildRow(<_PadKey>[
                _PadKey('4', () => _appendDigit('4')),
                _PadKey('5', () => _appendDigit('5')),
                _PadKey('6', () => _appendDigit('6')),
                _PadKey('×', () => _appendOperator('×'), isOp: true),
              ]),
              const SizedBox(height: 6),
              _buildRow(<_PadKey>[
                _PadKey('1', () => _appendDigit('1')),
                _PadKey('2', () => _appendDigit('2')),
                _PadKey('3', () => _appendDigit('3')),
                _PadKey('-', () => _appendOperator('-'), isOp: true),
              ]),
              const SizedBox(height: 6),
              _buildRow(<_PadKey>[
                _PadKey('C', _clear, isDanger: true),
                _PadKey('0', () => _appendDigit('0')),
                _PadKey('000', () => _appendDigit('000')),
                _PadKey(
                  _hasPendingOperation ? '=' : '+',
                  _hasPendingOperation
                      ? _evaluateEquals
                      : () => _appendOperator('+'),
                  isOp: true,
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRow(List<_PadKey> keys) {
    final textPrimary = BonColors.textPrimaryOf(context);
    final canvas = BonColors.canvasOf(context);

    return Row(
      children: keys.map((k) {
        final bg = k.isDanger
            ? BonColors.expense.withValues(alpha: 0.10)
            : k.isOp
            ? widget.accentColor.withValues(alpha: 0.12)
            : canvas;
        final fg = k.isDanger
            ? BonColors.expense
            : k.isOp
            ? widget.accentColor
            : textPrimary;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: k.onTap,
                child: SizedBox(
                  height: 44,
                  child: Center(
                    child: Text(
                      k.label,
                      style: BonTheme.moneyStyle(
                        TextStyle(
                          fontSize: k.label == '000' ? 15 : 18,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _PadKey {
  const _PadKey(
    this.label,
    this.onTap, {
    this.isOp = false,
    this.isDanger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isOp;
  final bool isDanger;
}
