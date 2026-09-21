import 'package:flutter/material.dart';

import '../core/models.dart';
import 'tool_page.dart';

enum ToolCardDensity { standard, compact }

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.tools,
    required this.themeMode,
    this.cardDensity,
  });

  final List<ToolDefinition> tools;
  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<ToolCardDensity>? cardDensity;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  late final ValueNotifier<ToolCardDensity> _cardDensity;
  late final bool _ownsCardDensity;
  ToolCategory? _category;

  @override
  void initState() {
    super.initState();
    _ownsCardDensity = widget.cardDensity == null;
    _cardDensity = widget.cardDensity ??
        ValueNotifier<ToolCardDensity>(ToolCardDensity.standard);
    _searchController.addListener(_refresh);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_refresh)
      ..dispose();
    if (_ownsCardDensity) _cardDensity.dispose();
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
            tool.category.label
          ].any((String value) => value.toLowerCase().contains(query));
      return categoryMatches && textMatches;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ToolCardDensity>(
      valueListenable: _cardDensity,
      builder: (BuildContext context, ToolCardDensity density, Widget? child) {
        return _buildPage(context, density);
      },
    );
  }

  Widget _buildPage(BuildContext context, ToolCardDensity density) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Netrix'),
        actions: <Widget>[
          PopupMenuButton<ThemeMode>(
            tooltip: '主题模式',
            icon: const Icon(Icons.brightness_6_outlined),
            initialValue: widget.themeMode.value,
            onSelected: (ThemeMode mode) => widget.themeMode.value = mode,
            itemBuilder: (BuildContext context) =>
                const <PopupMenuEntry<ThemeMode>>[
              PopupMenuItem(value: ThemeMode.system, child: Text('跟随系统')),
              PopupMenuItem(value: ThemeMode.light, child: Text('浅色')),
              PopupMenuItem(value: ThemeMode.dark, child: Text('深色')),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double horizontal = constraints.maxWidth < 600 ? 16 : 32;
          return CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 0),
                sliver: SliverToBoxAdapter(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('网络工具箱', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 6),
                        Text('诊断连接、解析地址、测试 Web 请求并处理常见编码。',
                            style: theme.textTheme.bodyLarge),
                        const SizedBox(height: 22),
                        TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search), hintText: '搜索工具'),
                        ),
                        const SizedBox(height: 14),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              FilterChip(
                                label: const Text('全部'),
                                selected: _category == null,
                                onSelected: (_) =>
                                    setState(() => _category = null),
                              ),
                              const SizedBox(width: 8),
                              for (final ToolCategory category
                                  in ToolCategory.values) ...<Widget>[
                                FilterChip(
                                  avatar: Icon(category.icon, size: 17),
                                  label: Text(category.label),
                                  selected: _category == category,
                                  onSelected: (_) =>
                                      setState(() => _category = category),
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
                              if (values.isNotEmpty) {
                                _cardDensity.value = values.first;
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 32),
                sliver: _filteredTools.isEmpty
                    ? const SliverFillRemaining(
                        hasScrollBody: false, child: _EmptyTools())
                    : SliverGrid(
                        delegate: SliverChildBuilderDelegate(
                          (BuildContext context, int index) => _ToolCard(
                            tool: _filteredTools[index],
                            density: density,
                          ),
                          childCount: _filteredTools.length,
                        ),
                        gridDelegate:
                            SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 360,
                          mainAxisExtent:
                              density == ToolCardDensity.compact ? 124 : 176,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.tool, required this.density});

  final ToolDefinition tool;
  final ToolCardDensity density;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => ToolPage(tool: tool))),
        child: Padding(
          padding: EdgeInsets.all(
            density == ToolCardDensity.compact ? 14 : 18,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(tool.icon, color: theme.colorScheme.primary),
                  const Spacer(),
                  Icon(Icons.arrow_outward_outlined,
                      size: 18, color: theme.colorScheme.onSurfaceVariant),
                ],
              ),
              const Spacer(),
              Text(
                tool.title,
                style: density == ToolCardDensity.compact
                    ? theme.textTheme.titleSmall
                    : theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(tool.description,
                  maxLines: density == ToolCardDensity.compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyTools extends StatelessWidget {
  const _EmptyTools();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.search_off_outlined,
              size: 48, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          const Text('没有匹配的工具'),
        ],
      ),
    );
  }
}
