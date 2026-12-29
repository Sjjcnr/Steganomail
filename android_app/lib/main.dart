import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'stego_bridge.dart';
import 'theme.dart';
import 'widgets/smtp_dialog.dart';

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
  static const String _readyLine =
      '[SYSTEM READY] Cryptographic core online. Select an operation.';
  int _index = 0;
  String _statusLine = _readyLine;

  void _setStatus(String msg) {
    if (mounted) setState(() => _statusLine = msg);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      SymmetricVaultView(onStatus: _setStatus),
      AsymmetricVaultView(onStatus: _setStatus),
      KeyManagerView(onStatus: _setStatus),
      const LosslessGuideView(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/stego_icon.png',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STEGANOMAIL',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: VaultTheme.cyberCyan,
                    ),
                  ),
                  Text(
                    'SecOps Cryptovault v2.0.1',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: VaultTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(30),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: VaultTheme.cardBorder)),
            ),
            child: const SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _TelemetryBadge(label: 'AES-256-GCM AEAD', color: VaultTheme.matrixGreen),
                  SizedBox(width: 8),
                  _TelemetryBadge(label: 'RSA-2048 OAEP', color: VaultTheme.cyberCyan),
                  SizedBox(width: 8),
                  _TelemetryBadge(label: 'PRNG Seeded Scatter', color: VaultTheme.purpleAccent),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(index: _index, children: pages),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              color: VaultTheme.sidebarBg,
              border: Border(top: BorderSide(color: VaultTheme.cardBorder)),
            ),
            child: Text(
              _statusLine,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                color: VaultTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: VaultTheme.sidebarBg,
          indicatorColor: VaultTheme.cyberCyan.withOpacity(0.18),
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
          height: 64,
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() {
            _index = i;
            _statusLine = _readyLine;
          }),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.lock_rounded), label: 'Symmetric'),
            NavigationDestination(icon: Icon(Icons.vpn_key_rounded), label: 'Asymmetric'),
            NavigationDestination(icon: Icon(Icons.key_rounded), label: 'RSA Keys'),
            NavigationDestination(icon: Icon(Icons.info_outline_rounded), label: 'Guide'),
          ],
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
      curve: Curves.easeOut,
    );
  });
}

class _TelemetryBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _TelemetryBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: VaultTheme.bgDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaAndModeBar extends StatelessWidget {
  final String mediaType;
  final bool isEncode;
  final ValueChanged<String> onMediaChanged;
  final ValueChanged<bool> onModeChanged;

