import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/localization.dart';
import '../core/models.dart';
import '../core/services/network_service.dart';
import '../core/services/tool_state.dart';
import 'tool_page.dart';

enum ToolCardDensity { standard, compact }

enum _HomeDestination { home, all, favorites, mine }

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
  late final PageController _pageController;
  late final ToolStateStore _store;
  late final bool _ownsStore;
  late final ValueNotifier<ToolCardDensity> _cardDensity;
  late final bool _ownsCardDensity;
  late Future<List<LocalInterfaceInfo>> _localInterfacesFuture;
  late Future<String> _publicIpFuture;
  ToolCategory? _category;
  _HomeDestination _destination = _HomeDestination.home;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _ownsStore = widget.store == null;
    _store = widget.store ?? ToolStateStore();
    _ownsCardDensity = widget.cardDensity == null;
    _cardDensity = widget.cardDensity ??
        ValueNotifier<ToolCardDensity>(ToolCardDensity.standard);
    _localInterfacesFuture = const NetworkService().localInterfaces();
    _publicIpFuture = _loadPublicIp();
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
    _pageController.dispose();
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
      _publicIpFuture = _loadPublicIp();
    });
  }

  Future<String> _loadPublicIp() async {
    try {
      return await const NetworkService().publicIp();
    } on ToolException {
      return '';
    }
  }

  List<ToolDefinition> _filteredTools(NetrixLocalizations strings) {
    final String query = _searchController.text.trim().toLowerCase();
    return widget.tools.where((ToolDefinition tool) {
      final bool categoryMatches =
          _category == null || tool.category == _category;
      final bool textMatches = query.isEmpty ||
          <String>[
            tool.title,
            tool.titleEn,
            tool.description,
            tool.category.key,
            strings.category(tool.category.key),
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
        title: Text(
          _destinationTitle(
            NetrixLocalizations.of(context),
          ),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: _HomeDestination.values.length,
        itemBuilder: (BuildContext context, int index) => _buildDestination(
          context,
          density,
          favoriteIds,
          recentIds,
          destination: _HomeDestination.values[index],
        ),
        onPageChanged: (int index) {
          if (_destination.index == index) return;
          setState(() {
            _destination = _HomeDestination.values[index];
          });
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _destination.index,
        onDestinationSelected: (int index) {
          _goToDestination(_HomeDestination.values[index]);
        },
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: NetrixLocalizations.of(context).home,
          ),
          NavigationDestination(
            icon: Icon(Icons.apps_outlined),
            selectedIcon: Icon(Icons.apps),
            label: NetrixLocalizations.of(context).all,
          ),
          NavigationDestination(
            icon: Icon(Icons.star_border),
            selectedIcon: Icon(Icons.star),
            label: NetrixLocalizations.of(context).favorites,
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: NetrixLocalizations.of(context).mine,
          ),
        ],
      ),
    );
  }

  String _destinationTitle(NetrixLocalizations strings) {
    switch (_destination) {
      case _HomeDestination.home:
        return 'Netrix';
      case _HomeDestination.all:
        return strings.allTools;
      case _HomeDestination.favorites:
        return strings.favoriteTools;
      case _HomeDestination.mine:
        return strings.mine;
    }
  }

  Widget _buildDestination(BuildContext context, ToolCardDensity density,
      Set<String> favoriteIds, List<String> recentIds,
      {required _HomeDestination destination}) {
    switch (destination) {
      case _HomeDestination.home:
        return _buildHome(context, density, favoriteIds, recentIds);
      case _HomeDestination.all:
        return _buildAllTools(context, density);
      case _HomeDestination.favorites:
        return _buildToolList(
          _favoriteTools(favoriteIds),
          density: density,
          emptyTitle: NetrixLocalizations.of(context).favoriteListEmpty,
          emptyDescription: NetrixLocalizations.of(context).favoriteToolsEmpty,
          emptyIcon: Icons.star_border,
        );
      case _HomeDestination.mine:
        return _MyView(
          onOpenSettings: _openSettings,
        );
    }
  }

  void _goToDestination(_HomeDestination destination) {
    if (_destination == destination) return;
    _pageController.animateToPage(
      destination.index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SettingsPage(
          cardDensity: _cardDensity,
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
        ),
      ),
    );
  }

  Widget _buildHome(
    BuildContext context,
    ToolCardDensity density,
    Set<String> favoriteIds,
    List<String> recentIds,
  ) {
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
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
                  publicIpFuture: _publicIpFuture,
                  onRetry: _reloadLocalInterfaces,
                  expanded: _store.localNetworkExpanded,
                  onExpandedChanged: (bool value) =>
                      _store.setLocalNetworkExpanded(value),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 10),
              sliver: SliverToBoxAdapter(
                child: _SectionHeading(
                  title: strings.recentTools,
                  subtitle: recentTools.isEmpty
                      ? strings.recentToolsEmpty
                      : strings.recentToolsCount(recentTools.length),
                  icon: Icons.history,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 18),
              sliver: recentTools.isEmpty
                  ? SliverToBoxAdapter(
                      child: _RecentEmpty(message: strings.recentToolsEmpty),
                    )
                  : density == ToolCardDensity.compact
                      ? _compactSliver(recentTools)
                      : _homeStandardSliver(recentTools),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 10),
              sliver: SliverToBoxAdapter(
                child: _SectionHeading(
                  title: strings.all,
                  subtitle: strings.browseAllTools,
                  icon: Icons.apps_outlined,
                  action: () => _goToDestination(_HomeDestination.all),
                  actionTooltip: strings.viewAllTools,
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
                  title: strings.favorites,
                  subtitle: favoriteTools.isEmpty
                      ? strings.favoriteToolsEmpty
                      : strings.favoriteToolsCount(favoriteTools.length),
                  icon: Icons.star_border,
                  action: () => _goToDestination(_HomeDestination.favorites),
                  actionTooltip: strings.viewFavoriteTools,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 24),
              sliver: favoriteTools.isEmpty
                  ? SliverToBoxAdapter(
                      child: _InlineEmpty(
                        icon: Icons.star_border,
                        message: strings.favoriteToolsEmpty,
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
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    final List<ToolDefinition> tools =
        _filteredTools(NetrixLocalizations.of(context));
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
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyTools(
                        title: strings.noMatchingTools,
                        description: strings.noMatchingToolsDescription,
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
    required ToolCardDensity density,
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
                  : density == ToolCardDensity.compact
                      ? _toolRowsSliver(tools)
                      : _standardSliver(tools),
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
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(strings.homeTitle, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(
          strings.homeSubtitle,
          style: theme.textTheme.bodyLarge,
        ),
      ],
    );
  }
}

class _LocalNetworkCard extends StatefulWidget {
  const _LocalNetworkCard({
    required this.future,
    required this.publicIpFuture,
    required this.onRetry,
    required this.expanded,
    required this.onExpandedChanged,
  });

  final Future<List<LocalInterfaceInfo>> future;
  final Future<String> publicIpFuture;
  final VoidCallback onRetry;
  final ValueNotifier<bool> expanded;
  final Future<void> Function(bool value) onExpandedChanged;

  @override
  State<_LocalNetworkCard> createState() => _LocalNetworkCardState();
}

class _LocalNetworkCardState extends State<_LocalNetworkCard> {
  Future<List<LocalInterfaceInfo>> get future => widget.future;
  Future<String> get publicIpFuture => widget.publicIpFuture;
  VoidCallback get onRetry => widget.onRetry;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.expanded,
      builder: (BuildContext context, bool expanded, Widget? child) {
        return FutureBuilder<List<LocalInterfaceInfo>>(
          future: future,
          builder: (BuildContext context,
              AsyncSnapshot<List<LocalInterfaceInfo>> snapshot) {
            return Card(
              key: const ValueKey<String>('home-local-network'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                child: _buildContent(context, snapshot, expanded),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    AsyncSnapshot<List<LocalInterfaceInfo>> snapshot,
    bool expanded,
  ) {
    final ThemeData theme = Theme.of(context);
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    final Widget action = IconButton(
      tooltip: strings.refreshLocalNetwork,
      onPressed: onRetry,
      icon: const Icon(Icons.refresh_outlined),
    );
    final Widget header = _buildHeader(context, action, expanded);

    if (snapshot.connectionState == ConnectionState.waiting) {
      return _buildStatus(
        header,
        _LocalNetworkStatus(
          icon: Icons.router_outlined,
          message: strings.loadingLocalAddress,
          progressColor: theme.colorScheme.primary,
        ),
        expanded,
      );
    }

    if (snapshot.hasError) {
      return _buildStatus(
        header,
        _LocalNetworkStatus(
          icon: Icons.router_outlined,
          message: strings.failedLocalAddress,
          progressColor: theme.colorScheme.error,
        ),
        expanded,
      );
    }

    final List<LocalInterfaceInfo> interfaces = (snapshot.data ?? const [])
        .where((LocalInterfaceInfo item) => item.addresses.isNotEmpty)
        .toList();
    if (interfaces.isEmpty) {
      return _buildStatus(
        header,
        _LocalNetworkStatus(
          icon: Icons.router_outlined,
          message: strings.noAvailableAddress,
          progressColor: theme.colorScheme.outline,
        ),
        expanded,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        header,
        if (expanded) ...<Widget>[
          const SizedBox(height: 10),
          for (final LocalInterfaceInfo item in interfaces) ...<Widget>[
            _LocalInterfaceGroup(interfaceInfo: item),
            const SizedBox(height: 10),
          ],
          _NetworkMetadata(publicIpFuture: publicIpFuture),
        ],
      ],
    );
  }

  Widget _buildHeader(BuildContext context, Widget action, bool expanded) {
    final ThemeData theme = Theme.of(context);
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => unawaited(widget.onExpandedChanged(!expanded)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  Icon(Icons.router_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          strings.localNetwork,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          strings.localNetworkSubtitle,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        action,
      ],
    );
  }

  Widget _buildStatus(Widget header, Widget status, bool expanded) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        header,
        if (expanded) ...<Widget>[const SizedBox(height: 10), status],
      ],
    );
  }
}

class _LocalAddressRow extends StatelessWidget {
  const _LocalAddressRow({
    required this.label,
    required this.addresses,
    required this.emptyLabel,
    required this.theme,
  });

  final String label;
  final List<String> addresses;
  final String emptyLabel;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 44,
          child: Text(label, style: theme.textTheme.labelMedium),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              addresses.isEmpty ? emptyLabel : addresses.join('  ·  '),
              maxLines: 1,
              softWrap: false,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ),
      ],
    );
  }
}

