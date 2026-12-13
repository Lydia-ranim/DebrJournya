import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/applications/domain/application.dart';
import '../../features/employer/domain/employer_profile.dart';
import '../../features/posts/domain/post.dart';
import '../../features/posts/domain/suggestion.dart';
import '../../features/student/domain/student_profile.dart';
import '../geo/geo.dart';
import '../matching/match.dart';
import '../matching/schedule.dart';
import '../matching/week_grid.dart';
import '../text/contact_guard.dart';
import '../text/fold.dart';
import 'clock.dart';
import 'errors.dart';
import 'fake_store.dart';

part 'fake_seed.dart';

/// In-memory stand-in for the Firebase backend (Firestore + Cloud Functions), used by every fake
/// repository (tests, and the app run without `env/dev.json`). It enforces
/// the same rules as `functions/src` and raises the same exceptions,
/// so screens and flows can be tested end to end. Every call takes the
/// caller's user id, like `auth.uid()` on the server.
class FakeBackend {
  FakeBackend({
    required this.geo,
    DateTime Function()? clock,
    this.offline = false,
    this.delay = Duration.zero,
  }) : now = clock ?? DateTime.now;

  /// A backend holding the mockups' sample data (Batna), see [FakeSeed].
  /// [nationwide] adds employers, posts and students in other wilayas
  /// (Alger, Oran, Constantine, Annaba…), as the app run without
  /// `env/dev.json` does; tests keep the Batna data only.
  factory FakeBackend.seeded({
    required Geo geo,
    DateTime Function()? clock,
    bool offline = false,
    Duration delay = Duration.zero,
    bool nationwide = false,
  }) {
    final b = FakeBackend(
      geo: geo,
      clock: clock,
      offline: offline,
      delay: delay,
    ).._seed();
    if (nationwide) b._seedNationwide();
    return b;
  }

  final Geo geo;
  final DateTime Function() now;

  /// Every call fails with [NoConnectionException] while true.
  bool offline;

  /// Wait before answering (shows loading states in the preview).
  Duration delay;

  final _phones = <String, String>{};
  final _students = <String, StudentProfile>{};
  final _employers = <String, EmployerProfile>{};
  final _posts = <String, _PostRow>{};
  final _apps = <String, _AppRow>{};

  /// « CV importé »: each student's uploaded PDF (`cvs/<uid>/cv.pdf`).
  final _cvFiles = <String, ({String name, Uint8List bytes})>{};

  /// C8 invitations: (post id, student id) → when.
  final _invites = <(String, String), DateTime>{};
  var _seq = 0;

  /// Number of calls that reached the backend (for tests).
  int calls = 0;

  FakeStore? _store;

  /// Keeps the profiles (and phones) in [store] from now on, after loading
  /// the ones saved there. Posts and applications stay in memory: the
  /// preview starts from the sample ones at each launch.
  void remember(FakeStore store) {
    _store = store;
    final saved = store.load();
    if (saved == null) return;
    try {
      final phones = Map<String, String>.from(saved['phones'] as Map);
      final students = Map<String, dynamic>.from(saved['students'] as Map);
      final employers = Map<String, dynamic>.from(saved['employers'] as Map);
      _phones.addAll(phones);
      students.forEach((uid, row) {
        _students[uid] = StudentProfile.fromRow(
          Map<String, dynamic>.from(row as Map),
          phone: '',
        );
      });
      employers.forEach((uid, row) {
        _employers[uid] = EmployerProfile.fromRow(
          Map<String, dynamic>.from(row as Map),
          phone: '',
        );
      });
      final files = Map<String, dynamic>.from(saved['cvFiles'] as Map? ?? {});
      files.forEach((uid, f) {
        final m = Map<String, dynamic>.from(f as Map);
        _cvFiles[uid] = (
          name: m['name'] as String,
          bytes: base64Decode(m['bytes'] as String),
        );
      });
    } on Object {
      // Unreadable: the sample data only.
    }
  }

