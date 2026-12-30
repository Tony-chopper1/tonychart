import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

/// Unified QR hub with 3 tabs:
///   0 — Scanner (scan contact QR to add contact or pairing QR to link desktop)
///   1 — My QR (live 60s desktop device pairing QR)
///   2 — Share Contact (your scannable Contact QR + unique TC-XXXX-XXXX ID code)
class QrLinkScreen extends StatefulWidget {
  const QrLinkScreen({
    super.key,
    required this.viewModel,
    this.onBack,
    this.initialTab = 1,
    this.onContactAdded,
  });

  final AppViewModel viewModel;
  final VoidCallback? onBack;
  final int initialTab;
  final ValueChanged<ChatThread>? onContactAdded;

  @override
  State<QrLinkScreen> createState() => _QrLinkScreenState();
}

class _QrLinkScreenState extends State<QrLinkScreen> {
  late int _tabIndex;
  Timer? _countdownTimer;
  Timer? _pollTimer;
  int _secondsLeft = 60;
  int _nonce = 1;
  String? _pairingId;
  String? _qrPayload;
  String _statusLabel = 'Checking Rust server…';
  bool _isLive = false;
  bool _handledScan = false;

  final TextEditingController _manualInputCtrl = TextEditingController();
  String? _scanFeedback;

  static const _tabs = [
    (0, 'Scanner', Icons.qr_code_scanner_rounded),
    (1, 'My QR', Icons.qr_code_2_rounded),
    (2, 'Share Contact', Icons.person_add_alt_1_rounded),
  ];