  const _MediaAndModeBar({
    required this.mediaType,
    required this.isEncode,
    required this.onMediaChanged,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SegPill(
                label: 'PNG Image',
                icon: Icons.image_rounded,
                selected: mediaType == 'image',
                accent: VaultTheme.cyberCyan,
                onTap: () => onMediaChanged('image'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SegPill(
                label: 'WAV Audio',
                icon: Icons.graphic_eq_rounded,
                selected: mediaType == 'audio',
                accent: VaultTheme.cyberCyan,
                onTap: () => onMediaChanged('audio'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _SegPill(
                label: 'Encode & Hide',
                icon: Icons.enhanced_encryption_rounded,
                selected: isEncode,
                accent: VaultTheme.matrixGreen,
                onTap: () => onModeChanged(true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SegPill(
                label: 'Extract & Verify',
                icon: Icons.lock_open_rounded,
                selected: !isEncode,
                accent: VaultTheme.purpleAccent,
                onTap: () => onModeChanged(false),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SegPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _SegPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.16) : VaultTheme.bgDark,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? accent : VaultTheme.cardBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: selected ? accent : VaultTheme.textMuted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? VaultTheme.textMain : VaultTheme.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarrierCard extends StatelessWidget {
  final PickedMedia? media;
  final String mediaType;
  final String buttonLabel;
  final VoidCallback onPick;

  const _CarrierCard({
    required this.media,
    required this.mediaType,
    required this.buttonLabel,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final isImg = mediaType == 'image';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  isImg ? Icons.image_outlined : Icons.audiotrack_outlined,
                  size: 18,
                  color: VaultTheme.cyberCyan,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isImg ? 'Lossless PNG Carrier' : 'Lossless PCM WAV Carrier',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: onPick,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: VaultTheme.cyberCyan,
                    side: const BorderSide(color: VaultTheme.cyberCyan),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.folder_open_rounded, size: 16),
                  label: Text(buttonLabel, style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
            if (media != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (isImg)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(media!.path),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const _AudioThumb(icon: Icons.broken_image_rounded),
                      ),
                    )
                  else
                    const _AudioThumb(icon: Icons.graphic_eq_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          media!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          media!.metaSummary,
                          style: const TextStyle(color: VaultTheme.textMuted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                isImg
                    ? 'Select a lossless .png file (avoid JPEG screenshots).'
                    : 'Select an uncompressed PCM .wav file (avoid MP3/M4A).',
                style: const TextStyle(color: VaultTheme.textMuted, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AudioThumb extends StatelessWidget {
  final IconData icon;
  const _AudioThumb({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: VaultTheme.bgDark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: VaultTheme.cardBorder),
      ),
      child: Icon(icon, color: VaultTheme.cyberCyan, size: 30),
    );
  }
}

class _CapacityMeter extends StatelessWidget {
  final int usedBytes;
  final int maxBytes;

  const _CapacityMeter({required this.usedBytes, required this.maxBytes});

  @override
  Widget build(BuildContext context) {
    final ratio = maxBytes > 0 ? (usedBytes / maxBytes).clamp(0.0, 1.0) : 0.0;
    final overflow = maxBytes > 0 && usedBytes > maxBytes;
    final color = overflow
        ? VaultTheme.dangerRed
        : (ratio > 0.8 ? VaultTheme.amberWarn : VaultTheme.matrixGreen);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: VaultTheme.bgDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: overflow ? VaultTheme.dangerRed : VaultTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'CAPACITY TELEMETRY',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: VaultTheme.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                '$usedBytes / $maxBytes bytes (${(ratio * 100).toStringAsFixed(1)}%)',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: overflow ? 1.0 : ratio,
              minHeight: 7,
              backgroundColor: VaultTheme.cardBg,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          if (overflow) ...[
            const SizedBox(height: 5),
            const Text(
              'Payload exceeds carrier capacity — use a larger PNG/WAV or shorten text.',
              style: TextStyle(color: Color(0xFFFCA5A5), fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final EncodeResult? encodeResult;
  final DecodeResult? decodeResult;
  final String mediaType;
  final VoidCallback? onSave;
  final VoidCallback? onShare;
  final VoidCallback? onEmail;
  final VoidCallback? onVerify;
  final VoidCallback? onCopy;

  const _ResultCard({
    this.encodeResult,
    this.decodeResult,
    required this.mediaType,
    this.onSave,
    this.onShare,
    this.onEmail,
    this.onVerify,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    if (encodeResult != null) {
      final r = encodeResult!;
      return Card(
        color: VaultTheme.matrixGreen.withOpacity(0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: VaultTheme.matrixGreen),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_user_rounded, color: VaultTheme.matrixGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Stego File Ready (${r.elapsedMs} ms)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: VaultTheme.matrixGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${r.outputName} · ${r.payloadBytes} encrypted bytes embedded losslessly',
                style: const TextStyle(fontSize: 12, color: VaultTheme.textMain),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tap Save As to keep this _stego file, or Verify Output to test decoding it right now.',
                style: TextStyle(fontSize: 11.5, color: VaultTheme.textMuted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: onSave,
                    style: FilledButton.styleFrom(backgroundColor: VaultTheme.matrixGreen),
                    icon: const Icon(Icons.save_alt_rounded, size: 17),
                    label: const Text('Save As'),
                  ),
                  FilledButton.icon(
                    onPressed: onShare,
                    style: FilledButton.styleFrom(backgroundColor: VaultTheme.cyberCyan),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: const Text('Share File'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onVerify,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VaultTheme.purpleAccent,
                      side: const BorderSide(color: VaultTheme.purpleAccent),
                    ),
                    icon: const Icon(Icons.lock_open_rounded, size: 17),
                    label: const Text('Verify Output'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onEmail,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VaultTheme.textMain,
                      side: const BorderSide(color: VaultTheme.cardBorder),
                    ),
                    icon: const Icon(Icons.mail_lock_rounded, size: 17),
                    label: const Text('Send SMTP'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (decodeResult != null) {
      final d = decodeResult!;
      return Card(
        color: VaultTheme.cyberCyan.withOpacity(0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: VaultTheme.cyberCyan),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_rounded, color: VaultTheme.matrixGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'AES-GCM Tag Verified (${d.elapsedMs} ms)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: VaultTheme.matrixGreen,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy message',
                    onPressed: onCopy,
                    icon: const Icon(Icons.copy_rounded, color: VaultTheme.cyberCyan, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: VaultTheme.bgDark,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: VaultTheme.cardBorder),
                ),
                child: SelectableText(
                  d.message,
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _ErrorBanner extends StatelessWidget {
  final String text;
  const _ErrorBanner(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VaultTheme.dangerRed.withOpacity(0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VaultTheme.dangerRed),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: VaultTheme.dangerRed, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 1. Symmetric Vault (AES-256-GCM)
// =============================================================================

class SymmetricVaultView extends StatefulWidget {
  final ValueChanged<String> onStatus;
  const SymmetricVaultView({super.key, required this.onStatus});

  @override
  State<SymmetricVaultView> createState() => _SymmetricVaultViewState();
}

class _SymmetricVaultViewState extends State<SymmetricVaultView> {
  final _scrollCtrl = ScrollController();
  String _mediaType = 'image';
  bool _isEncode = true;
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

  int get _neededBytes {
    final msgLen = utf8.encode(_msgCtrl.text).length;
    return msgLen + 44; // 16 salt + 12 nonce + 16 tag (matches stego_helper.py)
  }

  Future<void> _pickMedia() async {
    try {
      final picked = await StegoBridge.pickMedia(_mediaType);
      if (picked != null) {
        setState(() {
          _media = picked;
          _error = null;
          _encodeResult = null;
          _decodeResult = null;
        });
        widget.onStatus('[CARRIER LOADED] ${picked.name} (${picked.metaSummary})');
      }
    } catch (e) {
      setState(() => _error = StegoBridge.formatFriendlyError(e));
      _scrollToBottom(_scrollCtrl);
    }
  }

  Future<void> _genPwd() async {
    final p = await StegoBridge.generatePassphrase();
    setState(() {
      _pwdCtrl.text = p;
      _obscure = false;
    });
    widget.onStatus('[KEYGEN] Generated 24-char CSPRNG passphrase.');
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
    widget.onStatus('[READY] Loaded ${r.outputName} — tap Extract & Verify Tag.');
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
    widget.onStatus(_isEncode
        ? '[WORKING] Deriving PBKDF2 key, encrypting AES-256-GCM & scattering LSBs...'
        : '[WORKING] Extracting PRNG-scattered LSBs & verifying AES-GCM tag...');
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
          _busy = false;
        });
        widget.onStatus('[OK] Embedded ${r.payloadBytes}B into ${r.outputName} in ${r.elapsedMs}ms.');
      } else {
        final d = await StegoBridge.symDecode(
          inputPath: _media!.path,
          mediaType: _mediaType,
          password: _pwdCtrl.text,
        );
        if (!mounted) return;
        setState(() {
          _decodeResult = d;
          _busy = false;
        });
        widget.onStatus('[VERIFIED] AES-GCM auth tag valid! Extracted in ${d.elapsedMs}ms.');
      }
      _scrollToBottom(_scrollCtrl);
    } catch (e) {
      if (!mounted) return;
      final friendly = StegoBridge.formatFriendlyError(e);
      setState(() {
        _error = friendly;
        _busy = false;
      });
      widget.onStatus('[ERROR] $friendly');
      _scrollToBottom(_scrollCtrl);
    }
  }

  String get _mime => _mediaType == 'image' ? 'image/png' : 'audio/wav';

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.all(14),
      children: [
        _MediaAndModeBar(
          mediaType: _mediaType,
          isEncode: _isEncode,
          onMediaChanged: (m) {
            if (m != _mediaType) {
              setState(() {
                _mediaType = m;
                _media = null;
                _error = null;
                _encodeResult = null;
                _decodeResult = null;
              });
              widget.onStatus('[MODE] Switched to ${m == 'image' ? 'PNG Image' : 'WAV Audio'}.');
            }
          },
          onModeChanged: (enc) {
            setState(() {
              _isEncode = enc;
              _error = null;
              _encodeResult = null;
              _decodeResult = null;
            });
            widget.onStatus(enc
                ? '[MODE] Encode & Hide selected.'
                : '[MODE] Extract & Verify selected — choose your _stego file.');
          },
        ),
        const SizedBox(height: 12),
        _CarrierCard(
          media: _media,
          mediaType: _mediaType,
          buttonLabel: _isEncode ? 'Select Cover' : 'Select Stego',
          onPick: _pickMedia,
        ),
        if (_isEncode) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Secret Message',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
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
                    _CapacityMeter(
                      usedBytes: _neededBytes,
                      maxBytes: _media!.capacitySymBytes,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Password (PBKDF2-SHA256 · 100k rounds)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pwdCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          hintText: 'Enter vault password',
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Copy password',
                                icon: const Icon(
                                  Icons.copy_rounded,
                                  size: 18,
                                  color: VaultTheme.cyberCyan,
                                ),
                                onPressed: _copyPwd,
                              ),
                              IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_rounded
                                      : Icons.visibility_off_rounded,
                                  color: VaultTheme.textMuted,
                                ),
                                onPressed: () => setState(() => _obscure = !_obscure),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_isEncode) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _genPwd,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: VaultTheme.matrixGreen,
                          side: const BorderSide(color: VaultTheme.matrixGreen),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.casino_rounded, size: 17),
                        label: const Text('Gen'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _busy ? null : _run,
          style: FilledButton.styleFrom(
            backgroundColor: _isEncode ? VaultTheme.matrixGreen : VaultTheme.purpleAccent,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Icon(_isEncode ? Icons.rocket_launch_rounded : Icons.lock_open_rounded),
          label: Text(
            _busy
                ? 'Processing...'
                : (_isEncode ? 'Encrypt & Scatter Embed' : 'Extract & Verify Tag'),
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(_error!),
        ],
        if (_encodeResult != null || _decodeResult != null) ...[
          const SizedBox(height: 12),
          _ResultCard(
            encodeResult: _encodeResult,
            decodeResult: _decodeResult,
            mediaType: _mediaType,
            onVerify: _encodeResult == null ? null : _verifyEncodedOutput,
            onSave: _encodeResult == null
                ? null
                : () async {
                    try {
                      final saved = await StegoBridge.saveFile(
                        sourcePath: _encodeResult!.outputPath,
                        suggestedName: _encodeResult!.outputName,
                        mimeType: _mime,
                      );
                      if (saved && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Saved ${_encodeResult!.outputName} — select this file when decoding.',
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(StegoBridge.formatFriendlyError(e))),
                        );
                      }
                    }
                  },
            onShare: _encodeResult == null
                ? null
                : () => StegoBridge.shareFile(
                      path: _encodeResult!.outputPath,
                      mimeType: _mime,
                    ),
            onEmail: _encodeResult == null
                ? null
                : () => showSmtpSendDialog(
                      context,
                      filePath: _encodeResult!.outputPath,
                      fileName: _encodeResult!.outputName,
                      mimeType: _mime,
                    ),
            onCopy: _decodeResult == null
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: _decodeResult!.message));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Decrypted message copied to clipboard.')),
                      );
                    }
                  },
          ),
        ],
      ],
    );
  }
}

// =============================================================================
// 2. Asymmetric Vault (Hybrid RSA-2048 OAEP + AES-256-GCM)
// =============================================================================

class AsymmetricVaultView extends StatefulWidget {
  final ValueChanged<String> onStatus;
  const AsymmetricVaultView({super.key, required this.onStatus});

  @override
  State<AsymmetricVaultView> createState() => _AsymmetricVaultViewState();
}

class _AsymmetricVaultViewState extends State<AsymmetricVaultView> {
  final _scrollCtrl = ScrollController();
  String _mediaType = 'image';
  bool _isEncode = true;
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

  int get _neededBytes {
    final msgLen = utf8.encode(_msgCtrl.text).length;
    return msgLen + 28; // 12 nonce + 16 tag (RSA 256B + 4B len accounted in capacityAsymBytes)
  }

  Future<void> _pickMedia() async {
    try {
      final picked = await StegoBridge.pickMedia(_mediaType);
      if (picked != null) {
        setState(() {
          _media = picked;
          _error = null;
          _encodeResult = null;
          _decodeResult = null;
        });
        widget.onStatus('[CARRIER LOADED] ${picked.name}');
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
        widget.onStatus(
          '[KEY LOADED] ${k.name}${k.encrypted ? ' (passphrase protected)' : ''}',
        );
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
    widget.onStatus('[READY] Loaded ${r.outputName} — load your private key to decrypt.');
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
    widget.onStatus(_isEncode
        ? '[WORKING] Hybrid RSA-2048 + AES-256-GCM encrypting & embedding...'
        : '[WORKING] Unlocking RSA session key & verifying AES-GCM tag...');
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
          _busy = false;
        });
        widget.onStatus('[OK] Hybrid payload (${r.payloadBytes}B) embedded in ${r.elapsedMs}ms.');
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
          _busy = false;
        });
        widget.onStatus('[VERIFIED] RSA + AES-GCM verified in ${d.elapsedMs}ms.');
      }
      _scrollToBottom(_scrollCtrl);
    } catch (e) {
      if (!mounted) return;
      final friendly = StegoBridge.formatFriendlyError(e);
      setState(() {
        _error = friendly;
        _busy = false;
      });
      widget.onStatus('[ERROR] $friendly');
      _scrollToBottom(_scrollCtrl);
    }
  }

  String get _mime => _mediaType == 'image' ? 'image/png' : 'audio/wav';

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.all(14),
      children: [
        _MediaAndModeBar(
          mediaType: _mediaType,
          isEncode: _isEncode,
          onMediaChanged: (m) {
            if (m != _mediaType) {
              setState(() {
                _mediaType = m;
                _media = null;
                _error = null;
                _encodeResult = null;
                _decodeResult = null;
              });
              widget.onStatus('[MODE] Switched to ${m == 'image' ? 'PNG Image' : 'WAV Audio'}.');
            }
          },
          onModeChanged: (enc) {
            setState(() {
              _isEncode = enc;
              _keyFile = null;
              _error = null;
              _encodeResult = null;
              _decodeResult = null;
            });
            widget.onStatus(enc
                ? '[MODE] Hybrid Encode selected.'
                : '[MODE] Hybrid Extract selected — choose your _stego file.');
          },
        ),
        const SizedBox(height: 12),
        _CarrierCard(
          media: _media,
          mediaType: _mediaType,
          buttonLabel: _isEncode ? 'Select Cover' : 'Select Stego',
          onPick: _pickMedia,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      _isEncode ? Icons.public_rounded : Icons.security_rounded,
                      size: 18,
                      color: VaultTheme.cyberCyan,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isEncode ? 'Recipient Public Key (.pem)' : 'Your Private Key (.pem)',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _pickKey,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: VaultTheme.cyberCyan,
                        side: const BorderSide(color: VaultTheme.cyberCyan),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text('Load PEM', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _keyFile == null
                      ? (_isEncode
                          ? 'Select recipient *_public.pem (RSA-2048 X.509).'
                          : 'Select your *_private.pem (PKCS#8, encrypted or plain).')
                      : '${_keyFile!.name}${_keyFile!.encrypted ? ' · Encrypted PKCS#8' : ' · Loaded'}',
                  style: TextStyle(
                    fontSize: 12,
                    color: _keyFile == null ? VaultTheme.textMuted : VaultTheme.matrixGreen,
                  ),
                ),
                if (!_isEncode && (_keyFile?.encrypted ?? false)) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Private Key Passphrase',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                          color: VaultTheme.textMuted,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (_isEncode) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Secret Message',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _msgCtrl,
                    minLines: 3,
                    maxLines: 6,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Encrypted with random 256-bit session key wrapped by RSA-2048...',
                    ),
                  ),
                  if (_media != null) ...[
                    const SizedBox(height: 10),
                    _CapacityMeter(
                      usedBytes: _neededBytes,
                      maxBytes: _media!.capacityAsymBytes,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _busy ? null : _run,
          style: FilledButton.styleFrom(
            backgroundColor: _isEncode ? VaultTheme.cyberCyan : VaultTheme.purpleAccent,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Icon(_isEncode ? Icons.rocket_launch_rounded : Icons.lock_open_rounded),
          label: Text(
            _busy
                ? 'Processing...'
                : (_isEncode ? 'Hybrid Encrypt & Embed' : 'Extract & Decrypt with Private Key'),
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(_error!),
        ],
        if (_encodeResult != null || _decodeResult != null) ...[
          const SizedBox(height: 12),
          _ResultCard(
            encodeResult: _encodeResult,
            decodeResult: _decodeResult,
            mediaType: _mediaType,
            onVerify: _encodeResult == null ? null : _verifyEncodedOutput,
            onSave: _encodeResult == null
                ? null
                : () async {
                    final saved = await StegoBridge.saveFile(
                      sourcePath: _encodeResult!.outputPath,
                      suggestedName: _encodeResult!.outputName,
                      mimeType: _mime,
                    );
                    if (saved && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Saved ${_encodeResult!.outputName} — select this file when decoding.',
                          ),
                        ),
                      );
                    }
                  },
            onShare: _encodeResult == null
                ? null
                : () => StegoBridge.shareFile(
                      path: _encodeResult!.outputPath,
                      mimeType: _mime,
                    ),
            onEmail: _encodeResult == null
                ? null
                : () => showSmtpSendDialog(
                      context,
                      filePath: _encodeResult!.outputPath,
                      fileName: _encodeResult!.outputName,
                      mimeType: _mime,
                    ),
            onCopy: _decodeResult == null
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: _decodeResult!.message));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Decrypted message copied to clipboard.')),
                      );
                    }
                  },
          ),
        ],
      ],
    );
  }
}

// =============================================================================
// 3. RSA Key Manager
// =============================================================================

class KeyManagerView extends StatefulWidget {
  final ValueChanged<String> onStatus;
  const KeyManagerView({super.key, required this.onStatus});

