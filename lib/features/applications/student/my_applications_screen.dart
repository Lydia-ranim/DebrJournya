import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/loading_dots.dart';
import '../../../core/widgets/state_view.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/underline_tabs.dart';
import '../../posts/data/suggestion_repository.dart';
import '../../posts/domain/suggestion.dart';
import '../../posts/student/post_card.dart';
import '../data/application_repository.dart';
import '../domain/application.dart';
import '../widgets/application_widgets.dart';

/// B10 « Mes candidatures »: « Actives » (the post's date isn't over) and
/// « Passées ». An accepted one has « Voir le contact » (D3). Opens offline
/// from the last list saved on the phone.
class MyApplicationsScreen extends ConsumerStatefulWidget {
  const MyApplicationsScreen({
    super.key,
    required this.onOpen,
    required this.onSeeContact,
    required this.onBrowse,
    this.onOpenInvitation,
  });

  /// Tap on a card: the post (B7).
  final ValueChanged<MyApplication> onOpen;

  /// « Voir l’offre » on an invitation (C8): that post's id (B7).
  final ValueChanged<String>? onOpenInvitation;

  /// « Voir le contact » on an accepted application (D3).
  final ValueChanged<MyApplication> onSeeContact;

  /// « Voir les offres » when there is nothing yet (B4).
  final VoidCallback onBrowse;

  @override
  ConsumerState<MyApplicationsScreen> createState() =>
      _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends ConsumerState<MyApplicationsScreen> {
  var _past = false;

  static const _headerPadding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    21,
    Space.page,
    0,
  );
  static const _titleToTabs = 15.5;
  static const _tabsToList = 16.5;
  static const _cardGap = 12.0;
  static const _listBottom = 24.0;

  /// Answers first, as in the mockup: accepted, seen, sent, declined; the
  /// newest first within each.
  static int _byStatus(MyApplication a, MyApplication b) {
    const order = [
      ApplicationStatus.accepted,
      ApplicationStatus.viewed,
      ApplicationStatus.sent,
      ApplicationStatus.declined,
    ];
    final s = order.indexOf(a.status).compareTo(order.indexOf(b.status));
    return s != 0 ? s : b.createdAt.compareTo(a.createdAt);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final result = ref.watch(myApplicationsProvider);
    final value = result.value;
    final apps = value?.apps ?? const <MyApplication>[];
    final active = apps.where((a) => a.isActive).toList()..sort(_byStatus);
    final past = apps.where((a) => !a.isActive).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final shown = _past ? past : active;
    // C8 invitations sit on top of « Actives »; none while offline.
    final invitations = widget.onOpenInvitation == null || _past
        ? const <Invitation>[]
        : ref.watch(myInvitationsProvider).value ?? const <Invitation>[];

    final Widget body;
    if (value == null && result.hasError) {
      body = _centered(
        LoadFailure(
          error: result.error!,
          onRetry: () => ref.invalidate(myApplicationsProvider),
        ),
      );
    } else if (value == null) {
      body = const Center(child: LoadingDots());
    } else if (apps.isEmpty && invitations.isEmpty) {
      body = _centered(
        StateView(
          badge: const StateTile(icon: LucideIcons.send),
          title: l.b10EmptyTitle,
          text: l.b10EmptyText,
          action: AppButton(
            label: l.b10EmptyAction,
            icon: LucideIcons.search,
            onPressed: widget.onBrowse,
          ),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(myApplicationsProvider)
            ..invalidate(myInvitationsProvider);
          await ref.read(myApplicationsProvider.future);
        },
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.page,
            _tabsToList,
            Space.page,
            _listBottom,
          ),
          children: [
            if (value.offline) ...[
              StatusBanner(icon: LucideIcons.wifiOff, message: l.b10Offline),
              const SizedBox(height: _cardGap),
            ],
            for (final i in invitations) ...[
              InvitationCard(
                key: ValueKey('invitation-${i.postId}'),
                invitation: i,
                onOpen: () => widget.onOpenInvitation!(i.postId),
              ),
              const SizedBox(height: _cardGap),
            ],
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.xxxl),
                child: Text(
                  _past ? l.b10EmptyPast : l.b10EmptyText,
                  style: type.stateText,
                  textAlign: TextAlign.center,
                ),
              ),
            for (final a in shown) ...[
              ApplicationCard(
                key: ValueKey('application-${a.id}'),
                app: a,
                onOpen: () => widget.onOpen(a),
                onSeeContact: a.status == ApplicationStatus.accepted
                    ? () => widget.onSeeContact(a)
                    : null,
              ),
              const SizedBox(height: _cardGap),
            ],
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: _headerPadding,
              child: Text(l.b10Title, style: type.pageTitle),
            ),
            const SizedBox(height: _titleToTabs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: UnderlineTabs<bool>(
                tabs: [
                  (false, l.b10Active(active.length)),
                  (true, l.b10Past(past.length)),
                ],
                value: _past,
                onChanged: (v) => setState(() => _past = v),
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _centered(Widget child) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Space.page),
      child: child,
    ),
  );
}

