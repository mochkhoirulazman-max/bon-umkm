class CurrencyFormatter {
  CurrencyFormatter._();

  static const String maskedBalance = 'Rp •••••••';

  static String formatNumber(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    return isNegative ? '-${buffer.toString()}' : buffer.toString();
  }

  static String formatRp(
    int amount, {
    bool showSign = false,
    bool hide = false,
  }) {
    if (hide) return maskedBalance;
    if (amount < 0) {
      return '-Rp ${formatNumber(amount.abs())}';
    }
    final prefix = showSign && amount > 0 ? '+Rp ' : 'Rp ';
    return '$prefix${formatNumber(amount)}';
  }

  static String formatCompact(int amount, {bool hide = false}) {
    if (hide) return maskedBalance;
    final absVal = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (absVal >= 1000000000) {
      final val = (absVal / 1000000000).toStringAsFixed(1).replaceAll('.', ',');
      return '${sign}Rp $val M';
    }
    if (absVal >= 1000000) {
      final val = (absVal / 1000000).toStringAsFixed(1).replaceAll('.', ',');
      return '${sign}Rp $val jt';
    }
    if (absVal >= 1000) {
      final val = (absVal / 1000).round();
      return '${sign}Rp ${formatNumber(val)} rb';
    }
    return '${sign}Rp ${formatNumber(absVal)}';
  }
}
