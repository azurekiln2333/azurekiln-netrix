import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The persisted ids used by the toolbox shell.
class ToolStateStore {
  static const int maxRecent = 12;
  static const String defaultThemeMode = 'system';
  static const String defaultCardDensity = 'standard';
  static const bool defaultLocalNetworkExpanded = true;
  static const MethodChannel _ohosStateChannel = MethodChannel('netrix/state');
  static final bool _isOhos = Platform.operatingSystem == 'ohos';

  ToolStateStore({File? storageFile, Directory? storageDirectory})
      : _usesOhosStorage =
            storageFile == null && storageDirectory == null && _isOhos,
        _storageFile = storageFile == null &&
                (_isFlutterTest || (storageDirectory == null && _isOhos))
            ? null
            : storageFile ?? _defaultStorageFile(storageDirectory),
        _fallbackStorageFile = storageFile == null &&
                storageDirectory == null &&
                !_isFlutterTest &&
                !_isOhos
            ? _localFallbackFile()
            : null;

  static const bool _isFlutterTest = bool.fromEnvironment('FLUTTER_TEST');

  final bool _usesOhosStorage;
  final File? _storageFile;
  final File? _fallbackStorageFile;
  final ValueNotifier<Set<String>> favorites =
      ValueNotifier<Set<String>>(Set<String>.unmodifiable(<String>{}));
  final ValueNotifier<List<String>> recent =
      ValueNotifier<List<String>>(List<String>.unmodifiable(<String>[]));
  final ValueNotifier<String> themeMode =
      ValueNotifier<String>(defaultThemeMode);
  final ValueNotifier<String> cardDensity =
      ValueNotifier<String>(defaultCardDensity);
  final ValueNotifier<bool> localNetworkExpanded =
      ValueNotifier<bool>(defaultLocalNetworkExpanded);

  Future<void> _pending = Future<void>.value();

  /// Loads persisted state. Missing, malformed, or inaccessible state is empty.
  Future<void> load() {
    return _enqueue(() async {
      final _ToolStateSnapshot snapshot = await _readSnapshot();
      favorites.value = snapshot.favorites;
      recent.value = snapshot.recent;
      themeMode.value = snapshot.themeMode;
      cardDensity.value = snapshot.cardDensity;
      localNetworkExpanded.value = snapshot.localNetworkExpanded;
    });
  }

  /// Toggles one favorite id and best-effort persists the resulting state.
  Future<void> toggleFavorite(String toolId) {
    final String? id = _normalizeId(toolId);
    if (id == null) return Future<void>.value();

    final Set<String> next = <String>{...favorites.value};
    if (!next.remove(id)) next.add(id);
    favorites.value = Set<String>.unmodifiable(next);
    return _enqueue(_writeSnapshot);
  }

  /// Records an id at the front of recent history, capped at [maxRecent].
  Future<void> recordRecent(String toolId) {
    final String? id = _normalizeId(toolId);
    if (id == null) return Future<void>.value();

    final List<String> next = <String>[...recent.value]..remove(id);
    next.insert(0, id);
    if (next.length > maxRecent) {
      next.removeRange(maxRecent, next.length);
    }
    recent.value = List<String>.unmodifiable(next);
    return _enqueue(_writeSnapshot);
  }

  /// Clears recent history and best-effort persists the resulting state.
  Future<void> clearRecent() {
    recent.value = const <String>[];
    return _enqueue(_writeSnapshot);
  }

  /// Persists the selected theme mode when it is a supported value.
  Future<void> setThemeMode(String value) {
    if (!<String>{'system', 'light', 'dark'}.contains(value)) {
      return Future<void>.value();
    }
    themeMode.value = value;
    return _enqueue(_writeSnapshot);
  }

  /// Persists the selected card density when it is a supported value.
  Future<void> setCardDensity(String value) {
    if (!<String>{'standard', 'compact'}.contains(value)) {
      return Future<void>.value();
    }
    cardDensity.value = value;
    return _enqueue(_writeSnapshot);
  }

  /// Persists whether the home network summary is expanded.
  Future<void> setLocalNetworkExpanded(bool value) {
    localNetworkExpanded.value = value;
    return _enqueue(_writeSnapshot);
  }

