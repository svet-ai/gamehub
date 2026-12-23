import 'dart:math' as math;

/// Why an expression could not be calculated. The UI shows a translated message for each.
enum CalcError { invalid, divisionByZero, negativeRoot, tooLarge }

class CalcException implements Exception {
  const CalcException(this.error);
  final CalcError error;

  @override
  String toString() => 'CalcException($error)';
}

/// Evaluates calculator expressions: + − × ÷ (also + - * /), %, brackets, decimals, √ and
/// unary minus. A number written straight before a bracket or √ multiplies it: 2(3+1), 3√16.
///
/// Percent follows the usual calculator rule: after + or − it is a percentage of the left
/// operand (200 + 10% = 220); anywhere else it divides by 100 (50% × 8 = 4).
class Calculator {
  Calculator._(this._tokens);

  final List<String> _tokens;
  int _pos = 0;

  static double evaluate(String expression) {
    final tokens = tokenize(expression);
    if (tokens.isEmpty) throw const CalcException(CalcError.invalid);
    final c = Calculator._(tokens);
    final v = c._sum();
    if (c._pos != tokens.length) throw const CalcException(CalcError.invalid);
    if (v.isNaN) throw const CalcException(CalcError.invalid);
    if (v.isInfinite || v.abs() > 1e15) throw const CalcException(CalcError.tooLarge);
    return v;
  }

  /// Splits an expression into numbers, operators and brackets, and inserts the implicit
  /// multiplications.
  static List<String> tokenize(String s) {
    final out = <String>[];
    var i = 0;
    final text = s.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-').replaceAll(',', '.');
    while (i < text.length) {
      final ch = text[i];
      if (ch.trim().isEmpty) {
        i++;
        continue;
      }
      if (RegExp(r'[0-9.]').hasMatch(ch)) {
        final start = i;
        while (i < text.length && RegExp(r'[0-9.]').hasMatch(text[i])) {
          i++;
        }
        final n = text.substring(start, i);
        if ('.'.allMatches(n).length > 1 || n == '.') throw const CalcException(CalcError.invalid);
        out.add(n);
        continue;
      }
      if ('+-*/%()√'.contains(ch)) {
        out.add(ch);
        i++;
        continue;
      }
      throw const CalcException(CalcError.invalid);
    }
    // Implicit multiplication: 2(…), 2√…, )(…), )√…, )2, 50%(…), 50%2.
    final withMul = <String>[];
    for (var k = 0; k < out.length; k++) {
      if (k > 0) {
        final prev = out[k - 1];
        final cur = out[k];
        final prevEnds = _isNumber(prev) || prev == ')' || prev == '%';
        final curStarts = cur == '(' || cur == '√' || (_isNumber(cur) && (prev == ')' || prev == '%'));
        if (prevEnds && curStarts) withMul.add('*');
      }
      withMul.add(out[k]);
    }
    return withMul;
  }

  static bool _isNumber(String t) => t.isNotEmpty && RegExp(r'^[0-9.]+$').hasMatch(t);

  String? get _peek => _pos < _tokens.length ? _tokens[_pos] : null;

  String _next() {
    if (_pos >= _tokens.length) throw const CalcException(CalcError.invalid);
    return _tokens[_pos++];
  }

  // sum := product (('+' | '-') product)*
  double _sum() {
    var left = _product();
    while (_peek == '+' || _peek == '-') {
      final op = _next();
      final (value, percent) = _productWithPercent();
      final right = percent ? left * value / 100 : value;
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  double _product() => _productWithPercent(asPlain: true).$1;

  /// Returns the value and whether the whole product was a single percentage (for a + b%).
  (double, bool) _productWithPercent({bool asPlain = false}) {
    var (left, percent) = _unary();
    var single = true;
    while (_peek == '*' || _peek == '/') {
      final op = _next();
      final (r, rPercent) = _unary();
      final right = rPercent ? r / 100 : r;
      if (percent) left = left / 100;
      percent = false;
      single = false;
      if (op == '*') {
        left *= right;
      } else {
        if (right == 0) throw const CalcException(CalcError.divisionByZero);
        left /= right;
      }
    }
    if (percent && (asPlain || !single)) return (left / 100, false);
    return (left, percent);
  }

  // unary := ('-' | '+') unary | postfix
  (double, bool) _unary() {
    if (_peek == '-') {
      _next();
      final (v, p) = _unary();
      return (-v, p);
    }
    if (_peek == '+') {
      _next();
      return _unary();
    }
    return _postfix();
  }

  // postfix := primary '%'?
  (double, bool) _postfix() {
    final v = _primary();
    if (_peek == '%') {
      _next();
      if (_peek == '%') throw const CalcException(CalcError.invalid);
      return (v, true);
    }
    return (v, false);
  }

  // primary := number | '(' sum ')' | '√' unary
  double _primary() {
    final t = _next();
    if (_isNumber(t)) {
      final v = double.tryParse(t);
      if (v == null) throw const CalcException(CalcError.invalid);
      return v;
    }
    if (t == '(') {
      final v = _sum();
      if (_next() != ')') throw const CalcException(CalcError.invalid);
      return v;
    }
    if (t == '√') {
      final (v, p) = _unary();
      final x = p ? v / 100 : v;
      if (x < 0) throw const CalcException(CalcError.negativeRoot);
      return math.sqrt(x);
    }
    throw const CalcException(CalcError.invalid);
  }

  /// Formats a result: up to 10 significant digits, no trailing zeros, no "-0".
  static String format(double v) {
    if (v == 0) return '0';
    final abs = v.abs();
    if (abs >= 1e12 || abs < 1e-9) {
      return v.toStringAsExponential(6).replaceFirst(RegExp(r'\.?0+e'), 'e');
    }
    var s = v.toStringAsPrecision(10);
    if (s.contains('e')) s = v.toStringAsFixed(10);
    if (s.contains('.')) s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    return s == '-0' ? '0' : s;
  }

  /// Closes any brackets left open, so "2×(3+4" can still be calculated.
  static String autoClose(String expression) {
    final open = '('.allMatches(expression).length - ')'.allMatches(expression).length;
    return open > 0 ? expression + ')' * open : expression;
  }
}
