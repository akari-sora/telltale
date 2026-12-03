library;

// A closed arithmetic evaluator for the scaling formulas found in
// user-supplied ECU definition files.
//
// Definition files are hostile input: the upstream readers hand the same
// attribute text to general expression engines that also accept function
// calls and extra variables (RomRaider@9ee89f86
// `src/main/java/com/romraider/util/JEPUtil.java:46-60` registers the JEP
// standard functions and a `BitWise` function). Nothing of that is accepted
// here. The grammar is numbers, the variable `x`, `+ - * /`, unary sign and
// parentheses, and every other character is a typed parse error.
//
// The exponent operator `^` is deliberately absent. Its precedence against
// unary minus could not be established from upstream source (JEP and meval
// are binary/registry dependencies of the upstreams, and FastECU@7361fafc
// `file_actions.cpp:2740-2855` does not parse it at all), and a formula
// evaluated with the wrong precedence is a plausible wrong number.
//
// No upstream code is adapted in this file; only the accepted surface was
// established from the readers cited above.

/// Longest expression text accepted, in UTF-16 code units.
const int maxExpressionLength = 256;

/// Most tokens (numbers, `x`, operators, parentheses) in one expression.
const int maxExpressionTokens = 128;

/// Deepest nesting of parentheses and unary signs combined.
const int maxExpressionDepth = 32;

/// Most raw samples one inverse-consistency check may be asked to evaluate.
const int maxInverseSamples = 1024;

/// Why an expression text was refused.
enum ExpressionParseFailure {
  empty,
  tooLong,
  tooManyTokens,
  tooDeep,

  /// A character outside the grammar: identifiers, `^`, `%`, `;`, `=`,
  /// quotes, commas, Unicode look-alikes of ASCII operators, and so on.
  illegalCharacter,
  malformedNumber,
  unexpectedToken,
  unexpectedEnd,
  unbalancedParenthesis,
}

/// Thrown when an expression text is not in the closed grammar.
final class ScalingExpressionException implements Exception {
  final ExpressionParseFailure reason;

  /// Code-unit offset in the source where parsing stopped.
  final int offset;

  const ScalingExpressionException(this.reason, this.offset);

  @override
  String toString() => 'ScalingExpressionException(${reason.name}@$offset)';
}

/// Why a value could not be produced.
enum ScalingEvalFailure {
  divisionByZero,

  /// An intermediate or final result overflowed or was NaN.
  nonFiniteResult,
  nonFiniteInput,

  /// A nonzero result rounded to zero at double precision.
  underflow,

  /// The definition gives no engineering-to-raw expression.
  noInverse,

  /// The definition gives no raw-to-engineering expression.
  noScaling,
}

/// Either a finite value or the reason there is none. Never NaN or infinity.
final class ScalingEvalResult {
  final double? value;
  final ScalingEvalFailure? failure;

  const ScalingEvalResult.ok(double this.value) : failure = null;

  const ScalingEvalResult.failed(ScalingEvalFailure this.failure)
    : value = null;

  bool get isOk => failure == null;

  @override
  String toString() => isOk
      ? 'ScalingEvalResult($value)'
      : 'ScalingEvalResult(${failure!.name})';
}

enum _TokenType { number, variable, plus, minus, star, slash, open, close }

final class _Token {
  final _TokenType type;
  final int offset;
  final double number;

  const _Token(this.type, this.offset, [this.number = 0]);
}

sealed class _Node {
  const _Node();
}

final class _Number extends _Node {
  final double value;

  const _Number(this.value);
}

final class _Variable extends _Node {
  const _Variable();
}

final class _Negate extends _Node {
  final _Node operand;

  const _Negate(this.operand);
}

final class _Binary extends _Node {
  final _TokenType op;
  final _Node left;
  final _Node right;

  const _Binary(this.op, this.left, this.right);
}

/// Signals an evaluation failure through the recursive evaluator without
/// letting NaN or infinity travel any further.
final class _EvalAbort implements Exception {
  final ScalingEvalFailure failure;

  const _EvalAbort(this.failure);
}