  void dispose() {
    favorites.dispose();
    recent.dispose();
    themeMode.dispose();
    cardDensity.dispose();
    localNetworkExpanded.dispose();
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
    final _ToolStateSnapshot? nativeSnapshot = await _readNativeSnapshot();
    if (nativeSnapshot != null) return nativeSnapshot;

    for (final File file in _storageFiles) {
      try {
        if (!await file.exists()) continue;

        final Object? decoded = jsonDecode(await file.readAsString());
        final _ToolStateSnapshot? snapshot = _decodeSnapshot(decoded);
        if (snapshot != null) return snapshot;
      } catch (_) {
        // Try the fallback file when the platform directory is unavailable.
      }
    }
    return _ToolStateSnapshot.empty;
  }

  Future<void> _writeSnapshot() async {
    final List<String> favoriteIds = favorites.value.toList()..sort();
    final String contents = jsonEncode(<String, Object>{
      'favorites': favoriteIds,
      'recent': recent.value,
      'themeMode': themeMode.value,
      'cardDensity': cardDensity.value,
      'localNetworkExpanded': localNetworkExpanded.value,
    });

    if (_usesOhosStorage) {
      try {
        await _ohosStateChannel.invokeMethod<void>('writeState', contents);
        return;
      } catch (_) {
        // Keep the in-memory state usable when the native channel is absent.
      }
    }

    if (_storageFiles.isEmpty) return;
    for (final File file in _storageFiles) {
      try {
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(contents, flush: true);
        return Future<void>.value();
      } catch (_) {
        // Try the fallback file before giving up.
      }
    }
    return Future<void>.value();
  }

  Future<_ToolStateSnapshot?> _readNativeSnapshot() async {
    if (!_usesOhosStorage) return null;
    try {
      final String? contents =
          await _ohosStateChannel.invokeMethod<String>('readState');
      if (contents == null || contents.trim().isEmpty) return null;
      return _decodeSnapshot(jsonDecode(contents));
    } catch (_) {
      // Use the empty in-memory state when the native store is unavailable.
      return null;
    }
  }

  static _ToolStateSnapshot? _decodeSnapshot(Object? decoded) {
    if (decoded is! Map) return null;
    final Map<Object?, Object?> values = Map<Object?, Object?>.from(decoded);
    return _ToolStateSnapshot(
      favorites: _decodeFavorites(values['favorites']),
      recent: _decodeRecent(values['recent']),
      themeMode: _decodeThemeMode(values['themeMode']),
      cardDensity: _decodeCardDensity(values['cardDensity']),
      localNetworkExpanded: _decodeLocalNetworkExpanded(
        values['localNetworkExpanded'],
      ),
    );
  }

  List<File> get _storageFiles {
    final List<File> files = <File>[];
    final File? primary = _storageFile;
    final File? fallback = _fallbackStorageFile;
    if (primary != null) files.add(primary);
    if (fallback != null && fallback.path != primary?.path) {
      files.add(fallback);
    }
    return files;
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

  static String _decodeThemeMode(Object? raw) {
    return raw is String && <String>{'system', 'light', 'dark'}.contains(raw)
        ? raw
        : defaultThemeMode;
  }

  static String _decodeCardDensity(Object? raw) {
    return raw is String && <String>{'standard', 'compact'}.contains(raw)
        ? raw
        : defaultCardDensity;
  }

  static bool _decodeLocalNetworkExpanded(Object? raw) {
    return raw is bool ? raw : defaultLocalNetworkExpanded;
  }

  static String? _normalizeId(String raw) {
    final String id = raw.trim();
    return id.isEmpty ? null : id;
  }

  static File _defaultStorageFile(Directory? storageDirectory) {
    final Directory directory = storageDirectory ?? _defaultStorageDirectory();
    return File(
      '${directory.path}${Platform.pathSeparator}tool_state.json',
    );
  }

  static File _localFallbackFile() {
    return File(
      '${Directory.current.path}${Platform.pathSeparator}tool_state.json',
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

    final String? home = environment['HOME'] ?? environment['USERPROFILE'];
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
  const _ToolStateSnapshot({
    required this.favorites,
    required this.recent,
    required this.themeMode,
    required this.cardDensity,
    required this.localNetworkExpanded,
  });

  static const _ToolStateSnapshot empty = _ToolStateSnapshot(
    favorites: <String>{},
    recent: <String>[],
    themeMode: ToolStateStore.defaultThemeMode,
    cardDensity: ToolStateStore.defaultCardDensity,
    localNetworkExpanded: ToolStateStore.defaultLocalNetworkExpanded,
  );

  final Set<String> favorites;
  final List<String> recent;
  final String themeMode;
  final String cardDensity;
  final bool localNetworkExpanded;
}
