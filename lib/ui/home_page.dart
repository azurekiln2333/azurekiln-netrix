import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/services/network_service.dart';
import '../core/services/tool_state.dart';
import 'tool_page.dart';

enum ToolCardDensity { standard, compact }

enum _HomeDestination { home, all, favorites, settings }

double _contentHorizontalPadding(double width) {
  if (width < 600) return 16;
  return math.max(32, (width - 1120) / 2);
}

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
  late Future<List<LocalInterfaceInfo>> _localInterfacesFuture;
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
    _localInterfacesFuture = const NetworkService().localInterfaces();
    _searchController.addListener(_refresh);
    unawaited(_loadState());
  }

  Future<void> _loadState() async {
    await _store.load();
    if (!mounted) return;
    widget.themeMode.value = _themeModeFromStorage(_store.themeMode.value);
    _cardDensity.value = _cardDensityFromStorage(_store.cardDensity.value);
  }

  ThemeMode _themeModeFromStorage(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  ToolCardDensity _cardDensityFromStorage(String value) {
    return value == 'compact'
        ? ToolCardDensity.compact
        : ToolCardDensity.standard;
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

  void _reloadLocalInterfaces() {
    setState(() {
      _localInterfacesFuture = const NetworkService().localInterfaces();
    });
  }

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
          builder:
              (BuildContext context, Set<String> favoriteIds, Widget? child) {
            return ValueListenableBuilder<List<String>>(
              valueListenable: _store.recent,
              builder: (BuildContext context, List<String> recentIds,
                  Widget? child) {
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
            icon: Icon(Icons.apps_outlined),
            selectedIcon: Icon(Icons.apps),
            label: '全部',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_border),
            selectedIcon: Icon(Icons.star),
            label: '收藏',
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
      case _HomeDestination.all:
        return '全部工具';
      case _HomeDestination.favorites:
        return '收藏工具';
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
        return _buildHome(context, density, favoriteIds, recentIds);
      case _HomeDestination.all:
        return _buildAllTools(context, density);
      case _HomeDestination.favorites:
        return _buildToolList(
          _favoriteTools(favoriteIds),
          emptyTitle: '还没有收藏工具',
          emptyDescription: '点击工具旁的星标即可收藏。',
          emptyIcon: Icons.star_border,
        );
      case _HomeDestination.settings:
        return _SettingsView(
          density: density,
          themeMode: widget.themeMode,
          onDensityChanged: (ToolCardDensity value) {
            _cardDensity.value = value;
            unawaited(_store.setCardDensity(value.name));
          },
          onThemeModeChanged: (ThemeMode value) {
            widget.themeMode.value = value;
            unawaited(_store.setThemeMode(value.name));
          },
          onClearRecent: () => unawaited(_store.clearRecent()),
        );
    }
  }

  Widget _buildHome(
    BuildContext context,
    ToolCardDensity density,
    Set<String> favoriteIds,
    List<String> recentIds,
  ) {
    final List<ToolDefinition> recentTools =
        _recentTools(recentIds).take(3).toList();
    final List<ToolDefinition> allTools = widget.tools.take(3).toList();
    final List<ToolDefinition> favoriteTools =
        _favoriteTools(favoriteIds).take(3).toList();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double horizontal =
            _contentHorizontalPadding(constraints.maxWidth);
        return CustomScrollView(
          key: const PageStorageKey<String>('home-scroll'),
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 0),
              sliver: const SliverToBoxAdapter(child: _HomeIntro()),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 0),
              sliver: SliverToBoxAdapter(
                child: _LocalNetworkCard(
                  future: _localInterfacesFuture,
                  onRetry: _reloadLocalInterfaces,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 10),
              sliver: SliverToBoxAdapter(
                child: _SectionHeading(
                  title: '最近使用',
                  subtitle: recentTools.isEmpty
                      ? '你打开过的工具会出现在这里'
                      : '显示最近使用的 ${recentTools.length} 项',
                  icon: Icons.history,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 18),
              sliver: recentTools.isEmpty
                  ? const SliverToBoxAdapter(child: _RecentEmpty())
                  : density == ToolCardDensity.compact
                      ? _compactSliver(recentTools)
                      : _homeStandardSliver(recentTools),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 10),
              sliver: SliverToBoxAdapter(
                child: _SectionHeading(
                  title: '全部',
                  subtitle: '浏览全部网络工具',
                  icon: Icons.apps_outlined,
                  action: () => setState(() {
                    _destination = _HomeDestination.all;
                  }),
                  actionTooltip: '查看全部工具',
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 18),
              sliver: density == ToolCardDensity.compact
                  ? _compactSliver(allTools)
                  : _homeStandardSliver(allTools),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 10),
              sliver: SliverToBoxAdapter(
                child: _SectionHeading(
                  title: '收藏',
                  subtitle: favoriteTools.isEmpty
                      ? '收藏常用工具，方便下次快速打开'
                      : '显示收藏的 ${favoriteTools.length} 项',
                  icon: Icons.star_border,
                  action: () => setState(() {
                    _destination = _HomeDestination.favorites;
                  }),
                  actionTooltip: '查看收藏工具',
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 24),
              sliver: favoriteTools.isEmpty
                  ? const SliverToBoxAdapter(
                      child: _InlineEmpty(
                        icon: Icons.star_border,
                        message: '还没有收藏的工具',
                      ),
                    )
                  : density == ToolCardDensity.compact
                      ? _compactSliver(favoriteTools)
                      : _homeStandardSliver(favoriteTools),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAllTools(BuildContext context, ToolCardDensity density) {
    final List<ToolDefinition> tools = _filteredTools;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double horizontal =
            _contentHorizontalPadding(constraints.maxWidth);
        return CustomScrollView(
          key: const PageStorageKey<String>('all-tools-scroll'),
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 0),
              sliver: SliverToBoxAdapter(
                child: _AllToolsHeader(
                  searchController: _searchController,
                  category: _category,
                  density: density,
                  onCategoryChanged: (ToolCategory? category) {
                    setState(() => _category = category);
                  },
                  onDensityChanged: (ToolCardDensity value) {
                    _cardDensity.value = value;
                    unawaited(_store.setCardDensity(value.name));
                  },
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
        final double horizontal =
            _contentHorizontalPadding(constraints.maxWidth);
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

  SliverGrid _homeStandardSliver(List<ToolDefinition> tools) {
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
        mainAxisExtent: 136,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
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

class _HomeIntro extends StatelessWidget {
  const _HomeIntro();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('网络工具箱', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(
          '诊断连接、解析地址、测试 Web 请求并处理常见编码。',
          style: theme.textTheme.bodyLarge,
        ),
      ],
    );
  }
}

class _LocalNetworkCard extends StatelessWidget {
  const _LocalNetworkCard({required this.future, required this.onRetry});

  final Future<List<LocalInterfaceInfo>> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LocalInterfaceInfo>>(
      future: future,
      builder: (BuildContext context,
          AsyncSnapshot<List<LocalInterfaceInfo>> snapshot) {
        return Card(
          key: const ValueKey<String>('home-local-network'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            child: _buildContent(context, snapshot),
          ),
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    AsyncSnapshot<List<LocalInterfaceInfo>> snapshot,
  ) {
    final ThemeData theme = Theme.of(context);
    final Widget action = IconButton(
      tooltip: '刷新本机地址',
      onPressed: onRetry,
      icon: const Icon(Icons.refresh_outlined),
    );

    if (snapshot.connectionState == ConnectionState.waiting) {
      return _LocalNetworkStatus(
        icon: Icons.router_outlined,
        title: '本机网络',
        message: '正在读取本机地址',
        action: action,
        progressColor: theme.colorScheme.primary,
      );
    }

    if (snapshot.hasError) {
      return _LocalNetworkStatus(
        icon: Icons.router_outlined,
        title: '本机网络',
        message: '暂时无法读取本机地址',
        action: action,
        progressColor: theme.colorScheme.error,
      );
    }

    final List<LocalInterfaceInfo> interfaces = (snapshot.data ?? const [])
        .where((LocalInterfaceInfo item) => item.addresses.isNotEmpty)
        .take(4)
        .toList();
    if (interfaces.isEmpty) {
      return _LocalNetworkStatus(
        icon: Icons.router_outlined,
        title: '本机网络',
        message: '未发现可用网络地址',
        action: action,
        progressColor: theme.colorScheme.outline,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.router_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('本机网络', style: theme.textTheme.titleMedium),
                  Text(
                    '当前设备可见的 IP 地址',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            action,
          ],
        ),
        const SizedBox(height: 10),
        for (final LocalInterfaceInfo item in interfaces)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 92,
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.addresses.join('  ·  '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LocalNetworkStatus extends StatelessWidget {
  const _LocalNetworkStatus({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    required this.progressColor,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget action;
  final Color progressColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(icon, color: progressColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: theme.textTheme.titleMedium),
              Text(message, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        action,
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.action,
    this.actionTooltip,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? action;
  final String? actionTooltip;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        if (action != null)
          IconButton(
            tooltip: actionTooltip,
            onPressed: action,
            icon: const Icon(Icons.arrow_forward_outlined),
          ),
      ],
    );
  }
}

class _RecentEmpty extends StatelessWidget {
  const _RecentEmpty();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return _InlineEmpty(
      icon: Icons.history_toggle_off,
      message: '还没有最近使用的工具，去“全部”页打开一个工具吧。',
      color: theme.colorScheme.outline,
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({
    required this.icon,
    required this.message,
    this.color,
  });

  final IconData icon;
  final String message;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(icon, color: color ?? theme.colorScheme.outline),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _AllToolsHeader extends StatelessWidget {
  const _AllToolsHeader({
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
        Text('全部工具', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text('按分类浏览、搜索并打开网络诊断工具。', style: theme.textTheme.bodyLarge),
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
          padding: const EdgeInsets.all(14),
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

void _openTool(
    BuildContext context, ToolDefinition tool, ToolStateStore store) {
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

class _SettingsView extends StatelessWidget {
  const _SettingsView({
    required this.density,
    required this.themeMode,
    required this.onDensityChanged,
    required this.onThemeModeChanged,
    required this.onClearRecent,
  });

  final ToolCardDensity density;
  final ValueNotifier<ThemeMode> themeMode;
  final ValueChanged<ToolCardDensity> onDensityChanged;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onClearRecent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double horizontal = constraints.maxWidth < 600 ? 16 : 32;
        return ListView(
          padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 32),
          children: <Widget>[
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('偏好设置', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      '调整工具箱的显示方式，这些选择会自动记住。',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    _SettingsSection(
                      icon: Icons.view_quilt_outlined,
                      title: '工具列表',
                      description: '选择全部工具页的展示密度。',
                      child: SegmentedButton<ToolCardDensity>(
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
                    ),
                    const SizedBox(height: 14),
                    _SettingsSection(
                      icon: Icons.palette_outlined,
                      title: '外观主题',
                      description: '选择应用使用的颜色模式。',
                      child: ValueListenableBuilder<ThemeMode>(
                        valueListenable: themeMode,
                        builder: (BuildContext context, ThemeMode mode,
                            Widget? child) {
                          return DropdownButtonFormField<ThemeMode>(
                            value: mode,
                            decoration:
                                const InputDecoration(labelText: '主题模式'),
                            items: const <DropdownMenuItem<ThemeMode>>[
                              DropdownMenuItem(
                                  value: ThemeMode.system, child: Text('跟随系统')),
                              DropdownMenuItem(
                                  value: ThemeMode.light, child: Text('浅色')),
                              DropdownMenuItem(
                                  value: ThemeMode.dark, child: Text('深色')),
                            ],
                            onChanged: (ThemeMode? value) {
                              if (value != null) onThemeModeChanged(value);
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SettingsSection(
                      icon: Icons.history_outlined,
                      title: '使用记录',
                      description: '清除首页显示的最近使用工具。',
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.tonalIcon(
                          onPressed: onClearRecent,
                          icon: const Icon(Icons.delete_sweep_outlined),
                          label: const Text('清除最近使用'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.description,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(description, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
