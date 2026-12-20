import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Represents an uploaded or in-progress file rendered beneath [AppFileDropzone].
@immutable
class AppUploadedFile {
  const AppUploadedFile({
    required this.id,
    required this.name,
    required this.sizeLabel,
    this.progress,
    this.error,
  });

  final String id;
  final String name;
  final String sizeLabel;

  /// Optional upload progress in `0.0..1.0`. When null or `>= 1.0`, shows
  /// completed state.
  final double? progress;
  final String? error;
}

/// Tactile Warm Obsidian file upload dropzone with custom-painted dashed
/// hairline border, smooth 180ms hover highlight, interactive picker trigger,
/// and uploaded file pill rows with progress bars and remove controls.
class AppFileDropzone extends StatefulWidget {
  const AppFileDropzone({
    super.key,
    required this.onPickFiles,
    this.files = const <AppUploadedFile>[],
    this.onRemoveFile,
    this.title = 'Drop files here or click to browse',
    this.subtitle = 'PNG, PDF, JSON or ZIP up to 25 MB',
    this.enabled = true,
    this.icon = Icons.cloud_upload_outlined,
    this.semanticsIdentifier,
  });

  final VoidCallback? onPickFiles;
  final List<AppUploadedFile> files;
  final ValueChanged<AppUploadedFile>? onRemoveFile;
  final String title;
  final String subtitle;
  final bool enabled;
  final IconData icon;
  final String? semanticsIdentifier;

  @override
  State<AppFileDropzone> createState() => _AppFileDropzoneState();
}

class _AppFileDropzoneState extends State<AppFileDropzone> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final active = widget.enabled && widget.onPickFiles != null;
    final fillColor = !active
        ? colors.surface.withValues(alpha: 0.6)
        : (_hovered ? colors.raised : colors.surface);
    final dashColor = !active
        ? colors.borderSubtle
        : (_hovered ? colors.accent : colors.borderStrong);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-file-dropzone',
      label: widget.title,
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZylvaniTestSemantics(
            identifier: widget.semanticsIdentifier != null
                ? '${widget.semanticsIdentifier}-trigger'
                : 'app-file-dropzone-trigger',
            label: widget.title,
            button: true,
            enabled: active,
            child: FocusableActionDetector(
              enabled: active,
              mouseCursor: active
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.forbidden,
              onShowHoverHighlight: (v) {
                if (_hovered != v) setState(() => _hovered = v);
              },
              onShowFocusHighlight: (v) {
                if (_focused != v) setState(() => _focused = v);
              },
              actions: {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    if (active) widget.onPickFiles?.call();
                    return null;
                  },
                ),
              },
              child: KeyboardFocusRing(
                radius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
                focused: _focused,
                child: GestureDetector(
                  onTap: active ? widget.onPickFiles : null,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      foregroundPainter: _DashedRRectPainter(
                        radius: ZylvaniPrimitiveRadius.card,
                        color: dashColor,
                        strokeWidth: 1.25,
                        dashLength: 6,
                        gapLength: 5,
                      ),
                      child: AnimatedContainer(
                        duration: duration,
                        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: fillColor,
                          borderRadius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.card,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: duration,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _hovered
                                    ? colors.accent.withValues(
                                        alpha: isDark ? 0.16 : 0.12,
                                      )
                                    : colors.raised,
                              ),
                              child: Icon(
                                widget.icon,
                                size: 20,
                                color: _hovered
                                    ? colors.accent
                                    : colors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              widget.title,
                              textAlign: TextAlign.center,
                              style: type.body.copyWith(
                                color: active ? colors.text : colors.textSubtle,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.subtitle,
                              textAlign: TextAlign.center,
                              style: type.caption.copyWith(
                                color: colors.textSubtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.files.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (var i = 0; i < widget.files.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _UploadedFileRow(
                file: widget.files[i],
                onRemove: widget.onRemoveFile != null
                    ? () => widget.onRemoveFile!(widget.files[i])
                    : null,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _UploadedFileRow extends StatelessWidget {
  const _UploadedFileRow({required this.file, this.onRemove});

  final AppUploadedFile file;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final hasError = file.error != null;
    final uploading =
        file.progress != null && file.progress! >= 0 && file.progress! < 1.0;

    return ZylvaniTestSemantics(
      identifier: 'uploaded-file-${file.id}',
      label: '${file.name}, ${file.sizeLabel}',
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.raised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasError
                ? colors.error.withValues(alpha: 0.45)
                : (isDark ? Colors.transparent : colors.borderSubtle),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  hasError
                      ? Icons.error_outline_rounded
                      : (uploading
                            ? Icons.upload_file_rounded
                            : Icons.insert_drive_file_outlined),
                  size: 18,
                  color: hasError ? colors.error : colors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.body.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: colors.text,
                        ),
                      ),
                      Text(
                        hasError
                            ? file.error!
                            : (uploading
                                  ? '${file.sizeLabel} · ${(file.progress! * 100).round()}%'
                                  : file.sizeLabel),
                        style: type.caption.copyWith(
                          color: hasError ? colors.error : colors.textSubtle,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (onRemove != null) ...[
                  const SizedBox(width: 8),
                  _DropzoneIconButton(
                    semanticsIdentifier: 'remove-file-${file.id}',
                    semanticLabel: 'Remove ${file.name}',
                    onTap: onRemove!,
                  ),
                ],
              ],
            ),
            if (uploading) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(
                  ZylvaniPrimitiveRadius.pill,
                ),
                child: LinearProgressIndicator(
                  value: file.progress!.clamp(0.0, 1.0),
                  minHeight: 4,
                  backgroundColor: colors.surface,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DropzoneIconButton extends StatefulWidget {
  const _DropzoneIconButton({
    required this.onTap,
    required this.semanticsIdentifier,
    required this.semanticLabel,
  });

  final VoidCallback onTap;
  final String semanticsIdentifier;
  final String semanticLabel;

  @override
  State<_DropzoneIconButton> createState() => _DropzoneIconButtonState();
}

class _DropzoneIconButtonState extends State<_DropzoneIconButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.semanticLabel,
      button: true,
      child: Focus(
        onFocusChange: (f) => setState(() => _focused = f),
        child: Actions(
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap();
                return null;
              },
            ),
          },
          child: KeyboardFocusRing(
            radius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
            focused: _focused,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap,
                child: AnimatedContainer(
                  duration: duration,
                  curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _hovered ? colors.hoverOverlay : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.pill,
                    ),
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: _hovered ? colors.text : colors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({
    required this.radius,
    required this.color,
    required this.strokeWidth,
    required this.dashLength,
    required this.gapLength,
  });

  final double radius;
  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth;
}
