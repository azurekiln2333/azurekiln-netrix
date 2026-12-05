import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:netrix/core/localization.dart';
import 'package:netrix/main.dart';

void main() {
  test('uses the Traditional Chinese catalog for zh-TW', () {
    const NetrixLocalizations strings = NetrixLocalizations(Locale('zh', 'TW'));
    expect(strings.settings, '設定');
    expect(strings.publicIp, '公網 IP');
  });

  testWidgets('renders the Material 3 toolbox and switches destinations',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const NetrixApp(locale: Locale('zh', 'CN')),
    );
    await tester.pumpAndSettle();

    expect(find.text('网络工具箱'), findsOneWidget);
    expect(find.text('主机连通性'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('最近使用'), findsOneWidget);
    expect(find.text('最近'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(const ValueKey<String>('home-local-network')),
        findsOneWidget);
    final Finder localNetworkCard =
        find.byKey(const ValueKey<String>('home-local-network'));
    final double expandedHeight = tester.getSize(localNetworkCard).height;
    expect(expandedHeight, greaterThan(40));

    await tester.tap(find.text('本机网络').first);
    await tester.pumpAndSettle();
    expect(tester.getSize(localNetworkCard).height, lessThan(expandedHeight));

    await tester.tap(find.text('本机网络').first);
    await tester.pumpAndSettle();
    expect(tester.getSize(localNetworkCard).height, expandedHeight);

    await tester.tap(find.byTooltip('查看全部工具'));
    await tester.pumpAndSettle();
    expect(find.text('全部工具'), findsOneWidget);
    expect(find.text('主机连通性'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.text('收藏'));
    await tester.pumpAndSettle();
    expect(find.text('还没有收藏工具'), findsOneWidget);

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('关于 Netrix'), findsNothing);
    expect(find.text('反馈'), findsNothing);
    expect(find.text('官网'), findsNothing);
    await tester.tap(find.text('设置').first);
    await tester.pumpAndSettle();
    expect(find.text('清除最近使用'), findsOneWidget);
    expect(find.text('主题模式'), findsOneWidget);
    expect(find.text('关于 Netrix'), findsOneWidget);
    expect(find.text('反馈'), findsOneWidget);
    expect(find.text('官网'), findsOneWidget);
  });

  testWidgets('toggles favorites and renders compact tools as one row',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const NetrixApp(locale: Locale('zh', 'CN')),
    );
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
    await tester.pumpWidget(
      const NetrixApp(locale: Locale('zh', 'CN')),
    );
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

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('首页'));
    await tester.pumpAndSettle();
    expect(find.text('最近使用'), findsOneWidget);
    expect(find.text('IPv4 子网计算'), findsOneWidget);
  });
}
