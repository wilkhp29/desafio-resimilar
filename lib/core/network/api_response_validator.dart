enum ApiResponseType {
  config,
  codeRequested,
  session,
  account,
  state,
  suggestion,
  catalogVersion,
  catalog,
  answers,
  batch,
  publishCheck,
  photoUrl,
  decision,
  step2,
  stateResult,
  report,
}

class ApiResponseValidator {
  const ApiResponseValidator();

  void validate(ApiResponseType type, dynamic value) {
    final object = _object(value);
    switch (type) {
      case ApiResponseType.config:
        _required(object, [
          'min_app_version',
          'text_scale_limit',
          'otp',
          'reasons',
          'report',
        ]);
        _number(object['text_scale_limit']);
      case ApiResponseType.codeRequested:
        _required(object, [
          'phone_masked',
          'code_length',
          'expires_in',
          'expires_at',
          'resend_after',
        ]);
        _number(object['code_length']);
      case ApiResponseType.session:
        _required(object, ['token', 'account']);
        if (object['token'] is! String ||
            object['token'].isEmpty ||
            object['account'] is! Map) {
          _bad('Invalid session response.');
        }
      case ApiResponseType.account:
        _required(object, [
          'id',
          'name',
          'age',
          'profession',
          'bio',
          'published',
          'photos',
        ]);
        if (object['photos'] is! List || object['published'] is! bool) {
          _bad('Invalid account response.');
        }
      case ApiResponseType.state:
        _required(object, ['state']);
        const allowed = {
          'suggestion',
          'pending_step',
          'wait_next_round',
          'wait_recovery',
          'wait_waitlist',
          'lock_connection',
        };
        if (!allowed.contains(object['state'])) _bad('Unknown account state.');
        if (object['state'] == 'pending_step') {
          final pending = object['pending'];
          if (pending is! Map ||
              !{'pair_id', 'decision', 'step'}.every(pending.containsKey)) {
            _bad('Invalid pending step.');
          }
        }
      case ApiResponseType.suggestion:
        _required(object, [
          'pair_id',
          'person',
          'photos',
          'indicators',
          'by_category',
          'distance',
          'items',
        ]);
        if (object['person'] is! Map ||
            object['photos'] is! List ||
            object['items'] is! List) {
          _bad('Invalid suggestion response.');
        }
      case ApiResponseType.catalogVersion:
        _required(object, ['version']);
        _number(object['version']);
      case ApiResponseType.catalog:
        _required(object, ['version', 'categories', 'items']);
        if (object['categories'] is! List || object['items'] is! List) {
          _bad('Invalid catalog response.');
        }
      case ApiResponseType.answers:
        _required(object, ['catalog_version', 'answers']);
        if (object['answers'] is! List) _bad('Invalid answers response.');
      case ApiResponseType.batch:
        _required(object, [
          'catalog_version',
          'applied',
          'rejected',
          'answers',
        ]);
        if (object['answers'] is! List || object['rejected'] is! List) {
          _bad('Invalid batch response.');
        }
      case ApiResponseType.publishCheck:
        _required(object, ['ready', 'missing']);
        if (object['ready'] is! bool || object['missing'] is! List) {
          _bad('Invalid publish check response.');
        }
      case ApiResponseType.photoUrl:
        _required(object, ['url', 'expires_at']);
      case ApiResponseType.decision:
        _required(object, ['pair_id', 'decision', 'next_step']);
      case ApiResponseType.step2:
        _required(object, ['pair_id', 'next_step']);
      case ApiResponseType.stateResult:
        _required(object, ['state']);
      case ApiResponseType.report:
        _required(object, ['report_id', 'received_at']);
    }
  }

  Map<String, dynamic> _object(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    _bad('Expected a JSON object.');
  }

  void _required(Map<String, dynamic> value, List<String> keys) {
    if (!keys.every(value.containsKey)) _bad('Missing response fields.');
  }

  void _number(dynamic value) {
    if (value is! num) _bad('Expected a numeric response field.');
  }

  Never _bad(String message) => throw FormatException(message);

  ApiResponseType? forEndpoint(String method, String path) {
    if (method == 'GET' && path == '/config') return ApiResponseType.config;
    if (method == 'POST' && path == '/auth/otp/request') {
      return ApiResponseType.codeRequested;
    }
    if (method == 'POST' && path == '/auth/otp/verify') {
      return ApiResponseType.session;
    }
    if (method == 'GET' && path == '/me') return ApiResponseType.account;
    if (method == 'GET' && path == '/me/state') return ApiResponseType.state;
    if (method == 'GET' && path == '/suggestion') {
      return ApiResponseType.suggestion;
    }
    if (method == 'GET' && path == '/catalog/version') {
      return ApiResponseType.catalogVersion;
    }
    if (method == 'GET' && path == '/catalog') return ApiResponseType.catalog;
    if (method == 'GET' && path == '/me/answers') {
      return ApiResponseType.answers;
    }
    if (method == 'PUT' && path == '/me/answers/batch') {
      return ApiResponseType.batch;
    }
    if (method == 'GET' && path == '/me/publish-check') {
      return ApiResponseType.publishCheck;
    }
    if (method == 'GET' &&
        path.startsWith('/photos/') &&
        path.endsWith('/url')) {
      return ApiResponseType.photoUrl;
    }
    if (method == 'POST' && path.endsWith('/decision')) {
      return ApiResponseType.decision;
    }
    if (method == 'POST' && path.endsWith('/step2')) {
      return ApiResponseType.step2;
    }
    if (method == 'POST' && path.endsWith('/reasons')) {
      return ApiResponseType.stateResult;
    }
    if (method == 'POST' && path.endsWith('/block')) {
      return ApiResponseType.stateResult;
    }
    if (method == 'POST' && path.endsWith('/report')) {
      return ApiResponseType.report;
    }
    return null;
  }
}
