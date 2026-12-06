import 'dart:convert';

import 'package:cineshow/core/services/live_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const cache = 'cineshow.catalog.v1';

  test('cache ilegível recupera o catálogo incluído no app', () async {
    SharedPreferences.setMockInitialValues({});
    final bundled = await LiveCatalog().cached();
    expect(bundled, isNotEmpty);
    SharedPreferences.setMockInitialValues({cache: '{"damaged"'});
    final loaded = await LiveCatalog().cached();
    expect(loaded.map((i) => i.id), bundled.map((i) => i.id));
  });

  test('uma ficha local inválida não apaga as demais', () async {
    SharedPreferences.setMockInitialValues({
      cache: jsonEncode([
        {'id': 'invalid', 'title': 123},
        {'id': 'valid', 'title': 'Título preservado', 'kind': 'series'},
        null,
      ]),
    });
    expect((await LiveCatalog().cached()).map((i) => i.id), ['valid']);
  });
}
