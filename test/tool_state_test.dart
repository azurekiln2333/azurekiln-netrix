import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:netrix/core/services/tool_state.dart';

void main() {
  test('persists favorites and recent ids across store instances', () async {
    final Directory directory =
        await Directory.systemTemp.createTemp('netrix-tool-state-');
    addTearDown(() => directory.delete(recursive: true));
    final File file =
        File('${directory.path}${Platform.pathSeparator}state.json');

    final ToolStateStore first = ToolStateStore(storageFile: file);
    await first.load();
    await first.toggleFavorite('dns-lookup');
    await first.recordRecent('dns-lookup');
    await first.recordRecent('http-headers');
    await first.setThemeMode('dark');
    await first.setCardDensity('compact');
    await first.setLocalNetworkExpanded(false);

    final Map<String, dynamic> saved =
        jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    expect(saved['recent'], <String>['http-headers', 'dns-lookup']);
    expect(saved['themeMode'], 'dark');
    expect(saved['cardDensity'], 'compact');
    expect(saved['localNetworkExpanded'], false);

    final ToolStateStore second = ToolStateStore(storageFile: file);
    await second.load();

    expect(second.favorites.value, contains('dns-lookup'));
    expect(second.recent.value, <String>['http-headers', 'dns-lookup']);
    expect(second.themeMode.value, 'dark');
    expect(second.cardDensity.value, 'compact');
    expect(second.localNetworkExpanded.value, false);

    await second.clearRecent();
    final ToolStateStore third = ToolStateStore(storageFile: file);
    await third.load();
    expect(third.favorites.value, contains('dns-lookup'));
    expect(third.recent.value, isEmpty);
    expect(third.localNetworkExpanded.value, false);
  });

  test('keeps recent ids unique, most-recent-first, and bounded', () async {
    final Directory directory =
        await Directory.systemTemp.createTemp('netrix-tool-state-');
    addTearDown(() => directory.delete(recursive: true));
    final ToolStateStore store = ToolStateStore(
      storageFile: File('${directory.path}${Platform.pathSeparator}state.json'),
    );

    for (int index = 0; index < ToolStateStore.maxRecent + 2; index++) {
      await store.recordRecent('tool-$index');
    }
    await store.recordRecent('tool-3');

    expect(store.recent.value, <String>[
      'tool-3',
      'tool-13',
      'tool-12',
      'tool-11',
      'tool-10',
      'tool-9',
      'tool-8',
      'tool-7',
      'tool-6',
      'tool-5',
      'tool-4',
      'tool-2',
    ]);
  });

  test('uses empty state for malformed or unavailable storage', () async {
    final Directory directory =
        await Directory.systemTemp.createTemp('netrix-tool-state-');
    addTearDown(() => directory.delete(recursive: true));
    final File file =
        File('${directory.path}${Platform.pathSeparator}state.json');
    await file.writeAsString('{malformed');

    final ToolStateStore malformed = ToolStateStore(storageFile: file);
    await expectLater(malformed.load(), completes);
    expect(malformed.favorites.value, isEmpty);
    expect(malformed.recent.value, isEmpty);

    final Directory blockedDirectory = Directory(
      '${directory.path}${Platform.pathSeparator}blocked',
    );
    await blockedDirectory.create();
    final ToolStateStore unavailable = ToolStateStore(
      storageFile: File(blockedDirectory.path),
    );
    await expectLater(unavailable.load(), completes);
    await expectLater(unavailable.toggleFavorite('memory-only'), completes);
    expect(unavailable.favorites.value, contains('memory-only'));
  });

  test('serializes concurrent mutations without losing state', () async {
    final Directory directory =
        await Directory.systemTemp.createTemp('netrix-tool-state-');
    addTearDown(() => directory.delete(recursive: true));
    final ToolStateStore store = ToolStateStore(
      storageFile: File('${directory.path}${Platform.pathSeparator}state.json'),
    );

    await Future.wait(<Future<void>>[
      store.toggleFavorite('one'),
      store.toggleFavorite('two'),
      store.recordRecent('one'),
      store.recordRecent('two'),
    ]);

    expect(store.favorites.value, containsAll(<String>['one', 'two']));
    expect(store.recent.value, <String>['two', 'one']);
  });
}
