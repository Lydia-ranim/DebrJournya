import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/backend/errors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/matching/week_grid.dart';
import '../../../core/text/contact_guard.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/icon_tile.dart';
import '../../../core/widgets/initials_tile.dart';
import '../../../core/widgets/labels.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/loading_dots.dart';
import '../../../core/widgets/option_card.dart';
import '../../../core/widgets/page_notice.dart';
import '../../../core/widgets/text_area.dart';
import '../../../core/widgets/top_bar.dart';
import '../../cv/data/cv_file_repository.dart';
import '../../posts/data/suggestion_repository.dart';
import '../../cv/data/cv_providers.dart';
import '../../cv/data/cv_store.dart';
import '../../posts/data/post_repository.dart';
import '../../posts/domain/post.dart';
import '../../student/domain/student_profile.dart';
import '../../student/student_draft.dart';
import '../data/application_repository.dart';
import '../widgets/application_widgets.dart';

/// B9 « Confirmer ta candidature »: the post, what is sent (the profile and
/// the free slots that fit), an optional short message, then send.
///
/// No phone number or link in the message: contacts are revealed only once
/// the employer accepts (CLAUDE.md §3).
class ApplyScreen extends ConsumerStatefulWidget {
  const ApplyScreen({
    super.key,
    required this.postId,
    this.initial,
    required this.onBack,
    required this.onSent,
  });

  final String postId;
  final Post? initial;
  final VoidCallback onBack;
  final ValueChanged<Post> onSent;

  @override
  ConsumerState<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends ConsumerState<ApplyScreen>
    with PageNotices<ApplyScreen> {
  final _message = TextEditingController();
  String? _messageError;
  final _messageKey = GlobalKey();

  /// F6: the student's choice on this application; null = « CV par défaut »
  /// (the drawn CV, or none).
  _CvChoice? _cv;
  var _sending = false;

  static const maxMessage = 300;
  static const _topGap = 8.0;
  static const _cardToLabel = 19.5;
  static const _labelGap = 10.5;
  static const _sectionGap = 22.5;
  static const _optionGap = 10.0;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  /// The choice shown: the tapped one, else « CV par défaut ». The uploaded
  /// file is offered only while there is one.
  _CvChoice _choiceOf(bool attachByDefault, bool hasFile) {
    final c = _cv ?? (attachByDefault ? _CvChoice.drawn : _CvChoice.none);
    return c == _CvChoice.file && !hasFile ? _CvChoice.none : c;
  }

  /// Shows [error] under the message and scrolls it into view: it sits at
  /// the bottom of the page, else half hidden behind « Confirmer et envoyer ».
  void _refuseMessage(String error) {
    setState(() => _messageError = error);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _messageKey.currentContext;
      if (target == null || !target.mounted) return;
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 250),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  Future<void> _send(Post post) async {
    final l = AppLocalizations.of(context);
    final text = _message.text.trim();
    if (ContactGuard.hasContact(text)) {
      _refuseMessage(l.b9MessageContact);
      return;
    }
    setState(() {
      _sending = true;
      _messageError = null;
    });
    String? refusal;
    try {
      final choice = _choiceOf(
        ref.read(cvAttachProvider),
        ref.read(cvFileNameProvider).value != null,
      );
      await ref
          .read(applicationRepositoryProvider)
          .apply(
            post.id,
            text,
            cvLanguage: choice == _CvChoice.drawn
                ? cvLanguage(ref, context, listen: false)
                : null,
            cvFile: choice == _CvChoice.file,
          );
      ref
        ..invalidate(feedProvider)
        ..invalidate(postDetailsProvider)
        ..invalidate(myApplicationsProvider)
        ..invalidate(myInvitationsProvider);
      if (mounted) widget.onSent(post);
    } on ContactInfoException {
      if (mounted) _refuseMessage(l.b9MessageContact);
    } on AlreadyAppliedException {
      refusal = l.b9Already;
    } on PostNotOpenException {
      refusal = l.b9NotOpen;
    } on PostInPastException {
      refusal = l.b9NotOpen;
    } on PostFullException {
      refusal = l.b9Full;
    } on ProfileIncompleteException {
      refusal = l.b9Incomplete;
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
    if (refusal != null && mounted) {
      showMessage(refusal, icon: LucideIcons.triangleAlert);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final details = ref.watch(postDetailsProvider(widget.postId));
    final post = details.hasValue ? details.value : widget.initial;
    final header = TopBar(title: l.b9Title, onBack: widget.onBack);

    if (post == null) {
      final Widget body;
      if (details.hasValue) {
        body = Text(
          l.b7NotFound,
          style: context.type.stateText,
          textAlign: TextAlign.center,
        );
      } else if (details.hasError) {
        body = LoadFailure(
          error: details.error!,
          onRetry: () => ref.invalidate(postDetailsProvider(widget.postId)),
        );
      } else {
        body = const LoadingDots();
      }
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              header,
              Expanded(child: Center(child: body)),
            ],
          ),
        ),
      );
    }