  void _saved() => _store?.save({
    'phones': _phones,
    'students': {for (final e in _students.entries) e.key: e.value.toRow()},
    'employers': {
      for (final e in _employers.entries)
        e.key: {...e.value.toRow(), 'verified': e.value.verified},
    },
    'cvFiles': {
      for (final e in _cvFiles.entries)
        e.key: {'name': e.value.name, 'bytes': base64Encode(e.value.bytes)},
    },
  });

  static final _phoneFormat = RegExp(r'^\+213[567]\d{8}$');

  Future<void> _step() async {
    calls++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (offline) throw const NoConnectionException();
  }

  String _newId(String prefix) => '$prefix-${++_seq}';

  static void _guard(Iterable<String> texts) {
    if (texts.any(ContactGuard.hasContact)) throw const ContactInfoException();
  }

  bool _past(_PostRow p) => p.draft.schedule.isPast(now());

  // ---------------------------------------------------------------- profiles

  Future<StudentProfile?> student(String uid) async {
    await _step();
    return _students[uid]?.copyWith(phone: _phones[uid] ?? '');
  }

  // ----------------------------------------------------------- CV importé

  /// The name of the PDF [uid] uploaded, or null.
  Future<String?> cvFileName(String uid) async {
    await _step();
    return _cvFiles[uid]?.name;
  }

  /// Same checks as the `cvs` bucket: students only, PDF, at most 5 MB.
  Future<void> uploadCvFile(String uid, String name, Uint8List bytes) async {
    await _step();
    if (!_students.containsKey(uid)) throw const ProfileIncompleteException();
    if (bytes.length > CvFileTooBigException.maxBytes) {
      throw const CvFileTooBigException();
    }
    if (!isPdf(bytes)) throw const CvFileNotPdfException();
    final n = name.trim();
    _cvFiles[uid] = (
      name: n.isEmpty ? 'cv.pdf' : (n.length > 120 ? n.substring(0, 120) : n),
      bytes: bytes,
    );
    _saved();
  }

  Future<void> removeCvFile(String uid) async {
    await _step();
    _cvFiles.remove(uid);
    _saved();
  }

  /// [studentId]'s PDF, for themselves or for an employer who received an
  /// application with it joined (`cvs_select`); null otherwise.
  Future<Uint8List?> downloadCvFile(String uid, String studentId) async {
    await _step();
    final allowed =
        uid == studentId ||
        _apps.values.any(
          (a) =>
              a.studentId == studentId &&
              a.cvFile &&
              _posts[a.postId]?.employerId == uid,
        );
    return allowed ? _cvFiles[studentId]?.bytes : null;
  }

  /// A PDF starts with `%PDF`.
  static bool isPdf(Uint8List bytes) =>
      bytes.length >= 4 &&
      bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46;

  Future<void> saveStudent(String uid, StudentProfile p) async {
    await _step();
    _guard([p.fullName, p.university, p.field, p.bio, ...p.skills]);
    if (p.skills.length > 10 || p.bio.length > 160) {
      throw const ServerException('check_violation');
    }
    _setPhone(uid, p.phone);
    _students[uid] = p;
    _saved();
  }

  Future<EmployerProfile?> employer(String uid) async {
    await _step();
    return _employers[uid]?.copyWith(phone: _phones[uid] ?? '');
  }

  /// Saves the employer's profile; [EmployerProfile.verified] is kept as it
  /// was (only the team sets it).
  Future<void> saveEmployer(String uid, EmployerProfile p) async {
    await _step();
    _guard([p.name, p.address, p.description]);
    if (p.description.length > 300) {
      throw const ServerException('check_violation');
    }
    _setPhone(uid, p.phone);
    _employers[uid] = p.copyWith(verified: _employers[uid]?.verified ?? false);
    _saved();
  }

