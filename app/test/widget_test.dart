import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tonychart/data/repositories/chat_repository.dart';
import 'package:tonychart/data/services/e2ee_service.dart';
import 'package:tonychart/data/services/stego_service.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/main.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

/// Creates a signed-in ViewModel with explicit test chats (app itself starts empty).
AppViewModel _seededVm() {
  final vm = AppViewModel()..signIn('tonychart_dev');
  final maya = vm.createNewChat(title: 'Maya Lin', handle: '@mayalin');
  vm.sendTextMessage(chatId: maya.id, text: 'Welcome to encrypted chat');
  final core = vm.createNewChat(
    title: 'Core Group',
    handle: '@core_group',
    isGroup: true,
  );
  vm.sendTextMessage(chatId: core.id, text: 'Group channel ready');
  vm.selectChat(maya.id);
  return vm;
}

void main() {
  testWidgets('Fresh launch has zero demo accounts, chats, or media',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    expect(vm.recentAccounts, isEmpty);
    expect(vm.visibleThreads, isEmpty);
    expect(vm.mediaItemsFor(MediaCategory.images), isEmpty);

    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.text('Sign Up'), findsWidgets);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Enter username'), findsOneWidget);
    expect(find.text('Sign up with Google'), findsOneWidget);
    expect(find.textContaining('Passkey'), findsNothing);
    expect(find.textContaining('passkey'), findsNothing);

    await tester.tap(find.text('Log In'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Recently logged in'), findsNothing);
    expect(find.text('maya.lin@gmail.com'), findsNothing);
  });

  testWidgets('Signed-in fresh app shows clean empty chat state with New Chat',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel()..signIn('my_real_user', email: 'me@example.com');
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.text('Tonychart'), findsOneWidget);
    expect(find.text('No chats yet'), findsOneWidget);
    expect(find.text('Maya Lin'), findsNothing);
    expect(find.text('Alex Rivera'), findsNothing);
  });

  testWidgets('Desktop layout renders 3-panel shell with created chats',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _seededVm();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    expect(find.text('Tonychart'), findsOneWidget);
    expect(find.text('New Chat'), findsOneWidget);
    expect(find.text('Maya Lin'), findsWidgets);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('Sending a message updates both chat list and conversation',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _seededVm();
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

    final vm = _seededVm();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Search chats, @handles…'),
      '/vault',
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Set a 4-digit PIN'), findsOneWidget);
  });

  test('Dual-key vault isolates real and decoy partitions with zero demo chats',
      () {
    final vm = AppViewModel()..signIn('my_user');
    expect(vm.hasVaultPin, isFalse);

    vm.setVaultPin('2580');
    expect(vm.hasVaultPin, isTrue);
    final realKey = vm.activeVaultKey;
    expect(realKey, isNotNull);

    final secret = vm.createNewChat(title: 'Secret Note');
    expect(vm.visibleThreads.any((t) => t.id == secret.id), isTrue);

    vm.lockVault();
    expect(vm.unlockVaultWithPin('9999'), VaultState.locked);
    expect(vm.activeVaultKey, isNull);

    expect(vm.unlockVaultWithPin('0000'), VaultState.decoyUnlocked);
    expect(vm.activeVaultKey, isNot(realKey));
    expect(vm.visibleThreads.any((t) => t.id == secret.id), isFalse);

    vm.triggerPanicLock();
    expect(vm.panicLocked, isTrue);
    expect(vm.vaultState, VaultState.locked);
    expect(vm.activeVaultKey, isNull);
  });

  testWidgets('Time-based share dialog generates expiring snapshot link',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _seededVm();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.byTooltip('Time-based share'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Generate Link'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('https://tonychart.app/s/'), findsOneWidget);
  });

  test('Forwarding a message copies it to selected chats with attribution', () {
    final vm = _seededVm();
    final threads = vm.visibleThreads;
    final from = threads.first;
    final to = threads.last;
    final original = vm.messagesFor(from.id).first;

    vm.forwardMessage(
      message: original,
      targetChatIds: [to.id],
    );

    final forwarded = vm.messagesFor(to.id).last;
    expect(forwarded.text, original.text);
    expect(forwarded.forwardedFrom, original.senderName);
  });

  testWidgets('Media section displays all 4 category tabs cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _seededVm();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.text('Media').first);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Images'), findsOneWidget);
    expect(find.text('MP4'), findsOneWidget);
    expect(find.text('MP3'), findsOneWidget);
    expect(find.text('Links'), findsOneWidget);
    expect(find.text('No items yet'), findsOneWidget);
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

    final tampered = sealed.endsWith('A')
        ? '${sealed.substring(0, sealed.length - 1)}B'
        : '${sealed.substring(0, sealed.length - 1)}A';
    expect(
      () => e2ee.openSnapshot(tampered, key),
      throwsA(isA<FormatException>()),
    );
  });

  test('Dark theme is enabled by default', () {
    final vm = AppViewModel();
    expect(vm.themeMode, ThemeMode.dark);
    expect(vm.isDarkMode, isTrue);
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

    expect(
      () => stego.extractMessage(stegoRgba: embedded, passphrase: 'wrong'),
      throwsA(isA<FormatException>()),
    );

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
    final vm = _seededVm();
    final chatId = vm.visibleThreads.first.id;
    final samplePng = Uint8List.fromList([
      137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82,
    ]);

    await vm.sendImageMessage(
      chatId: chatId,
      fileName: 'vacation.png',
      bytes: samplePng,
      caption: 'Beach sunset',
    );

    final last = vm.messagesFor(chatId).last;
    expect(last.kind, MessageKind.image);
    expect(last.isStegoHidden, isFalse);
    expect(last.attachmentName, 'vacation.png');
    expect(last.text, 'Beach sunset');
    expect(last.imageBytes, samplePng);

    final mediaImages = vm.mediaItemsFor(MediaCategory.images);
    expect(mediaImages.any((m) => m.title == 'vacation.png'), isTrue);
  });

  test('Unique ID codes and contact QR payloads add contacts with name', () {
    final e2ee = E2eeService();
    final idA = e2ee.generateUserIdCode('@alice');
    final idA2 = e2ee.generateUserIdCode('alice');
    final idB = e2ee.generateUserIdCode('@bob');
    expect(idA, matches(RegExp(r'^TC-[0-9A-F]{4}-[0-9A-F]{4}$')));
    expect(idA, idA2);
    expect(idA, isNot(idB));

    final qr = e2ee.buildContactQrPayload(
      displayName: 'Alice Wonder',
      username: '@alice',
      userIdCode: idA,
    );
    final vm = AppViewModel()..signIn('bob');
    final added = vm.addContactFromQrOrId(qr);
    expect(added, isNotNull);
    expect(added!.title, 'Alice Wonder');
    expect(added.handle, '@alice');

    // Also works with bare unique ID code
    final byCode = vm.addContactFromQrOrId(idB);
    expect(byCode, isNotNull);
    expect(byCode!.title, idB);
  });

  testWidgets('QR section shows Scanner, My QR, and Share Contact tabs',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel()..signIn('pavan', displayName: 'Pavan');
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.text('Add'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Scanner'), findsOneWidget);
    expect(find.text('My QR'), findsOneWidget);
    expect(find.text('Share Contact'), findsOneWidget);

    await tester.tap(find.text('Share Contact'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Unique ID Code'), findsOneWidget);
    expect(find.text(vm.currentUserIdCode), findsOneWidget);
  });

  test('Profile photo can be set and removed cleanly', () {
    final vm = AppViewModel()..signIn('pavan', displayName: 'Pavan');
    expect(vm.currentAvatarBytes, isNull);

    final sample = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
    vm.setProfileImage(sample);
    expect(vm.currentAvatarBytes, sample);

    vm.setProfileImage(null);
    expect(vm.currentAvatarBytes, isNull);
  });

  testWidgets('Editing profile name and saving does not throw dispose error',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel()..signIn('pavan', displayName: 'Pavan');
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(
      find.widgetWithText(TextField, 'Display name'),
      'Pavan Chand',
    );
    await tester.tap(find.text('Save'));
    // Wait full dialog exit transition to prove controllers aren't disposed early!
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(vm.currentDisplayName, 'Pavan Chand');
    expect(find.text('Pavan Chand'), findsOneWidget);
  });

  test('Session, chats, and messages persist across app restarts', () async {
    SharedPreferences.setMockInitialValues({});

    final vm1 = AppViewModel()..signIn('pavan', email: 'pavan@gmail.com', displayName: 'Pavan');
    final chat = vm1.createNewChat(title: 'Alice', handle: '@alice');
    vm1.sendTextMessage(chatId: chat.id, text: 'Persisted hello');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Simulate closing and reopening the app with a brand-new ViewModel
    final vm2 = AppViewModel();
    expect(vm2.isAuthenticated, isFalse);
    await vm2.loadPersistedSession();

    expect(vm2.isAuthenticated, isTrue);
    expect(vm2.currentUsername, '@pavan');
    expect(vm2.currentEmail, 'pavan@gmail.com');
    expect(vm2.visibleThreads.any((t) => t.handle == '@alice'), isTrue);
    final restoredChat = vm2.visibleThreads.firstWhere((t) => t.handle == '@alice');
    expect(vm2.messagesFor(restoredChat.id).last.text, 'Persisted hello');
  });

  testWidgets('Invalid email or offline submit does NOT bypass login',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = AppViewModel();
    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.enterText(
      find.widgetWithText(TextField, 'Enter username'),
      'real_user',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter email'),
      'not-an-email',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter password'),
      'secret123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(vm.isAuthenticated, isFalse);
    expect(find.text('Please enter a valid email address.'), findsOneWidget);

    // Valid format but offline / rejected auth must still refuse bypass login
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter email'),
      'user@example.com',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(vm.isAuthenticated, isFalse);
    expect(vm.authError, isNotNull);
  });

  test('Canonical dmRoomId is symmetric and incoming WS messages auto-create threads',
      () {
    SharedPreferences.setMockInitialValues({});
    expect(
      ChatRepository.dmRoomId('@Alice', 'bob'),
      ChatRepository.dmRoomId('Bob', '@alice'),
    );
    expect(ChatRepository.dmRoomId('@Alice', 'bob'), 'dm:alice:bob');

    final vm = AppViewModel()..signIn('bob', email: 'bob@example.com');
    expect(vm.visibleThreads, isEmpty);

    // Incoming DM text from Alice arrives over WebSocket
    final added = vm.handleIncomingServerMessageForTest({
      'id': 'srv_msg_1',
      'chat_id': 'dm:alice:bob',
      'sender_username': '@alice',
      'ciphertext': 'Instant hello from Alice!',
      'kind': 'text',
      'is_silent': false,
      'created_at': DateTime.now().toIso8601String(),
    });
    expect(added, isTrue);
    expect(vm.visibleThreads.length, 1);
    final thread = vm.visibleThreads.first;
    expect(thread.handle, '@alice');
    expect(thread.unreadCount, 1);
    expect(vm.messagesFor(thread.id).last.text, 'Instant hello from Alice!');
    expect(vm.messagesFor(thread.id).last.isOutgoing, isFalse);

    // Duplicate message ID is ignored cleanly
    expect(
      vm.handleIncomingServerMessageForTest({
        'id': 'srv_msg_1',
        'chat_id': 'dm:alice:bob',
        'sender_username': '@alice',
        'ciphertext': 'Instant hello from Alice!',
        'kind': 'text',
        'is_silent': false,
        'created_at': DateTime.now().toIso8601String(),
      }),
      isFalse,
    );

    // Incoming image envelope creates MessageKind.image + Media -> Images entry
    final imgAdded = vm.handleIncomingServerMessageForTest({
      'id': 'srv_img_1',
      'chat_id': 'dm:alice:bob',
      'sender_username': '@alice',
      'ciphertext': jsonEncode({
        'v': 1,
        'name': 'sunset.jpg',
        'meta': '240 KB · Photo',
        'blob_id': 'blob_abc',
        'caption': 'From Android!',
      }),
      'kind': 'image',
      'is_silent': false,
      'created_at': DateTime.now().toIso8601String(),
    });
    expect(imgAdded, isTrue);
    final last = vm.messagesFor(thread.id).last;
    expect(last.kind, MessageKind.image);
    expect(last.attachmentName, 'sunset.jpg');
    expect(last.text, 'From Android!');
    expect(last.mediaBlobId, 'blob_abc');
    expect(vm.mediaItemsFor(MediaCategory.images).any((m) => m.title == 'sunset.jpg'), isTrue);

    // DM between two unrelated users is ignored
    expect(
      vm.handleIncomingServerMessageForTest({
        'id': 'srv_other_1',
        'chat_id': 'dm:charlie:dave',
        'sender_username': '@charlie',
        'ciphertext': 'Private!',
        'kind': 'text',
        'is_silent': false,
        'created_at': DateTime.now().toIso8601String(),
      }),
      isFalse,
    );
  });

  testWidgets('Temp chat icon opens paste code box and resolves short share codes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _seededVm();
    final chat = vm.visibleThreads.first;
    final share = vm.createShareLink(
      chatId: chat.id,
      mode: ShareMode.readOnlySnapshot,
      ttl: const Duration(hours: 1),
    );
    expect(share.shortCode, matches(RegExp(r'^TMP-[A-Z0-9]{4}-[A-Z0-9]{4}$')));
    expect(share.url, contains('https://tonychart.app/s/'));

    await tester.pumpWidget(TonyChartApp(viewModel: vm));

    await tester.tap(find.text('Temp'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Temp Chats'), findsOneWidget);
    expect(find.text('Join Temp Chat'), findsOneWidget);
    expect(find.text('Paste'), findsOneWidget);
    expect(find.text(share.shortCode), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Paste code (TMP-XXXX-XXXX) or link…'),
      share.shortCode.toLowerCase(),
    );
    await tester.tap(find.text('Open Temp Chat'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(vm.activeSection, AppSection.chats);
    expect(vm.selectedChatId, chat.id);
  });

  test('Outgoing messages do not duplicate on echo and sealBytes round-trips cleanly',
      () async {
    SharedPreferences.setMockInitialValues({});
    final vm = AppViewModel()..signIn('alice', email: 'alice@example.com');
    final bob = vm.createNewChat(title: 'Bob', handle: '@bob');

    vm.sendTextMessage(chatId: bob.id, text: 'hello');
    final sentId = vm.messagesFor(bob.id).last.id;
    expect(vm.messagesFor(bob.id).length, 1);

    // Simulate Firestore echo arriving with the EXACT same ID
    final dupById = vm.handleIncomingServerMessageForTest({
      'id': sentId,
      'chat_id': 'dm:alice:bob',
      'sender_username': '@alice',
      'ciphertext': 'hello',
      'kind': 'text',
      'is_silent': false,
      'created_at': DateTime.now().toIso8601String(),
    });
    expect(dupById, isFalse);
    expect(vm.messagesFor(bob.id).length, 1);

    // Test sealBytes / openBytes (~33% smaller binary encryption for images/files)
    final e2ee = E2eeService();
    final key = e2ee.generateSnapshotFragmentKey();
    final raw = Uint8List.fromList([1, 2, 3, 4, 255, 0, 42, 99]);
    final sealed = e2ee.sealBytes(raw, key);
    expect(e2ee.openBytes(sealed, key), raw);

    // Test sendFileMessage adds MessageKind.file and indexes .mp4 into Media -> MP4
    await vm.sendFileMessage(
      chatId: bob.id,
      fileName: 'clip.mp4',
      bytes: raw,
      caption: 'Demo clip',
    );
    expect(vm.messagesFor(bob.id).last.kind, MessageKind.file);
    expect(vm.messagesFor(bob.id).last.attachmentName, 'clip.mp4');
    expect(vm.mediaItemsFor(MediaCategory.mp4).any((m) => m.title == 'clip.mp4'), isTrue);
  });
}
