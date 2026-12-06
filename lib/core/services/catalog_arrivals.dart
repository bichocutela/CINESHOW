import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/media_item.dart';

/// Home order, not a release date or a claim of availability at a provider.
/// Items from the last locally verified refresh remain prominent after reopening.
class CatalogArrivals {
  static const key = 'cineshow.home-arrivals.v2';
  static const maxSavedTitles = 4000;

  static String identity(MediaItem item) =>
      '${item.kind}:${item.title.toLowerCase().trim()}:${item.year}';

  Future<Map<String, int>> _read(SharedPreferences prefs) async {
    try {
      final raw = jsonDecode(prefs.getString(key) ?? '{}');
      if (raw is! Map) return {};
      return {
        for (final entry in raw.entries)
          if (entry.key is String &&
              entry.value is int &&
              (entry.value as int) >= 0)
            entry.key as String: entry.value as int,
      };
    } catch (_) {
      return {};
    }
  }

  Future<List<MediaItem>> sortCached(List<MediaItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _sort(items, await _read(prefs));
    } catch (_) {
      return items;
    }
  }

  Future<List<MediaItem>> recordAndSort(
    List<MediaItem> items, {
    required List<MediaItem> previous,
    required List<MediaItem> received,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = await _read(prefs);
      // Previously cached and paged titles must never be labeled as arrivals
      // on the first refresh of an installation or after a migration.
      final baseline = <String>{
        ...previous.map(identity),
        if (previous.isEmpty) ...items.map(identity),
      };
      bool changed = false;
      for (final id in baseline) {
        if (data.containsKey(id)) continue;
        data[id] = 0;
        changed = true;
      }
      final generation = data.values.fold(0, (max, n) => n > max ? n : max) + 1;
      for (final item in received) {
        final id = identity(item);
        if (data.containsKey(id)) continue;
        data[id] = generation;
        changed = true;
      }
      if (changed) {
        final entries = data.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        await prefs.setString(
          key,
          jsonEncode(Map.fromEntries(entries.take(maxSavedTitles))),
        );
      }
      return _sort(items, data);
    } catch (_) {
      // Preference failures must not suppress the fresh provider order.
      return items;
    }
  }

  List<MediaItem> _sort(List<MediaItem> items, Map<String, int> data) {
    final indexed = items.indexed.toList()
      ..sort((a, b) {
        final order = (data[identity(b.$2)] ?? 0).compareTo(
          data[identity(a.$2)] ?? 0,
        );
        return order == 0 ? a.$1.compareTo(b.$1) : order;
      });
    return indexed.map((entry) => entry.$2).toList();
  }
}

/// Retains the old catalogue while offline; on a partial response, preserves
/// only cached records from failed sources (or the general API fallback).
/// Locally loaded lower pages remain available without pinning the old hero.
List<MediaItem> reconcileHomeCatalog({
  required List<MediaItem> previous,
  required List<MediaItem> received,
  required List<MediaItem> paged,
  required List<String> failures,
  required List<MediaItem> Function(List<MediaItem>) merge,
}) {
  if (received.isEmpty) return previous;
  final failed = failures.toSet();
  final retained = failed.contains('API')
      ? previous
      : previous.where(
          (item) =>
              item.sources.any((source) => failed.contains(source.provider)),
        );
  final current = merge(received);
  final known = current.map(CatalogArrivals.identity).toSet();
  final missing =
      retained.where((item) => !known.contains(CatalogArrivals.identity(item)));
  return appendHomePages(merge([...current, ...missing]), paged, merge);
}

/// Old lower-page records cannot overwrite fresher source URLs or metadata.
List<MediaItem> appendHomePages(List<MediaItem> snapshot, List<MediaItem> paged,
    List<MediaItem> Function(List<MediaItem>) merge) {
  final known = snapshot.map(CatalogArrivals.identity).toSet();
  return merge([
    ...snapshot,
    ...paged.where((item) => known.add(CatalogArrivals.identity(item))),
  ]);
}