const int _char0 = 0x30;
const int _char9 = 0x39;
const int _charDot = 0x2E;
const int _charLowerE = 0x65;
const int _charUpperE = 0x45;
const int _charPlus = 0x2B;
const int _charMinus = 0x2D;

bool _isDigit(int unit) => unit >= _char0 && unit <= _char9;

/// One parsed scaling formula in the single variable `x`.
final class ScalingExpression {
  /// The text exactly as written in the definition.
  final String source;

  final _Node _root;

  /// Whether the formula depends on `x` at all. A constant formula cannot be
  /// inverted and usually means the definition is broken.
  final bool usesVariable;

  const ScalingExpression._(this.source, this._root, this.usesVariable);

  /// Parses [source], throwing [ScalingExpressionException] for anything
  /// outside the closed grammar.
  factory ScalingExpression.parse(String source) {
    if (source.length > maxExpressionLength) {
      throw const ScalingExpressionException(
        ExpressionParseFailure.tooLong,
        maxExpressionLength,
      );
    }
    final tokens = _tokenise(source);
    if (tokens.isEmpty) {
      throw const ScalingExpressionException(ExpressionParseFailure.empty, 0);
    }
    final parser = _Parser(tokens, source.length);
    final root = parser.parseAll();
    final usesVariable = tokens.any((t) => t.type == _TokenType.variable);
    return ScalingExpression._(source, root, usesVariable);
  }

  /// Evaluates the formula at [x].
  ///
  /// Division by zero and any overflow are reported as failures instead of
  /// producing infinity or NaN, because either would end up displayed as a
  /// table cell or cast to a raw integer.
  ScalingEvalResult evaluate(double x) {
    if (!x.isFinite) {
      return const ScalingEvalResult.failed(ScalingEvalFailure.nonFiniteInput);
    }
    try {
      return ScalingEvalResult.ok(_eval(_root, x));
    } on _EvalAbort catch (abort) {
      return ScalingEvalResult.failed(abort.failure);
    }
  }

  static double _eval(_Node node, double x) {
    final double result;
    switch (node) {
      case _Number(:final value):
        return value;
      case _Variable():
        return x;
      case _Negate(:final operand):
        result = -_eval(operand, x);
      case _Binary(:final op, :final left, :final right):
        final a = _eval(left, x);
        final b = _eval(right, x);
        switch (op) {
          case _TokenType.plus:
            result = a + b;
          case _TokenType.minus:
            result = a - b;
          case _TokenType.star:
            result = a * b;
            if (result == 0 && a != 0 && b != 0) {
              throw const _EvalAbort(ScalingEvalFailure.underflow);
            }
          case _TokenType.slash:
            if (b == 0) {
              throw const _EvalAbort(ScalingEvalFailure.divisionByZero);
            }
            result = a / b;
            if (result == 0 && a != 0) {
              throw const _EvalAbort(ScalingEvalFailure.underflow);
            }
          case _TokenType.number ||
              _TokenType.variable ||
              _TokenType.open ||
              _TokenType.close:
            throw StateError('Not a binary operator: $op');
        }
    }
    // Checked after every operation: `1/(1e308*10*x)` would otherwise turn an
    // overflowed intermediate back into a clean-looking 0.
    if (!result.isFinite) {
      throw const _EvalAbort(ScalingEvalFailure.nonFiniteResult);
    }
    return result;
  }

  static List<_Token> _tokenise(String source) {
    final tokens = <_Token>[];
    var i = 0;
    while (i < source.length) {
      final unit = source.codeUnitAt(i);
      // ASCII blanks only. Unicode spaces (NBSP and friends) are refused like
      // any other foreign character.
      if (unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D) {
        i++;
        continue;
      }
      if (tokens.length >= maxExpressionTokens) {
        throw ScalingExpressionException(
          ExpressionParseFailure.tooManyTokens,
          i,
        );
      }
      if (_isDigit(unit) || unit == _charDot) {
        final end = _scanNumber(source, i);
        final value = _numberValue(source, i, end);
        tokens.add(_Token(_TokenType.number, i, value));
        i = end;
        continue;
      }
      final type = switch (unit) {
        0x78 => _TokenType.variable, // x
        _charPlus => _TokenType.plus,
        _charMinus => _TokenType.minus,
        0x2A => _TokenType.star,
        0x2F => _TokenType.slash,
        0x28 => _TokenType.open,
        0x29 => _TokenType.close,
        _ => null,
      };
      if (type == null) {
        throw ScalingExpressionException(
          ExpressionParseFailure.illegalCharacter,
          i,
        );
      }
      tokens.add(_Token(type, i));
      i++;
    }
    return tokens;
  }