  bool get _cameraSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 2);
    _createSession();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft <= 1) {
          _secondsLeft = 60;
          _nonce++;
          unawaited(_createSession());
        } else {
          _secondsLeft--;
        }
      });
    });
  }

  @override
  void didUpdateWidget(covariant QrLinkScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      setState(() {
        _tabIndex = widget.initialTab.clamp(0, 2);
        _handledScan = false;
      });
    }
  }

  Future<void> _createSession() async {
    _pollTimer?.cancel();
    final online = await widget.viewModel.checkServerHealth();
    if (!mounted) return;

    if (!online) {
      setState(() {
        _isLive = false;
        _pairingId = null;
        _qrPayload =
            'tonychart://link?user=${widget.viewModel.currentUsername}&nonce=$_nonce';
        _statusLabel = 'Offline preview (start Rust server for live pairing)';
      });
      return;
    }

    try {
      final res = await widget.viewModel.api.createPairing(
        deviceName: 'TonyChart Desktop',
        platform: 'Linux Desktop',
      );
      if (!mounted) return;
      final id = res['pairing_id'] as String;
      setState(() {
        _isLive = true;
        _pairingId = id;
        _qrPayload = res['qr_payload'] as String;
        _secondsLeft = (res['ttl_seconds'] as num?)?.toInt() ?? 60;
        _statusLabel = 'Waiting for approval…';
      });
      _startPolling(id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLive = false;
        _statusLabel = 'Could not reach pairing endpoint';
      });
    }
  }

  void _startPolling(String pairingId) {
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final res = await widget.viewModel.api.pollPairing(pairingId);
        if (!mounted) return;
        final status = res['status'] as String?;
        if (status == 'approved') {
          _pollTimer?.cancel();
          setState(() => _statusLabel = 'Approved! Linking session…');
          widget.viewModel.completeQrPairing(res);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Desktop device paired via Rust server!'),
            ),
          );
        } else if (status == 'expired') {
          _pollTimer?.cancel();
          unawaited(_createSession());
        }
      } catch (_) {
        // Ignore transient poll errors.
      }
    });
  }

  Future<void> _handleScannedValue(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;

    // 1. Contact QR payload or bare TC-XXXX-XXXX unique ID code
    final contactThread = widget.viewModel.addContactFromQrOrId(trimmed);
    if (contactThread != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added ${contactThread.title} to your chats!'),
          duration: const Duration(seconds: 2),
        ),
      );
      widget.onContactAdded?.call(contactThread);
      return;
    }

    // 2. Desktop pairing QR payload (`tonychart://link?pairing_id=...`)
    if (trimmed.toLowerCase().startsWith('tonychart://link')) {
      final uri = Uri.tryParse(trimmed);
      final pairingId = uri?.queryParameters['pairing_id'];
      if (pairingId != null && pairingId.isNotEmpty) {
        final msg = await widget.viewModel.approvePairingId(pairingId);
        if (!mounted) return;
        setState(() {
          _scanFeedback = msg ?? 'Device approved';
          _handledScan = false;
        });
        return;
      }
    }

    if (mounted) {
      setState(() {
        _scanFeedback =
            'Unrecognized code. Scan a TonyChart Contact QR or enter TC-XXXX-XXXX.';
        _handledScan = false;
      });
    }
  }

  void _copy(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    _manualInputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: c.header,
        leading: widget.onBack != null
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: c.textSubtle),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('QR & Contacts'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: c.hairline),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: _QrLiquidPillBar(
              tabs: _tabs,
              selected: _tabIndex,
              onSelect: (idx) => setState(() {
                _tabIndex = idx;
                _handledScan = false;
                _scanFeedback = null;
              }),
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: switch (_tabIndex) {
                    0 => _buildScannerTab(c),
                    1 => _buildMyQrTab(c),
                    _ => _buildShareContactTab(c),
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerTab(TonyColors c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.sidebar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Scan QR Code',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Scan a Contact QR to add them instantly, or a Desktop QR to link.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: c.textSubtle),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 240,
              width: double.infinity,
              child: _cameraSupported
                  ? MobileScanner(
                      onDetect: (capture) {
                        if (_handledScan) return;
                        for (final barcode in capture.barcodes) {
                          final value = barcode.rawValue;
                          if (value != null && value.isNotEmpty) {
                            _handledScan = true;
                            unawaited(_handleScannedValue(value));
                            break;
                          }
                        }
                      },
                      errorBuilder: (context, error) => ColoredBox(
                        color: c.inputFill,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Camera unavailable or permission denied.\nPaste a Contact Link or ID code below.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: c.textSubtle,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : ColoredBox(
                      color: c.inputFill,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 46,
                            color: c.textSubtle,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Camera scanner works on Android / iOS / macOS.\nPaste a Contact ID or link below on desktop.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.textSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _manualInputCtrl,
            onSubmitted: _handleScannedValue,
            style: TextStyle(fontSize: 13.5, color: c.textPrimary),
            decoration: InputDecoration(
              hintText: 'Paste TC-XXXX-XXXX or contact link…',
              hintStyle: TextStyle(color: c.textSubtle, fontSize: 12.5),
              prefixIcon: Icon(
                Icons.badge_outlined,
                size: 18,
                color: c.textSubtle,
              ),
              filled: true,
              fillColor: c.inputFill,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (_scanFeedback != null) ...[
            const SizedBox(height: 8),
            Text(
              _scanFeedback!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppPalette.amber),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: c.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _handleScannedValue(_manualInputCtrl.text),
              icon: const Icon(Icons.person_add_rounded, size: 17),
              label: const Text('Add Contact / Approve'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyQrTab(TonyColors c) {
    final payload = _qrPayload ??
        'tonychart://link?user=${widget.viewModel.currentUsername}&nonce=$_nonce';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.sidebar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (_isLive ? AppPalette.green : AppPalette.amber)
                  .withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _statusLabel,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _isLive ? AppPalette.green : AppPalette.amber,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: QrImageView(data: payload, size: 196),
          ),
          if (_pairingId != null) ...[
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _copy(_pairingId!, 'Pairing ID'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: c.inputFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'ID: $_pairingId',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.copy_rounded, size: 14, color: c.accent),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Link Desktop Device',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Scan from your signed-in phone to link this desktop securely.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: c.textSubtle),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                'Refreshes in ${_secondsLeft}s',
                style: TextStyle(fontSize: 12.5, color: c.textSubtle),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _secondsLeft = 60;
                    _nonce++;
                  });
                  unawaited(_createSession());
                },
                child: const Text('Refresh now'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShareContactTab(TonyColors c) {
    final vm = widget.viewModel;
    final idCode = vm.currentUserIdCode;
    final contactUri = vm.currentContactQrPayload;
    final displayName = vm.currentDisplayName.isNotEmpty
        ? vm.currentDisplayName
        : (vm.currentUsername.isNotEmpty ? vm.currentUsername : 'My Contact');

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.sidebar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            displayName,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          if (vm.currentUsername.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              vm.currentUsername,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: c.accent,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: QrImageView(data: contactUri, size: 196),
          ),
          const SizedBox(height: 14),
          Text(
            'When someone scans this QR, you are added straight to their contacts with your name.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: c.textSubtle),
          ),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _copy(idCode, 'Unique ID code'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: c.inputFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.badge_outlined, size: 18, color: c.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Unique ID Code',
                          style: TextStyle(fontSize: 11, color: c.textSubtle),
                        ),
                        Text(
                          idCode,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: c.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.copy_rounded, size: 18, color: c.accent),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _copy(contactUri, 'Contact link'),
              icon: const Icon(Icons.share_rounded, size: 17),
              label: const Text('Copy Contact Link'),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrLiquidPillBar extends StatefulWidget {
  const _QrLiquidPillBar({
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  final List<(int, String, IconData)> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  State<_QrLiquidPillBar> createState() => _QrLiquidPillBarState();
}

class _QrLiquidPillBarState extends State<_QrLiquidPillBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _fromIndex;
  late double _toIndex;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.selected.toDouble();
    _toIndex = _fromIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void didUpdateWidget(covariant _QrLiquidPillBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.selected.toDouble();
    if (next != _toIndex) {
      final t = Curves.easeInOutCubic.transform(_controller.value);
      _fromIndex = _controller.isAnimating
          ? lerpDouble(_fromIndex, _toIndex, t)!
          : _toIndex;
      _toIndex = next;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final tabs = widget.tabs;
    final idx = widget.selected;
    final trackRadius = BorderRadius.circular(999);

    return ClipRRect(
      borderRadius: trackRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 40,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: trackRadius,
            color: c.isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFEDF4F8).withValues(alpha: 0.40),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / tabs.length;
              final pillHeight = constraints.maxHeight;

              return Stack(
                children: [
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final raw = _controller.value;
                      final curved = Curves.easeOutBack.transform(
                        raw.clamp(0.0, 1.0),
                      );
                      final travel = (_toIndex - _fromIndex).abs();
                      final stretch = _controller.isAnimating
                          ? math.sin(raw * math.pi) *
                              (tabWidth * 0.28 * travel.clamp(0.5, 1.8))
                          : 0.0;
                      final squashY = _controller.isAnimating
                          ? math.sin(raw * math.pi) * 2.4
                          : 0.0;

                      final pos = lerpDouble(_fromIndex, _toIndex, curved)!;
                      final centerX = (pos + 0.5) * tabWidth;
                      final width = (tabWidth + stretch).clamp(
                        tabWidth,
                        constraints.maxWidth,
                      );
                      final left = (centerX - width / 2).clamp(
                        0.0,
                        constraints.maxWidth - width,
                      );

                      final pillRadius = BorderRadius.circular(999);
                      return Positioned(
                        left: left,
                        top: squashY * 0.5,
                        width: width,
                        height: pillHeight - squashY,
                        child: ClipRRect(
                          borderRadius: pillRadius,
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: pillRadius,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: c.isDark
                                      ? [
                                          Colors.white.withValues(alpha: 0.20),
                                          Colors.white.withValues(alpha: 0.13),
                                        ]
                                      : [
                                          Colors.white.withValues(alpha: 0.78),
                                          Colors.white.withValues(alpha: 0.52),
                                        ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < tabs.length; i++)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => widget.onSelect(tabs[i].$1),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    tabs[i].$3,
                                    size: 14,
                                    color: i == idx
                                        ? (c.isDark
                                            ? Colors.white
                                            : c.textPrimary)
                                        : c.textSubtle,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      tabs[i].$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: i == idx
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: i == idx
                                            ? (c.isDark
                                                ? Colors.white
                                                : c.textPrimary)
                                            : c.textSubtle,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
