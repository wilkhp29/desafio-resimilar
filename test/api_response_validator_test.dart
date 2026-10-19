import 'package:flutter_test/flutter_test.dart';
import 'package:resimilar_challenge/core/network/api_response_validator.dart';

void main() {
  const validator = ApiResponseValidator();

  test('maps each application endpoint to its response contract', () {
    expect(validator.forEndpoint('GET', '/me/state'), ApiResponseType.state);
    expect(
      validator.forEndpoint('GET', '/suggestion'),
      ApiResponseType.suggestion,
    );
    expect(
      validator.forEndpoint('PUT', '/me/answers/batch'),
      ApiResponseType.batch,
    );
    expect(
      validator.forEndpoint('GET', '/photos/photo-1/url'),
      ApiResponseType.photoUrl,
    );
    expect(validator.forEndpoint('GET', '/media/photo-1'), isNull);
    expect(
      validator.forEndpoint('POST', '/suggestion/pair-1/block'),
      ApiResponseType.stateResult,
    );
  });

  test(
    'accepts valid state variants and rejects malformed server payloads',
    () {
      validator.validate(ApiResponseType.state, {
        'state': 'wait_recovery',
        'recovery_until': '2026-10-26T19:27:07-03:00',
      });
      validator.validate(ApiResponseType.state, {
        'state': 'pending_step',
        'pending': {'pair_id': 'pair', 'decision': 'meet', 'step': 'step2'},
      });
      expect(
        () =>
            validator.validate(ApiResponseType.state, {'state': 'suggestion'}),
        returnsNormally,
      );
      expect(
        () =>
            validator.validate(ApiResponseType.state, {'state': 'unexpected'}),
        throwsFormatException,
      );
      expect(
        () =>
            validator.validate(ApiResponseType.suggestion, {'pair_id': 'pair'}),
        throwsFormatException,
      );
      expect(
        () => validator.validate(ApiResponseType.batch, {'answers': []}),
        throwsFormatException,
      );
    },
  );
}
