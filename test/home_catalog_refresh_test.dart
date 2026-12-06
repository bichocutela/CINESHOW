import 'dart:async';
import 'dart:convert';

import 'package:cineshow/core/models/media_item.dart';
import 'package:cineshow/core/services/catalog_arrivals.dart';
import 'package:cineshow/core/services/live_catalog.dart';
import 'package:cineshow/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

MediaItem movie(String title,
        {String provider = 'rtfilmes', String suffix = ''}) =>
    MediaItem(
        id: title,
        title: title,
        description: '',
        genre: '',
        year: 2026,
        durationMinutes: 0,
        sources: [
          MediaSource(
              provider: provider,
              sourceId: title,
              pageUrl:
                  'https://example.org/${Uri.encodeComponent(title)}$suffix')
        ]);

class _ScriptedCatalog extends LiveCatalog {
  final initial = movie('Filme antigo');
  final first = Completer<CatalogResult>();
  final following = Completer<List<Map<String, dynamic>>>();
  int calls = 0;
  int followedCalls = 0;
  @override
  Future<List<MediaItem>> cached() async => [initial];

  @override
  Future<CatalogResult> refresh({String? query}) {
    calls++;
    if (calls == 1) return first.future;
    if (calls == 2) {
      return Future.value(CatalogResult([initial, movie('Filme novo')], []));
    }
    return Future.value(const CatalogResult([], ['Conexão']));
  }

  @override
  Future<List<Map<String, dynamic>>> episodes(MediaSource source) {
    followedCalls++;
    return following.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('incoming catalog wins and keeps only failed sources and loaded pages',
      () {
    final catalog = LiveCatalog();
    final previous = [
      movie('Reordenado', suffix: '/velho'),
      movie('Removido'),
      movie('Fonte indisponível', provider: 'amyflix')
    ];
    final next = reconcileHomeCatalog(
        previous: previous,
        received: [movie('Recente'), movie('Reordenado', suffix: '/novo')],
        paged: [movie('Página 2'), movie('Reordenado', suffix: '/paginado')],
        failures: ['amyflix'],
        merge: catalog.mergeItems);
    expect(next.map((item) => item.title),
        ['Recente', 'Reordenado', 'Fonte indisponível', 'Página 2']);
    expect(next[1].sources.single.pageUrl, endsWith('/novo'));
    expect(
        reconcileHomeCatalog(
            previous: previous,
            received: [],
            paged: [],
            failures: ['Conexão'],
            merge: catalog.mergeItems),
        same(previous));
  });

  test('observed arrivals keep their rank after unchanged refresh and reopen',
      () async {
    SharedPreferences.setMockInitialValues({});
    final first = [movie('A'), movie('B')];
    final next = [movie('A'), movie('B'), movie('C')];
    final arrivals = CatalogArrivals();
    final ordered =
        await arrivals.recordAndSort(next, previous: first, received: next);
    expect(ordered.map((item) => item.title), ['C', 'A', 'B']);
    final sameFeed =
        await arrivals.recordAndSort(next, previous: ordered, received: next);
    expect(sameFeed.map((item) => item.title), ['C', 'A', 'B']);
    expect((await CatalogArrivals().sortCached(next)).map((item) => item.title),
        ['C', 'A', 'B']);
  });

  testWidgets('manual refresh promotes a new hero while chapter sync is busy',
      (tester) async {
    final catalog = _ScriptedCatalog();
    SharedPreferences.setMockInitialValues({
      'cineshow.notices.watch.v1': jsonEncode([
        {
          'item': catalog.initial.toJson(),
          'source': catalog.initial.sources.single.toJson()
        }
      ])
    });
    await tester.pumpWidget(MaterialApp(home: ShellPage(catalog: catalog)));
    await tester.pumpAndSettle();
    expect(tester.widget<HeroCard>(find.byType(HeroCard)).item.title,
        'Filme antigo');
    expect(catalog.calls, 1);

    final joined = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pump();
    expect(catalog.calls, 1);
    catalog.first.complete(CatalogResult([catalog.initial], []));
    await tester.pumpAndSettle();
    await joined;
    expect(catalog.followedCalls, 1);

    await tester.tap(find.byTooltip('Atualizar catálogo'));
    await tester.pumpAndSettle();
    expect(catalog.calls, 2);
    expect(tester.widget<HeroCard>(find.byType(HeroCard)).item.title,
        'Filme novo');

    await tester.tap(find.byTooltip('Atualizar catálogo'));
    await tester.pumpAndSettle();
    expect(catalog.calls, 3);
    expect(tester.widget<HeroCard>(find.byType(HeroCard)).item.title,
        'Filme novo');
    expect(find.text('Atualização incompleta'), findsOneWidget);
    catalog.following.complete([]);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
