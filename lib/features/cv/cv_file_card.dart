import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/backend/errors.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/text/direction.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/icon_tile.dart';
import 'data/cv_file_repository.dart';

/// E1 « CV importé »: the second option next to the CV the app builds. The
/// student uploads their own PDF (5 MB max), replaces or removes it; B9 then
/// offers to join it instead. A line warns that the employer sees the file
/// as it is, contact details included.
class CvFileCard extends ConsumerStatefulWidget {
  const CvFileCard({
    super.key,
    required this.onMessage,
    required this.onFailure,
  });

  /// A short confirmation (uploaded, removed) or a file problem.
  final void Function(String message, IconData icon) onMessage;

  /// Any other failure (offline, server).
  final ValueChanged<Object> onFailure;

  @override
  ConsumerState<CvFileCard> createState() => _CvFileCardState();
}

class _CvFileCardState extends ConsumerState<CvFileCard> {
  var _busy = false;

  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16);
  static const _tile = 44.0;
  static const _icon = 20.0;
  static const _gap = 12.0;
  static const _textToButtons = 14.0;
  static const _button = 44.0;

  Future<void> _upload() async {
    final l = AppLocalizations.of(context);
    final picked = await ref.read(pdfPickerProvider).pick();
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(cvFileRepositoryProvider)
          .upload(picked.name, picked.bytes);
      ref.invalidate(cvFileNameProvider);
      widget.onMessage(l.cvFileUploaded, LucideIcons.circleCheck);
    } on CvFileTooBigException {
      widget.onMessage(l.cvFileTooBig, LucideIcons.triangleAlert);
    } on CvFileNotPdfException {
      widget.onMessage(l.cvFileNotPdf, LucideIcons.triangleAlert);
    } catch (e) {
      widget.onFailure(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(cvFileRepositoryProvider).remove();
      ref.invalidate(cvFileNameProvider);
      widget.onMessage(l.cvFileRemoved, LucideIcons.trash2);
    } catch (e) {
      widget.onFailure(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final name = ref.watch(cvFileNameProvider).value;
    final has = name != null;

    return AppCard(
      key: const ValueKey('cv-file'),
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(
                color: has ? c.greenTile : c.blueTile,
                size: _tile,
                radius: Radii.rowTile,
                child: Icon(
                  has ? LucideIcons.fileCheck : LucideIcons.fileUp,
                  size: _icon,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      has ? name : l.cvFileEmptyTitle,
                      style: type.optionTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: has ? textDirectionOf(name) : null,
                    ),
                    Text(
                      has ? l.cvFileReady : l.cvFileEmptyText,
                      style: type.optionText,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: _textToButtons),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  key: const ValueKey('cv-file-upload'),
                  label: has ? l.cvFileReplace : l.cvFileImport,
                  icon: LucideIcons.upload,
                  variant: has
                      ? AppButtonVariant.outline
                      : AppButtonVariant.primary,
                  height: _button,
                  textStyle: type.buttonSmall,
                  loading: _busy && !has,
                  onPressed: _busy ? null : _upload,
                ),
              ),
              if (has) ...[
                const SizedBox(width: Space.md),
                Expanded(
                  child: AppButton(
                    key: const ValueKey('cv-file-remove'),
                    label: l.cvFileRemove,
                    icon: LucideIcons.trash2,
                    variant: AppButtonVariant.dangerOutline,
                    height: _button,
                    textStyle: type.buttonSmall,
                    loading: _busy,
                    onPressed: _busy ? null : _remove,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(
            l.cvFileWarning,
            style: type.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
