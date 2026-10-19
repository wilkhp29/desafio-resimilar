import 'package:connectivity_plus/connectivity_plus.dart';

import '../../core/network/api_client.dart';
import '../../core/session/session_store.dart';
import '../local/local_database.dart';
import 'photo_repository.dart';

class ResimilarRepository {
  ResimilarRepository(
    this.api,
    this.session,
    this.local, {
    String? initialToken,
  }) : _token = initialToken;
  final ApiClient api;
  final SessionStore session;
  final LocalDatabase local;

  String? get token => _token;
  String? _token;
  Future<bool> restore() async {
    _token = await session.readToken();
    return _token != null;
  }

  Future<Map<String, dynamic>> requestCode(
    String phone,
    String birthDate,
  ) async =>
      (await api.post(
            '/auth/otp/request',
            body: {'phone': phone, 'birth_date': birthDate},
          ))
          as Map<String, dynamic>;

  Future<void> verifyCode(String phone, String code) async {
    final response =
        await api.post('/auth/otp/verify', body: {'phone': phone, 'code': code})
            as Map<String, dynamic>;
    _token = response['token'] as String;
    await session.save(_token!, phone);
  }

  Future<void> logout() async {
    try {
      await api.post('/auth/logout', bearer: _token);
    } finally {
      _token = null;
      await session.clear();
      await local.clearAccountData();
      await PhotoRepository(api).clearCache();
    }
  }

  Future<Map<String, dynamic>> config() async =>
      (await api.get('/config')) as Map<String, dynamic>;
  Future<Map<String, dynamic>> state() async =>
      (await api.get('/me/state', bearer: _token)) as Map<String, dynamic>;
  Future<Map<String, dynamic>> me() async {
    try {
      final profile =
          (await api.get('/me', bearer: _token)) as Map<String, dynamic>;
      await local.saveProfile(profile);
      return profile;
    } on ApiFailure catch (error) {
      if (!error.isOffline) rethrow;
      return await local.readProfile() ?? (throw error);
    }
  }

  Future<Map<String, dynamic>> suggestion() async {
    final data =
        (await api.get('/suggestion', bearer: _token)) as Map<String, dynamic>;
    await local.saveSuggestion(data);
    return data;
  }

  Future<Map<String, dynamic>> catalog() async {
    try {
      final remoteVersion =
          (await api.get('/catalog/version', bearer: _token))
              as Map<String, dynamic>;
      final version = remoteVersion['version'] as int;
      if (await local.catalogVersion() != version) {
        final fresh =
            (await api.get('/catalog', bearer: _token)) as Map<String, dynamic>;
        await local.saveCatalog(fresh['version'] as int, fresh);
      }
    } on ApiFailure catch (error) {
      if (!error.isOffline) rethrow;
    }
    return await local.readCatalog() ??
        (throw const ApiFailure(0, 'offline_catalog_missing', ''));
  }

  Future<List<Map<String, dynamic>>> answers() async {
    try {
      final response =
          (await api.get('/me/answers', bearer: _token))
              as Map<String, dynamic>;
      final list = (response['answers'] as List).cast<Map<String, dynamic>>();
      await local.replaceAnswers(list);
      return list;
    } on ApiFailure catch (error) {
      if (!error.isOffline) rethrow;
      return local.readAnswers();
    }
  }

  Future<void> queueAnswer(String code, Map<String, dynamic> fields) =>
      local.queueChange(code, fields);
  Future<Map<String, dynamic>?> syncAnswers({int retry = 0}) async {
    final changes = await local.queuedChanges();
    if (changes.isEmpty) return null;
    final catalog = await local.readCatalog();
    if (catalog == null) return null;
    try {
      final response =
          await api.put(
                '/me/answers/batch',
                bearer: _token,
                body: {
                  'catalog_version': catalog['version'],
                  'changes': changes,
                },
              )
              as Map<String, dynamic>;
      await local.acknowledgeChanges(changes);
      await local.replaceAnswers(
        (response['answers'] as List? ?? const []).cast<Map<String, dynamic>>(),
      );
      return response;
    } on ApiFailure catch (error) {
      if (error.status == 409 &&
          error.code == 'catalog_outdated' &&
          retry == 0) {
        final fresh =
            (await api.get('/catalog', bearer: _token)) as Map<String, dynamic>;
        await local.saveCatalog(fresh['version'] as int, fresh);
        return syncAnswers(retry: 1);
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> publishCheck() async =>
      (await api.get('/me/publish-check', bearer: _token))
          as Map<String, dynamic>;
  Future<void> publish() async => api.post('/me/publish', bearer: _token);

  Future<List<ConnectivityResult>> connectivity() =>
      Connectivity().checkConnectivity();

  Stream<List<ConnectivityResult>> get connectivityChanges =>
      Connectivity().onConnectivityChanged;
}
