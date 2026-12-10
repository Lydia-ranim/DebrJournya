import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/locale_provider.dart';
import '../../core/push/push_service.dart';
import '../../core/widgets/page_notice.dart';
import '../applications/data/application_repository.dart';
import '../posts/data/post_repository.dart';
import 'push_controller.dart';

/// Around both shells (a signed-in user with a role, at home): starts the
/// push notifications, shows one that arrives while the app is open over the
/// page (and refreshes the lists it changes), and opens what a tapped one is
/// about ([onOpen]).
class PushScope extends ConsumerStatefulWidget {
  const PushScope({super.key, required this.onOpen, required this.child});

  final ValueChanged<PushTarget> onOpen;
  final Widget child;

  @override
  ConsumerState<PushScope> createState() => _PushScopeState();
}

class _PushScopeState extends ConsumerState<PushScope> {
  static const _showFor = Duration(seconds: 5);

  final _subs = <StreamSubscription<Object>>[];
  Timer? _timer;
  PageNotice? _notice;

  @override
  void initState() {
    super.initState();
    final push = ref.read(pushServiceProvider);
    unawaited(ref.read(pushControllerProvider).activate());
    _subs
      ..add(push.foreground.listen(_arrived))
      ..add(push.opened.listen(widget.onOpen));
    unawaited(
      push.launchTarget().then((target) {
        if (target != null && mounted) widget.onOpen(target);
      }),
    );
  }

  void _arrived(PushMessage message) {
    if (!mounted) return;
    switch (message.target?.kind) {
      case PushKind.applicationReceived:
        ref
          ..invalidate(applicantsProvider)
          ..invalidate(myPostsProvider);
      case PushKind.applicationAccepted || PushKind.applicationDeclined:
        ref.invalidate(myApplicationsProvider);
      case null:
        break;
    }
    final text = message.body.isNotEmpty ? message.body : message.title;
    if (text.isEmpty) return;
    _timer?.cancel();
    _timer = Timer(_showFor, () {
      if (mounted) setState(() => _notice = null);
    });
    setState(() => _notice = PageNotice(LucideIcons.bell, text));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      localeProvider,
      (_, _) => unawaited(ref.read(pushControllerProvider).languageChanged()),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        SafeArea(
          child: Stack(children: [PageNoticeSlot(notice: _notice)]),
        ),
      ],
    );
  }
}
