import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../text/fold.dart';

/// One of the 58 wilayas.
class Wilaya {
  const Wilaya(this.code, this.fr, this.ar, this.lat, this.lng);

  final int code;
  final String fr;
  final String ar;
  final double lat;
  final double lng;

  String name(String lang) => lang == 'ar' ? ar : fr;
}

/// A commune with the coordinates of its centre. Students are only ever
/// located at this level (never an exact position).
class Commune {
  const Commune(this.id, this.wilaya, this.fr, this.ar, this.lat, this.lng);

  final int id;
  final int wilaya;
  final String fr;
  final String ar;
  final double lat;
  final double lng;

  /// The « Autre commune » row of a wilaya (centre of the wilaya).
  bool get isOther => id >= Geo.otherBase;

  String name(String lang) => lang == 'ar' ? ar : fr;
}

/// Wilayas and communes from `assets/data/communes.json` (built by
/// `tool/geo/build_communes.py`; the database holds the same rows).
class Geo {
  Geo._(this.wilayas, this._communes);

  factory Geo.parse(String source) {
    final data = jsonDecode(source) as Map<String, dynamic>;
    double d(Object? v) => (v! as num).toDouble();
    final wilayas = [
      for (final w in data['wilayas'] as List)
        Wilaya(w[0] as int, w[1] as String, w[2] as String, d(w[3]), d(w[4])),
    ];
    final communes = <int, Commune>{
      for (final c in data['communes'] as List)
        c[0] as int: Commune(
          c[0] as int,
          c[1] as int,
          c[2] as String,
          c[3] as String,
          d(c[4]),
          d(c[5]),
        ),
    };
    return Geo._(wilayas, communes);
  }

  /// Ids of « Autre commune » rows are `otherBase + wilaya code`.
  static const otherBase = 100000;

  final List<Wilaya> wilayas;
  final Map<int, Commune> _communes;
  late final Map<int, Wilaya> _wilayas = {for (final w in wilayas) w.code: w};
  late final Map<int, List<Commune>> _byWilaya = () {
    final map = <int, List<Commune>>{};
    for (final c in _communes.values) {
      (map[c.wilaya] ??= []).add(c);
    }
    return map;
  }();
  late final List<(Commune, String)> _index = [
    for (final c in _communes.values)
      (
        c,
        _fold(
          '${c.fr} ${c.ar} ${wilaya(c.wilaya)?.fr} ${wilaya(c.wilaya)?.ar}',
        ),
      ),
  ];

  Wilaya? wilaya(int code) => _wilayas[code];

  Commune? commune(int id) => _communes[id];

  /// Communes of a wilaya in display order, « Autre commune » last.
  List<Commune> communesOf(int wilayaCode) => _byWilaya[wilayaCode] ?? const [];

  /// Communes whose name (or wilaya name) contains every word of [query],
  /// accents and case ignored. Exact name matches come first.
  List<Commune> search(String query, {int limit = 60}) {
    final words = _fold(query).split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    final hits = [
      for (final (c, text) in _index)
        if (words.every(text.contains)) c,
    ];
    final q = _fold(query);
    int rank(Commune c) {
      final fr = _fold(c.fr), ar = _fold(c.ar);
      if (fr == q || ar == q) return 0;
      if (fr.startsWith(q) || ar.startsWith(q)) return 1;
      return c.isOther ? 3 : 2;
    }

    hits.sort((a, b) => rank(a).compareTo(rank(b)));
    return hits.take(limit).toList();
  }

  /// Short place name: the commune, or the wilaya for « Autre commune ».
  String place(int communeId, String lang) {
    final c = commune(communeId);
    if (c == null) return '';
    return c.isOther ? (wilaya(c.wilaya)?.name(lang) ?? '') : c.name(lang);
  }

  /// « Commune · Wilaya » (pickers, profile).
  String placeWithWilaya(int communeId, String lang) {
    final c = commune(communeId);
    if (c == null) return '';
    return '${c.name(lang)} · ${wilaya(c.wilaya)?.name(lang) ?? ''}';
  }

  /// Great-circle distance between two commune centres, in km.
  static double km(Commune a, Commune b) {
    const r = 6371.0;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(b.lat - a.lat), dLng = rad(b.lng - a.lng);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.lat)) *
            math.cos(rad(b.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  static String _fold(String s) => foldText(s);
}

Future<Geo> loadGeo(AssetBundle bundle) async =>
    Geo.parse(await bundle.loadString('assets/data/communes.json'));

/// Loaded once in `main()` (and in test harnesses) and injected with
/// `geoProvider.overrideWithValue(geo)`.
final geoProvider = Provider<Geo>(
  (ref) => throw UnimplementedError('Override geoProvider'),
);
