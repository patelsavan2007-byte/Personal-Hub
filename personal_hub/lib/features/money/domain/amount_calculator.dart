/// Exact rational number backed by BigInt (never uses double).
class _Rational {
  _Rational(BigInt num, BigInt den)
      : assert(den != BigInt.zero),
        num = den.isNegative ? -num : num,
        den = den.isNegative ? -den : den;

  final BigInt num;
  final BigInt den;

  static final zero = _Rational(BigInt.zero, BigInt.one);

  _Rational reduced() {
    if (num == BigInt.zero) return zero;
    final g = _gcd(num.abs(), den.abs());
    return _Rational(num ~/ g, den ~/ g);
  }

  _Rational operator +(_Rational other) =>
      _Rational(num * other.den + other.num * den, den * other.den).reduced();

  _Rational operator -(_Rational other) =>
      _Rational(num * other.den - other.num * den, den * other.den).reduced();

  _Rational operator *(_Rational other) =>
      _Rational(num * other.num, den * other.den).reduced();

  _Rational? divideBy(_Rational other) {
    if (other.num == BigInt.zero) return null;
    return _Rational(num * other.den, den * other.num).reduced();
  }

  /// Rounds half up to integer paise (value * 100).
  int toPaiseHalfUp() {
    final scaledNum = num * BigInt.from(100);
    final absNum = scaledNum.abs();
    final q = absNum ~/ den;
    final r = absNum % den;
    final rounded = (r * BigInt.two >= den) ? q + BigInt.one : q;
    final signed = scaledNum.isNegative ? -rounded : rounded;
    return signed.toInt();
  }

  static BigInt _gcd(BigInt a, BigInt b) {
    var x = a;
    var y = b;
    while (y != BigInt.zero) {
      final t = x % y;
      x = y;
      y = t;
    }
    return x == BigInt.zero ? BigInt.one : x;
  }
}

/// Pure integer/rational expression evaluator for the Money calculator keypad.
/// Supports digits, `.`, `+`, `-`, `*`, `/`. Never uses double.
abstract final class AmountCalculator {
  static const _operators = {'+', '-', '*', '/'};

  /// Appends a keypad token cleanly, preventing double dots or leading operators.
  static String appendToken(String expr, String token) {
    if (token == 'C') return '';
    if (token == 'BACK') {
      if (expr.isEmpty) return '';
      return expr.substring(0, expr.length - 1);
    }

    if (_operators.contains(token)) {
      if (expr.isEmpty) return '';
      final last = expr[expr.length - 1];
      if (_operators.contains(last)) {
        return '${expr.substring(0, expr.length - 1)}$token';
      }
      if (last == '.') return '${expr.substring(0, expr.length - 1)}$token';
      return '$expr$token';
    }

    if (token == '.') {
      final segment = _lastNumberSegment(expr);
      if (segment.contains('.')) return expr;
      if (segment.isEmpty) return '${expr}0.';
      return '$expr.';
    }

    // Digit 0-9
    final segment = _lastNumberSegment(expr);
    if (segment.contains('.')) {
      final decimals = segment.split('.').last;
      if (decimals.length >= 2) return expr;
    }
    if (expr.length >= 24) return expr;
    return '$expr$token';
  }

  static String _lastNumberSegment(String expr) {
    var lastOp = -1;
    for (var i = 0; i < expr.length; i++) {
      if (_operators.contains(expr[i])) lastOp = i;
    }
    return expr.substring(lastOp + 1);
  }

  /// Evaluates [expr] with standard precedence (* and / before + and -).
  /// Trailing operators are ignored. Returns null on division by zero or invalid input.
  static int? evaluateToPaise(String expr) {
    var cleaned = expr.replaceAll(',', '').replaceAll(' ', '');
    cleaned = cleaned.replaceAll('×', '*').replaceAll('÷', '/');
    while (cleaned.isNotEmpty &&
        (_operators.contains(cleaned[cleaned.length - 1]) ||
            cleaned[cleaned.length - 1] == '.')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    if (cleaned.isEmpty) return 0;

    final values = <_Rational>[];
    final ops = <String>[];

    var i = 0;
    while (i < cleaned.length) {
      final ch = cleaned[i];
      if (_operators.contains(ch)) {
        if (values.isEmpty) return null;
        ops.add(ch);
        i++;
        continue;
      }
      final start = i;
      var dotCount = 0;
      while (i < cleaned.length &&
          ((cleaned.codeUnitAt(i) >= 48 && cleaned.codeUnitAt(i) <= 57) ||
              cleaned[i] == '.')) {
        if (cleaned[i] == '.') dotCount++;
        if (dotCount > 1) return null;
        i++;
      }
      if (i == start) return null;
      final parsed = _parseDecimal(cleaned.substring(start, i));
      if (parsed == null) return null;
      values.add(parsed);
    }

    if (values.isEmpty) return null;
    if (values.length != ops.length + 1) return null;

    // Pass 1: handle * and /
    final reducedValues = <_Rational>[values.first];
    final reducedOps = <String>[];
    for (var k = 0; k < ops.length; k++) {
      final op = ops[k];
      final rhs = values[k + 1];
      if (op == '*') {
        final lhs = reducedValues.removeLast();
        reducedValues.add(lhs * rhs);
      } else if (op == '/') {
        final lhs = reducedValues.removeLast();
        final div = lhs.divideBy(rhs);
        if (div == null) return null;
        reducedValues.add(div);
      } else {
        reducedOps.add(op);
        reducedValues.add(rhs);
      }
    }

    // Pass 2: handle + and -
    var acc = reducedValues.first;
    for (var k = 0; k < reducedOps.length; k++) {
      acc = reducedOps[k] == '+'
          ? acc + reducedValues[k + 1]
          : acc - reducedValues[k + 1];
    }

    return acc.toPaiseHalfUp();
  }

  /// Formats a paise integer back into a clean editable expression string.
  static String paiseToExpression(int paise) {
    final neg = paise < 0;
    final abs = paise.abs();
    final rupees = abs ~/ 100;
    final rem = abs % 100;
    final sign = neg ? '-' : '';
    if (rem == 0) return '$sign$rupees';
    final frac = rem.toString().padLeft(2, '0');
    final trimmed = frac.endsWith('0') ? frac.substring(0, 1) : frac;
    return '$sign$rupees.$trimmed';
  }

  static _Rational? _parseDecimal(String token) {
    if (token.isEmpty) return null;
    final parts = token.split('.');
    if (parts.length > 2) return null;
    final intPart = parts[0].isEmpty ? '0' : parts[0];
    final fracPart = parts.length == 2 ? parts[1] : '';
    final digits = '$intPart$fracPart';
    if (digits.isEmpty) return null;
    final num = BigInt.tryParse(digits);
    if (num == null) return null;
    final den = BigInt.from(10).pow(fracPart.length);
    return _Rational(num, den);
  }
}
