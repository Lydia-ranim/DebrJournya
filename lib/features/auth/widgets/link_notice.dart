import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/page_notice.dart';
import '../data/auth_repository.dart';

/// Over every page: says why a link that opened the app (e-mail, Google)
/// didn't sign the user in. Nothing for someone already signed in.
class LinkNotice extends ConsumerStatefulWidget {
  const LinkNotice({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LinkNotice> createState() => _LinkNoticeState();
}

class _LinkNoticeState extends ConsumerState<LinkNotice> {
  /// Two lines to read, and the splash may hide the start.
  static const _showFor = Duration(seconds: 8);

  StreamSubscription<LinkProblem>? _sub;
  Timer? _timer;
  LinkProblem? _problem;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authRepositoryProvider);
    _sub = auth.linkProblems.listen((problem) {
      if (!mounted || auth.currentUser != null) return;
      _timer?.cancel();
      _timer = Timer(_showFor, () {
        if (mounted) setState(() => _problem = null);
      });
      setState(() => _problem = problem);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final notice = switch (_problem) {
      null => null,
      LinkProblem.expired => PageNotice(LucideIcons.link2Off, l.linkExpired),
      LinkProblem.cancelled => PageNotice(LucideIcons.info, l.linkCancelled),
      LinkProblem.failed => PageNotice(
        LucideIcons.triangleAlert,
        l.commonUnexpectedError,
      ),
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        SafeArea(
          child: Stack(children: [PageNoticeSlot(notice: notice)]),
        ),
      ],
    );
  }
}