/// One application: post title, business, status, when; « Voir le contact »
/// once accepted.
class ApplicationCard extends StatelessWidget {
  const ApplicationCard({
    super.key,
    required this.app,
    required this.onOpen,
    this.onSeeContact,
  });

  final MyApplication app;
  final VoidCallback onOpen;
  final VoidCallback? onSeeContact;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 15, 15, 14);
  static const _pillHeight = 26.0;
  static const _pillGap = 10.0;
  static const _titleToEmployer = 2.5;
  static const _employerToWhen = 10.5;
  static const _whenToDivider = 9.0;
  static const _belowButton = 1.0;
  static const _dividerToButton = 10.0;
  static const _buttonHeight = 44.0;
  static const _buttonIcon = 15.5;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    return AppCard(
      radius: Radii.box,
      onTap: onOpen,
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.title,
                      style: type.optionTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: textDirectionOf(app.title),
                      textAlign: startAlign(context),
                    ),
                    const SizedBox(height: _titleToEmployer),
                    Text(
                      app.employerName,
                      style: type.optionText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: textDirectionOf(app.employerName),
                      textAlign: startAlign(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _pillGap),
              ApplicationStatusPill(app.status, height: _pillHeight),
            ],
          ),
          const SizedBox(height: _employerToWhen),
          InfoLine(LucideIcons.calendar, Fmt.schedule(l, app.schedule)),
          if (onSeeContact != null) ...[
            const SizedBox(height: _whenToDivider),
            Divider(height: 1, thickness: 1, color: c.line),
            const SizedBox(height: _dividerToButton),
            AppButton(
              label: l.appSeeContact,
              icon: LucideIcons.phone,
              height: _buttonHeight,
              textStyle: type.buttonSmall,
              iconSize: _buttonIcon,
              onPressed: onSeeContact,
            ),
            const SizedBox(height: _belowButton),
          ],
        ],
      ),
    );
  }
}

/// C8: an employer invited the student to apply: « Café X t’invite à
/// postuler », the post, « Voir l’offre ».
class InvitationCard extends StatelessWidget {
  const InvitationCard({
    super.key,
    required this.invitation,
    required this.onOpen,
  });

  final Invitation invitation;
  final VoidCallback onOpen;

  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 15, 16, 15);
  static const _icon = 18.0;
  static const _iconGap = 8.0;
  static const _headToTitle = 8.0;
  static const _titleToButton = 12.0;
  static const _button = 44.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final i = invitation;
    return AppCard(
      radius: Radii.box,
      padding: _padding,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.mailOpen, size: _icon, color: c.brandAccent),
              const SizedBox(width: _iconGap),
              Expanded(
                child: Text(
                  l.b10InvitedBy(isolate(i.employerName)),
                  style: type.meta,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: _headToTitle),
          Text(
            i.title,
            style: type.optionTitle,
            textDirection: textDirectionOf(i.title),
            textAlign: startAlign(context),
          ),
          const SizedBox(height: _titleToButton),
          AppButton(
            label: l.b10InvitationSee,
            icon: LucideIcons.eye,
            trailingIcon: LucideIcons.chevronRightDir,
            variant: AppButtonVariant.outline,
            height: _button,
            textStyle: type.buttonSmall,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}
