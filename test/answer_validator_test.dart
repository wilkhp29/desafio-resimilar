import 'package:flutter_test/flutter_test.dart';
import 'package:resimilar_challenge/domain/profile/answer_validator.dart';

void main() {
  const validator = AnswerValidator();
  final single = {
    'type': 'single_choice',
    'options': [
      {'code': 'a'},
      {'code': 'b'},
    ],
  };
  final numeric = {'type': 'numeric', 'min': 0, 'max': 20, 'step': 2};

  test(
    'accepts a valid single choice and reports missing/duplicate values',
    () {
      expect(
        validator.validate(single, {
          'self': ['a'],
          'accepted': ['a', 'b'],
        }),
        isNull,
      );
      expect(
        validator.validate(single, {
          'self': ['a', 'b'],
          'accepted': ['a'],
        }),
        isNotNull,
      );
      expect(
        validator.validate(single, {
          'self': ['a'],
          'accepted': [],
        }),
        isNotNull,
      );
      expect(
        validator.validate(single, {
          'self': ['a'],
          'accepted': ['a', 'a'],
        }),
        isNotNull,
      );
    },
  );

  test('validates numeric limits, order and step', () {
    expect(
      validator.validate(numeric, {
        'self': 6,
        'accepted': {'min': 2, 'max': 10},
      }),
      isNull,
    );
    expect(
      validator.validate(numeric, {
        'self': 7,
        'accepted': {'min': 2, 'max': 10},
      }),
      isNotNull,
    );
    expect(
      validator.validate(numeric, {
        'self': 22,
        'accepted': {'min': 2, 'max': 10},
      }),
      isNotNull,
    );
    expect(
      validator.validate(numeric, {
        'self': 6,
        'accepted': {'min': 12, 'max': 10},
      }),
      isNotNull,
    );
  });
}
