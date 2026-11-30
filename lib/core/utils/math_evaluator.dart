class MathEvaluator {
  MathEvaluator._();

  static const Set<String> _operators = <String>{
    '+',
    '-',
    '*',
    '/',
    'x',
    'X',
    '×',
    '÷',
  };

  static bool isOperator(String ch) => _operators.contains(ch);

  static String normalize(String input) {
    return input
        .replaceAll(' ', '')
        .replaceAll('x', '*')
        .replaceAll('X', '*')
        .replaceAll('×', '*')
        .replaceAll('÷', '/');
  }

  /// Evaluates arithmetic expressions like "15000+5000" or "3x12000".
  /// Returns null on invalid expression or division by zero.
  static double? evaluate(String rawExpression) {
    var expr = normalize(rawExpression);
    if (expr.isEmpty) return 0;

    // Strip trailing operator for live typing preview (e.g. "15000+" -> 15000)
    while (expr.isNotEmpty &&
        (_isBasicOp(expr[expr.length - 1]) || expr.endsWith('.'))) {
      expr = expr.substring(0, expr.length - 1);
    }
    if (expr.isEmpty) return 0;

    final parser = _Parser(expr);
    final result = parser.parseExpression();
    if (result == null || parser.hasError || !parser.isAtEnd) {
      return null;
    }
    if (!result.isFinite) return null;
    return result;
  }

  static int? evaluateToInt(String rawExpression) {
    final val = evaluate(rawExpression);
    if (val == null) return null;
    return val.round();
  }

  static bool _isBasicOp(String ch) {
    return ch == '+' || ch == '-' || ch == '*' || ch == '/';
  }
}

class _Parser {
  _Parser(this.input);

  final String input;
  int _pos = 0;
  bool hasError = false;

  bool get isAtEnd => _pos >= input.length;

  double? parseExpression() {
    final first = parseTerm();
    if (first == null || hasError) return null;
    var acc = first;

    while (!isAtEnd) {
      final op = input[_pos];
      if (op != '+' && op != '-') break;
      _pos++;
      final right = parseTerm();
      if (right == null || hasError) return null;
      acc = op == '+' ? acc + right : acc - right;
    }
    return acc;
  }

  double? parseTerm() {
    final first = parseFactor();
    if (first == null || hasError) return null;
    var acc = first;

    while (!isAtEnd) {
      final op = input[_pos];
      if (op != '*' && op != '/') break;
      _pos++;
      final right = parseFactor();
      if (right == null || hasError) return null;
      if (op == '/') {
        if (right == 0) {
          hasError = true;
          return null;
        }
        acc = acc / right;
      } else {
        acc = acc * right;
      }
    }
    return acc;
  }

  double? parseFactor() {
    if (isAtEnd) {
      hasError = true;
      return null;
    }

    if (input[_pos] == '+') {
      _pos++;
      return parseFactor();
    }
    if (input[_pos] == '-') {
      _pos++;
      final inner = parseFactor();
      return inner == null ? null : -inner;
    }

    final start = _pos;
    var dotSeen = false;
    while (!isAtEnd) {
      final ch = input[_pos];
      if (ch == '.') {
        if (dotSeen) {
          hasError = true;
          return null;
        }
        dotSeen = true;
        _pos++;
      } else if (_isDigit(ch)) {
        _pos++;
      } else {
        break;
      }
    }

    if (start == _pos) {
      hasError = true;
      return null;
    }

    final numberStr = input.substring(start, _pos);
    final parsed = double.tryParse(numberStr);
    if (parsed == null) {
      hasError = true;
      return null;
    }
    return parsed;
  }

  bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}