  void _setPhone(String uid, String phone) {
    if (!_phoneFormat.hasMatch(phone)) {
      throw const ServerException('profiles_phone_format');
    }
    _phones[uid] = phone;
  }

  /// Marks an employer as verified (done by hand in the dashboard for now).
  void verify(String uid) {
    final e = _employers[uid];
    if (e != null) _employers[uid] = e.copyWith(verified: true);
    _saved();
  }

  // ------------------------------------------------------------------- posts

  Future<String> createPost(String uid, PostDraft d) async {
    await _step();
    _guard([d.title, d.address, d.description, ...d.skills]);
    final e = _employers[uid];
    if (e == null || (_phones[uid] ?? '').isEmpty) {
      throw const ProfileIncompleteException();
    }
    if (!d.paid && !e.verified) throw const UnpaidNeedsVerificationException();
    if (d.schedule.isPast(now())) throw const PostInPastException();
    final open = _posts.values.where(
      (p) => p.employerId == uid && p.status == PostStatus.open && !_past(p),
    );
    if (open.length >= 3) throw const PostLimitException();
    if (!d.paid && d.kind != PostKind.event) {
      throw const ServerException('posts_unpaid_events_only');
    }
    final id = _newId('post');
    _posts[id] = _PostRow(id, uid, d, now());
    return id;
  }

  /// Same rules as `private.guard_post_update` (F4).
  Future<void> updatePost(String uid, String id, PostDraft d) async {
    await _step();
    final p = _posts[id];
    if (p == null || p.employerId != uid) return; // RLS: no row updated
    _guard([d.title, d.address, d.description, ...d.skills]);
    if (p.status == PostStatus.closed) throw const PostNotOpenException();
    final old = p.draft;
    if (p.accepted > 0 &&
        (d.paid != old.paid ||
            d.payAmount != old.payAmount ||
            d.payUnit != old.payUnit ||
            d.schedule != old.schedule)) {
      throw const PostHasAcceptedException();
    }
    if (d.places < p.accepted) throw const PlacesBelowAcceptedException();
    if (!d.paid && old.paid && !(_employers[uid]?.verified ?? false)) {
      throw const UnpaidNeedsVerificationException();
    }
    if (d.schedule.isPast(now())) throw const PostInPastException();
    if (!d.paid && d.kind != PostKind.event) {
      throw const ServerException('posts_unpaid_events_only');
    }
    p
      ..draft = PostDraft(
        kind: old.kind,
        title: d.title.trim(),
        category: d.category,
        paid: d.paid,
        payAmount: d.paid ? d.payAmount : null,
        payUnit: d.paid ? d.payUnit : null,
        schedule: d.schedule,
        communeId: d.communeId,
        address: d.address.trim(),
        places: d.places,
        skills: d.skills,
        languages: d.languages,
        description: d.description.trim(),
      )
      ..status = p.accepted >= d.places ? PostStatus.filled : PostStatus.open;
  }

  Future<void> closePost(String uid, String id) async {
    await _step();
    final p = _posts[id];
    if (p == null || p.employerId != uid) return; // RLS: no row updated
    if (p.status == PostStatus.closed) {
      throw const ServerException('invalid_transition');
    }
    p.status = PostStatus.closed;
  }

