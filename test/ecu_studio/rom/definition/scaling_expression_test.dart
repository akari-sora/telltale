library;

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/scaling_expression.dart';

double _eval(String source, double x) {
  final result = ScalingExpression.parse(source).evaluate(x);
  expect(result.failure, isNull, reason: '$source at $x');
  return result.value!;
}

Matcher _refused(ExpressionParseFailure reason) => throwsA(
  isA<ScalingExpressionException>().having((e) => e.reason, 'reason', reason),
);

void main() {
  test('nonzero decimal literal underflow is a parse failure', () {
    expect(
      () => ScalingExpression.parse('1e-400'),
      throwsA(
        isA<ScalingExpressionException>().having(
          (e) => e.reason,
          'reason',
          ExpressionParseFailure.malformedNumber,
        ),
      ),
    );
    expect(ScalingExpression.parse('0.0e-400').evaluate(1).value, 0);
  });
  group('evaluation vectors (expectations worked out by hand)', () {
    test('variable, literals and number spellings', () {
      expect(_eval('x', 42), 42);
      expect(_eval('7', 99), 7);
      // .5 * 9 = 4.5
      expect(_eval('x*.5', 9), 4.5);
      // "5." is 5
      expect(_eval('5.', 0), 5);
      // 1.5E2 = 150
      expect(_eval('1.5E2', 0), 150);
      // 1e-3 * 2500 = 2.5
      expect(_eval('1e-3*x', 2500), closeTo(2.5, 1e-12));
      // 2e+2 = 200
      expect(_eval('2e+2', 0), 200);
    });

    test('precedence and associativity', () {
      // 2 + (3*4) = 14, not (2+3)*4 = 20
      expect(_eval('2+3*4', 0), 14);
      expect(_eval('(2+3)*4', 0), 20);
      // (10-4)-3 = 3, not 10-(4-3) = 9
      expect(_eval('10-4-3', 0), 3);
      // (100/10)/5 = 2, not 100/(10/5) = 50
      expect(_eval('100/10/5', 0), 2);
      // 8/2*4 = (8/2)*4 = 16
      expect(_eval('8/2*4', 0), 16);
    });

    test('unary sign', () {
      // -3 + 1 = -2
      expect(_eval('-x+1', 3), -2);
      // 2 * (-4) = -8
      expect(_eval('2*-x', 4), -8);
      expect(_eval('--x', 5), 5);
      expect(_eval('+x', 5), 5);
      // -(3+4) = -7
      expect(_eval('-(x+4)', 3), -7);
      // (6-32)/-2 = 13
      expect(_eval('(x-32)/-2', 6), 13);
    });

    test('typical definition shapes', () {
      // 100 degC -> 100*1.8+32 = 212 degF
      expect(_eval('(x*1.8)+32', 100), closeTo(212, 1e-9));
      // (800-760)*0.02 = 0.8
      expect(_eval('(x-760)*.02', 800), closeTo(0.8, 1e-12));
      // blanks are ignored
      expect(_eval(' x\t+ 1\n', 1), 2);
    });

    test('usesVariable distinguishes a constant formula', () {
      expect(ScalingExpression.parse('3+4').usesVariable, isFalse);
      expect(ScalingExpression.parse('3+x').usesVariable, isTrue);
    });
  });

  group('evaluation failures are typed, never NaN or infinity', () {
    test('division by zero', () {
      final direct = ScalingExpression.parse('8/x').evaluate(0);
      expect(direct.value, isNull);
      expect(direct.failure, ScalingEvalFailure.divisionByZero);
      // x - 4 = 0 at x = 4
      final nested = ScalingExpression.parse('x/(x-4)').evaluate(4);
      expect(nested.failure, ScalingEvalFailure.divisionByZero);
      // 0/0 would be NaN
      expect(
        ScalingExpression.parse('(x-x)/(x-x)').evaluate(3).failure,
        ScalingEvalFailure.divisionByZero,
      );
    });

    test('a nonzero product or quotient that rounds to zero fails', () {
      for (final formula in ['x*1e-300', 'x/1e300']) {
        expect(
          ScalingExpression.parse(formula).evaluate(1e-300).failure?.name,
          'underflow',
        );
        expect(ScalingExpression.parse(formula).evaluate(0).value, 0);
      }
    });

    test('overflow of the final result', () {
      // 1e308 * 100 overflows a double
      final result = ScalingExpression.parse('1e308*x').evaluate(100);
      expect(result.value, isNull);
      expect(result.failure, ScalingEvalFailure.nonFiniteResult);
    });

    test('overflow of an intermediate that would divide back to 0', () {
      // 1e308*10*10 is infinite; 1/infinity would read as a clean 0.
      final result = ScalingExpression.parse('1/(1e308*x*10)').evaluate(10);
      expect(result.value, isNull);
      expect(result.failure, ScalingEvalFailure.nonFiniteResult);
    });

    test('non-finite input', () {
      final expression = ScalingExpression.parse('x');
      expect(
        expression.evaluate(double.nan).failure,
        ScalingEvalFailure.nonFiniteInput,
      );
      expect(
        expression.evaluate(double.infinity).failure,
        ScalingEvalFailure.nonFiniteInput,
      );
    });
  });

  group('refusal list', () {
    test('identifiers, calls and other operators', () {
      for (final source in [
        'y',
        'X',
        'sin(x)',
        'BitWise(x,1)',
        'pi*x',
        'x;1',
        'x=1',
        'x==1',
        'x^2',
        'x%2',
        'x,1',
        '"x"',
        "'x'",
        'x&1',
        'x|1',
        'x<<1',
        'x?1:2',
        '[x]',
        '{x}',
        r'$x',
        'x!',
        'NaN',
        'Infinity',
        '1f',
      ]) {
        expect(
          () => ScalingExpression.parse(source),
          _refused(ExpressionParseFailure.illegalCharacter),
          reason: source,
        );
      }
    });

    test('unicode look-alikes and foreign blanks', () {
      for (final source in [
        'x\u00D72', // multiplication sign
        'x\u22121', // minus sign
        'x\u22152', // division slash
        '\uFF58', // fullwidth x
        '\u0445', // cyrillic ha
        'x\uFF0B1', // fullwidth plus
        '\uFF11', // fullwidth digit one
        '\u0661', // arabic-indic digit one
        'x\u00A0+1', // no-break space
        'x\u2003+1', // em space
        'x\u200B+1', // zero width space
      ]) {
        expect(
          () => ScalingExpression.parse(source),
          _refused(ExpressionParseFailure.illegalCharacter),
          reason: source.codeUnits.toString(),
        );
      }
    });

    test('malformed numbers', () {
      for (final source in ['.', '1e', '1e+', '1e-', 'x+.', '1e999']) {
        expect(
          () => ScalingExpression.parse(source),
          _refused(ExpressionParseFailure.malformedNumber),
          reason: source,
        );
      }
    });

    test('no implicit multiplication or juxtaposition', () {
      // "0x10" lexes as 0, x, 10: a hex literal is not a number here.
      for (final source in [
        '2x',
        'x x',
        'x(1)',
        '(x)(x)',
        '1..2',
        '1 2',
        '0x10',
      ]) {
        expect(
          () => ScalingExpression.parse(source),
          _refused(ExpressionParseFailure.unexpectedToken),
          reason: source,
        );
      }
    });

    test('structure errors', () {
      expect(
        () => ScalingExpression.parse(''),
        _refused(ExpressionParseFailure.empty),
      );
      expect(
        () => ScalingExpression.parse(' \t '),
        _refused(ExpressionParseFailure.empty),
      );
      expect(
        () => ScalingExpression.parse('x+'),
        _refused(ExpressionParseFailure.unexpectedEnd),
      );
      expect(
        () => ScalingExpression.parse('*x'),
        _refused(ExpressionParseFailure.unexpectedToken),
      );
      expect(
        () => ScalingExpression.parse('x*/2'),
        _refused(ExpressionParseFailure.unexpectedToken),
      );
      for (final source in ['(x', 'x)', '()', '((x)', ')x(']) {
        expect(
          () => ScalingExpression.parse(source),
          _refused(ExpressionParseFailure.unbalancedParenthesis),
          reason: source,
        );
      }
    });

    test('the exception reports where parsing stopped', () {
      expect(
        () => ScalingExpression.parse('x+sin(x)'),
        throwsA(
          isA<ScalingExpressionException>().having(
            (e) => e.offset,
            'offset',
            2,
          ),
        ),
      );
    });
  });

  group('caps', () {
    test('input length', () {
      final atCap = '${' ' * 255}x';
      expect(atCap.length, 256);
      expect(_eval(atCap, 3), 3);
      expect(
        () => ScalingExpression.parse(' $atCap'),
        _refused(ExpressionParseFailure.tooLong),
      );
    });

    test('token count', () {
      // "-x" then 63 times "+x": 1 + 64 + 63 = 128 tokens.
      final atCap = '-x${'+x' * 63}';
      // -5 + 63*5 = 310
      expect(_eval(atCap, 5), 310);
      // One more "+x" makes 130 tokens while staying under the length cap.
      final over = '$atCap+x';
      expect(over.length, lessThan(256));
      expect(
        () => ScalingExpression.parse(over),
        _refused(ExpressionParseFailure.tooManyTokens),
      );
    });

    test('parenthesis depth', () {
      String nested(int depth) => '${'(' * depth}x${')' * depth}';
      expect(_eval(nested(32), 9), 9);
      expect(
        () => ScalingExpression.parse(nested(33)),
        _refused(ExpressionParseFailure.tooDeep),
      );
    });

    test('unary sign chains count toward depth', () {
      // 32 minus signs: an even number, so the value is x itself.
      expect(_eval('${'-' * 32}x', 4), 4);
      expect(
        () => ScalingExpression.parse('${'-' * (33)}x'),
        _refused(ExpressionParseFailure.tooDeep),
      );
      // 20 signs inside 20 parentheses is 40 levels.
      expect(
        () => ScalingExpression.parse('${'(-' * 20}x${')' * 20}'),
        _refused(ExpressionParseFailure.tooDeep),
      );
    });

    test('depth is released when a group closes', () {
      // 40 signed factors, each one level deep: more than the depth cap in
      // total, never more than one at a time. With x = -1 every "-x" is 1,
      // so the product is x itself.
      final source = 'x${'*-x' * 40}';
      expect(_eval(source, -1), -1);
    });
  });

  group('Scaling', () {
    Scaling scaling(String forward, [String? inverse]) => Scaling(
      forward: ScalingExpression.parse(forward),
      inverse: inverse == null ? null : ScalingExpression.parse(inverse),
    );

    test('forward and supplied inverse', () {
      final s = scaling('x*2', 'x/2');
      // 7 -> 14 -> 7
      expect(s.toEngineering(7).value, 14);
      expect(s.toRaw(14).value, 7);
      expect(s.roundTripError(7).value, 0);
    });

    test('no inverse means no raw value, not a derived one', () {
      final s = scaling('x*2');
      expect(s.hasInverse, isFalse);
      expect(s.toRaw(14).value, isNull);
      expect(s.toRaw(14).failure, ScalingEvalFailure.noInverse);
      expect(s.roundTripError(7).failure, ScalingEvalFailure.noInverse);
      expect(s.inverseAgrees([1, 2], (_) => 0.5), isFalse);
    });

    test('roundTripError exposes a disagreeing pair', () {
      // forward 7 -> 14, inverse 14/2+1 = 8, error 8-7 = 1
      final s = scaling('x*2', 'x/2+1');
      expect(s.roundTripError(7).value, 1);
      expect(s.inverseAgrees([7], (_) => 0.5), isFalse);
      // The same pair passes only if the tolerance is loosened to the error.
      expect(s.inverseAgrees([7], (_) => 1.0), isTrue);
    });

    test('a sample that cannot be evaluated counts as disagreement', () {
      // 100/1 = 100 -> 100/100 = 1 and 100/2 = 50 -> 100/50 = 2 agree.
      final s = scaling('100/x', '100/x');
      expect(s.inverseAgrees([1, 2], (_) => 0.5), isTrue);
      // At raw 0 the forward expression divides by zero.
      expect(s.roundTripError(0).failure, ScalingEvalFailure.divisionByZero);
      expect(s.inverseAgrees([0, 1, 2], (_) => 0.5), isFalse);
    });

    test('sample count is bounded', () {
      final s = scaling('x', 'x');
      expect(s.inverseAgrees(List<num>.filled(1024, 1), (_) => 0.5), isTrue);
      expect(
        () => s.inverseAgrees(List<num>.filled(1025, 1), (_) => 0.5),
        throwsArgumentError,
      );
    });
  });
}
