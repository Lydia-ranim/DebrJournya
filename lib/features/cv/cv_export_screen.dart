import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/loading_dots.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/state_view.dart';
import '../../core/widgets/top_bar.dart';
import 'cv_pdf.dart';
import 'cv_widgets.dart';
import 'data/cv_pdf_maker.dart';
import 'data/cv_providers.dart';
import 'data/cv_store.dart';
import 'data/file_sharer.dart';
import 'domain/cv.dart';

/// E4 « Ton CV est prêt »: the PDF made on the phone, « Partager » (the
/// share sheet: WhatsApp, e-mail, Files…) and « CV par défaut » (attached to
/// new applications, F6).
class CvExportScreen extends ConsumerStatefulWidget {
  const CvExportScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<CvExportScreen> createState() => _CvExportScreenState();
}

class _CvExportScreenState extends ConsumerState<CvExportScreen>
    with PageNotices<CvExportScreen> {
  CvContent? _cv;
  CvPdf? _pdf;
  var _failed = false;
  var _sharing = false;
  var _started = false;

  static const _thumb = 142.0;
  static const _check = 44.0;
  static const _checkRing = 5.0;
  static const _checkIcon = 22.0;
  static const _topGap = 16.0;
  static const _thumbToTitle = 26.0;
  static const _titleToInfo = 8.0;
  static const _infoToButton = 24.0;
  static const _buttonToCard = 18.0;
  static const _cardPadding = EdgeInsetsDirectional.fromSTEB(15, 13, 12, 13);
  static const _cardToNote = 22.0;
  static const _noteIcon = 17.0;
  static const _noteGap = 12.0;

  Future<void> _make(CvContent cv) async {
    setState(() {
      _cv = cv;
      _pdf = null;
      _failed = false;
    });
    try {
      final pdf = await ref.read(cvPdfMakerProvider)(cv);
      if (mounted) setState(() => _pdf = pdf);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _share(CvContent cv, CvPdf pdf) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await ref.read(fileSharerProvider).sharePdf(pdf.bytes, cv.fileName);
    } catch (_) {
      if (mounted) showMessage(AppLocalizations.of(context).cvFailed);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final source = ref.watch(cvSourceProvider).value;
    final profile = source?.profile;

    CvContent? cv;
    if (profile != null) {
      cv = ownCv(ref, profile, source!.apps, cvLanguage(ref, context));
      // The PDF is made once, from the CV as E3 left it.
      if (!_started) {
        _started = true;
        final first = cv;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _make(first);
        });
      }
    }
    final made = _cv;
    final pdf = _pdf;

    final List<Widget> children;
    if (made == null) {
      children = [const SizedBox(height: Space.xxxl), const LoadingDots()];
    } else {
      children = [
        Center(
          child: SizedBox(
            width: _thumb + _check / 2,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CvThumbnail(cv: made, width: _thumb),
                if (pdf != null)
                  PositionedDirectional(
                    end: 0,
                    bottom: -_check / 3,
                    child: Container(
                      width: _check + 2 * _checkRing,
                      height: _check + 2 * _checkRing,
                      decoration: BoxDecoration(
                        color: c.background,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: _check,
                        height: _check,
                        decoration: BoxDecoration(
                          color: c.brandAccent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.check,
                          size: _checkIcon,
                          color: c.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: _thumbToTitle),
        if (_failed) ...[
          Text(l.cvFailed, style: type.stateText, textAlign: TextAlign.center),
          const SizedBox(height: _infoToButton),
          AppButton(
            key: const ValueKey('cv-retry'),
            label: l.cvRetry,
            onPressed: () => _make(made),
          ),
        ] else if (pdf == null) ...[
          const LoadingDots(),
          const SizedBox(height: Space.md),
          Text(l.cvMaking, style: type.meta, textAlign: TextAlign.center),
        ] else ...[
          Text(
            l.cvReady,
            style: type.successTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: _titleToInfo),
          Text(
            l.cvFileInfo(
              made.fileName,
              pdf.pages,
              (pdf.bytes.length / 1024).ceil(),
            ),
            style: type.formLead,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: _infoToButton),
          AppButton(
            key: const ValueKey('cv-share'),
            label: l.cvShare,
            icon: LucideIcons.share2,
            loading: _sharing,
            onPressed: () => _share(made, pdf),
          ),
          const SizedBox(height: Space.sm),
          Text(l.cvShareText, style: type.meta, textAlign: TextAlign.center),
        ],
        const SizedBox(height: _buttonToCard),
        AppCard(
          padding: _cardPadding,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.cvDefault, style: type.optionTitle),
                    Text(l.cvDefaultText, style: type.optionText),
                  ],
                ),
              ),
              const SizedBox(width: Space.md),
              Switch(
                key: const ValueKey('cv-default'),
                value: ref.watch(cvAttachProvider),
                onChanged: (on) => ref.read(cvAttachProvider.notifier).set(on),
                thumbColor: WidgetStatePropertyAll(c.paper),
                trackColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected)
                      ? c.brandAccent
                      : c.dotInactive,
                ),
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: _cardToNote),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.lock, size: _noteIcon, color: c.textSecondary),
            const SizedBox(width: _noteGap),
            Expanded(child: Text(l.cvOnPhone, style: type.meta)),
          ],
        ),
      ];
    }

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TopBar(onBack: widget.onBack),
                Expanded(
                  child: profile == null && source != null
                      ? Center(
                          child: StateView(
                            badge: const StateTile(icon: LucideIcons.fileText),
                            title: l.cvTitle,
                            text: l.cvNeedsProfile,
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            Space.page,
                            _topGap,
                            Space.page,
                            Space.xxl,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children,
                          ),
                        ),
                ),
              ],
            ),
            PageNoticeSlot(notice: notice),
          ],
        ),
      ),
    );
  }
}