    final profile = ref.watch(myStudentProfileProvider).value;
    final fileName = ref.watch(cvFileNameProvider).value;
    final choice = _choiceOf(ref.watch(cvAttachProvider), fileName != null);
    return FormPage(
      topGap: _topGap,
      notice: notice,
      header: header,
      bottom: BottomActionBar(
        child: AppButton(
          label: l.b9Send,
          icon: LucideIcons.sendDir,
          loading: _sending,
          onPressed: _sending ? null : () => _send(post),
        ),
      ),
      children: [
        _PostSummary(post: post),
        const SizedBox(height: _cardToLabel),
        SectionLabel(l.b9WhatIsSent),
        const SizedBox(height: _labelGap),
        _WhatIsSent(profile: profile, cells: post.matchingCells),
        const SizedBox(height: _sectionGap),
        SectionLabel(l.cvAttached),
        const SizedBox(height: _labelGap),
        OptionCard(
          key: const ValueKey('b9-cv'),
          icon: LucideIcons.fileText,
          title: cvLanguage(ref, context) == 'ar' ? l.cvNameAr : l.cvNameFr,
          description: ref.watch(cvAttachProvider)
              ? l.b9CvText
              : l.b9CvTextPlain,
          selected: choice == _CvChoice.drawn,
          onTap: () => setState(() => _cv = _CvChoice.drawn),
        ),
        if (fileName != null) ...[
          const SizedBox(height: _optionGap),
          OptionCard(
            key: const ValueKey('b9-cv-file'),
            icon: LucideIcons.fileUp,
            title: l.b9CvFileTitle,
            description: l.b9CvFileText(fileName),
            selected: choice == _CvChoice.file,
            onTap: () => setState(() => _cv = _CvChoice.file),
          ),
        ],
        const SizedBox(height: _optionGap),
        OptionCard(
          key: const ValueKey('b9-no-cv'),
          icon: LucideIcons.fileX,
          title: l.b9CvNone,
          description: l.b9CvNoneText,
          selected: choice == _CvChoice.none,
          onTap: () => setState(() => _cv = _CvChoice.none),
        ),
        const SizedBox(height: _sectionGap),
        TextArea(
          key: _messageKey,
          label: l.b9Message,
          controller: _message,
          maxLength: maxMessage,
          hint: l.b9MessageHint,
          error: _messageError,
          showCount: false,
          onChanged: (_) {
            if (_messageError != null) setState(() => _messageError = null);
          },
        ),
      ],
    );
  }
}

/// The post in one line: initials, title, business · when.
class _PostSummary extends StatelessWidget {
  const _PostSummary({required this.post});

  final Post post;

  static const _padding = EdgeInsetsDirectional.fromSTEB(14, 15, 14, 15);
  static const _tile = 44.0;
  static const _gap = 12.0;
  static const _lineGap = 1.5;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final line =
        '${isolate(post.employerName)} · ${Fmt.schedule(l, post.schedule)}';
    return AppCard(
      radius: Radii.box,
      padding: _padding,
      child: Row(
        children: [
          InitialsTile(
            name: post.employerName,
            color: c.greenSoft,
            border: c.line,
            size: _tile,
            style: type.optionTitle,
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post.title,
                  style: type.optionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: textDirectionOf(post.title),
                  textAlign: startAlign(context),
                ),
                const SizedBox(height: _lineGap),
                Text(
                  line,
                  style: type.optionText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « Ton profil » and « Dispos correspondantes ».
class _WhatIsSent extends StatelessWidget {
  const _WhatIsSent({required this.profile, required this.cells});

  final StudentProfile? profile;
  final int cells;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 14, 16, 12);
  static const _tile = 40.0;
  static const _gap = 12.0;
  static const _aboveDivider = 14.5;
  static const _belowDivider = 13.0;
  static const _titleToChips = 6.5;

  /// The calendar disc sits a little lower than the title's line.
  static const _discDrop = 1.0;
  static const _chipGap = 6.5;
  static const _chipHeight = 26.0;
  static const _checkSize = 20.0;
  static const _iconSize = 19.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final lang = Localizations.localeOf(context).languageCode;
    final p = profile;
    final summary = p == null
        ? ''
        : [
            isolate(shortName(p.fullName)),
            studiesOf(l, p.field, p.year, lang),
            l.appSkillsCount(p.skills.length),
          ].where((s) => s.isNotEmpty).join(' · ');
    final chips = <String>[
      for (final day in Fmt.weekOrder)
        for (final slot in DaySlot.values)
          if (cells & (1 << WeekGrid.cell(day, slot)) != 0)
            l.fmtDaySlot(Fmt.dayShort(l, day), l.fmtSlotInline(slot.name)),
    ];
    return AppCard(
      radius: Radii.box,
      padding: _padding,
      child: Column(
        children: [
          Row(
            children: [
              InitialsTile(
                name: p?.fullName ?? '',
                color: c.blueTile,
                size: _tile,
                circle: true,
                style: type.optionTitle,
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.b9Profile, style: type.optionTitle),
                    if (summary.isNotEmpty)
                      Text(summary, style: type.optionText),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              Icon(LucideIcons.check, size: _checkSize, color: c.brandAccent),
            ],
          ),
          const SizedBox(height: _aboveDivider),
          Divider(height: 1, thickness: 1, color: c.line),
          const SizedBox(height: _belowDivider),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: _discDrop),
                child: IconTile(
                  color: c.greenSoft,
                  size: _tile,
                  circle: true,
                  child: Icon(
                    LucideIcons.calendar,
                    size: _iconSize,
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.b9Slots, style: type.optionTitle),
                    const SizedBox(height: _titleToChips),
                    if (chips.isEmpty)
                      Text(l.b9NoSlots, style: type.optionText)
                    else
                      Wrap(
                        spacing: _chipGap,
                        runSpacing: _chipGap,
                        children: [
                          for (final chip in chips)
                            Pill(
                              chip,
                              height: _chipHeight,
                              icon: LucideIcons.check,
                              textStyle: type.chipSmall,
                              background: c.greenSoft,
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// F6: which CV goes with the application.
enum _CvChoice { drawn, file, none }
