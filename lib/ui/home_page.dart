import 'package:flutter/material.dart';

import '../core/models.dart';
import 'tool_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.tools, required this.themeMode});

  final List<ToolDefinition> tools;
  final ValueNotifier<ThemeMode> themeMode;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  ToolCategory? _category;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_refresh);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_refresh)
      ..dispose();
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
                          (BuildContext context, int index) =>
                              _ToolCard(tool: _filteredTools[index]),
                          childCount: _filteredTools.length,
                        ),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 360,
                          mainAxisExtent: 176,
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
  const _ToolCard({required this.tool});

  final ToolDefinition tool;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => ToolPage(tool: tool))),
        child: Padding(
          padding: const EdgeInsets.all(18),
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
              Text(tool.title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(tool.description,
                  maxLines: 2,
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