  /// Returns the end offset of the number starting at [start].
  ///
  /// Accepts `12`, `12.`, `12.5`, `.5` and an optional `e`/`E` exponent with
  /// optional sign. The number is lexed by hand because the platform number
  /// parser also accepts signs, blanks, `NaN` and `Infinity`.
  static int _scanNumber(String source, int start) {
    var i = start;
    var digits = 0;
    while (i < source.length && _isDigit(source.codeUnitAt(i))) {
      i++;
      digits++;
    }
    if (i < source.length && source.codeUnitAt(i) == _charDot) {
      i++;
      while (i < source.length && _isDigit(source.codeUnitAt(i))) {
        i++;
        digits++;
      }
    }
    if (digits == 0) {
      throw ScalingExpressionException(
        ExpressionParseFailure.malformedNumber,
        start,
      );
    }
    if (i < source.length) {
      final unit = source.codeUnitAt(i);
      if (unit == _charLowerE || unit == _charUpperE) {
        var j = i + 1;
        if (j < source.length) {
          final sign = source.codeUnitAt(j);
          if (sign == _charPlus || sign == _charMinus) j++;
        }
        final exponentStart = j;
        while (j < source.length && _isDigit(source.codeUnitAt(j))) {
          j++;
        }
        if (j == exponentStart) {
          throw ScalingExpressionException(
            ExpressionParseFailure.malformedNumber,
            start,
          );
        }
        i = j;
      }
    }
    return i;
  }

  static double _numberValue(String source, int start, int end) {
    var text = source.substring(start, end);
    // `.5` and `5.` are common in definition files but are not what the
    // platform parser guarantees to accept, so they are made canonical.
    if (text.startsWith('.')) text = '0$text';
    text = text.replaceFirst(RegExp(r'\.(?=$|[eE])'), '.0');
    final value = double.tryParse(text);
    if (value == null ||
        !value.isFinite ||
        (value == 0 &&
            RegExp(r'[1-9]').hasMatch(text.split(RegExp('[eE]')).first))) {
      throw ScalingExpressionException(
        ExpressionParseFailure.malformedNumber,
        start,
      );
    }
    return value;
  }

  @override
  String toString() => 'ScalingExpression($source)';
}

final class _Parser {
  final List<_Token> _tokens;
  final int _endOffset;
  var _position = 0;
  var _depth = 0;

  _Parser(this._tokens, this._endOffset);

  _Token? get _peek => _position < _tokens.length ? _tokens[_position] : null;

  _Node parseAll() {
    final node = _expression();
    final rest = _peek;
    if (rest != null) {
      throw ScalingExpressionException(
        rest.type == _TokenType.close
            ? ExpressionParseFailure.unbalancedParenthesis
            : ExpressionParseFailure.unexpectedToken,
        rest.offset,
      );
    }
    return node;
  }

  _Node _expression() {
    var left = _term();
    while (true) {
      final next = _peek;
      if (next == null ||
          (next.type != _TokenType.plus && next.type != _TokenType.minus)) {
        return left;
      }
      _position++;
      left = _Binary(next.type, left, _term());
    }
  }

  _Node _term() {
    var left = _unary();
    while (true) {
      final next = _peek;
      if (next == null ||
          (next.type != _TokenType.star && next.type != _TokenType.slash)) {
        return left;
      }
      _position++;
      left = _Binary(next.type, left, _unary());
    }
  }

