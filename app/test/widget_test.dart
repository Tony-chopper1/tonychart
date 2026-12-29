import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/main.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

void main() {
  testWidgets('Desktop layout shows navigation rail, chat list, and active chat',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.text('tonychart'), findsOneWidget);
    expect(find.text('Maya Lin'), findsWidgets);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Mobile layout uses bottom navigation bar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('Sending a message appends it to the active conversation',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Write an encrypted message…'),
      'Hello E2EE world',
    );
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();

    // Appears in both the chat list preview and the active conversation bubble.
    expect(find.text('Hello E2EE world'), findsNWidgets(2));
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

  test('Time-based snapshot share keeps key in URL fragment', () {
    final vm = AppViewModel();
    final record = vm.createShareLink(
      chatId: 'c_maya',
      mode: ShareMode.readOnlySnapshot,
      ttl: const Duration(hours: 1),
    );
    expect(record.url, contains('#key='));
  });

  testWidgets('Medium desktop layout (900px) renders without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('tonychart'), findsOneWidget);
  });

  testWidgets('Time-based share dialog generates expiring snapshot link',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.byTooltip('Time-based share & disappearing timer'));
    await tester.pumpAndSettle();

    expect(find.text('Generate Link'), findsOneWidget);
    await tester.tap(find.text('Generate Link'));
    await tester.pumpAndSettle();

    expect(find.textContaining('https://tonychart.app/s/'), findsOneWidget);
  });
}
