import 'package:cloud_functions/cloud_functions.dart';

import '../backend/errors.dart';

/// The server's functions (functions/src/index.ts), region europe-west1.
/// The app never reads Firestore itself: every read and write goes through
/// one of them, which checks the rules (CLAUDE.md §3). Failures come back as
/// the app's exceptions ([mapDbError]).
class Api {
  Api._();

  static final instance = Api._();

  static const region = 'europe-west1';

  late final functions = FirebaseFunctions.instanceFor(region: region);

  /// Calls [name] with [data] and returns its answer as plain Dart values
  /// (maps with String keys, lists).
  Future<Object?> call(String name, [Map<String, Object?>? data]) => guardDb(
    () async => plain(
      (await functions
              .httpsCallable(
                name,
                options: HttpsCallableOptions(
                  timeout: const Duration(seconds: 30),
                ),
              )
              .call<Object?>(data ?? const {}))
          .data,
    ),
  );

  /// A list of rows.
  Future<List<Map<String, dynamic>>> rows(
    String name, [
    Map<String, Object?>? data,
  ]) async => [
    for (final r in (await call(name, data) as List?) ?? const [])
      r as Map<String, dynamic>,
  ];

  /// One row, or null.
  Future<Map<String, dynamic>?> row(
    String name, [
    Map<String, Object?>? data,
  ]) async => await call(name, data) as Map<String, dynamic>?;

  /// The platform channel gives `Map<Object?, Object?>`: turned into
  /// `Map<String, dynamic>`, all the way down.
  static Object? plain(Object? v) => switch (v) {
    Map() => <String, dynamic>{
      for (final e in v.entries) '${e.key}': plain(e.value),
    },
    List() => [for (final x in v) plain(x)],
    _ => v,
  };
}
