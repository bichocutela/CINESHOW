import 'package:flutter/services.dart';

class UpdateRelease {
  const UpdateRelease(this.version, this.url, this.sha256);
  final String version;
  final String url;
  final String sha256;

  static final _version = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:\+\d+)?$');
  static final _tag = RegExp(r'^v\d+\.\d+\.\d+$');
  static final _digest = RegExp(r'^sha256:[0-9a-f]{64}$');

  static bool isReleaseTag(String tag) => _tag.hasMatch(tag);

  static bool isNewer(String candidate, String installed) {
    final a = _version.firstMatch(candidate);
    final b = _version.firstMatch(installed);
    if (a == null || b == null) return false;
    for (var i = 1; i <= 3; i++) {
      final left = int.tryParse(a[i]!);
      final right = int.tryParse(b[i]!);
      if (left == null || right == null) return false;
      if (left != right) return left > right;
    }
    return false;
  }

  static UpdateRelease? fromGitHub(Map<String, dynamic> release) {
    final tag = release['tag_name'];
    final assets = release['assets'];
    if (tag is! String ||
        !isReleaseTag(tag) ||
        release['draft'] == true ||
        release['prerelease'] == true ||
        assets is! List) {
      return null;
    }
    for (final asset in assets.whereType<Map>()) {
      if (asset['name'] != 'CINESHOW-$tag.apk') continue;
      final url = asset['browser_download_url'];
      final digest = asset['digest'];
      if (url is! String || digest is! String || !_digest.hasMatch(digest)) {
        continue;
      }
      final uri = Uri.tryParse(url);
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != 'github.com' ||
          uri.userInfo.isNotEmpty ||
          uri.hasPort ||
          uri.hasQuery ||
          uri.hasFragment ||
          uri.path !=
              '/bichocutela/CINESHOW/releases/download/$tag/CINESHOW-$tag.apk') {
        continue;
      }
      return UpdateRelease(tag.substring(1), url, digest.substring(7));
    }
    return null;
  }
}

class AppUpdates {
  static const _channel = MethodChannel('cineshow/updates');
  Future<void> start(UpdateRelease release) =>
      _channel.invokeMethod<void>('start', {
        'url': release.url,
        'version': release.version,
        'sha256': release.sha256
      });
  Future<Map<String, dynamic>> status() async => Map<String, dynamic>.from(
      await _channel.invokeMapMethod<String, dynamic>('status') ?? {});
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
  Future<String> install() async =>
      await _channel.invokeMethod<String>('install') ?? 'installer';
}