  @override
  State<KeyManagerView> createState() => _KeyManagerViewState();
}

class _KeyManagerViewState extends State<KeyManagerView> {
  final _prefixCtrl = TextEditingController(text: 'steganomail');
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  GeneratedKeyPair? _pair;
  String? _error;

  @override
  void dispose() {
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
    widget.onStatus('[KEYGEN] Generating RSA-2048 keypair...');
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
      widget.onStatus(
        '[KEYGEN OK] Created ${pair.publicName} & ${pair.privateName}${pair.encrypted ? ' (AES-256-CBC encrypted).' : '.'}',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = StegoBridge.formatFriendlyError(e);
        _busy = false;
      });
    }
  }

  Future<void> _genPassphrase() async {
    final p = await StegoBridge.generatePassphrase();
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
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'RSA-2048 Keypair Generator',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Generates Python/OpenSSL-compatible X.509 SPKI public keys and PKCS#8 private keys.',
                  style: TextStyle(fontSize: 12, color: VaultTheme.textMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _prefixCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Key File Prefix',
                    hintText: 'e.g. alice or work_vault',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _passCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Private Key Passphrase (optional)',
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Copy passphrase',
                                icon: const Icon(
                                  Icons.copy_rounded,
                                  size: 18,
                                  color: VaultTheme.cyberCyan,
                                ),
                                onPressed: _copyPassphrase,
                              ),
                              IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_rounded
                                      : Icons.visibility_off_rounded,
                                  color: VaultTheme.textMuted,
                                ),
                                onPressed: () => setState(() => _obscure = !_obscure),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _genPassphrase,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: VaultTheme.matrixGreen,
                        side: const BorderSide(color: VaultTheme.matrixGreen),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.casino_rounded, size: 17),
                      label: const Text('Gen'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _busy ? null : _generate,
                  style: FilledButton.styleFrom(
                    backgroundColor: VaultTheme.cyberCyan,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.key_rounded),
                  label: Text(
                    _busy ? 'Generating 2048-bit RSA...' : 'Generate Keypair',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(_error!),
        ],
        if (_pair != null) ...[
          const SizedBox(height: 12),
          _KeyOutputCard(
            title: _pair!.publicName,
            subtitle: 'Share freely with senders (X.509 SPKI PEM)',
            accent: VaultTheme.matrixGreen,
            pemPath: _pair!.publicPath,
            pemText: _pair!.publicPem,
          ),
          const SizedBox(height: 10),
          _KeyOutputCard(
            title: _pair!.privateName,
            subtitle: _pair!.encrypted
                ? 'KEEP SECRET — PBES2 AES-256-CBC encrypted PKCS#8'
                : 'KEEP SECRET — Unencrypted PKCS#8 private key',
            accent: VaultTheme.amberWarn,
            pemPath: _pair!.privatePath,
            pemText: _pair!.privatePem,
          ),
        ],
      ],
    );
  }
}

