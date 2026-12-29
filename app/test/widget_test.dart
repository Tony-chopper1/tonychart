import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/main.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

void main() {
  testWidgets('Desktop layout shows clean 2-pane Telegram layout without nav rail',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byTooltip('Menu'), findsOneWidget);
    expect(find.text('Maya Lin'), findsWidgets);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('Mobile layout shows chat list and opens conversation on tap',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Maya Lin'), findsOneWidget);

    await tester.tap(find.text('Maya Lin'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Time-based share'), findsOneWidget);
  });

  testWidgets('Sending a message updates both chat list and conversation',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Message'),
      'Hello E2EE world',
    );
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();

    expect(find.text('Hello E2EE world'), findsNWidgets(2));
  });

  testWidgets('Typing /vault in search opens stealth passcode screen',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Search'),
      '/vault',
    );
    await tester.pumpAndSettle();

    expect(find.text('Enter your passcode'), findsOneWidget);
  });

  test('Hidden vault PIN differentiates real vault and decoy inbox', () {
    final vm = AppViewModel();
    expect(vm.unlockVaultWithPin('9999'), VaultState.locked);

    expect(vm.unlockVaultWithPin('0000'), VaultState.decoyUnlocked);
    expect(vm.visibleThreads.any((t) => t.title == 'Weekend Groceries'), isTrue);
    expect(vm.visibleThreads.any((t) => t.title == 'Zero-Trace Drop'), isFalse);

    vm.lockVault();
    expect(vm.unlockVaultWithPin('1234'), VaultState.realUnlocked);
    expect(vm.visibleThreads.any((t) => t.title == 'Zero-Trace Drop'), isTrue);
    expect(vm.visibleThreads.any((t) => t.title == 'Weekend Groceries'), isFalse);
  });

  testWidgets('Time-based share dialog generates expiring snapshot link',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.byTooltip('Time-based share'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Generate Link'));
    await tester.pumpAndSettle();

    expect(find.textContaining('https://tonychart.app/s/'), findsOneWidget);
  });
}
