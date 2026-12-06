import 'package:cineshow/core/services/app_updates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compara versões numericamente e não oferece downgrade', () {
    expect(UpdateRelease.isNewer('v0.2.10', '0.2.9'), isTrue);
    expect(UpdateRelease.isNewer('v0.2.1', '0.2.1'), isFalse);
    expect(UpdateRelease.isNewer('v0.2.1', '0.3.0'), isFalse);
  });
  test('resposta incompleta não derruba a busca por APK válido', () {
    final valid = <String, dynamic>{
      'name': 'CINESHOW-v0.6.7.apk',
      'browser_download_url':
          'https://github.com/bichocutela/CINESHOW/releases/download/v0.6.7/CINESHOW-v0.6.7.apk',
      'digest': 'sha256:${List.filled(64, 'a').join()}',
    };
    expect(UpdateRelease.fromGitHub({'tag_name': 7}), isNull);
    expect(
      UpdateRelease.fromGitHub({'tag_name': 'v0.6.7', 'assets': {}}),
      isNull,
    );
    expect(
      UpdateRelease.fromGitHub({
        'tag_name': 'v0.6.7',
        'assets': [
          null,
          {...valid, 'digest': 7},
          valid,
        ],
      })?.version,
      '0.6.7',
    );
    expect(UpdateRelease.isNewer('sem-versão', '0.6.6'), isFalse);
    expect(UpdateRelease.isNewer('v0.6.7-beta', '0.6.6'), isFalse);
    expect(UpdateRelease.isNewer('v0.6.7', '0.6.6+18'), isTrue);
  });
  test('só aceita APK oficial com hash e release final completo', () {
    final asset = <String, dynamic>{
      'name': 'CINESHOW-v0.2.1.apk',
      'browser_download_url':
          'https://github.com/bichocutela/CINESHOW/releases/download/v0.2.1/CINESHOW-v0.2.1.apk',
      'digest': 'sha256:${List.filled(64, 'a').join()}',
    };
    final release = <String, dynamic>{
      'tag_name': 'v0.2.1',
      'assets': [asset]
    };
    expect(UpdateRelease.fromGitHub(release)?.version, '0.2.1');
    expect(UpdateRelease.fromGitHub({...release, 'prerelease': true}), isNull);
    expect(UpdateRelease.fromGitHub({...release, 'assets': []}), isNull);
    asset['browser_download_url'] = 'https://outro-site.example/app.apk';
    expect(UpdateRelease.fromGitHub(release), isNull);
    asset['browser_download_url'] =
        'https://github.com/bichocutela/CINESHOW/releases/download/v0.2.1/CINESHOW-v0.2.1.apk';
    asset['digest'] = null;
    expect(UpdateRelease.fromGitHub(release), isNull);
  });
}
