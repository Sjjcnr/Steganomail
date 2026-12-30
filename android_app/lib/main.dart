import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'stego_bridge.dart';
import 'theme.dart';
import 'widgets/vault_components.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: VaultTheme.sidebarBg,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: VaultTheme.sidebarBg,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const SteganomailApp());
}

class SteganomailApp extends StatelessWidget {
  const SteganomailApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Steganomail',
      debugShowCheckedModeBanner: false,
      theme: VaultTheme.darkTheme(),
      home: const VaultHomeShell(),
    );
  }
}

class VaultHomeShell extends StatefulWidget {
  const VaultHomeShell({super.key});

  @override
  State<VaultHomeShell> createState() => _VaultHomeShellState();
}

class _VaultHomeShellState extends State<VaultHomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [
      SymmetricVaultView(),
      AsymmetricVaultView(),
      KeyManagerView(),
      LosslessGuideView(),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        titleSpacing: VaultTheme.padScreen,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: LinearGradient(
                  colors: [
                    VaultTheme.cyberCyan.withOpacity(0.85),
                    VaultTheme.matrixGreen.withOpacity(0.55),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: VaultTheme.cyberCyan.withOpacity(0.22),
                    blurRadius: 12,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  'assets/images/stego_icon.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'STEGANOMAIL',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: VaultTheme.cyberCyan,
                    ),
                  ),
                  SizedBox(height: 1),
                  Text(
                    'SecOps Cryptovault · v2.2.1',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: VaultTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(38),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              VaultTheme.padScreen,
              2,
              VaultTheme.padScreen,
              10,
            ),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: VaultTheme.cardBorder)),
            ),
            child: const SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  TelemetryBadge(
                    label: 'AES-256-GCM',
                    color: VaultTheme.emeraldText,
                  ),
                  SizedBox(width: 8),
                  TelemetryBadge(
                    label: 'RSA-2048 OAEP',
                    color: VaultTheme.cyberCyan,
                  ),
                  SizedBox(width: 8),
                  TelemetryBadge(
                    label: 'MT19937 PRNG',
                    color: VaultTheme.violetText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: VaultTheme.cardBorder)),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: VaultTheme.sidebarBg,
            surfaceTintColor: Colors.transparent,
            indicatorColor: VaultTheme.cyberCyan.withOpacity(0.16),
            indicatorShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(VaultTheme.radiusPill),
            ),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                fontSize: 11.5,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: states.contains(WidgetState.selected)
                    ? VaultTheme.cyberCyan
                    : VaultTheme.textMuted,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                color: states.contains(WidgetState.selected)
                    ? VaultTheme.cyberCyan
                    : VaultTheme.textMuted,
              ),
            ),
          ),
          child: NavigationBar(
            height: 68,
            selectedIndex: _index,
            onDestinationSelected: (i) {
              if (i != _index) {
                HapticFeedback.selectionClick();
                setState(() => _index = i);
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.lock_outline_rounded),
                selectedIcon: Icon(Icons.lock_rounded),
                label: 'Symmetric',
              ),
              NavigationDestination(
                icon: Icon(Icons.vpn_key_outlined),
                selectedIcon: Icon(Icons.vpn_key_rounded),
                label: 'Asymmetric',
              ),
              NavigationDestination(
                icon: Icon(Icons.key_outlined),
                selectedIcon: Icon(Icons.key_rounded),
                label: 'RSA Keys',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'Guide',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _scrollToBottom(ScrollController ctrl) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!ctrl.hasClients) return;
    ctrl.animateTo(
      ctrl.position.maxScrollExtent,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  });
}

String _fmtBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
}

Future<void> _handleSaveFile(
  BuildContext context, {
  required String sourcePath,
  required String suggestedName,
  required String mimeType,
  required String successMessage,
}) async {
  try {
    final saved = await StegoBridge.saveFile(
      sourcePath: sourcePath,
      suggestedName: suggestedName,
      mimeType: mimeType,
    );
    if (saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(StegoBridge.formatFriendlyError(e))),
      );
    }
  }
}

Future<void> _handleShareFile(
  BuildContext context, {
  required String path,
  required String mimeType,
  String subject = 'Secure Stego Attachment',
}) async {
  try {
    await StegoBridge.shareFile(
      path: path,
      mimeType: mimeType,
      subject: subject,
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(StegoBridge.formatFriendlyError(e))),
      );
    }
  }
}