class _LocalInterfaceGroup extends StatelessWidget {
  const _LocalInterfaceGroup({required this.interfaceInfo});

  final LocalInterfaceInfo interfaceInfo;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          interfaceInfo.name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        _LocalAddressRow(
          label: strings.ipv4,
          addresses: interfaceInfo.ipv4Addresses,
          emptyLabel: strings.noAddress,
          theme: theme,
        ),
        const SizedBox(height: 4),
        _LocalAddressRow(
          label: strings.ipv6,
          addresses: interfaceInfo.ipv6Addresses,
          emptyLabel: strings.noAddress,
          theme: theme,
        ),
      ],
    );
  }
}

class _NetworkMetadata extends StatelessWidget {
  const _NetworkMetadata({required this.publicIpFuture});

  final Future<String> publicIpFuture;

  @override
  Widget build(BuildContext context) {
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    return Column(
      children: <Widget>[
        FutureBuilder<String>(
          future: publicIpFuture,
          builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
            final String value =
                snapshot.connectionState == ConnectionState.waiting
                    ? '...'
                    : snapshot.hasData && snapshot.data!.trim().isNotEmpty
                        ? snapshot.data!
                        : strings.unavailable;
            return _NetworkFactRow(
              label: strings.publicIp,
              value: value,
              source: snapshot.data?.trim().isNotEmpty == true
                  ? strings.externalSource
                  : null,
            );
          },
        ),
        _NetworkFactRow(label: strings.subnet, value: strings.unavailable),
        _NetworkFactRow(label: strings.gateway, value: strings.unavailable),
        _NetworkFactRow(label: strings.dns, value: strings.unavailable),
        _NetworkFactRow(label: strings.mtu, value: strings.unavailable),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            strings.sourceUnavailable,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _NetworkFactRow extends StatelessWidget {
  const _NetworkFactRow(
      {required this.label, required this.value, this.source});

  final String label;
  final String value;
  final String? source;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: <Widget>[
          SizedBox(
              width: 64,
              child: Text(label, style: theme.textTheme.labelMedium)),
          Expanded(child: Text(value, style: theme.textTheme.bodySmall)),
          if (source != null)
            Flexible(child: Text(source!, style: theme.textTheme.labelSmall)),
        ],
      ),
    );
  }
}

