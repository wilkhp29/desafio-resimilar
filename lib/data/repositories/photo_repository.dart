import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

import '../../core/network/api_client.dart';

class PhotoRepository {
  PhotoRepository(this.api);
  final ApiClient api;
  static final Map<String, Future<File?>> _inFlight = {};

  Future<File?> image(String id, String signedUrl, String bearer) =>
      _inFlight.putIfAbsent(id, () => _loadImage(id, signedUrl, bearer));

  Future<File?> _loadImage(String id, String signedUrl, String bearer) async {
    final directory = await getApplicationCacheDirectory();
    final file = File(p.join(directory.path, 'photo-$id.jpg'));
    if (await file.exists()) return file;
    var response = await http.get(Uri.parse(signedUrl));
    if (response.statusCode == 403) {
      final renewed =
          await api.get('/photos/$id/url', bearer: bearer)
              as Map<String, dynamic>;
      response = await http.get(Uri.parse(renewed['url'] as String));
    }
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    await file.writeAsBytes(response.bodyBytes, flush: true);
    return file;
  }

  Future<void> clearCache() async {
    _inFlight.clear();
    final directory = await getApplicationCacheDirectory();
    if (!await directory.exists()) return;
    await for (final entry in directory.list()) {
      if (entry is File && p.basename(entry.path).startsWith('photo-')) {
        await entry.delete();
      }
    }
  }
}