class _KeyOutputCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accent;
  final String pemPath;
  final String pemText;

  const _KeyOutputCard({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.pemPath,
    required this.pemText,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: accent),
            ),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(fontSize: 11.5, color: VaultTheme.textMuted)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => StegoBridge.saveFile(
                    sourcePath: pemPath,
                    suggestedName: title,
                    mimeType: 'application/x-pem-file',
                  ),
                  style: FilledButton.styleFrom(backgroundColor: accent),
                  icon: const Icon(Icons.save_alt_rounded, size: 16),
                  label: const Text('Save PEM'),
                ),
                OutlinedButton.icon(
                  onPressed: () => StegoBridge.shareFile(
                    path: pemPath,
                    mimeType: 'application/x-pem-file',
                    subject: title,
                  ),
                  icon: const Icon(Icons.share_rounded, size: 16),
                  label: const Text('Share'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: pemText));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Copied $title to clipboard.')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ],
        ),
      ),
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
      padding: const EdgeInsets.all(14),
      children: const [
        _GuideCard(
          icon: Icons.verified_user_rounded,
          color: VaultTheme.matrixGreen,
          title: 'Cross-Platform Desktop Compatibility',
          body:
              'Steganomail for Android matches the Python desktop suite byte-for-byte: '
              'PBKDF2-HMAC-SHA256 (100k rounds), AES-256-GCM AEAD, RSA-2048 OAEP (SHA-256 / MGF1-SHA-256), '
              'and CPython MT19937 PRNG scattering. Files encoded on Windows/macOS/Linux decode seamlessly here, and vice versa.',
        ),
        SizedBox(height: 10),
        _GuideCard(
          icon: Icons.warning_amber_rounded,
          color: VaultTheme.amberWarn,
          title: 'Lossless Channels Only (Prevent Bit Destruction)',
          body:
              'ALWAYS send stego PNG/WAV files uncompressed:\n'
              '• Safe: Email attachments (Gmail, Outlook, ProtonMail, or built-in SMTP)\n'
              '• Safe: Google Drive, Dropbox, Telegram ("Send as File")\n'
              '• Unsafe: WhatsApp/Instagram normal photo send, screenshots, JPEG/MP3 converters',
        ),
        SizedBox(height: 10),
        _GuideCard(
          icon: Icons.shield_rounded,
          color: VaultTheme.cyberCyan,
          title: 'Active Tampering Detection',
          body:
              'Every payload carries a 128-bit AES-GCM authentication tag. Flipping even one hidden pixel '
              'or audio sample bit triggers an immediate InvalidTag security alert rather than outputting corrupted plaintext.',
        ),
        SizedBox(height: 10),
        _GuideCard(
          icon: Icons.memory_rounded,
          color: VaultTheme.purpleAccent,
          title: 'Zero Alpha Premultiplication',
          body:
              'Steganomail decodes and writes PNG pixels via lossless non-premultiplied RGBA directly (via PNGJ), '
              'avoiding Android BitmapFactory alpha-premultiplication bugs that silently alter transparent pixel LSBs.',
        ),
      ],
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
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: VaultTheme.textMuted,
                      height: 1.45,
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
