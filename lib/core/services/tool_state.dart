import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// The persisted ids used by the toolbox shell.
class ToolStateStore {
  static const int maxRecent = 12;

  ToolStateStore({File? storageFile, Directory? storageDirectory})
      : _storageFile = storageFile == null && _isFlutterTest
            ? null
            : storageFile ?? _defaultStorageFile(storageDirectory);

  static const bool _isFlutterTest = bool.fromEnvironment('FLUTTER_TEST');

  final File? _storageFile;
  final ValueNotifier<Set<String>> favorites =
      ValueNotifier<Set<String>>(Set<String>.unmodifiable(<String>{}));
  final ValueNotifier<List<String>> recent =
      ValueNotifier<List<String>>(List<String>.unmodifiable(<String>[]));

  Future<void> _pending = Future<void>.value();

  /// Loads persisted state. Missing, malformed, or inaccessible state is empty.
  Future<void> load() {
    return _enqueue(() async {
      final _ToolStateSnapshot snapshot = await _readSnapshot();
      favorites.value = snapshot.favorites;
      recent.value = snapshot.recent;
    });
  }

  /// Toggles one favorite id and best-effort persists the resulting state.
  Future<void> toggleFavorite(String toolId) {
    return _enqueue(() async {
      final String? id = _normalizeId(toolId);
      if (id == null) return;

      final Set<String> next = <String>{...favorites.value};
      if (!next.remove(id)) next.add(id);
      favorites.value = Set<String>.unmodifiable(next);
      await _writeSnapshot();
    });
  }

  /// Records an id at the front of recent history, capped at [maxRecent].
  Future<void> recordRecent(String toolId) {
    return _enqueue(() async {
      final String? id = _normalizeId(toolId);
      if (id == null) return;

      final List<String> next = <String>[...recent.value]..remove(id);
      next.insert(0, id);
      if (next.length > maxRecent) {
        next.removeRange(maxRecent, next.length);
      }
      recent.value = List<String>.unmodifiable(next);
      await _writeSnapshot();
    });
  }

  /// Clears recent history and best-effort persists the resulting state.
  Future<void> clearRecent() {
    return _enqueue(() async {
      recent.value = const <String>[];
      await _writeSnapshot();
    });
  }

  void dispose() {
    favorites.dispose();
    recent.dispose();
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final Future<void> operation = _pending.then<void>((_) async {
      try {
        await action();
      } catch (_) {
        // Persistence is best effort. Keep the in-memory state usable.
      }
    });
    _pending = operation;
    return operation;
  }

  Future<_ToolStateSnapshot> _readSnapshot() async {
    if (_storageFile == null) return _ToolStateSnapshot.empty;
    try {
      if (!await _storageFile!.exists()) return _ToolStateSnapshot.empty;

      final Object? decoded = jsonDecode(await _storageFile!.readAsString());
      if (decoded is! Map) return _ToolStateSnapshot.empty;
      final Map<Object?, Object?> values = Map<Object?, Object?>.from(decoded);
      return _ToolStateSnapshot(
        favorites: _decodeFavorites(values['favorites']),
        recent: _decodeRecent(values['recent']),
      );
    } catch (_) {
      return _ToolStateSnapshot.empty;
    }
  }

  Future<void> _writeSnapshot() async {
    if (_storageFile == null) return;
    final List<String> favoriteIds = favorites.value.toList()..sort();
    final String contents = jsonEncode(<String, Object>{
      'favorites': favoriteIds,
      'recent': recent.value,
    });
    await _storageFile!.parent.create(recursive: true);
    await _storageFile!.writeAsString(contents, flush: true);
  }

  static Set<String> _decodeFavorites(Object? raw) {
    if (raw is! List) return <String>{};

    final Set<String> ids = <String>{};
    for (final Object? value in raw) {
      final String? id = value is String ? _normalizeId(value) : null;
      if (id != null) ids.add(id);
    }
    return Set<String>.unmodifiable(ids);
  }

  static List<String> _decodeRecent(Object? raw) {
    if (raw is! List) return const <String>[];

    final List<String> ids = <String>[];
    for (final Object? value in raw) {
      final String? id = value is String ? _normalizeId(value) : null;
      if (id == null || ids.contains(id)) continue;
      ids.add(id);
      if (ids.length == maxRecent) break;
    }
    return List<String>.unmodifiable(ids);
  }

  static String? _normalizeId(String raw) {
    final String id = raw.trim();
    return id.isEmpty ? null : id;
  }

  static File _defaultStorageFile(Directory? storageDirectory) {
    final Directory directory =
        storageDirectory ?? _defaultStorageDirectory();
    return File(
      '${directory.path}${Platform.pathSeparator}tool_state.json',
    );
  }

  static Directory _defaultStorageDirectory() {
    final Map<String, String> environment = Platform.environment;
    final String? appData = environment['APPDATA'];
    if (appData != null && appData.trim().isNotEmpty) {
      return Directory(
        '$appData${Platform.pathSeparator}netrix',
      );
    }

    final String? stateHome = environment['XDG_STATE_HOME'];
    if (stateHome != null && stateHome.trim().isNotEmpty) {
      return Directory(
        '$stateHome${Platform.pathSeparator}netrix',
      );
    }

    final String? home =
        environment['HOME'] ?? environment['USERPROFILE'];
    if (home != null && home.trim().isNotEmpty) {
      return Directory(
        '$home${Platform.pathSeparator}.netrix',
      );
    }

    return Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}netrix',
    );
  }
}

class _ToolStateSnapshot {
  const _ToolStateSnapshot({required this.favorites, required this.recent});

  static const _ToolStateSnapshot empty = _ToolStateSnapshot(
    favorites: <String>{},
    recent: <String>[],
  );

  final Set<String> favorites;
  final List<String> recent;
}
