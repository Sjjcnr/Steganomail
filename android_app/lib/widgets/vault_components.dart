import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../stego_bridge.dart';
import '../theme.dart';

/// Single-line rounded telemetry pill shown in the vault header strip.
class TelemetryBadge extends StatelessWidget {
  final String label;
  final Color color;

  const TelemetryBadge({
    super.key,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: VaultTheme.bgDark,
        borderRadius: BorderRadius.circular(VaultTheme.radiusPill),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: VaultTheme.mono(
              size: 10.5,
              weight: FontWeight.w700,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact pill chip for metadata, byte counts, or status labels.
class VaultMetaPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const VaultMetaPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(VaultTheme.radiusPill),
        border: Border.all(color: color.withOpacity(0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: VaultTheme.mono(
                size: 10,
                weight: FontWeight.w700,
                color: color,
                letterSpacing: 0.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card section header with optional tinted icon badge and trailing pill/widget.
class VaultCardHeader extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const VaultCardHeader({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.14),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: iconColor.withOpacity(0.28)),
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                  color: VaultTheme.textMain,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VaultTheme.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: VaultTheme.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// Recessed dual-track segmented selector for PNG/WAV and Encode/Extract.
class MediaAndModeBar extends StatelessWidget {
  final String mediaType;
  final bool isEncode;
  final ValueChanged<String> onMediaChanged;
  final ValueChanged<bool> onModeChanged;

  const MediaAndModeBar({
    super.key,
    required this.mediaType,
    required this.isEncode,
    required this.onMediaChanged,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SegmentedTrack(
          items: [
            _SegmentItem(
              label: 'PNG Image',
              icon: Icons.image_rounded,
              selected: mediaType == 'image',
              accent: VaultTheme.cyberCyan,
              textColor: VaultTheme.cyberCyan,
              onTap: () {
                HapticFeedback.selectionClick();
                onMediaChanged('image');
              },
            ),
            _SegmentItem(
              label: 'WAV Audio',
              icon: Icons.graphic_eq_rounded,
              selected: mediaType == 'audio',
              accent: VaultTheme.cyberCyan,
              textColor: VaultTheme.cyberCyan,
              onTap: () {
                HapticFeedback.selectionClick();
                onMediaChanged('audio');
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        _SegmentedTrack(
          items: [
            _SegmentItem(
              label: 'Encode & Hide',
              icon: Icons.enhanced_encryption_rounded,
              selected: isEncode,
              accent: VaultTheme.matrixGreen,
              textColor: VaultTheme.emeraldText,
              onTap: () {
                HapticFeedback.selectionClick();
                onModeChanged(true);
              },
            ),
            _SegmentItem(
              label: 'Extract & Verify',
              icon: Icons.lock_open_rounded,
              selected: !isEncode,
              accent: VaultTheme.purpleAccent,
              textColor: VaultTheme.violetText,
              onTap: () {
                HapticFeedback.selectionClick();
                onModeChanged(false);
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _SegmentedTrack extends StatelessWidget {
  final List<_SegmentItem> items;

  const _SegmentedTrack({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: VaultTheme.sidebarBg,
        borderRadius: BorderRadius.circular(VaultTheme.radiusControl),
        border: Border.all(color: VaultTheme.cardBorder),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(child: items[i]),
          ],
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final Color textColor;
  final VoidCallback onTap;

  const _SegmentItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dur = VaultTheme.animDuration(context, 180);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: AnimatedContainer(
            duration: dur,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? VaultTheme.surfaceElevated : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: selected ? accent.withOpacity(0.65) : Colors.transparent,
                width: 1.2,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: accent.withOpacity(0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? textColor : VaultTheme.textMuted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? VaultTheme.textMain : VaultTheme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Carrier drop-zone / loaded preview card with tabular metadata & status pill.
class CarrierCard extends StatelessWidget {
  final PickedMedia? media;
  final String mediaType;
  final String buttonLabel;
  final String statusLabel;
  final VoidCallback onPick;

  const CarrierCard({
    super.key,
    required this.media,
    required this.mediaType,
    required this.buttonLabel,
    this.statusLabel = 'READY',
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final isImg = mediaType == 'image';
    final isVerify = statusLabel == 'READY TO VERIFY';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(VaultTheme.padCard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VaultCardHeader(
              icon: isImg ? Icons.image_outlined : Icons.audiotrack_outlined,
              iconColor: VaultTheme.cyberCyan,
              title: isImg ? 'Lossless PNG Carrier' : 'Lossless PCM WAV Carrier',
              subtitle: isImg ? 'Non-premultiplied RGBA' : 'Uncompressed PCM audio',
              trailing: media != null
                  ? VaultMetaPill(
                      label: statusLabel,
                      color: isVerify ? VaultTheme.violetText : VaultTheme.emeraldText,
                    )
                  : null,
            ),
            const SizedBox(height: 12),
            if (media == null)
              CustomPaint(
                painter: const _DashedRectPainter(
                  color: VaultTheme.activeCyanBorder,
                  radius: VaultTheme.radiusInset,
                ),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: VaultTheme.bgDark,
                    borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: VaultTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
                              border: Border.all(color: VaultTheme.cardBorder),
                            ),
                            child: Icon(
                              isImg
                                  ? Icons.add_photo_alternate_outlined
                                  : Icons.audio_file_outlined,
                              color: VaultTheme.cyberCyan,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isImg
                                  ? 'Select a lossless .png file (avoid JPEG screenshots)'
                                  : 'Select an uncompressed PCM .wav file (avoid MP3/M4A)',
                              style: const TextStyle(
                                color: VaultTheme.textMuted,
                                fontSize: 12.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: onPick,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: VaultTheme.cyberCyan,
                          backgroundColor: VaultTheme.surfaceElevated,
                          side: const BorderSide(color: VaultTheme.activeCyanBorder),
                          minimumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        icon: const Icon(Icons.folder_open_rounded, size: 18),
                        label: Text(buttonLabel),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: VaultTheme.bgDark,
                  borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
                  border: Border.all(color: VaultTheme.borderSubtle),
                ),
                child: Row(
                  children: [
                    if (isImg)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(media!.path),
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const _MediaThumb(icon: Icons.broken_image_rounded),
                        ),
                      )
                    else
                      const _MediaThumb(icon: Icons.graphic_eq_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            media!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                              color: VaultTheme.textMain,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            media!.metaSummary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: VaultTheme.mono(
                              size: 11,
                              color: VaultTheme.textMuted,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onPick,
                style: OutlinedButton.styleFrom(
                  foregroundColor: VaultTheme.cyberCyan,
                  side: const BorderSide(color: VaultTheme.activeCyanBorder),
                  minimumSize: const Size(double.infinity, 48),
                ),
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text('Change · $buttonLabel'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MediaThumb extends StatelessWidget {
  final IconData icon;

  const _MediaThumb({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: VaultTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: VaultTheme.cardBorder),
      ),
      child: Icon(icon, color: VaultTheme.cyberCyan, size: 28),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      const dash = 6.0;
      const gap = 4.5;
      while (distance < metric.length) {
        final end = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

/// Recessed capacity bar with animated fill, tabular figures, and icon+text alert.
class CapacityMeter extends StatelessWidget {
  final int usedBytes;
  final int maxBytes;

  const CapacityMeter({
    super.key,
    required this.usedBytes,
    required this.maxBytes,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = maxBytes > 0 ? (usedBytes / maxBytes).clamp(0.0, 1.0) : 0.0;
    final overflow = maxBytes > 0 && usedBytes > maxBytes;
    final color = overflow
        ? VaultTheme.dangerRed
        : (ratio > 0.8 ? VaultTheme.amberWarn : VaultTheme.matrixGreen);
    final textColor = overflow
        ? VaultTheme.dangerText
        : (ratio > 0.8 ? VaultTheme.amberWarn : VaultTheme.emeraldText);
    final pct = (ratio * 100).toStringAsFixed(1);
    final dur = VaultTheme.animDuration(context, 220);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: overflow ? VaultTheme.dangerBg : VaultTheme.sidebarBg,
        borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
        border: Border.all(
          color: overflow ? VaultTheme.dangerRed : VaultTheme.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Flexible(
                child: Text(
                  'CAPACITY TELEMETRY',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: VaultTheme.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$usedBytes / $maxBytes B ($pct%)',
                style: VaultTheme.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 8,
              color: VaultTheme.bgDark,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: overflow ? 1.0 : ratio),
                duration: dur,
                curve: Curves.easeOutCubic,
                builder: (context, val, _) {
                  return FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: val,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (overflow) ...[
            const SizedBox(height: 8),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline_rounded, size: 15, color: VaultTheme.dangerText),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Payload exceeds carrier capacity — pick a larger PNG/WAV or shorten text.',
                    style: TextStyle(color: VaultTheme.dangerText, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Full-width password / passphrase input with visibility tooltip and compact action row.
class VaultSecretField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscure;
  final String hintText;
  final String? labelText;
  final bool showGenerate;
  final VoidCallback onToggleObscure;
  final VoidCallback? onGenerate;
  final VoidCallback? onCopy;
  final String showTooltip;
  final String hideTooltip;

  const VaultSecretField({
    super.key,
    required this.controller,
    required this.obscure,
    required this.hintText,
    this.labelText,
    this.showGenerate = false,
    required this.onToggleObscure,
    this.onGenerate,
    this.onCopy,
    this.showTooltip = 'Show password',
    this.hideTooltip = 'Hide password',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          obscureText: obscure,
          style: obscure ? null : VaultTheme.mono(size: 13.5, color: VaultTheme.textMain),
          decoration: InputDecoration(
            labelText: labelText,
            hintText: hintText,
            suffixIcon: IconButton(
              tooltip: obscure ? showTooltip : hideTooltip,
              icon: Icon(
                obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                color: VaultTheme.textMuted,
              ),
              onPressed: onToggleObscure,
            ),
          ),
        ),
        if (onGenerate != null || onCopy != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              if (showGenerate && onGenerate != null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      onGenerate!();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VaultTheme.emeraldText,
                      backgroundColor: VaultTheme.matrixGreen.withOpacity(0.08),
                      side: BorderSide(color: VaultTheme.matrixGreen.withOpacity(0.45)),
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.casino_rounded, size: 17),
                    label: const Text(
                      'Gen Strong',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              if (showGenerate && onGenerate != null && onCopy != null)
                const SizedBox(width: 8),
              if (onCopy != null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      onCopy!();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VaultTheme.cyberCyan,
                      backgroundColor: VaultTheme.cyberCyan.withOpacity(0.07),
                      side: BorderSide(color: VaultTheme.cyberCyan.withOpacity(0.38)),
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: const Text(
                      'Copy',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Full-width 52dp primary vault CTA with verified WCAG contrast and subtle glow.
class VaultPrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final bool busy;
  final VoidCallback? onPressed;

  const VaultPrimaryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    this.busy = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = !busy && onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(VaultTheme.radiusControl),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: background.withOpacity(0.24),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: FilledButton.icon(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: VaultTheme.surfaceElevated,
          disabledForegroundColor: VaultTheme.textMuted,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VaultTheme.radiusControl),
          ),
        ),
        icon: busy
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: foreground),
              )
            : Icon(icon, size: 20),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

/// Live-region error banner with left accent bar and dismiss button.
class VaultErrorBanner extends StatelessWidget {
  final String text;
  final VoidCallback? onDismiss;

  const VaultErrorBanner(this.text, {super.key, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Error: $text',
      child: Container(
        decoration: BoxDecoration(
          color: VaultTheme.dangerBg,
          borderRadius: BorderRadius.circular(VaultTheme.radiusControl),
          border: Border.all(color: VaultTheme.dangerRed.withOpacity(0.45)),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: VaultTheme.dangerRed),
              const SizedBox(width: 10),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: VaultTheme.dangerRed,
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: VaultTheme.dangerText,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              if (onDismiss != null)
                IconButton(
                  tooltip: 'Dismiss',
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: VaultTheme.dangerText,
                  ),
                  onPressed: onDismiss,
                )
              else
                const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated encode/decode success vault card with 2x2 balanced action grid.
class VaultResultCard extends StatelessWidget {
  final EncodeResult? encodeResult;
  final DecodeResult? decodeResult;
  final VoidCallback? onSave;
  final VoidCallback? onShare;
  final VoidCallback? onEmail;
  final VoidCallback? onVerify;
  final VoidCallback? onCopy;

  const VaultResultCard({
    super.key,
    this.encodeResult,
    this.decodeResult,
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
      return Semantics(
        liveRegion: true,
        child: Card(
          color: VaultTheme.matrixGreen.withOpacity(0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VaultTheme.radiusCard),
            side: BorderSide(color: VaultTheme.matrixGreen.withOpacity(0.65)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(VaultTheme.padCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VaultCardHeader(
                  icon: Icons.verified_user_rounded,
                  iconColor: VaultTheme.matrixGreen,
                  title: 'Stego File Ready',
                  trailing: VaultMetaPill(
                    label: '${r.elapsedMs} ms',
                    color: VaultTheme.emeraldText,
                    icon: Icons.bolt_rounded,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    VaultMetaPill(
                      label: r.outputName,
                      color: VaultTheme.cyberCyan,
                      icon: Icons.insert_drive_file_outlined,
                    ),
                    VaultMetaPill(
                      label: '${r.payloadBytes} B embedded',
                      color: VaultTheme.emeraldText,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tap Save As to keep this _stego file, or Verify Output to decode and confirm integrity right now.',
                  style: TextStyle(
                    fontSize: 12,
                    color: VaultTheme.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onSave,
                        style: FilledButton.styleFrom(
                          backgroundColor: VaultTheme.matrixGreen,
                          foregroundColor: VaultTheme.onEmerald,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(Icons.save_alt_rounded, size: 17),
                        label: const Text(
                          'Save As',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onShare,
                        style: FilledButton.styleFrom(
                          backgroundColor: VaultTheme.cyberCyan,
                          foregroundColor: VaultTheme.onCyan,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(Icons.share_rounded, size: 17),
                        label: const Text(
                          'Share File',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onVerify,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: VaultTheme.violetText,
                          backgroundColor: VaultTheme.purpleAccent.withOpacity(0.10),
                          side: BorderSide(color: VaultTheme.violetText.withOpacity(0.55)),
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(Icons.lock_open_rounded, size: 17),
                        label: const Text(
                          'Verify Output',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onEmail,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: VaultTheme.textMain,
                          backgroundColor: VaultTheme.surfaceElevated,
                          side: const BorderSide(color: VaultTheme.cardBorder),
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(Icons.mail_lock_rounded, size: 17),
                        label: const Text(
                          'Send SMTP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (decodeResult != null) {
      final d = decodeResult!;
      return Semantics(
        liveRegion: true,
        child: Card(
          color: VaultTheme.cyberCyan.withOpacity(0.07),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VaultTheme.radiusCard),
            side: BorderSide(color: VaultTheme.cyberCyan.withOpacity(0.55)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(VaultTheme.padCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VaultCardHeader(
                  icon: Icons.verified_rounded,
                  iconColor: VaultTheme.matrixGreen,
                  title: 'AES-GCM Tag Verified',
                  trailing: VaultMetaPill(
                    label: '${d.elapsedMs} ms',
                    color: VaultTheme.emeraldText,
                    icon: Icons.bolt_rounded,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: VaultTheme.bgDark,
                    borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
                    border: Border.all(color: VaultTheme.borderSubtle),
                  ),
                  child: SelectableText(
                    d.message,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: VaultTheme.textMain,
                      height: 1.48,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    onCopy?.call();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: VaultTheme.cyberCyan,
                    backgroundColor: VaultTheme.surfaceElevated,
                    side: const BorderSide(color: VaultTheme.activeCyanBorder),
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: const Text('Copy Decrypted Message'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Output card for generated X.509 public / PKCS#8 private PEM keys with snippet preview.
class KeyPemOutputCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badgeLabel;
  final Color accent;
  final Color accentText;
  final Color onAccent;
  final String pemPath;
  final String pemText;
  final VoidCallback onSave;
  final VoidCallback onShare;
  final VoidCallback onCopy;

  const KeyPemOutputCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.accent,
    required this.accentText,
    required this.onAccent,
    required this.pemPath,
    required this.pemText,
    required this.onSave,
    required this.onShare,
    required this.onCopy,
  });

  String _pemSnippet() {
    final lines = pemText
        .trim()
        .split(RegExp(r'\r?\n'))
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.length <= 3) return lines.join('\n');
    return '${lines.first}\n${lines[1].length > 36 ? '${lines[1].substring(0, 36)}…' : lines[1]}\n…\n${lines.last}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VaultTheme.radiusCard),
        side: BorderSide(color: accent.withOpacity(0.60)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(VaultTheme.padCard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: accentText,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                VaultMetaPill(label: badgeLabel, color: accentText),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: VaultTheme.textMuted),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: VaultTheme.bgDark,
                borderRadius: BorderRadius.circular(VaultTheme.radiusInset),
                border: Border.all(color: VaultTheme.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Text(
                        'PEM PREVIEW',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: VaultTheme.textMuted,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${pemText.length} B',
                        style: VaultTheme.mono(size: 10, color: accentText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _pemSnippet(),
                    style: VaultTheme.mono(
                      size: 10.5,
                      color: VaultTheme.textMain,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onSave,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: onAccent,
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: const Icon(Icons.save_alt_rounded, size: 17),
              label: const Text('Save PEM'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onShare,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VaultTheme.textMain,
                      backgroundColor: VaultTheme.surfaceElevated,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 16),
                    label: const Text('Share'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      onCopy();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VaultTheme.cyberCyan,
                      backgroundColor: VaultTheme.surfaceElevated,
                      side: const BorderSide(color: VaultTheme.activeCyanBorder),
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
