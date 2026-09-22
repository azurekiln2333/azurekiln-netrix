import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:netrix/main.dart';

void main() {
  testWidgets('renders the Material 3 toolbox and switches destinations',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NetrixApp());
    await tester.pumpAndSettle();

    expect(find.text('网络工具箱'), findsOneWidget);
    expect(find.text('主机连通性'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('最近使用'), findsOneWidget);
    expect(find.text('最近'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(const ValueKey<String>('home-local-network')),
        findsOneWidget);
    expect(tester.getSize(find.byType(Card).at(1)).height, 136);

    await tester.tap(find.byTooltip('查看全部工具'));
    await tester.pumpAndSettle();
    expect(find.text('全部工具'), findsWidgets);
    expect(find.text('主机连通性'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.text('收藏'));
    await tester.pumpAndSettle();
    expect(find.text('还没有收藏工具'), findsOneWidget);

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('清除最近使用'), findsOneWidget);
    expect(find.text('主题模式'), findsOneWidget);
  });

  testWidgets('toggles favorites and renders compact tools as one row',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NetrixApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('全部').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('紧凑'));
    await tester.pumpAndSettle();

    final Finder row = find.byType(Card).first;
    expect(tester.getSize(row).height, 68);
    expect(find.byTooltip('添加收藏'), findsWidgets);
    expect(find.byTooltip('打开工具'), findsWidgets);

    await tester.tap(find.byTooltip('添加收藏').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('取消收藏'), findsWidgets);

    await tester.tap(find.text('收藏'));
    await tester.pumpAndSettle();
    expect(find.text('主机连通性'), findsOneWidget);
    expect(find.byTooltip('取消收藏'), findsOneWidget);
  });

  testWidgets('search filters tools and opens a tool page',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NetrixApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('全部').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '子网');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('IPv4 子网计算'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('IPv4 子网计算'), findsOneWidget);
    expect(find.text('主机连通性'), findsNothing);

    await tester.tap(find.text('IPv4 子网计算'));
    await tester.pumpAndSettle();
    expect(find.text('运行工具'), findsOneWidget);
    expect(find.text('IPv4 CIDR Calculator'), findsOneWidget);
    expect(find.byTooltip('添加收藏'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('首页'));
    await tester.pumpAndSettle();
    expect(find.text('最近使用'), findsOneWidget);
    expect(find.text('IPv4 子网计算'), findsOneWidget);
  });
}
