import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/platform/launcher.dart';
import '../../core/text/direction.dart';
import '../../core/text/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/initials_tile.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/load_failure.dart';
import '../../core/widgets/loading_dots.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/state_view.dart';
import '../../core/widgets/top_bar.dart';
import '../posts/data/post_repository.dart';
import '../posts/domain/post.dart';
import '../posts/student/post_card.dart';
import 'data/application_repository.dart';
import 'domain/application.dart';

/// D3 « Contact révélé »: once an application is accepted, each side sees
/// the other's phone number, with WhatsApp and « Appeler ». The server only
/// returns it for an accepted application (CLAUDE.md §3).
///
/// [employerView]: the employer looking at the student (no verified badge,
/// no safety note).
class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({
    super.key,
    required this.applicationId,
    required this.postId,
    required this.employerView,
    required this.onBack,
  });

  final String applicationId;
  final String postId;
  final bool employerView;
  final VoidCallback onBack;

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen>
    with PageNotices<ContactScreen> {
  static const _topGap = 8.0;
  static const _badgeToTitle = 16.5;
  static const _titleToText = 12.0;
  static const _textToCard = 17.0;
  static const _cardGap = 18.0;
  static const _cardToNote = 19.0;

  Future<void> _open(Uri uri) async {
    final l = AppLocalizations.of(context);
    var opened = false;
    try {
      opened = await ref.read(urlOpenerProvider)(uri);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      showMessage(l.d3OpenFailed, icon: LucideIcons.triangleAlert);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final result = ref.watch(contactProvider(widget.applicationId));
    final post = ref.watch(postDetailsProvider(widget.postId)).value;
    final header = TopBar(onBack: widget.onBack);

    final contact = result.value;
    if (contact == null) {
      final Widget body;
      if (result.hasError) {
        body = LoadFailure(
          error: result.error!,
          onRetry: () => ref.invalidate(contactProvider(widget.applicationId)),
        );
      } else if (result.hasValue) {
        body = StateView(
          badge: const StateTile(
            icon: LucideIcons.lock,
            tone: StateTone.neutral,
          ),
          title: l.d3Phone,
          text: l.d3Hidden,
        );
      } else {
        body = const LoadingDots();
      }
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              header,
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Space.page),
                    child: body,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return FormPage(
      topGap: _topGap,
      header: header,
      notice: notice,
      children: [
        const Center(child: SuccessBadge(size: SuccessBadge.small)),
        const SizedBox(height: _badgeToTitle),
        Text(l.d3Title, style: type.contactTitle, textAlign: TextAlign.center),
        const SizedBox(height: _titleToText),
        Text(
          widget.employerView
              ? l.d3TextEmployer(contact.name)
              : l.d3TextStudent,
          style: type.successText,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: _textToCard),
        _ContactCard(
          contact: contact,
          employerView: widget.employerView,
          verified: !widget.employerView && (post?.employerVerified ?? false),
          onWhatsApp: () => _open(whatsAppUri(contact.phone)),
          onCall: () => _open(callUri(contact.phone)),
        ),
        if (post != null) ...[
          const SizedBox(height: _cardGap),
          _PostFacts(post: post),
        ],
        if (!widget.employerView) ...[
          const SizedBox(height: _cardToNote),
          const _SafetyNote(),
        ],
      ],
    );
  }
}

/// Who, the number, WhatsApp and « Appeler ».
class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.contact,
    required this.employerView,
    required this.verified,
    required this.onWhatsApp,
    required this.onCall,
  });

  final Contact contact;
  final bool employerView;
  final bool verified;
  final VoidCallback onWhatsApp;
  final VoidCallback onCall;

  static const _padding = EdgeInsets.all(19);
  static const _tile = 52.0;
  static const _tileGap = 12.5;
  static const _badge = 16.0;
  static const _badgeGap = 6.0;
  static const _rowToBox = 16.5;
  static const _boxPadding = EdgeInsetsDirectional.fromSTEB(12, 14.5, 12, 17);
  static const _labelToNumber = 5.0;
  static const _boxToButtons = 16.0;
  static const _buttonGap = 10.5;
  static const _buttonIcon = 16.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    return AppCard(
      radius: Radii.box,
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsTile(
                name: contact.name,
                color: employerView ? c.blueTile : c.greenSoft,
                border: employerView ? null : c.line,
                circle: employerView,
                size: _tile,
                style: type.optionTitle.copyWith(fontSize: 19),
              ),
              const SizedBox(width: _tileGap),
              Flexible(
                child: Text(
                  contact.name,
                  style: type.postTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: textDirectionOf(contact.name),
                  textAlign: startAlign(context),
                ),
              ),
              if (verified) ...[
                const SizedBox(width: _badgeGap),
                Icon(
                  LucideIcons.shieldCheck,
                  size: _badge,
                  color: c.brandAccent,
                  semanticLabel: l.postVerified,
                ),
              ],
            ],
          ),
          const SizedBox(height: _rowToBox),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.background,
              borderRadius: const BorderRadius.all(
                Radius.circular(Radii.field),
              ),
            ),
            child: Padding(
              padding: _boxPadding,
              child: Column(
                children: [
                  SectionLabel(l.d3Phone),
                  const SizedBox(height: _labelToNumber),
                  // A phone number reads left to right, also in Arabic.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      Fmt.phone(contact.phone),
                      style: type.contactPhone,
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: _boxToButtons),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: l.d3WhatsApp,
                  icon: LucideIcons.messageCircle,
                  iconSize: _buttonIcon,
                  onPressed: onWhatsApp,
                ),
              ),
              const SizedBox(width: _buttonGap),
              Expanded(
                child: AppButton(
                  label: l.d3Call,
                  icon: LucideIcons.phone,
                  iconSize: _buttonIcon,
                  variant: AppButtonVariant.outline,
                  onPressed: onCall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The post: title, when, where, pay.
class _PostFacts extends StatelessWidget {
  const _PostFacts({required this.post});

  final Post post;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 15, 15, 14.5);
  static const _titleToRows = 10.0;
  static const _rowGap = 9.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final amount = post.payAmount;
    final unit = post.payUnit;
    final pay = post.paid && amount != null && unit != null
        ? '${Fmt.pay(l, amount)} ${Fmt.per(l, unit.name)}'
        : l.postUnpaid;
    return AppCard(
      radius: Radii.box,
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            post.title,
            style: type.smallCardTitle,
            textDirection: textDirectionOf(post.title),
            textAlign: startAlign(context),
          ),
          const SizedBox(height: _titleToRows),
          InfoLine(LucideIcons.calendar, Fmt.schedule(l, post.schedule)),
          if (post.address.isNotEmpty) ...[
            const SizedBox(height: _rowGap),
            InfoLine(LucideIcons.mapPin, post.address),
          ],
          const SizedBox(height: _rowGap),
          InfoLine(LucideIcons.briefcase, pay),
        ],
      ),
    );
  }
}

/// « Ne paie jamais pour obtenir un job. »
class _SafetyNote extends StatelessWidget {
  const _SafetyNote();

  static const _icon = 18.0;
  static const _gap = 9.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(LucideIcons.shieldCheck, size: _icon, color: c.textSecondary),
        const SizedBox(width: _gap),
        Expanded(
          child: Text(
            AppLocalizations.of(context).d3Safety,
            style: context.type.optionText,
          ),
        ),
      ],
    );
  }
}
