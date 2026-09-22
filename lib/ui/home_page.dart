import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/services/tool_state.dart';
import 'tool_page.dart';

enum ToolCardDensity { standard, compact }

enum _HomeDestination { home, favorites, recent, settings }

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.tools,
    required this.themeMode,
    this.store,
    this.cardDensity,
  });

  final List<ToolDefinition> tools;
  final ValueNotifier<ThemeMode> themeMode;
  final ToolStateStore? store;
  final ValueNotifier<ToolCardDensity>? cardDensity;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  late final ToolStateStore _store;
  late final bool _ownsStore;
  late final ValueNotifier<ToolCardDensity> _cardDensity;
  late final bool _ownsCardDensity;
  ToolCategory? _category;
  _HomeDestination _destination = _HomeDestination.home;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.store == null;
    _store = widget.store ?? ToolStateStore();
    _ownsCardDensity = widget.cardDensity == null;
    _cardDensity = widget.cardDensity ??
        ValueNotifier<ToolCardDensity>(ToolCardDensity.standard);
    _searchController.addListener(_refresh);
    unawaited(_loadState());
  }

  Future<void> _loadState() async {
    await _store.load();
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_refresh)
      ..dispose();
    if (_ownsCardDensity) _cardDensity.dispose();
    if (_ownsStore) _store.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  List<ToolDefinition> get _filteredTools {
    final String query = _searchController.text.trim().toLowerCase();
    return widget.tools.where((ToolDefinition tool) {
      final bool categoryMatches =
          _category == null || tool.category == _category;
      final bool textMatches = query.isEmpty ||
          <String>[
            tool.title,
            tool.titleEn,
            tool.description,
            tool.category.label,
          ].any((String value) => value.toLowerCase().contains(query));
      return categoryMatches && textMatches;
    }).toList();
  }

  List<ToolDefinition> _favoriteTools(Set<String> favoriteIds) {
    return widget.tools
        .where((ToolDefinition tool) => favoriteIds.contains(tool.id))
        .toList();
  }

  List<ToolDefinition> _recentTools(List<String> recentIds) {
    final Map<String, ToolDefinition> toolsById = <String, ToolDefinition>{
      for (final ToolDefinition tool in widget.tools) tool.id: tool,
    };
    return recentIds
        .map((String id) => toolsById[id])
        .whereType<ToolDefinition>()
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ToolCardDensity>(
      valueListenable: _cardDensity,
      builder: (BuildContext context, ToolCardDensity density, Widget? child) {
        return ValueListenableBuilder<Set<String>>(
          valueListenable: _store.favorites,
          builder: (BuildContext context, Set<String> favoriteIds, Widget? child) {
            return ValueListenableBuilder<List<String>>(
              valueListenable: _store.recent,
              builder: (BuildContext context, List<String> recentIds, Widget? child) {
                return _buildPage(
                  context,
                  density,
                  favoriteIds,
                  recentIds,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildPage(
    BuildContext context,
    ToolCardDensity density,
    Set<String> favoriteIds,
    List<String> recentIds,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_destinationTitle),
        actions: <Widget>[
          _ThemeMenu(themeMode: widget.themeMode),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildDestination(
        context,
        density,
        favoriteIds,
        recentIds,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _destination.index,
        onDestinationSelected: (int index) {
          setState(() => _destination = _HomeDestination.values[index]);
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_border),
            selectedIcon: Icon(Icons.star),
            label: '收藏',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: '最近',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
      ),
    );
  }

  String get _destinationTitle {
    switch (_destination) {
      case _HomeDestination.home:
        return 'Netrix';
      case _HomeDestination.favorites:
        return '收藏工具';
      case _HomeDestination.recent:
        return '最近使用';
      case _HomeDestination.settings:
        return '设置';
    }
  }

  Widget _buildDestination(
    BuildContext context,
    ToolCardDensity density,
    Set<String> favoriteIds,
    List<String> recentIds,
  ) {
    switch (_destination) {
      case _HomeDestination.home:
        return _buildHome(context, density);
      case _HomeDestination.favorites:
        return _buildToolList(
          _favoriteTools(favoriteIds),
          emptyTitle: '还没有收藏工具',
          emptyDescription: '点击工具旁的星标即可收藏。',
          emptyIcon: Icons.star_border,
        );
      case _HomeDestination.recent:
        return _buildToolList(
          _recentTools(recentIds),
          emptyTitle: '还没有最近使用的工具',
          emptyDescription: '打开工具后，它会出现在这里。',
          emptyIcon: Icons.history,
        );
      case _HomeDestination.settings:
        return _SettingsView(
          density: density,
          themeMode: widget.themeMode,
          onDensityChanged: (ToolCardDensity value) {
            _cardDensity.value = value;
          },
          onClearRecent: () => unawaited(_store.clearRecent()),
        );
    }
  }

  Widget _buildHome(BuildContext context, ToolCardDensity density) {
    final List<ToolDefinition> tools = _filteredTools;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double horizontal = constraints.maxWidth < 600 ? 16 : 32;
        return CustomScrollView(
          key: const PageStorageKey<String>('home-scroll'),
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 0),
              sliver: SliverToBoxAdapter(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: _HomeHeader(
                    searchController: _searchController,
                    category: _category,
                    density: density,
                    onCategoryChanged: (ToolCategory? category) {
                      setState(() => _category = category);
                    },
                    onDensityChanged: (ToolCardDensity value) {
                      _cardDensity.value = value;
                    },
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 32),
              sliver: tools.isEmpty
                  ? const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyTools(
                        title: '没有匹配的工具',
                        description: '试试其他关键词或分类。',
                        icon: Icons.search_off_outlined,
                      ),
                    )
                  : density == ToolCardDensity.compact
                      ? _compactSliver(tools)
                      : _standardSliver(tools),
            ),
          ],
        );
      },
    );
  }

  Widget _buildToolList(
    List<ToolDefinition> tools, {
    required String emptyTitle,
    required String emptyDescription,
    required IconData emptyIcon,
  }) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double horizontal = constraints.maxWidth < 600 ? 16 : 32;
        return CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 32),
              sliver: tools.isEmpty
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyTools(
                        title: emptyTitle,
                        description: emptyDescription,
                        icon: emptyIcon,
                      ),
                    )
                  : _toolRowsSliver(tools),
            ),
          ],
        );
      },
    );
  }

  Widget _standardSliver(List<ToolDefinition> tools) {
    return SliverGrid(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) => _ToolCard(
          tool: tools[index],
          store: _store,
        ),
        childCount: tools.length,
      ),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 360,
        mainAxisExtent: 176,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
    );
  }

  Widget _compactSliver(List<ToolDefinition> tools) {
    return _toolRowsSliver(tools);
  }

  SliverList _toolRowsSliver(List<ToolDefinition> tools) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) => SizedBox(
          height: 78,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ToolRow(tool: tools[index], store: _store),
          ),
        ),
        childCount: tools.length,
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.searchController,
    required this.category,
    required this.density,
    required this.onCategoryChanged,
    required this.onDensityChanged,
  });

  final TextEditingController searchController;
  final ToolCategory? category;
  final ToolCardDensity density;
  final ValueChanged<ToolCategory?> onCategoryChanged;
  final ValueChanged<ToolCardDensity> onDensityChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('网络工具箱', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text('诊断连接、解析地址、测试 Web 请求并处理常见编码。',
            style: theme.textTheme.bodyLarge),
        const SizedBox(height: 22),
        TextField(
          controller: searchController,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: '搜索工具',
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              FilterChip(
                label: const Text('全部'),
                selected: category == null,
                onSelected: (_) => onCategoryChanged(null),
              ),
              const SizedBox(width: 8),
              for (final ToolCategory item in ToolCategory.values) ...<Widget>[
                FilterChip(
                  avatar: Icon(item.icon, size: 17),
                  label: Text(item.label),
                  selected: category == item,
                  onSelected: (_) => onCategoryChanged(item),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: SegmentedButton<ToolCardDensity>(
            segments: const <ButtonSegment<ToolCardDensity>>[
              ButtonSegment<ToolCardDensity>(
                value: ToolCardDensity.standard,
                icon: Icon(Icons.view_agenda_outlined),
                label: Text('标准'),
              ),
              ButtonSegment<ToolCardDensity>(
                value: ToolCardDensity.compact,
                icon: Icon(Icons.view_compact_outlined),
                label: Text('紧凑'),
              ),
            ],
            selected: <ToolCardDensity>{density},
            showSelectedIcon: false,
            onSelectionChanged: (Set<ToolCardDensity> values) {
              if (values.isNotEmpty) onDensityChanged(values.first);
            },
          ),
        ),
      ],
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.tool, required this.store});

  final ToolDefinition tool;
  final ToolStateStore store;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openTool(context, tool, store),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(tool.icon, color: theme.colorScheme.primary),
                  const Spacer(),
                  _FavoriteButton(tool: tool, store: store),
                  IconButton(
                    tooltip: '打开工具',
                    onPressed: () => _openTool(context, tool, store),
                    icon: const Icon(Icons.arrow_forward_outlined),
                  ),
                ],
              ),
              const Spacer(),
              Text(tool.title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                tool.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({required this.tool, required this.store});

  final ToolDefinition tool;
  final ToolStateStore store;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      height: 68,
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: () => _openTool(context, tool, store),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 40,
                  child: Icon(tool.icon, color: theme.colorScheme.primary),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        tool.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${tool.titleEn} · ${tool.category.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _FavoriteButton(tool: tool, store: store),
                IconButton(
                  tooltip: '打开工具',
                  onPressed: () => _openTool(context, tool, store),
                  icon: const Icon(Icons.arrow_forward_outlined),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.tool, required this.store});

  final ToolDefinition tool;
  final ToolStateStore store;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: store.favorites,
      builder: (BuildContext context, Set<String> favoriteIds, Widget? child) {
        final bool isFavorite = favoriteIds.contains(tool.id);
        return IconButton(
          tooltip: isFavorite ? '取消收藏' : '添加收藏',
          onPressed: () => unawaited(store.toggleFavorite(tool.id)),
          icon: Icon(isFavorite ? Icons.star : Icons.star_border),
        );
      },
    );
  }
}

