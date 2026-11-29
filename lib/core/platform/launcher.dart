import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a link in another app (WhatsApp, the dialer); false if nothing
/// could open it. Tests replace it.
typedef UrlOpener = Future<bool> Function(Uri uri);

final urlOpenerProvider = Provider<UrlOpener>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// `https://wa.me/213661987654` for `+213661987654`.
Uri whatsAppUri(String e164) =>
    Uri.parse('https://wa.me/${e164.replaceAll(RegExp(r'[^0-9]'), '')}');

/// `tel:+213661987654`.
Uri callUri(String e164) => Uri(scheme: 'tel', path: e164);