Future<void> _confirmAndShareStegoFile(
  BuildContext context, {
  required String path,
  required String mimeType,
  String subject = 'Secure Stego Attachment',
}) async {
  final proceed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: VaultTheme.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VaultTheme.radiusCard),
        side: BorderSide(color: VaultTheme.amberWarn.withOpacity(0.55)),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: VaultTheme.amberWarn, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Share Losslessly?',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: VaultTheme.textMain,
              ),
            ),
          ),
        ],
      ),
      content: const SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Android cannot block lossy apps from the system share sheet. '
              'Sending this file through a platform that compresses media will permanently destroy the hidden message.',
              style: TextStyle(
                fontSize: 12.5,
                color: VaultTheme.textMuted,
                height: 1.42,
              ),
            ),
            SizedBox(height: 12),
            _ChannelRow(
              label: 'SAFE',
              color: VaultTheme.emeraldText,
              icon: Icons.check_circle_outline_rounded,
              text:
                  'Email attachments (Gmail, Outlook, ProtonMail), Google Drive, Dropbox, Telegram ("Send as File"), WhatsApp ("Send as Document"), USB / Quick Share.',
            ),
            SizedBox(height: 8),
            _ChannelRow(
              label: 'AVOID',
              color: VaultTheme.dangerText,
              icon: Icons.cancel_outlined,
              text:
                  'Normal WhatsApp, Instagram, or Messenger photo/audio sends, screenshots, and JPEG/WebP/MP3 converters.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: VaultTheme.textMuted,
            minimumSize: const Size(64, 44),
          ),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: VaultTheme.cyberCyan,
            foregroundColor: VaultTheme.onCyan,
            minimumSize: const Size(120, 44),
          ),
          icon: const Icon(Icons.share_rounded, size: 17),
          label: const Text('Continue to Share'),
        ),
      ],
    ),
  );

  if (proceed == true && context.mounted) {
    await _handleShareFile(
      context,
      path: path,
      mimeType: mimeType,
      subject: subject,
    );
  }
}

// =============================================================================
// 1. Symmetric Vault (AES-256-GCM)
// =============================================================================

class SymmetricVaultView extends StatefulWidget {
  const SymmetricVaultView({super.key});

  @override
  State<SymmetricVaultView> createState() => _SymmetricVaultViewState();
}

class _SymmetricVaultViewState extends State<SymmetricVaultView> {
  final _scrollCtrl = ScrollController();
  String _mediaType = 'image';
  bool _isEncode = true;
  bool _readyToVerify = false;
  PickedMedia? _media;
  final _msgCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  EncodeResult? _encodeResult;
  DecodeResult? _decodeResult;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _msgCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  int get _msgUtf8Bytes => utf8.encode(_msgCtrl.text).length;

  int get _neededBytes => _msgUtf8Bytes + 44; // 16 salt + 12 nonce + 16 tag

  Future<void> _pickMedia() async {
    try {
      final picked = await StegoBridge.pickMedia(_mediaType);
      if (picked != null) {
        setState(() {
          _media = picked;
          _readyToVerify = false;
          _error = null;
          _encodeResult = null;
          _decodeResult = null;
        });
      }
    } catch (e) {
      setState(() => _error = StegoBridge.formatFriendlyError(e));
      _scrollToBottom(_scrollCtrl);
    }
  }

  Future<void> _genPwd() async {
    final p = await StegoBridge.generatePassphrase();
    if (!mounted) return;
    setState(() {
      _pwdCtrl.text = p;
      _obscure = false;
    });
  }

