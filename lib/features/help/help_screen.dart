import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/notice_box.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/select_field.dart';
import '../../core/widgets/text_area.dart';
import '../../core/widgets/top_bar.dart';
import '../auth/data/auth_repository.dart';
import 'data/support_repository.dart';
import 'logic/contact_cubit.dart';

enum HelpTab { help, privacy, terms }

/// D5 « Aide · Confidentialité · CGU »: the FAQ and « Nous écrire » (signed
/// in only), the privacy policy, the terms of use. Opened from D2 and, before
/// any account exists, from the sign-up consent line.
class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key, required this.initial, required this.onBack});

  final HelpTab initial;
  final VoidCallback onBack;

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen>
    with PageNotices<HelpScreen> {
  late var _tab = widget.initial;
  final _scroll = ScrollController();
  final _message = TextEditingController();
  late final ContactCubit _cubit;

  static const _tabsGap = 22.0;
  static const _sectionGap = 28.0;
  static const _labelGap = 6.0;
  static const _fieldGap = 18.0;

  @override
  void initState() {
    super.initState();
    _cubit = ContactCubit(ref.read(supportRepositoryProvider));
  }

  @override
  void dispose() {
    _cubit.close();
    _scroll.dispose();
    _message.dispose();
    super.dispose();
  }

  void _select(HelpTab tab) {
    setState(() => _tab = tab);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  var _sentSeen = 0;
  var _offlineSeen = 0;

  void _changed(BuildContext context, ContactState state) {
    final l = AppLocalizations.of(context);
    if (state.busy) FocusScope.of(context).unfocus();
    if (state.offline != _offlineSeen) {
      _offlineSeen = state.offline;
      showNotice(PageNotice.offline(l));
    }
    if (state.sent != _sentSeen) {
      _sentSeen = state.sent;
      _message.clear();
      showMessage(l.d5Sent, icon: LucideIcons.circleCheck);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = switch (_tab) {
      HelpTab.help => l.d5Help,
      HelpTab.privacy => l.d5Privacy,
      HelpTab.terms => l.d5TermsTitle,
    };
    return FormPage(
      controller: _scroll,
      notice: notice,
      topGap: Space.sm,
      header: TopBar(title: title, onBack: widget.onBack),
      children: [
        SegmentedControl<HelpTab>(
          segments: [
            Segment(HelpTab.help, l.d5Help),
            Segment(HelpTab.privacy, l.d5Privacy),
            Segment(HelpTab.terms, l.d5Terms),
          ],
          value: _tab,
          onChanged: _select,
        ),
        const SizedBox(height: _tabsGap),
        ...switch (_tab) {
          HelpTab.help => _help(context),
          HelpTab.privacy => _document(context, [
            (l.d5PrivacyCollectT, l.d5PrivacyCollectB),
            (l.d5PrivacySeeT, l.d5PrivacySeeB),
            (l.d5PrivacyCvT, l.d5PrivacyCvB),
            (l.d5PrivacyWhereT, l.d5PrivacyWhereB),
            (l.d5PrivacyNoAdsT, l.d5PrivacyNoAdsB),
            (l.d5PrivacyRightsT, l.d5PrivacyRightsB),
          ]),
          HelpTab.terms => _document(context, [
            (l.d5TermsServiceT, l.d5TermsServiceB),
            (l.d5TermsAccountT, l.d5TermsAccountB),
            (l.d5TermsPostsT, l.d5TermsPostsB),
            (l.d5TermsRespectT, l.d5TermsRespectB),
            (l.d5TermsShiftsT, l.d5TermsShiftsB),
            (l.d5TermsLawT, l.d5TermsLawB),
          ]),
        },
      ],
    );
  }

  List<Widget> _help(BuildContext context) {
    final l = AppLocalizations.of(context);
    final signedIn = ref.watch(authRepositoryProvider).currentUser != null;
    return [
      SectionLabel(l.d5Faq),
      const SizedBox(height: Space.sm),
      for (final (i, (q, a)) in [
        (l.d5FaqFreeQ, l.d5FaqFreeA),
        (l.d5FaqContactQ, l.d5FaqContactA),
        (l.d5FaqCvQ, l.d5FaqCvA),
        (l.d5FaqDeleteQ, l.d5FaqDeleteA),
        (l.d5FaqMatchQ, l.d5FaqMatchA),
        (l.d5FaqPostsQ, l.d5FaqPostsA),
      ].indexed)
        FaqItem(question: q, answer: a, initiallyOpen: i == 0),
      const SizedBox(height: _sectionGap),
      SectionLabel(l.d5Write),
      const SizedBox(height: Space.md),
      if (signedIn)
        BlocConsumer<ContactCubit, ContactState>(
          bloc: _cubit,
          listenWhen: (a, b) =>
              a.busy != b.busy || a.sent != b.sent || a.offline != b.offline,
          listener: _changed,
          builder: _form,
        )
      else
        Text(l.d5SignInToWrite, style: context.type.formLead),
    ];
  }

  Widget _form(BuildContext context, ContactState state) {
    final l = AppLocalizations.of(context);
    String label(SupportSubject s) => switch (s) {
      SupportSubject.application => l.d5SubjectApplication,
      SupportSubject.post => l.d5SubjectPost,
      SupportSubject.account => l.d5SubjectAccount,
      SupportSubject.bug => l.d5SubjectBug,
      SupportSubject.other => l.d5SubjectOther,
    };
    final problem = switch (state.problem) {
      ContactProblem.tooMany => l.d5TooMany,
      ContactProblem.unexpected => l.commonUnexpectedError,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SelectField(
          label: l.d5Subject,
          value: label(state.subject),
          onTap: () async {
            final picked = await showPickerSheet<SupportSubject>(
              context,
              title: l.d5Subject,
              selected: state.subject,
              options: (_) => [
                for (final s in SupportSubject.values)
                  PickerOption(s, label(s)),
              ],
            );
            if (picked != null) _cubit.pick(picked);
          },
        ),
        const SizedBox(height: _fieldGap),
        TextArea(
          label: l.d5Message,
          hint: l.d5MessageHint,
          controller: _message,
          maxLength: ContactCubit.maxLength,
          minLines: 4,
          showCount: false,
          error: state.problem == ContactProblem.tooShort
              ? l.d5MessageTooShort
              : null,
          onChanged: (_) => _cubit.edited(),
        ),
        if (problem != null) ...[
          const SizedBox(height: Space.md),
          NoticeBox(message: problem),
        ],
        const SizedBox(height: Space.xl),
        AppButton(
          label: l.d5Send,
          icon: LucideIcons.send,
          loading: state.busy,
          onPressed: () => _cubit.send(_message.text),
        ),
      ],
    );
  }

  List<Widget> _document(
    BuildContext context,
    List<(String, String)> sections,
  ) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    return [
      Text(l.d5Updated, style: type.meta),
      for (final (title, body) in sections) ...[
        const SizedBox(height: _fieldGap),
        Semantics(header: true, child: Text(title, style: type.optionTitle)),
        const SizedBox(height: _labelGap),
        Text(body, style: type.formLead),
      ],
    ];
  }
}

/// One question of the D5 FAQ: tap to show or hide the answer.
class FaqItem extends StatefulWidget {
  const FaqItem({
    super.key,
    required this.question,
    required this.answer,
    this.initiallyOpen = false,
  });

  final String question;
  final String answer;
  final bool initiallyOpen;

  @override
  State<FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<FaqItem> {
  late var _open = widget.initiallyOpen;

  static const _padding = EdgeInsetsDirectional.symmetric(vertical: 16);
  static const _answerGap = 8.0;
  static const _iconGap = 12.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(bottom: BorderSide(color: c.line)),
      ),
      child: Semantics(
        button: true,
        expanded: _open,
        child: InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: _padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(widget.question, style: type.optionTitle),
                    ),
                    const SizedBox(width: _iconGap),
                    Icon(
                      _open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                      size: Sizes.iconSmall,
                      color: c.textPrimary,
                    ),
                  ],
                ),
                if (_open) ...[
                  const SizedBox(height: _answerGap),
                  Text(widget.answer, style: type.formLead),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
