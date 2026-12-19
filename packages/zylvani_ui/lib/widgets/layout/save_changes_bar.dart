import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../buttons/buttons.dart';

/// Sticky bar for a dirty settings form.
class SaveChangesBar extends StatelessWidget {
  const SaveChangesBar({
    super.key,
    required this.visible,
    required this.onSave,
    required this.onDiscard,
    this.message = 'You have unsaved changes',
  });

  final bool visible;
  final VoidCallback? onSave;
  final VoidCallback? onDiscard;
  final String message;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    return Material(
      color: colors.bgRaised,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s4,
          vertical: spacing.s3,
        ),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(message, style: context.zylvaniTypography.body),
            ),
            AppButton(
              label: 'Discard',
              variant: AppButtonVariant.ghost,
              onPressed: onDiscard,
            ),
            SizedBox(width: spacing.s2),
            AppButton(label: 'Save changes', onPressed: onSave),
          ],
        ),
      ),
    );
  }
}

/// Destructive settings block that asks for the project slug before continuing.
class DangerZone extends StatelessWidget {
  const DangerZone({
    super.key,
    required this.slug,
    required this.onConfirm,
    this.title = 'Danger zone',
    this.description = 'Type the project slug to confirm.',
  });

  final String slug;
  final VoidCallback? onConfirm;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return _DangerZoneBody(
      slug: slug,
      title: title,
      description: description,
      onConfirm: onConfirm,
    );
  }
}

class _DangerZoneBody extends StatefulWidget {
  const _DangerZoneBody({
    required this.slug,
    required this.title,
    required this.description,
    required this.onConfirm,
  });

  final String slug;
  final String title;
  final String description;
  final VoidCallback? onConfirm;

  @override
  State<_DangerZoneBody> createState() => _DangerZoneBodyState();
}

class _DangerZoneBodyState extends State<_DangerZoneBody> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final matches = _controller.text.trim() == widget.slug;
    return Container(
      padding: EdgeInsets.all(spacing.s4),
      decoration: BoxDecoration(
        borderRadius: context.zylvaniRadii.mdAll,
        border: Border.all(color: colors.danger),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: context.zylvaniTypography.title),
          SizedBox(height: spacing.s2),
          Text(widget.description, style: context.zylvaniTypography.body),
          SizedBox(height: spacing.s3),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(labelText: 'Project slug'),
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: spacing.s3),
          AppButton(
            label: 'Delete project',
            variant: AppButtonVariant.danger,
            onPressed: matches ? widget.onConfirm : null,
          ),
        ],
      ),
    );
  }
}
