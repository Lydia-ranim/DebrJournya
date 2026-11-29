import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../backend/errors.dart';
import '../l10n/app_localizations.dart';
import 'status_banner.dart';

/// A short message that slides over the top of a page for a few seconds
/// ("Pas de connexion", "Tu as déjà 10 compétences").
@immutable
class PageNotice {
  const PageNotice(this.icon, this.message);

  factory PageNotice.offline(AppLocalizations l) =>
      PageNotice(LucideIcons.wifiOff, l.commonNoConnection);

  final IconData icon;
  final String message;
}

/// Shows a [PageNotice] for a few seconds; the page puts a
/// [PageNoticeSlot] over its content.
mixin PageNotices<T extends StatefulWidget> on State<T> {
  static const showFor = Duration(seconds: 4);

  PageNotice? notice;
  Timer? _noticeTimer;

  void showNotice(PageNotice n) {
    _noticeTimer?.cancel();
    _noticeTimer = Timer(showFor, () {
      if (mounted) setState(() => notice = null);
    });
    setState(() => notice = n);
  }

  void showMessage(String message, {IconData icon = LucideIcons.info}) =>
      showNotice(PageNotice(icon, message));

  /// The notice for a failed server call: "Pas de connexion" when offline,
  /// else the generic error.
  void showFailure(Object error) {
    final l = AppLocalizations.of(context);
    showNotice(
      error is NoConnectionException
          ? PageNotice.offline(l)
          : PageNotice(LucideIcons.triangleAlert, l.commonUnexpectedError),
    );
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }
}

/// Where a [PageNotice] appears: across the top of the page, 16 pt from the
/// edges (A4 offline state).
class PageNoticeSlot extends StatelessWidget {
  const PageNoticeSlot({super.key, required this.notice});

  final PageNotice? notice;

  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return PositionedDirectional(
      top: 0,
      start: 0,
      end: 0,
      child: Padding(
        padding: _padding,
        child: AnimatedSwitcher(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          child: notice == null
              ? const SizedBox.shrink()
              : StatusBanner(
                  key: ValueKey(notice!.message),
                  icon: notice!.icon,
                  message: notice!.message,
                ),
        ),
      ),
    );
  }
}