void _openTool(BuildContext context, ToolDefinition tool, ToolStateStore store) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ToolPage(tool: tool, store: store),
    ),
  );
}

class _EmptyTools extends StatelessWidget {
  const _EmptyTools({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 48, color: theme.colorScheme.outline),
          const SizedBox(height: 12),
          Text(title),
          const SizedBox(height: 4),
          Text(description, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _ThemeMenu extends StatelessWidget {
  const _ThemeMenu({required this.themeMode});

  final ValueNotifier<ThemeMode> themeMode;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ThemeMode>(
      tooltip: '主题模式',
      icon: const Icon(Icons.brightness_6_outlined),
      initialValue: themeMode.value,
      onSelected: (ThemeMode mode) => themeMode.value = mode,
      itemBuilder: (BuildContext context) => const <PopupMenuEntry<ThemeMode>>[
        PopupMenuItem(value: ThemeMode.system, child: Text('跟随系统')),
        PopupMenuItem(value: ThemeMode.light, child: Text('浅色')),
        PopupMenuItem(value: ThemeMode.dark, child: Text('深色')),
      ],
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView({
    required this.density,
    required this.themeMode,
    required this.onDensityChanged,
    required this.onClearRecent,
  });

  final ToolCardDensity density;
  final ValueNotifier<ThemeMode> themeMode;
  final ValueChanged<ToolCardDensity> onDensityChanged;
  final VoidCallback onClearRecent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: <Widget>[
        Text('显示', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        SegmentedButton<ToolCardDensity>(
          segments: const <ButtonSegment<ToolCardDensity>>[
            ButtonSegment<ToolCardDensity>(
              value: ToolCardDensity.standard,
              icon: Icon(Icons.view_agenda_outlined),
              label: Text('标准卡片'),
            ),
            ButtonSegment<ToolCardDensity>(
              value: ToolCardDensity.compact,
              icon: Icon(Icons.view_compact_outlined),
              label: Text('紧凑行'),
            ),
          ],
          selected: <ToolCardDensity>{density},
          showSelectedIcon: false,
          onSelectionChanged: (Set<ToolCardDensity> values) {
            if (values.isNotEmpty) onDensityChanged(values.first);
          },
        ),
        const SizedBox(height: 28),
        Text('主题', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: themeMode,
          builder: (BuildContext context, ThemeMode mode, Widget? child) {
            return DropdownButtonFormField<ThemeMode>(
              value: mode,
              decoration: const InputDecoration(labelText: '主题模式'),
              items: const <DropdownMenuItem<ThemeMode>>[
                DropdownMenuItem(
                    value: ThemeMode.system, child: Text('跟随系统')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('浅色')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('深色')),
              ],
              onChanged: (ThemeMode? value) {
                if (value != null) themeMode.value = value;
              },
            );
          },
        ),
        const SizedBox(height: 28),
        Text('历史记录', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          onPressed: onClearRecent,
          icon: const Icon(Icons.delete_sweep_outlined),
          label: const Text('清除最近使用'),
        ),
      ],
    );
  }
}