  Future<void> _copyPwd() async {
    if (_pwdCtrl.text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _pwdCtrl.text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password copied to clipboard.')),
      );
    }
  }

  void _verifyEncodedOutput() {
    final r = _encodeResult;
    final prev = _media;
    if (r == null || prev == null) return;
    setState(() {
      _isEncode = false;
      _readyToVerify = true;
      _media = PickedMedia(
        path: r.outputPath,
        name: r.outputName,
        sizeBytes: r.outputSizeBytes,
        mediaType: prev.mediaType,
        width: prev.width,
        height: prev.height,
        channels: prev.channels,
        sampleRate: prev.sampleRate,
        bitsPerSample: prev.bitsPerSample,
        durationSeconds: prev.durationSeconds,
        totalSlots: prev.totalSlots,
        capacitySymBytes: prev.capacitySymBytes,
        capacityAsymBytes: prev.capacityAsymBytes,
      );
      _encodeResult = null;
      _decodeResult = null;
      _error = null;
    });
  }

  Future<void> _run() async {
    if (_media == null) {
      setState(
        () => _error = 'Select a lossless ${_mediaType == 'image' ? 'PNG' : 'WAV'} file first.',
      );
      _scrollToBottom(_scrollCtrl);
      return;
    }
    if (_pwdCtrl.text.isEmpty) {
      setState(() => _error = 'Enter a password for AES-256-GCM encryption/decryption.');
      _scrollToBottom(_scrollCtrl);
      return;
    }
    if (_isEncode && _msgCtrl.text.isEmpty) {
      setState(() => _error = 'Enter a secret message to encrypt and hide.');
      _scrollToBottom(_scrollCtrl);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _encodeResult = null;
      _decodeResult = null;
    });
    try {
      if (_isEncode) {
        final r = await StegoBridge.symEncode(
          inputPath: _media!.path,
          originalName: _media!.name,
          mediaType: _mediaType,
          message: _msgCtrl.text,
          password: _pwdCtrl.text,
        );
        if (!mounted) return;
        setState(() {
          _encodeResult = r;
          _readyToVerify = false;
          _busy = false;
        });
      } else {
        final d = await StegoBridge.symDecode(
          inputPath: _media!.path,
          mediaType: _mediaType,
          password: _pwdCtrl.text,
        );
        if (!mounted) return;
        setState(() {
          _decodeResult = d;
          _readyToVerify = false;
          _busy = false;
        });
      }
      _scrollToBottom(_scrollCtrl);
    } catch (e) {
      if (!mounted) return;
      final friendly = StegoBridge.formatFriendlyError(e);
      setState(() {
        _error = friendly;
        _busy = false;
      });
      _scrollToBottom(_scrollCtrl);
    }
  }

  String get _mime => _mediaType == 'image' ? 'image/png' : 'audio/wav';

  @override
  Widget build(BuildContext context) {
    final animDur = VaultTheme.animDuration(context, 200);
    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(
        VaultTheme.padScreen,
        12,
        VaultTheme.padScreen,
        28,
      ),
      children: [
        MediaAndModeBar(
          mediaType: _mediaType,
          isEncode: _isEncode,
          onMediaChanged: (m) {
            if (m != _mediaType) {
              setState(() {
                _mediaType = m;
                _media = null;
                _readyToVerify = false;
                _error = null;
                _encodeResult = null;
                _decodeResult = null;
              });
            }
          },
          onModeChanged: (enc) {
            setState(() {
              _isEncode = enc;
              _readyToVerify = false;
              _error = null;
              _encodeResult = null;
              _decodeResult = null;
            });
          },
        ),
        const SizedBox(height: VaultTheme.gapCards),
        CarrierCard(
          media: _media,
          mediaType: _mediaType,
          buttonLabel: _isEncode ? 'Select Cover' : 'Select Stego',
          statusLabel: _readyToVerify ? 'READY TO VERIFY' : 'READY',
          onPick: _pickMedia,
        ),
        AnimatedSwitcher(
          duration: animDur,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SizeTransition(sizeFactor: anim, axisAlignment: -1, child: child),
          ),
          child: _isEncode
              ? Padding(
                  key: const ValueKey('sym-msg'),
                  padding: const EdgeInsets.only(top: VaultTheme.gapCards),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(VaultTheme.padCard),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          VaultCardHeader(
                            icon: Icons.subject_rounded,
                            iconColor: VaultTheme.emeraldText,
                            title: 'Secret Message',
                            subtitle: 'UTF-8 plaintext + 44 B AEAD overhead',
                            trailing: VaultMetaPill(
                              label: '$_msgUtf8Bytes B',
                              color: _msgUtf8Bytes > 0
                                  ? VaultTheme.emeraldText
                                  : VaultTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _msgCtrl,
                            minLines: 3,
                            maxLines: 6,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Enter confidential text to encrypt & hide...',
                            ),
                          ),
                          if (_media != null) ...[
                            const SizedBox(height: 10),
                            CapacityMeter(
                              usedBytes: _neededBytes,
                              maxBytes: _media!.capacitySymBytes,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('sym-msg-empty')),
        ),
        const SizedBox(height: VaultTheme.gapCards),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(VaultTheme.padCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VaultCardHeader(
                  icon: Icons.password_rounded,
                  iconColor: VaultTheme.cyberCyan,
                  title: 'Vault Password',
                  subtitle: 'PBKDF2-HMAC-SHA256 · 100k rounds',
                ),
                const SizedBox(height: 12),
                VaultSecretField(
                  controller: _pwdCtrl,
                  obscure: _obscure,
                  hintText: 'Enter vault password',
                  showGenerate: _isEncode,
                  onToggleObscure: () => setState(() => _obscure = !_obscure),
                  onGenerate: _isEncode ? _genPwd : null,
                  onCopy: _copyPwd,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        VaultPrimaryButton(
          label: _busy
              ? (_isEncode ? 'Encrypting...' : 'Decrypting...')
              : (_isEncode ? 'Encrypt & Scatter Embed' : 'Extract & Verify Tag'),
          icon: _isEncode ? Icons.rocket_launch_rounded : Icons.lock_open_rounded,
          background: _isEncode ? VaultTheme.matrixGreen : VaultTheme.purpleAccent,
          foreground: _isEncode ? VaultTheme.onEmerald : Colors.white,
          busy: _busy,
          onPressed: _run,
        ),
        AnimatedSwitcher(
          duration: animDur,
          child: _error != null
              ? Padding(
                  key: ValueKey(_error),
                  padding: const EdgeInsets.only(top: VaultTheme.gapCards),
                  child: VaultErrorBanner(
                    _error!,
                    onDismiss: () => setState(() => _error = null),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('sym-no-err')),
        ),
        AnimatedSwitcher(
          duration: animDur,
          child: (_encodeResult != null || _decodeResult != null)
              ? Padding(
                  key: ValueKey(_encodeResult?.outputPath ?? _decodeResult?.message ?? 'res'),
                  padding: const EdgeInsets.only(top: VaultTheme.gapCards),
                  child: VaultResultCard(
                    encodeResult: _encodeResult,
                    decodeResult: _decodeResult,
                    onVerify: _encodeResult == null ? null : _verifyEncodedOutput,
                    onSave: _encodeResult == null
                        ? null
                        : () => _handleSaveFile(
                              context,
                              sourcePath: _encodeResult!.outputPath,
                              suggestedName: _encodeResult!.outputName,
                              mimeType: _mime,
                              successMessage:
                                  'Saved ${_encodeResult!.outputName} — select this file when decoding.',
                            ),
                    onShare: _encodeResult == null
                        ? null
                        : () => _confirmAndShareStegoFile(
                              context,
                              path: _encodeResult!.outputPath,
                              mimeType: _mime,
                            ),
                    onCopy: _decodeResult == null
                        ? null
                        : () async {
                            await Clipboard.setData(
                              ClipboardData(text: _decodeResult!.message),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Decrypted message copied to clipboard.'),
                                ),
                              );
                            }
                          },
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('sym-no-res')),
        ),
      ],
    );
  }
}

// =============================================================================
// 2. Asymmetric Vault (Hybrid RSA-2048 OAEP + AES-256-GCM)
// =============================================================================

class AsymmetricVaultView extends StatefulWidget {
  const AsymmetricVaultView({super.key});

  @override
  State<AsymmetricVaultView> createState() => _AsymmetricVaultViewState();
}

class _AsymmetricVaultViewState extends State<AsymmetricVaultView> {
  final _scrollCtrl = ScrollController();
  String _mediaType = 'image';
  bool _isEncode = true;
  bool _readyToVerify = false;
  PickedMedia? _media;
  PickedKeyFile? _keyFile;
  final _msgCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  EncodeResult? _encodeResult;
  DecodeResult? _decodeResult;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _msgCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  int get _msgUtf8Bytes => utf8.encode(_msgCtrl.text).length;

  int get _neededBytes => _msgUtf8Bytes + 28; // 12 nonce + 16 tag

  Future<void> _pickMedia() async {
    try {
      final picked = await StegoBridge.pickMedia(_mediaType);
      if (picked != null) {
        setState(() {
          _media = picked;
          _readyToVerify = false;
          _error = null;
          _encodeResult = null;
          _decodeResult = null;
        });
      }
    } catch (e) {
      setState(() => _error = StegoBridge.formatFriendlyError(e));
      _scrollToBottom(_scrollCtrl);
    }
  }

  Future<void> _pickKey() async {
    try {
      final k = await StegoBridge.pickKey(isPublic: _isEncode);
      if (k != null) {
        setState(() {
          _keyFile = k;
          _error = null;
        });
      }
    } catch (e) {
      setState(() => _error = StegoBridge.formatFriendlyError(e));
      _scrollToBottom(_scrollCtrl);
    }
  }

  void _verifyEncodedOutput() {
    final r = _encodeResult;
    final prev = _media;
    if (r == null || prev == null) return;
    setState(() {
      _isEncode = false;
      _readyToVerify = true;
      _keyFile = null;
      _media = PickedMedia(
        path: r.outputPath,
        name: r.outputName,
        sizeBytes: r.outputSizeBytes,
        mediaType: prev.mediaType,
        width: prev.width,
        height: prev.height,
        channels: prev.channels,
        sampleRate: prev.sampleRate,
        bitsPerSample: prev.bitsPerSample,
        durationSeconds: prev.durationSeconds,
        totalSlots: prev.totalSlots,
        capacitySymBytes: prev.capacitySymBytes,
        capacityAsymBytes: prev.capacityAsymBytes,
      );
      _encodeResult = null;
      _decodeResult = null;
      _error = null;
    });
  }

  Future<void> _run() async {
    if (_media == null) {
      setState(
        () => _error = 'Select a lossless ${_mediaType == 'image' ? 'PNG' : 'WAV'} file first.',
      );
      _scrollToBottom(_scrollCtrl);
      return;
    }
    if (_keyFile == null) {
      setState(() => _error = _isEncode
          ? 'Load the recipient\'s RSA Public Key (.pem).'
          : 'Load your RSA Private Key (.pem).');
      _scrollToBottom(_scrollCtrl);
      return;
    }
    if (_isEncode && _msgCtrl.text.isEmpty) {
      setState(() => _error = 'Enter a secret message to encrypt.');
      _scrollToBottom(_scrollCtrl);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _encodeResult = null;
      _decodeResult = null;
    });
    try {
      if (_isEncode) {
        final r = await StegoBridge.asymEncode(
          inputPath: _media!.path,
          originalName: _media!.name,
          mediaType: _mediaType,
          message: _msgCtrl.text,
          publicKeyPath: _keyFile!.path,
        );
        if (!mounted) return;
        setState(() {
          _encodeResult = r;
          _readyToVerify = false;
          _busy = false;
        });
      } else {
        final d = await StegoBridge.asymDecode(
          inputPath: _media!.path,
          mediaType: _mediaType,
          privateKeyPath: _keyFile!.path,
          passphrase: _passCtrl.text.isEmpty ? null : _passCtrl.text,
        );
        if (!mounted) return;
        setState(() {
          _decodeResult = d;
          _readyToVerify = false;
          _busy = false;
        });
      }
      _scrollToBottom(_scrollCtrl);
    } catch (e) {
      if (!mounted) return;
      final friendly = StegoBridge.formatFriendlyError(e);
      setState(() {
        _error = friendly;
        _busy = false;
      });
      _scrollToBottom(_scrollCtrl);
    }
  }

  String get _mime => _mediaType == 'image' ? 'image/png' : 'audio/wav';

  @override
  Widget build(BuildContext context) {
    final animDur = VaultTheme.animDuration(context, 200);
    final keyBadge = _isEncode
        ? 'X.509 SPKI'
        : ((_keyFile?.encrypted ?? false) ? 'ENCRYPTED PKCS#8' : 'PLAIN PKCS#8');
    final keyColor = _isEncode
        ? VaultTheme.emeraldText
        : ((_keyFile?.encrypted ?? false) ? VaultTheme.amberWarn : VaultTheme.cyberCyan);

    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(
        VaultTheme.padScreen,
        12,
        VaultTheme.padScreen,
        28,
      ),
      children: [
        MediaAndModeBar(
          mediaType: _mediaType,
          isEncode: _isEncode,
          onMediaChanged: (m) {
            if (m != _mediaType) {
              setState(() {
                _mediaType = m;
                _media = null;
                _readyToVerify = false;
                _error = null;
                _encodeResult = null;
                _decodeResult = null;
              });
            }
          },
          onModeChanged: (enc) {
            setState(() {
              _isEncode = enc;
              _readyToVerify = false;
              _keyFile = null;
              _error = null;
              _encodeResult = null;
              _decodeResult = null;
            });
          },
        ),
        const SizedBox(height: VaultTheme.gapCards),
        CarrierCard(
          media: _media,
          mediaType: _mediaType,
          buttonLabel: _isEncode ? 'Select Cover' : 'Select Stego',
          statusLabel: _readyToVerify ? 'READY TO VERIFY' : 'READY',
          onPick: _pickMedia,
        ),
        const SizedBox(height: VaultTheme.gapCards),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(VaultTheme.padCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VaultCardHeader(
                  icon: _isEncode ? Icons.public_rounded : Icons.security_rounded,
                  iconColor: _isEncode ? VaultTheme.cyberCyan : VaultTheme.violetText,
                  title: _isEncode ? 'Recipient Public Key (.pem)' : 'Your Private Key (.pem)',
                  subtitle: _isEncode ? 'RSA-2048 X.509 SPKI' : 'PKCS#8 plain or PBES2 encrypted',
                  trailing: (!_isEncode && (_keyFile?.encrypted ?? false))
                      ? const VaultMetaPill(
                          label: 'LOCKED',
                          color: VaultTheme.amberWarn,
                          icon: Icons.lock_rounded,
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                if (_keyFile == null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: VaultTheme.bgDark,
                      borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
                      border: Border.all(color: VaultTheme.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isEncode
                              ? 'Select recipient *_public.pem (RSA-2048 X.509).'
                              : 'Select your *_private.pem (PKCS#8, encrypted or plain).',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: VaultTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _pickKey,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: VaultTheme.cyberCyan,
                            backgroundColor: VaultTheme.surfaceElevated,
                            side: const BorderSide(color: VaultTheme.activeCyanBorder),
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: const Text('Load PEM'),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                    decoration: BoxDecoration(
                      color: VaultTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
                      border: Border.all(color: keyColor.withOpacity(0.45)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              VaultMetaPill(label: keyBadge, color: keyColor),
                              const SizedBox(height: 6),
                              Text(
                                _keyFile!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: VaultTheme.textMain,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _fmtBytes(_keyFile!.sizeBytes),
                                style: VaultTheme.mono(size: 10.5, color: VaultTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Replace key',
                          icon: const Icon(Icons.swap_horiz_rounded, color: VaultTheme.cyberCyan),
                          onPressed: _pickKey,
                        ),
                        IconButton(
                          tooltip: 'Clear key',
                          icon: const Icon(Icons.close_rounded, color: VaultTheme.textMuted),
                          onPressed: () => setState(() => _keyFile = null),
                        ),
                      ],
                    ),
                  ),
                if (!_isEncode && (_keyFile?.encrypted ?? false)) ...[
                  const SizedBox(height: 12),
                  VaultSecretField(
                    controller: _passCtrl,
                    obscure: _obscure,
                    labelText: 'Private Key Passphrase',
                    hintText: 'Enter passphrase to unlock PKCS#8 key',
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                  ),
                ],
              ],
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: animDur,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SizeTransition(sizeFactor: anim, axisAlignment: -1, child: child),
          ),
          child: _isEncode
              ? Padding(
                  key: const ValueKey('asym-msg'),
                  padding: const EdgeInsets.only(top: VaultTheme.gapCards),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(VaultTheme.padCard),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          VaultCardHeader(
                            icon: Icons.subject_rounded,
                            iconColor: VaultTheme.cyberCyan,
                            title: 'Secret Message',
                            subtitle: 'Session key wrapped by RSA-2048 OAEP',
                            trailing: VaultMetaPill(
                              label: '$_msgUtf8Bytes B',
                              color: _msgUtf8Bytes > 0
                                  ? VaultTheme.cyberCyan
                                  : VaultTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _msgCtrl,
                            minLines: 3,
                            maxLines: 6,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText:
                                  'Encrypted with random 256-bit session key wrapped by RSA-2048...',
                            ),
                          ),
                          if (_media != null) ...[
                            const SizedBox(height: 10),
                            CapacityMeter(
                              usedBytes: _neededBytes,
                              maxBytes: _media!.capacityAsymBytes,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('asym-msg-empty')),
        ),
        const SizedBox(height: 14),
        VaultPrimaryButton(
          label: _busy
              ? (_isEncode ? 'Encrypting...' : 'Decrypting...')
              : (_isEncode ? 'Hybrid Encrypt & Embed' : 'Extract & Decrypt with Private Key'),
          icon: _isEncode ? Icons.rocket_launch_rounded : Icons.lock_open_rounded,
          background: _isEncode ? VaultTheme.cyberCyan : VaultTheme.purpleAccent,
          foreground: _isEncode ? VaultTheme.onCyan : Colors.white,
          busy: _busy,
          onPressed: _run,
        ),
        AnimatedSwitcher(
          duration: animDur,
          child: _error != null
              ? Padding(
                  key: ValueKey(_error),
                  padding: const EdgeInsets.only(top: VaultTheme.gapCards),
                  child: VaultErrorBanner(
                    _error!,
                    onDismiss: () => setState(() => _error = null),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('asym-no-err')),
        ),
        AnimatedSwitcher(
          duration: animDur,
          child: (_encodeResult != null || _decodeResult != null)
              ? Padding(
                  key: ValueKey(_encodeResult?.outputPath ?? _decodeResult?.message ?? 'res'),
                  padding: const EdgeInsets.only(top: VaultTheme.gapCards),
                  child: VaultResultCard(
                    encodeResult: _encodeResult,
                    decodeResult: _decodeResult,
                    onVerify: _encodeResult == null ? null : _verifyEncodedOutput,
                    onSave: _encodeResult == null
                        ? null
                        : () => _handleSaveFile(
                              context,
                              sourcePath: _encodeResult!.outputPath,
                              suggestedName: _encodeResult!.outputName,
                              mimeType: _mime,
                              successMessage:
                                  'Saved ${_encodeResult!.outputName} — select this file when decoding.',
                            ),
                    onShare: _encodeResult == null
                        ? null
                        : () => _confirmAndShareStegoFile(
                              context,
                              path: _encodeResult!.outputPath,
                              mimeType: _mime,
                            ),
                    onCopy: _decodeResult == null
                        ? null
                        : () async {
                            await Clipboard.setData(
                              ClipboardData(text: _decodeResult!.message),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Decrypted message copied to clipboard.'),
                                ),
                              );
                            }
                          },
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('asym-no-res')),
        ),
      ],
    );
  }
}

// =============================================================================
// 3. RSA Key Manager
// =============================================================================

class KeyManagerView extends StatefulWidget {
  const KeyManagerView({super.key});

  @override
  State<KeyManagerView> createState() => _KeyManagerViewState();
}

class _KeyManagerViewState extends State<KeyManagerView> {
  final _scrollCtrl = ScrollController();
  final _prefixCtrl = TextEditingController(text: 'steganomail');
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  GeneratedKeyPair? _pair;
  String? _error;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _prefixCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() {
      _busy = true;
      _error = null;
      _pair = null;
    });
    try {
      final pair = await StegoBridge.generateKeyPair(
        prefix: _prefixCtrl.text.trim(),
        passphrase: _passCtrl.text.isEmpty ? null : _passCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _pair = pair;
        _busy = false;
      });
      _scrollToBottom(_scrollCtrl);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = StegoBridge.formatFriendlyError(e);
        _busy = false;
      });
      _scrollToBottom(_scrollCtrl);
    }
  }

  Future<void> _genPassphrase() async {
    final p = await StegoBridge.generatePassphrase();
    if (!mounted) return;
    setState(() {
      _passCtrl.text = p;
      _obscure = false;
    });
  }

  Future<void> _copyPassphrase() async {
    if (_passCtrl.text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _passCtrl.text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Key passphrase copied to clipboard.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final animDur = VaultTheme.animDuration(context, 200);
    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(
        VaultTheme.padScreen,
        12,
        VaultTheme.padScreen,
        28,
      ),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(VaultTheme.padCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VaultCardHeader(
                  icon: Icons.key_rounded,
                  iconColor: VaultTheme.cyberCyan,
                  title: 'RSA-2048 Keypair Generator',
                  subtitle: 'X.509 SPKI public · PKCS#8 private PEM',
                ),
                const SizedBox(height: 10),
                const Text(
                  'Generates Python/OpenSSL-compatible keys locally on device with zero network calls.',
                  style: TextStyle(fontSize: 12.5, color: VaultTheme.textMuted, height: 1.4),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _prefixCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Key File Prefix',
                    hintText: 'e.g. alice or work_vault',
                  ),
                ),
                const SizedBox(height: 12),
                VaultSecretField(
                  controller: _passCtrl,
                  obscure: _obscure,
                  labelText: 'Private Key Passphrase (optional)',
                  hintText: 'Leave blank for unencrypted PKCS#8',
                  showGenerate: true,
                  showTooltip: 'Show passphrase',
                  hideTooltip: 'Hide passphrase',
                  onToggleObscure: () => setState(() => _obscure = !_obscure),
                  onGenerate: _genPassphrase,
                  onCopy: _copyPassphrase,
                ),
                const SizedBox(height: 14),
                VaultPrimaryButton(
                  label: _busy ? 'Generating 2048-bit RSA...' : 'Generate Keypair',
                  icon: Icons.key_rounded,
                  background: VaultTheme.cyberCyan,
                  foreground: VaultTheme.onCyan,
                  busy: _busy,
                  onPressed: _generate,
                ),
              ],
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: animDur,
          child: _error != null
              ? Padding(
                  key: ValueKey(_error),
                  padding: const EdgeInsets.only(top: VaultTheme.gapCards),
                  child: VaultErrorBanner(
                    _error!,
                    onDismiss: () => setState(() => _error = null),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('km-no-err')),
        ),
        AnimatedSwitcher(
          duration: animDur,
          child: _pair != null
              ? Padding(
                  key: ValueKey(_pair!.publicName),
                  padding: const EdgeInsets.only(top: VaultTheme.gapCards),
                  child: Column(
                    children: [
                      KeyPemOutputCard(
                        title: _pair!.publicName,
                        subtitle: 'Share freely with senders (X.509 SPKI PEM)',
                        badgeLabel: 'PUBLIC',
                        accent: VaultTheme.matrixGreen,
                        accentText: VaultTheme.emeraldText,
                        onAccent: VaultTheme.onEmerald,
                        pemPath: _pair!.publicPath,
                        pemText: _pair!.publicPem,
                        onSave: () => _handleSaveFile(
                          context,
                          sourcePath: _pair!.publicPath,
                          suggestedName: _pair!.publicName,
                          mimeType: 'application/x-pem-file',
                          successMessage: 'Saved ${_pair!.publicName}.',
                        ),
                        onShare: () => _handleShareFile(
                          context,
                          path: _pair!.publicPath,
                          mimeType: 'application/x-pem-file',
                          subject: _pair!.publicName,
                        ),
                      ),
                      const SizedBox(height: 10),
                      KeyPemOutputCard(
                        title: _pair!.privateName,
                        subtitle: _pair!.encrypted
                            ? 'KEEP SECRET — PBES2 AES-256-CBC encrypted PKCS#8'
                            : 'KEEP SECRET — Unencrypted PKCS#8 private key',
                        badgeLabel: _pair!.encrypted ? 'ENCRYPTED' : 'PRIVATE',
                        accent: VaultTheme.amberWarn,
                        accentText: VaultTheme.amberWarn,
                        onAccent: VaultTheme.onAmber,
                        pemPath: _pair!.privatePath,
                        pemText: _pair!.privatePem,
                        onSave: () => _handleSaveFile(
                          context,
                          sourcePath: _pair!.privatePath,
                          suggestedName: _pair!.privateName,
                          mimeType: 'application/x-pem-file',
                          successMessage: 'Saved ${_pair!.privateName}.',
                        ),
                        onShare: () => _handleShareFile(
                          context,
                          path: _pair!.privatePath,
                          mimeType: 'application/x-pem-file',
                          subject: _pair!.privateName,
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('km-no-pair')),
        ),
      ],
    );
  }
}

// =============================================================================
// 4. Lossless Guide
// =============================================================================

class LosslessGuideView extends StatelessWidget {
  const LosslessGuideView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        VaultTheme.padScreen,
        12,
        VaultTheme.padScreen,
        28,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(VaultTheme.padCard),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(VaultTheme.radiusCard),
            gradient: LinearGradient(
              colors: [
                VaultTheme.cyberCyan.withOpacity(0.14),
                VaultTheme.matrixGreen.withOpacity(0.10),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: VaultTheme.activeCyanBorder),
          ),
          child: const Row(
            children: [
              Icon(Icons.security_rounded, color: VaultTheme.cyberCyan, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '100% Offline · Zero Network Permission',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: VaultTheme.textMain,
                        height: 1.3,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'All encryption, scattering, and key generation stay on your device.',
                      style: TextStyle(fontSize: 12, color: VaultTheme.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: VaultTheme.gapCards),
        const _GuideCard(
          icon: Icons.verified_user_rounded,
          color: VaultTheme.emeraldText,
          title: 'Desktop App Compatibility',
          body:
              'Uses the same payload format as the Steganomail desktop app: '
              'PBKDF2-HMAC-SHA256 (100k rounds), AES-256-GCM, RSA-2048 OAEP '
              '(SHA-256 / MGF1-SHA-256), and CPython 3.11-compatible MT19937 PRNG scattering. '
              'Files created on desktop decode on Android and vice versa '
              '(8-bit PNG, uncompressed PCM WAV, 2048-bit RSA keys).',
        ),
        const SizedBox(height: 10),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(VaultTheme.padCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _GuideIconBox(icon: Icons.warning_amber_rounded, color: VaultTheme.amberWarn),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lossless Channels Only (Prevent Bit Destruction)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: VaultTheme.textMain,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Always transmit encoded PNG/WAV carriers uncompressed:',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: VaultTheme.textMuted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                _ChannelRow(
                  label: 'SAFE',
                  color: VaultTheme.emeraldText,
                  icon: Icons.check_circle_outline_rounded,
                  text: 'Email attachments (Gmail, Outlook, ProtonMail — attach as file, do not paste inline)',
                ),
                SizedBox(height: 8),
                _ChannelRow(
                  label: 'SAFE',
                  color: VaultTheme.emeraldText,
                  icon: Icons.check_circle_outline_rounded,
                  text: 'Google Drive (not Google Photos), Dropbox, Telegram ("Send as File"), WhatsApp ("Send as Document"), USB / Quick Share',
                ),
                SizedBox(height: 8),
                _ChannelRow(
                  label: 'AVOID',
                  color: VaultTheme.dangerText,
                  icon: Icons.cancel_outlined,
                  text: 'Normal WhatsApp/Instagram/Messenger photo or audio send, screenshots, JPEG/WebP/MP3 converters',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const _GuideCard(
          icon: Icons.key_rounded,
          color: VaultTheme.emeraldText,
          title: 'Sharing RSA Keys (.pem Files)',
          body:
              '.pem keys are plain base64 text, so image or audio compression does not affect them. '
              'Still attach the .pem file instead of pasting text into chats that may wrap lines or trim whitespace. '
              'Share only *_public.pem openly (verify authenticity out-of-band); never send *_private.pem over messaging apps or untrusted channels.',
        ),
        const SizedBox(height: 10),
        const _GuideCard(
          icon: Icons.shield_rounded,
          color: VaultTheme.cyberCyan,
          title: 'Tamper Detection on Decode',
          body:
              'Every encrypted payload includes a 128-bit AES-GCM authentication tag. '
              'Altering any embedded header or payload bit fails verification '
              '(INVALID_STEGO_STRUCTURE, RSA_DECRYPT_FAILED, or InvalidTag) instead of '
              'outputting corrupted text. Unused carrier pixels or samples are not covered by the tag.',
        ),
        const SizedBox(height: 10),
        const _GuideCard(
          icon: Icons.memory_rounded,
          color: VaultTheme.violetText,
          title: 'Non-Premultiplied PNG Handling',
          body:
              'Reads and writes 8-bit RGBA pixels directly via PNGJ instead of Android '
              'BitmapFactory, avoiding default alpha premultiplication that would otherwise '
              'alter transparent pixel LSBs.',
        ),
      ],
    );
  }
}

class _GuideIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _GuideIconBox({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
        border: Border.all(color: color.withOpacity(0.32)),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _ChannelRow extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final String text;

  const _ChannelRow({
    required this.label,
    required this.color,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: VaultTheme.bgDark,
        borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
        border: Border.all(color: color.withOpacity(0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VaultMetaPill(label: label, color: color, icon: icon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: VaultTheme.textMain,
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;

  const _GuideCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(VaultTheme.padCard),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GuideIconBox(icon: icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: VaultTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 13,
                      color: VaultTheme.textMuted,
                      height: 1.48,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
