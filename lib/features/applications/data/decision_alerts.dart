import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../domain/application.dart';
import 'application_repository.dart';

/// F6 in-app status alerts: the time of the latest decision the student has
/// seen (null until their list was loaded once). Kept on the phone.
class DecisionsSeen extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(PrefKeys.decisionsSeen);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  /// Everything decided up to [apps]' latest decision is seen.
  Future<void> markSeen(List<MyApplication> apps) async {
    DateTime? latest;
    for (final a in apps) {
      final d = a.decidedAt;
      if (d != null && (latest == null || d.isAfter(latest))) latest = d;
    }
    final seen = state;
    // The first list ever loaded counts as seen (no badge for old news).
    final upTo = latest ?? (seen == null ? DateTime(2000) : null);
    if (upTo == null || (seen != null && !upTo.isAfter(seen))) return;
    state = upTo;
    await ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.decisionsSeen, upTo.toIso8601String());
  }
}

final decisionsSeenProvider = NotifierProvider<DecisionsSeen, DateTime?>(
  DecisionsSeen.new,
);

/// Decisions on the student's applications not seen yet: the count on the
/// « Candidatures » tab.
final unseenDecisionsProvider = Provider<int>((ref) {
  final seen = ref.watch(decisionsSeenProvider);
  final apps = ref.watch(myApplicationsProvider).value?.apps;
  if (seen == null || apps == null) return 0;
  return apps
      .where((a) => a.decidedAt != null && a.decidedAt!.isAfter(seen))
      .length;
});