  /// Every recursion (a sign or a parenthesis) passes through here, so this
  /// one counter bounds the parser's and the evaluator's stack depth.
  void _enter(int offset) {
    _depth++;
    if (_depth > maxExpressionDepth) {
      throw ScalingExpressionException(ExpressionParseFailure.tooDeep, offset);
    }
  }

  _Node _unary() {
    final next = _peek;
    if (next != null &&
        (next.type == _TokenType.plus || next.type == _TokenType.minus)) {
      _position++;
      _enter(next.offset);
      final operand = _unary();
      _depth--;
      return next.type == _TokenType.minus ? _Negate(operand) : operand;
    }
    return _primary();
  }

  _Node _primary() {
    final token = _peek;
    if (token == null) {
      throw ScalingExpressionException(
        ExpressionParseFailure.unexpectedEnd,
        _endOffset,
      );
    }
    _position++;
    switch (token.type) {
      case _TokenType.number:
        return _Number(token.number);
      case _TokenType.variable:
        return const _Variable();
      case _TokenType.open:
        _enter(token.offset);
        final inner = _expression();
        final close = _peek;
        if (close == null || close.type != _TokenType.close) {
          throw ScalingExpressionException(
            ExpressionParseFailure.unbalancedParenthesis,
            close?.offset ?? _endOffset,
          );
        }
        _position++;
        _depth--;
        return inner;
      case _TokenType.close:
        throw ScalingExpressionException(
          ExpressionParseFailure.unbalancedParenthesis,
          token.offset,
        );
      case _TokenType.plus ||
          _TokenType.minus ||
          _TokenType.star ||
          _TokenType.slash:
        throw ScalingExpressionException(
          ExpressionParseFailure.unexpectedToken,
          token.offset,
        );
    }
  }
}

/// The pair of formulas of one scaling: raw to engineering value, and the
/// definition's own inverse when it supplies one.
///
/// An inverse is never derived here, numerically or symbolically. RomRaider
/// approximates a missing `to_byte` by bisection (RomRaider@9ee89f86
/// `src/main/java/com/romraider/maps/Scale.java:79-109`); a search that
/// converges on a non-monotonic formula writes a wrong raw value, so a
/// scaling without a supplied inverse is read-only instead.
final class Scaling {
  final ScalingExpression forward;
  final ScalingExpression? inverse;

  const Scaling({required this.forward, this.inverse});

  bool get hasInverse => inverse != null;

  ScalingEvalResult toEngineering(num raw) => forward.evaluate(raw.toDouble());

  ScalingEvalResult toRaw(double engineering) {
    final expression = inverse;
    if (expression == null) {
      return const ScalingEvalResult.failed(ScalingEvalFailure.noInverse);
    }
    return expression.evaluate(engineering);
  }

  /// `inverse(forward(raw)) - raw`: how far the definition's two formulas are
  /// from being each other's inverse at [raw], in raw units.
  ScalingEvalResult roundTripError(num raw) {
    final engineering = toEngineering(raw);
    final value = engineering.value;
    if (value == null) return engineering;
    final back = toRaw(value);
    final rawBack = back.value;
    if (rawBack == null) return back;
    final error = rawBack - raw.toDouble();
    if (!error.isFinite) {
      return const ScalingEvalResult.failed(ScalingEvalFailure.nonFiniteResult);
    }
    return ScalingEvalResult.ok(error);
  }

  /// Whether the two formulas agree at every one of [rawSamples] to within
  /// [toleranceFor] of that sample.
  ///
  /// A sample where either formula cannot be evaluated counts as
  /// disagreement: an edit to that cell could not be checked, and a formula
  /// pair that only works on part of the raw range is not one to write with.
  bool inverseAgrees(
    List<num> rawSamples,
    double Function(num raw) toleranceFor,
  ) {
    if (rawSamples.length > maxInverseSamples) {
      throw ArgumentError.value(
        rawSamples.length,
        'rawSamples',
        'More than $maxInverseSamples samples.',
      );
    }
    if (inverse == null || rawSamples.isEmpty) return false;
    for (final raw in rawSamples) {
      final error = roundTripError(raw).value;
      if (error == null || error.abs() > toleranceFor(raw)) return false;
    }
    return true;
  }
}