  /// `feed(…)`: open posts that are not over, with the student's match.
  /// [communes] are the ids whose name matches the search text.
  Future<List<Post>> feed(
    String uid,
    FeedQuery q, {
    List<int> communes = const [],
  }) async {
    await _step();
    final words = foldText(q.search);
    final rows = <Post>[];
    for (final p in _posts.values) {
      if (p.status != PostStatus.open || _past(p) || p.draft.kind != q.kind) {
        continue;
      }
      if (q.category != null && p.draft.category != q.category) continue;
      if (words.isNotEmpty &&
          !foldText(
            '${p.draft.title} ${p.draft.description} '
            '${_employers[p.employerId]?.name}',
          ).contains(words) &&
          !communes.contains(p.draft.communeId)) {
        continue;
      }
      final post = _toPost(p, uid);
      // « Pour toi »: near the student's commune and in their free slots;
      // « Tout » shows every post, wherever it is.
      final km = post.distanceKm;
      if (q.forYou &&
          (post.matchingCells == 0 || (km != null && km > feedMaxKm))) {
        continue;
      }
      rows.add(post);
    }
    rows.sort((a, b) {
      if (q.forYou) {
        final byMatch = (b.match ?? -1).compareTo(a.match ?? -1);
        if (byMatch != 0) return byMatch;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return rows;
  }

  /// `feed(p_id => …)`: one post the caller may see (open, theirs, or
  /// applied to), else null.
  Future<Post?> post(String uid, String id) async {
    await _step();
    final p = _posts[id];
    if (p == null) return null;
    final visible =
        p.status == PostStatus.open ||
        p.employerId == uid ||
        _apps.values.any((a) => a.postId == id && a.studentId == uid);
    return visible ? _toPost(p, uid) : null;
  }

  /// `employer_posts()`: the caller's posts with applicant counts.
  Future<List<Post>> myPosts(String uid) async {
    await _step();
    final mine = _posts.values.where((p) => p.employerId == uid).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [
      for (final p in mine)
        _toPost(p, uid).copyWith(
          applicants: _apps.values.where((a) => a.postId == p.id).length,
          newApplicants: _apps.values
              .where(
                (a) => a.postId == p.id && a.status == ApplicationStatus.sent,
              )
              .length,
        ),
    ];
  }

  /// `available_students(…)`: onboarded students within 10 km who are free
  /// at some of the post's hours. Only employers get a count.
  Future<int> availableStudents(String uid, PostDraft d) async {
    await _step();
    if (!_employers.containsKey(uid)) return 0;
    final here = geo.commune(d.communeId);
    if (here == null) return 0;
    return _students.values.where((s) {
      final there = geo.commune(s.communeId);
      return s.onboarded &&
          there != null &&
          Geo.km(here, there) <= 10 &&
          availabilityFit(d.schedule, s.availability) > 0;
    }).length;
  }

  Post _toPost(_PostRow p, String uid) {
    final d = p.draft;
    final me = _students[uid];
    final employer = _employers[p.employerId];
    double? km;
    int? match;
    var cells = 0;
    if (me != null) {
      final a = geo.commune(me.communeId), b = geo.commune(d.communeId);
      if (a != null && b != null) km = Geo.km(a, b);
      cells = matchingCells(d.schedule, me.availability);
      if (km != null) match = _score(d, me, km);
    }
    return Post(
      id: p.id,
      employerId: p.employerId,
      employerName: employer?.name ?? '',
      employerVerified: employer?.verified ?? false,
      kind: d.kind,
      title: d.title,
      category: d.category,
      paid: d.paid,
      payAmount: d.payAmount,
      payUnit: d.payUnit,
      schedule: d.schedule,
      communeId: d.communeId,
      address: d.address,
      places: d.places,
      acceptedCount: p.accepted,
      skills: d.skills,
      languages: d.languages,
      description: d.description,
      status: p.status,
      createdAt: p.createdAt,
      isPast: _past(p),
      distanceKm: km,
      match: match,
      matchingCells: cells,
      applied: _apps.values.any((a) => a.postId == p.id && a.studentId == uid),
    );
  }

  int _score(PostDraft d, StudentProfile s, double km) => matchScore(
    availability: availabilityFit(d.schedule, s.availability),
    skills: skillsFit(d.skills, s.skills),
    distance: distanceFit(km),
  );

  // ------------------------------------------------------------ applications

  Future<void> apply(
    String uid,
    String postId,
    String message, {
    String? cvLanguage,
    bool cvFile = false,
  }) async {
    await _step();
    _guard([message]);
    if (cvLanguage != null && cvLanguage != 'fr' && cvLanguage != 'ar') {
      throw const ServerException('check_violation');
    }
    if (cvFile && cvLanguage != null) {
      throw const ServerException('applications_cv_one');
    }
    if (cvFile && !_cvFiles.containsKey(uid)) {
      throw const ServerException('cv_file_missing');
    }
    if (message.length > 300) throw const ServerException('check_violation');
    final p = _posts[postId];
    if (p == null || p.status != PostStatus.open || _past(p)) {
      throw const PostNotOpenException();
    }
    if (p.accepted >= p.draft.places) throw const PostFullException();
    final me = _students[uid];
    if (me == null || !me.onboarded || (_phones[uid] ?? '').isEmpty) {
      throw const ProfileIncompleteException();
    }
    if (_apps.values.any((a) => a.postId == postId && a.studentId == uid)) {
      throw const AlreadyAppliedException();
    }
    final km = Geo.km(
      geo.commune(me.communeId)!,
      geo.commune(p.draft.communeId)!,
    );
    final id = _newId('app');
    _apps[id] =
        _AppRow(id, postId, uid, message.trim(), _score(p.draft, me, km), now())
          ..cvLanguage = cvLanguage
          ..cvFile = cvFile;
  }

  /// `my_applications()`, newest first.
  Future<List<MyApplication>> myApplications(String uid) async {
    await _step();
    final mine = _apps.values.where((a) => a.studentId == uid).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [
      for (final a in mine)
        if (_posts[a.postId] case final p?)
          MyApplication(
            id: a.id,
            postId: p.id,
            status: a.status,
            message: a.message,
            match: a.match,
            createdAt: a.createdAt,
            decidedAt: a.decidedAt,
            title: p.draft.title,
            kind: p.draft.kind,
            employerId: p.employerId,
            employerName: _employers[p.employerId]?.name ?? '',
            employerVerified: _employers[p.employerId]?.verified ?? false,
            paid: p.draft.paid,
            payAmount: p.draft.payAmount,
            payUnit: p.draft.payUnit,
            schedule: p.draft.schedule,
            communeId: p.draft.communeId,
            address: p.draft.address,
            postStatus: p.status,
            isPast: _past(p),
          ),
    ];
  }

  /// `post_applicants(…)`: applications to the caller's posts (one post, or
  /// all of them), newest first.
  Future<List<Applicant>> applicants(String uid, {String? postId}) async {
    await _step();
    final rows = _apps.values.where((a) {
      final p = _posts[a.postId];
      return p != null &&
          p.employerId == uid &&
          (postId == null || a.postId == postId);
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [
      for (final a in rows)
        if ((_posts[a.postId], _students[a.studentId]) case (
          final p?,
          final s?,
        ))
          Applicant(
            id: a.id,
            postId: p.id,
            postTitle: p.draft.title,
            studentId: a.studentId,
            fullName: s.fullName,
            university: s.university,
            field: s.field,
            year: s.year,
            communeId: s.communeId,
            languages: s.languages.toList(),
            skills: s.skills,
            bio: s.bio,
            message: a.message,
            status: a.status,
            match: a.match,
            createdAt: a.createdAt,
            matchingCells: matchingCells(p.draft.schedule, s.availability),
            postSkills: p.draft.skills,
            cvLanguage: a.cvLanguage,
            cvFile: a.cvFile,
          ),
    ];
  }

  // ------------------------------------------------------ C8 suggestions

  /// `post_suggestions(…)`: for the caller's open post, visible onboarded
  /// students within [feedMaxKm] who are free on some of its slots and have
  /// not applied, best match first (at most 30).
  Future<List<SuggestedStudent>> suggestions(String uid, String postId) async {
    await _step();
    return _suggestions(uid, postId);
  }

  List<SuggestedStudent> _suggestions(String uid, String postId) {
    final p = _posts[postId];
    if (p == null ||
        p.employerId != uid ||
        p.status != PostStatus.open ||
        _past(p)) {
      return const [];
    }
    final here = geo.commune(p.draft.communeId);
    if (here == null) return const [];
    final rows = <(SuggestedStudent, double)>[];
    _students.forEach((id, s) {
      final there = geo.commune(s.communeId);
      if (!s.onboarded || !s.visibleToEmployers || there == null) return;
      if (_apps.values.any((a) => a.postId == postId && a.studentId == id)) {
        return;
      }
      final km = Geo.km(here, there);
      if (km > feedMaxKm) return;
      if (availabilityFit(p.draft.schedule, s.availability) <= 0) return;
      rows.add((
        SuggestedStudent(
          studentId: id,
          shortName: SuggestedStudent.shorten(s.fullName),
          field: s.field,
          year: s.year,
          communeId: s.communeId,
          match: _score(p.draft, s, km),
          matchingCells: matchingCells(p.draft.schedule, s.availability),
          invited: _invites.containsKey((postId, id)),
        ),
        km,
      ));
    });
    rows.sort((a, b) {
      final byMatch = b.$1.match.compareTo(a.$1.match);
      return byMatch != 0 ? byMatch : a.$2.compareTo(b.$2);
    });
    return [for (final r in rows.take(30)) r.$1];
  }

  /// `invitations` insert: only for a student [suggestions] shows.
  Future<void> invite(String uid, String postId, String studentId) async {
    await _step();
    final ok = _suggestions(uid, postId).any((s) => s.studentId == studentId);
    if (!ok) throw const ServerException('row-level security');
    _invites.putIfAbsent((postId, studentId), now);
  }

  /// `my_invitations()`: open posts the student was invited to and hasn't
  /// applied to, newest first.
  Future<List<Invitation>> myInvitations(String uid) async {
    await _step();
    final rows = <Invitation>[];
    _invites.forEach((key, at) {
      final (postId, studentId) = key;
      final p = _posts[postId];
      if (studentId != uid ||
          p == null ||
          p.status != PostStatus.open ||
          _past(p) ||
          _apps.values.any((a) => a.postId == postId && a.studentId == uid)) {
        return;
      }
      final e = _employers[p.employerId];
      rows.add(
        Invitation(
          postId: postId,
          title: p.draft.title,
          kind: p.draft.kind,
          employerName: e?.name ?? '',
          employerVerified: e?.verified ?? false,
          communeId: p.draft.communeId,
          createdAt: at,
        ),
      );
    });
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }

  /// Employer opened the application: Envoyée → Vue.
  Future<void> markViewed(String uid, String id) =>
      _setStatus(uid, id, ApplicationStatus.viewed);

  Future<void> decide(String uid, String id, {required bool accept}) =>
      _setStatus(
        uid,
        id,
        accept ? ApplicationStatus.accepted : ApplicationStatus.declined,
      );

  Future<void> _setStatus(String uid, String id, ApplicationStatus to) async {
    await _step();
    final a = _apps[id];
    final p = a == null ? null : _posts[a.postId];
    if (a == null || p == null || p.employerId != uid) return; // RLS
    final allowed = switch (a.status) {
      ApplicationStatus.sent => to != ApplicationStatus.sent,
      ApplicationStatus.viewed =>
        to == ApplicationStatus.accepted || to == ApplicationStatus.declined,
      _ => false,
    };
    if (!allowed) throw const ServerException('invalid_transition');
    if (to == ApplicationStatus.accepted) {
      if (p.status != PostStatus.open) throw const PostNotOpenException();
      if (p.accepted >= p.draft.places) throw const PostFullException();
      p.accepted++;
      if (p.accepted >= p.draft.places) p.status = PostStatus.filled;
    }
    a.status = to;
    if (to == ApplicationStatus.viewed) {
      a.viewedAt = now();
    } else {
      a.decidedAt = now();
    }
  }

  /// `application_contact(…)`: the other side's name and phone, only once
  /// the application is accepted.
  Future<Contact?> contact(String uid, String applicationId) async {
    await _step();
    final a = _apps[applicationId];
    final p = a == null ? null : _posts[a.postId];
    if (a == null || p == null || a.status != ApplicationStatus.accepted) {
      return null;
    }
    if (uid == a.studentId) {
      return Contact(
        name: _employers[p.employerId]?.name ?? '',
        phone: _phones[p.employerId] ?? '',
      );
    }
    if (uid == p.employerId) {
      return Contact(
        name: _students[a.studentId]?.fullName ?? '',
        phone: _phones[a.studentId] ?? '',
      );
    }
    return null;
  }

  // ----------------------------------------------------------------- account

  /// `delete_my_account()`: the user and everything that hangs off them.
  /// D5 « Nous écrire » (`support_messages`): what the team received.
  final supportMessages = <({String uid, String subject, String message})>[];
  final _supportTimes = <String, List<DateTime>>{};

  Future<void> sendSupport(String uid, String subject, String message) async {
    await _step();
    final text = message.trim();
    if (text.length < 10 || text.length > 2000) {
      throw const ServerException('support_messages_message_check');
    }
    final day = now().subtract(const Duration(days: 1));
    final times = (_supportTimes[uid] ?? [])
      ..removeWhere((t) => t.isBefore(day));
    if (times.length >= 5) throw const TooManyMessagesException();
    _supportTimes[uid] = times..add(now());
    supportMessages.add((uid: uid, subject: subject, message: text));
  }

  Future<void> deleteAccount(String uid) async {
    await _step();
    final posts = _posts.values
        .where((p) => p.employerId == uid)
        .map((p) => p.id)
        .toSet();
    _apps.removeWhere((_, a) {
      if (a.studentId != uid) return posts.contains(a.postId);
      // The place of an accepted student is free again.
      final p = _posts[a.postId];
      if (p != null && a.status == ApplicationStatus.accepted) {
        p.accepted--;
        if (p.status == PostStatus.filled) p.status = PostStatus.open;
      }
      return true;
    });
    _posts.removeWhere((id, _) => posts.contains(id));
    _students.remove(uid);
    _employers.remove(uid);
    _phones.remove(uid);
    _cvFiles.remove(uid);
    _invites.removeWhere((k, _) => k.$2 == uid || posts.contains(k.$1));
    supportMessages.removeWhere((m) => m.uid == uid);
    _supportTimes.remove(uid);
    _saved();
  }
}

class _PostRow {
  _PostRow(this.id, this.employerId, this.draft, this.createdAt);

  final String id;
  final String employerId;
  PostDraft draft;
  final DateTime createdAt;
  PostStatus status = PostStatus.open;
  int accepted = 0;
}

class _AppRow {
  _AppRow(
    this.id,
    this.postId,
    this.studentId,
    this.message,
    this.match,
    this.createdAt,
  );

  final String id;
  final String postId;
  final String studentId;
  final String message;
  final int match;
  final DateTime createdAt;
  ApplicationStatus status = ApplicationStatus.sent;
  DateTime? viewedAt;
  DateTime? decidedAt;

  /// F6: the joined CV's language; null = no CV.
  String? cvLanguage;

  /// « CV importé »: the uploaded PDF was joined instead.
  bool cvFile = false;
}

/// The backend every fake repository shares. Tests override it with their
/// own instance (`fakeBackendProvider.overrideWithValue(…)`).
final fakeBackendProvider = Provider<FakeBackend>((ref) {
  final backend = FakeBackend.seeded(
    geo: ref.watch(geoProvider),
    clock: ref.watch(clockProvider),
    nationwide: true,
  );
  final store = fakeStoreOf(ref, 'backend');
  if (store != null) backend.remember(store);
  return backend;
});
