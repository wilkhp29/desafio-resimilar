import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

import '../../core/network/api_client.dart';

class PhotoRepository {
  PhotoRepository(
    this.api, {
    http.Client? mediaClient,
    Future<Directory> Function()? cacheDirectory,
  }) : _mediaClient = mediaClient ?? http.Client(),
       _cacheDirectory = cacheDirectory ?? getApplicationCacheDirectory;
  final ApiClient api;
  final http.Client _mediaClient;
  final Future<Directory> Function() _cacheDirectory;
  static final Map<String, Future<File?>> _inFlight = {};

  Future<File?> image(String id, String signedUrl, String bearer) async {
    final current = _inFlight[id];
    if (current != null) return current;
    final pending = _loadImage(id, signedUrl, bearer);
    _inFlight[id] = pending;
    try {
      return await pending;
    } finally {
      if (identical(_inFlight[id], pending)) _inFlight.remove(id);
    }
  }

  Future<File?> _loadImage(String id, String signedUrl, String bearer) async {
    final directory = await _cacheDirectory();
    final file = File(
      p.join(directory.path, 'photo-${Uri.encodeComponent(id)}.jpg'),
    );
    if (await file.exists()) return file;
    var response = await _mediaClient.get(Uri.parse(signedUrl));
    final expired = response.statusCode == 403 && _isExpiredUrl(response.body);
    if (expired) {
      final renewed =
          await api.get(
                '/photos/${Uri.encodeComponent(id)}/url',
                bearer: bearer,
              )
              as Map<String, dynamic>;
      response = await _mediaClient.get(Uri.parse(renewed['url'] as String));
    }
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    await file.writeAsBytes(response.bodyBytes, flush: true);
    return file;
  }

  bool _isExpiredUrl(String body) {
    try {
      final error = (jsonDecode(body) as Map<String, dynamic>)['error'];
      return error == 'url_expired';
    } on FormatException {
      return false;
    } on TypeError {
      return false;
    }
  }

  Future<void> clearCache() async {
    _inFlight.clear();
    final directory = await _cacheDirectory();
    if (!await directory.exists()) return;
    await for (final entry in directory.list()) {
      if (entry is File && p.basename(entry.path).startsWith('photo-')) {
        await entry.delete();
      }
    }
  }
}
