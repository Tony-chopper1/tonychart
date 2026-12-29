import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/main.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

void main() {
  testWidgets('Desktop layout renders floating liquid-glass 3-panel shell',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.text('Tonychart'), findsOneWidget);
    expect(find.text('New Chat'), findsOneWidget);
    expect(find.text('Maya Lin'), findsWidgets);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('liquid-shader-v3.fig'), findsOneWidget);
  });

  testWidgets('Mobile layout shows floating glass chat list and dock',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.text('Tonychart'), findsOneWidget);
    await tester.tap(find.text('Maya Lin'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('Sending a message updates both chat list and conversation',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Write a message to Maya Lin…'),
      'Hello glass world',
    );
    await tester.tap(find.byTooltip('Send message'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Hello glass world'), findsNWidgets(2));
  });

  testWidgets('Typing /vault in search opens stealth passcode screen',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Search chats, @handles…'),
      '/vault',
    );
    await tester.pump(const Duration(milliseconds: 300));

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
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Generate Link'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('https://tonychart.app/s/'), findsOneWidget);
  });

  test('Forwarding a message copies it to selected chats with attribution', () {
    final vm = AppViewModel();
    final original = vm.messagesFor('c_maya').first;
    vm.forwardMessage(
      message: original,
      targetChatIds: const ['c_alex', 'c_core'],
    );

    final alexLast = vm.messagesFor('c_alex').last;
    final coreLast = vm.messagesFor('c_core').last;
    expect(alexLast.text, original.text);
    expect(alexLast.forwardedFrom, 'Maya Lin');
    expect(coreLast.text, original.text);
    expect(coreLast.forwardedFrom, 'Maya Lin');
  });

  test('Selecting Bots section switches filter pill folder to Bots', () {
    final vm = AppViewModel();
    expect(vm.activeFolder, ChatFolder.all);

    vm.setSection(AppSection.bots);
    expect(vm.activeFolder, ChatFolder.bots);
    expect(vm.visibleThreads.every((t) => t.isBot), isTrue);
  });

  test('Dark theme is enabled by default', () {
    final vm = AppViewModel();
    expect(vm.themeMode, ThemeMode.dark);
    expect(vm.isDarkMode, isTrue);
  });
}
