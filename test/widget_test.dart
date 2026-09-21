import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:netrix/main.dart';
import 'package:netrix/ui/home_page.dart';

void main() {
  testWidgets('renders the Material 3 toolbox home and opens a tool',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NetrixApp());
    await tester.pumpAndSettle();

    expect(find.text('网络工具箱'), findsOneWidget);
    expect(find.text('主机连通性'), findsOneWidget);
    expect(find.byType(SegmentedButton<ToolCardDensity>), findsOneWidget);

    final Finder firstCard = find.ancestor(
      of: find.text('主机连通性'),
      matching: find.byType(Card),
    );
    final double standardHeight = tester.getSize(firstCard).height;
    await tester.tap(find.text('紧凑'));
    await tester.pumpAndSettle();
    expect(tester.getSize(firstCard).height, lessThan(standardHeight));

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
  });
}
