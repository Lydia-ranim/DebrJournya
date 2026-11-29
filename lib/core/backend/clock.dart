import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time. Tests and goldens override it with a fixed instant so
/// dates, « il y a … » texts and past posts don't depend on the day they run.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
