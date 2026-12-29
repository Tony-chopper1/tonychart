import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonychart/data/services/e2ee_service.dart';
import 'package:tonychart/data/services/stego_service.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/main.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

AppViewModel _signedInVm() => AppViewModel()..signIn('tonychart_dev');

void main() {
  testWidgets('First launch shows Sign Up / Log In with Google and no passkey wording',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.text('Sign Up'), findsWidgets);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Enter username'), findsOneWidget);
    expect(find.text('Sign up with Google'), findsOneWidget);
    expect(find.textContaining('Passkey'), findsNothing);
    expect(find.textContaining('passkey'), findsNothing);

    await tester.tap(find.text('Log In'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Recently logged in'), findsOneWidget);
  });

  testWidgets('Tapping Google Sign-Up opens account chooser instead of auto-login',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Enter username'),
      'tony_dev',
    );
    await tester.tap(find.text('Sign up with Google'));
    await tester.pump(const Duration(milliseconds: 300));

    // Must show chooser dialog and NOT log in automatically!
    expect(vm.isAuthenticated, isFalse);
    expect(find.text('Choose a Google account'), findsOneWidget);
    expect(find.text('Use another account'), findsOneWidget);

    await tester.tap(find.text('chopper282007@gmail.com'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(vm.isAuthenticated, isTrue);
    expect(vm.currentUsername, '@tony_dev');
    expect(vm.currentEmail, 'chopper282007@gmail.com');
  });

  testWidgets('Desktop layout renders floating liquid-glass 3-panel shell',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _signedInVm();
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

    final vm = _signedInVm();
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

    final vm = _signedInVm();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Write a message to Maya Lin…'),
      'Hello glass world',
    );
    await tester.tap(find.byTooltip('Send message'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Hello glass world'), findsNWidgets(2));
  });

  testWidgets('Typing /vault in search opens one-time 4-digit PIN setup',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _signedInVm();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Search chats, @handles…'),
      '/vault',
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Set a 4-digit PIN'), findsOneWidget);
  });

  test('One-time 4-digit PIN setup unlocks private chat and keeps decoy', () {
    final vm = _signedInVm();
    expect(vm.hasVaultPin, isFalse);

    vm.setVaultPin('2580');
    expect(vm.hasVaultPin, isTrue);
    expect(vm.vaultState, VaultState.realUnlocked);
    expect(vm.visibleThreads.any((t) => t.title == 'Zero-Trace Drop'), isTrue);

    vm.lockVault();
    expect(vm.unlockVaultWithPin('9999'), VaultState.locked);

    expect(vm.unlockVaultWithPin('0000'), VaultState.decoyUnlocked);
    expect(vm.visibleThreads.any((t) => t.title == 'Weekend Groceries'), isTrue);
    expect(vm.visibleThreads.any((t) => t.title == 'Zero-Trace Drop'), isFalse);

    vm.lockVault();
    expect(vm.unlockVaultWithPin('2580'), VaultState.realUnlocked);
    expect(vm.visibleThreads.any((t) => t.title == 'Zero-Trace Drop'), isTrue);
  });

  testWidgets('Time-based share dialog generates expiring snapshot link',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _signedInVm();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.byTooltip('Time-based share'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Generate Link'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('https://tonychart.app/s/'), findsOneWidget);
  });

  test('Forwarding a message copies it to selected chats with attribution', () {
    final vm = _signedInVm();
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

  test('E2eeService seals and opens snapshots while rejecting tampered data',
      () {
    final e2ee = E2eeService();
    final key = e2ee.generateSnapshotFragmentKey();
    final wrongKey = e2ee.generateSnapshotFragmentKey();

    final sealed = e2ee.sealSnapshot('{"messages":["hello"]}', key);
    expect(sealed, isNot(contains('hello')));
    expect(e2ee.openSnapshot(sealed, key), '{"messages":["hello"]}');

    expect(
      () => e2ee.openSnapshot(sealed, wrongKey),
      throwsA(isA<FormatException>()),
    );

    final tampered =
        sealed.endsWith('A') ? '${sealed.substring(0, sealed.length - 1)}B' : '${sealed.substring(0, sealed.length - 1)}A';
    expect(
      () => e2ee.openSnapshot(tampered, key),
      throwsA(isA<FormatException>()),
    );
  });

  testWidgets('Media section displays Images, MP4, MP3, and Links categories',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _signedInVm();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.text('Media').first);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Images'), findsOneWidget);
    expect(find.text('MP4'), findsOneWidget);
    expect(find.text('MP3'), findsOneWidget);
    expect(find.text('Links'), findsOneWidget);
    expect(find.text('glass_ui_mock.png'), findsOneWidget);

    await tester.tap(find.text('MP4'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('liquid_tab_demo.mp4'), findsOneWidget);

    await tester.tap(find.text('MP3'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('voice_note_crypto.mp3'), findsOneWidget);

    await tester.tap(find.text('Links'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('TonyChart GitHub Repository'), findsOneWidget);
  });

  test('Dark theme is enabled by default', () {
    final vm = AppViewModel();
    expect(vm.themeMode, ThemeMode.dark);
    expect(vm.isDarkMode, isTrue);
  });

  test('E2eeService derives symmetric safety fingerprints and secure snapshot keys',
      () {
    final e2ee = E2eeService();
    final fp1 = e2ee.safetyFingerprint('@alice', '@bob');
    final fp2 = e2ee.safetyFingerprint('@bob', '@alice');
    expect(fp1, fp2);
    expect(fp1.split(' ').length, 4);

    final k1 = e2ee.generateSnapshotFragmentKey();
    final k2 = e2ee.generateSnapshotFragmentKey();
    expect(k1, isNot(k2));
    expect(k1.length, greaterThanOrEqualTo(42));
  });

  test('Dual-key vault derives distinct keys for real vs decoy PIN', () {
    final vm = _signedInVm();
    vm.setVaultPin('2580');
    final realKey = vm.activeVaultKey;
    expect(realKey, isNotNull);

    vm.lockVault();
    expect(vm.activeVaultKey, isNull);

    expect(vm.unlockVaultWithPin('0000'), VaultState.decoyUnlocked);
    final decoyKey = vm.activeVaultKey;
    expect(decoyKey, isNotNull);
    expect(decoyKey, isNot(realKey));

    vm.triggerPanicLock();
    expect(vm.panicLocked, isTrue);
    expect(vm.vaultState, VaultState.locked);
    expect(vm.activeVaultKey, isNull);
  });

  test('StegoService embeds, extracts, and rejects wrong passphrase or tampering',
      () {
    final stego = StegoService();
    final carrier = StegoService.createCarrierRgba(64, 64);

    final embedded = stego.embedMessage(
      carrierRgba: carrier,
      secretMessage: 'meet at midnight #vault',
      passphrase: 'correct horse battery staple',
    );
    expect(embedded.length, carrier.length);

    final revealed = stego.extractMessage(
      stegoRgba: embedded,
      passphrase: 'correct horse battery staple',
    );
    expect(revealed, 'meet at midnight #vault');

    // Wrong passphrase rejected
    expect(
      () => stego.extractMessage(stegoRgba: embedded, passphrase: 'wrong'),
      throwsA(isA<FormatException>()),
    );

    // Tampered RGB LSB rejected
    embedded[0] ^= 1;
    expect(
      () => stego.extractMessage(
        stegoRgba: embedded,
        passphrase: 'correct horse battery staple',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('Uploading a regular image adds MessageKind.image and updates Media Images',
      () async {
    final vm = _signedInVm();
    final samplePng = Uint8List.fromList([
      137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82,
    ]);

    await vm.sendImageMessage(
      chatId: 'c_maya',
      fileName: 'vacation.png',
      bytes: samplePng,
      caption: 'Beach sunset',
    );

    final last = vm.messagesFor('c_maya').last;
    expect(last.kind, MessageKind.image);
    expect(last.isStegoHidden, isFalse);
    expect(last.attachmentName, 'vacation.png');
    expect(last.text, 'Beach sunset');
    expect(last.imageBytes, samplePng);

    final mediaImages = vm.mediaItemsFor(MediaCategory.images);
    expect(mediaImages.any((m) => m.title == 'vacation.png'), isTrue);
  });
}