class _LocalNetworkStatus extends StatelessWidget {
  const _LocalNetworkStatus({
    required this.icon,
    required this.message,
    required this.progressColor,
  });

  final IconData icon;
  final String message;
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
              Text(message, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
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
  const _RecentEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return _InlineEmpty(
      icon: Icons.history_toggle_off,
      message: message,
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
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: searchController,
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: strings.searchTools,
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              FilterChip(
                label: Text(strings.all),
                selected: category == null,
                onSelected: (_) => onCategoryChanged(null),
              ),
              const SizedBox(width: 8),
              for (final ToolCategory item in ToolCategory.values) ...<Widget>[
                FilterChip(
                  avatar: Icon(item.icon, size: 17),
                  label: Text(strings.category(item.key)),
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
            segments: <ButtonSegment<ToolCardDensity>>[
              ButtonSegment<ToolCardDensity>(
                value: ToolCardDensity.standard,
                icon: Icon(Icons.view_agenda_outlined),
                label: Text(strings.standard),
              ),
              ButtonSegment<ToolCardDensity>(
                value: ToolCardDensity.compact,
                icon: Icon(Icons.view_compact_outlined),
                label: Text(strings.compact),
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
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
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
                    tooltip: strings.openTool,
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
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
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
                        '${tool.titleEn} · ${NetrixLocalizations.of(context).category(tool.category.key)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _FavoriteButton(tool: tool, store: store),
                IconButton(
                  tooltip: strings.openTool,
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
        final NetrixLocalizations strings = NetrixLocalizations.of(context);
        final bool isFavorite = favoriteIds.contains(tool.id);
        return IconButton(
          tooltip: isFavorite ? strings.removeFavorite : strings.addFavorite,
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

class _MyView extends StatelessWidget {
  const _MyView({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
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
                    _SettingsSection(
                      icon: Icons.settings_outlined,
                      title: strings.settings,
                      description: strings.settingsDescription,
                      onTap: onOpenSettings,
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

  static const String _email = 'azurekiln@foxmail.com';
  static const String _website = 'https://suanxiwanjie.cn';

  Future<void> _copyEmail(BuildContext context) async {
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    await Clipboard.setData(const ClipboardData(text: _email));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.emailCopied)),
    );
  }

  Future<void> _openWebsite(BuildContext context) async {
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    final Uri uri = Uri.parse(_website);
    bool launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on MissingPluginException {
      // HarmonyOS uses the native platform channel fallback below.
    } on PlatformException {
      // Try the native fallback when the URL plugin has no platform backend.
    }
    if (!launched) {
      try {
        await const MethodChannel('netrix/platform').invokeMethod<void>(
          'openUrl',
          <String, Object>{'url': uri.toString()},
        );
        launched = true;
      } on PlatformException {
        launched = false;
      } on MissingPluginException {
        launched = false;
      }
    }
    if (!context.mounted || launched) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.websiteOpenFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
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
                    Text(strings.preferences,
                        style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      strings.preferencesDescription,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    _SettingsSection(
                      icon: Icons.view_quilt_outlined,
                      title: strings.toolList,
                      description: strings.toolListDescription,
                      child: SegmentedButton<ToolCardDensity>(
                        segments: <ButtonSegment<ToolCardDensity>>[
                          ButtonSegment<ToolCardDensity>(
                            value: ToolCardDensity.standard,
                            icon: Icon(Icons.view_agenda_outlined),
                            label: Text(strings.standardCard),
                          ),
                          ButtonSegment<ToolCardDensity>(
                            value: ToolCardDensity.compact,
                            icon: Icon(Icons.view_compact_outlined),
                            label: Text(strings.compactRows),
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
                      title: strings.appearance,
                      description: strings.appearanceDescription,
                      child: ValueListenableBuilder<ThemeMode>(
                        valueListenable: themeMode,
                        builder: (BuildContext context, ThemeMode mode,
                            Widget? child) {
                          return DropdownButtonFormField<ThemeMode>(
                            value: mode,
                            decoration:
                                InputDecoration(labelText: strings.themeMode),
                            items: <DropdownMenuItem<ThemeMode>>[
                              DropdownMenuItem(
                                  value: ThemeMode.system,
                                  child: Text(strings.followSystem)),
                              DropdownMenuItem(
                                  value: ThemeMode.light,
                                  child: Text(strings.light)),
                              DropdownMenuItem(
                                  value: ThemeMode.dark,
                                  child: Text(strings.dark)),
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
                      title: strings.usageHistory,
                      description: strings.usageHistoryDescription,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.tonalIcon(
                          onPressed: onClearRecent,
                          icon: const Icon(Icons.delete_sweep_outlined),
                          label: Text(strings.clearRecent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SettingsSection(
                      icon: Icons.info_outline,
                      title: strings.about,
                      description:
                          '${strings.version}: ${strings.versionValue}',
                      child: Text(
                        strings.copyright,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SettingsSection(
                      icon: Icons.mail_outline,
                      title: strings.feedback,
                      description: strings.feedbackDescription,
                      child: Row(
                        children: <Widget>[
                          const Expanded(child: SelectableText(_email)),
                          IconButton(
                            tooltip: strings.copyEmail,
                            onPressed: () => _copyEmail(context),
                            icon: const Icon(Icons.content_copy_outlined),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SettingsSection(
                      icon: Icons.language_outlined,
                      title: strings.website,
                      description: _website,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.tonalIcon(
                          onPressed: () => _openWebsite(context),
                          icon: const Icon(Icons.open_in_new),
                          label: Text(strings.openWebsite),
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

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({
    required this.cardDensity,
    required this.themeMode,
    required this.onDensityChanged,
    required this.onThemeModeChanged,
    required this.onClearRecent,
  });

  final ValueNotifier<ToolCardDensity> cardDensity;
  final ValueNotifier<ThemeMode> themeMode;
  final ValueChanged<ToolCardDensity> onDensityChanged;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onClearRecent;

  @override
  Widget build(BuildContext context) {
    final NetrixLocalizations strings = NetrixLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body: ValueListenableBuilder<ToolCardDensity>(
        valueListenable: cardDensity,
        builder:
            (BuildContext context, ToolCardDensity density, Widget? child) {
          return _SettingsView(
            density: density,
            themeMode: themeMode,
            onDensityChanged: onDensityChanged,
            onThemeModeChanged: onThemeModeChanged,
            onClearRecent: onClearRecent,
          );
        },
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.description,
    this.child,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: onTap == null ? Clip.none : Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
              if (child != null) ...<Widget>[
                const SizedBox(height: 16),
                child!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
