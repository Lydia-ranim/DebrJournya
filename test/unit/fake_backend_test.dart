import 'dart:io';

import 'package:debrjournya/core/backend/errors.dart';
import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/geo/geo.dart';
import 'package:debrjournya/core/matching/schedule.dart';
import 'package:debrjournya/features/applications/domain/application.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/student/domain/student_profile.dart';
import 'package:flutter_test/flutter_test.dart';

final geo = Geo.parse(File('assets/data/communes.json').readAsStringSync());

/// Thursday 5 Nov 2026, 10:00 — the mockups' dates (12–14 nov.) are ahead.
final now = DateTime(2026, 11, 5, 10);

PostDraft draft({
  PostKind kind = PostKind.mission,
  bool paid = true,
  String description = 'Aider en salle pendant le service du soir.',
  Schedule? schedule,
  int places = 1,
}) => PostDraft(
  kind: kind,
  title: 'Renfort en salle',
  category: PostCategory.service,
  paid: paid,
  payAmount: paid ? 1500 : null,
  payUnit: paid ? PayUnit.service : null,
  schedule:
      schedule ?? const Schedule.recurring(days: 96, start: 480, end: 840),
  communeId: 123,
  address: 'Batna centre',
  places: places,
  skills: const ['service'],
  description: description,
);

void main() {
  late FakeBackend db;
  setUp(() => db = FakeBackend.seeded(geo: geo, clock: () => now));

  const me = FakeSeed.student;
  const cafe = FakeSeed.employer;
  const missions = FeedQuery(kind: PostKind.mission);

  group('feed', () {
    test(
      'a student in Annaba gets no Batna suggestions; « Tout » shows them',
      () async {
        const far = 'annaba-student';
        await db.saveStudent(
          far,
          const StudentProfile(
            fullName: 'Nour Test',
            university: 'annaba',
            field: 'info',
            year: 'l2',
            communeId: 842, // Annaba, ~200 km from the Batna samples
            phone: '+213661000009',
            onboarded: true,
          ),
        );
        for (final kind in PostKind.values) {
          final forYou = FeedQuery(kind: kind);
          expect(await db.feed(far, forYou), isEmpty, reason: kind.name);
        }
        // « Tout » and its search: every post, wherever it is.
        const all = FeedQuery(kind: PostKind.mission, forYou: false);
        expect(await db.feed(far, all), isNotEmpty);
        expect(
          await db.feed(far, all.copyWith(search: 'Batna'), communes: [123]),
          isNotEmpty,
        );
        // The Batna student still gets suggestions.
        expect(await db.feed(me, missions), isNotEmpty);
      },
    );

    test('a post without a description is published', () async {
      final id = await db.createPost(cafe, draft(description: ''));
      final post = (await db.post(me, id))!;
      expect(post.description, '');
    });

    test(
      '« Pour toi » hides posts outside my free slots, best match first',
      () async {
        final forYou = await db.feed(me, missions);
        final all = await db.feed(me, missions.copyWith(forYou: false));
        expect(forYou, isNotEmpty);
        expect(forYou.length, lessThan(all.length));
        expect(forYou.every((p) => p.matchingCells > 0), isTrue);
        final scores = forYou.map((p) => p.match!).toList();
        expect(scores, [...scores]..sort((a, b) => b.compareTo(a)));
        expect(forYou.first.title, 'Serveur·se en café');
      },
    );

    test(
      '« Tout » is newest first and never shows closed or past posts',
      () async {
        final all = await db.feed(
          me,
          const FeedQuery(kind: PostKind.job, forYou: false),
        );
        final dates = all.map((p) => p.createdAt).toList();
        expect(dates, [...dates]..sort((a, b) => b.compareTo(a)));
        expect(all.any((p) => p.status != PostStatus.open), isFalse);
        var clock = now;
        final later = FakeBackend.seeded(geo: geo, clock: () => clock);
        clock = DateTime(2027, 3, 1);
        final events = await later.feed(
          me,
          const FeedQuery(kind: PostKind.event, forYou: false),
        );
        expect(events, isEmpty, reason: 'every seeded event date is over');
      },
    );

    test('search matches title, description, employer or commune', () async {
      Future<List<String>> search(
        String q, [
        List<int> communes = const [],
      ]) async => [
        for (final p in await db.feed(
          me,
          missions.copyWith(forYou: false, search: q),
          communes: communes,
        ))
          p.title,
      ];
      expect(await search('serveur'), ['Serveur·se en café']);
      expect(await search('EZZAHRA'), hasLength(2));
      expect(await search('soldes'), ['Caissier·ère, boutique de vêtements']);
      expect(await search('zzz', [171]), [
        'Caissier·ère, boutique de vêtements',
      ]);
      expect(await search('100%'), isEmpty);
    });

    test('a student without a profile sees « Tout » without match', () async {
      final all = await db.feed('nobody', missions.copyWith(forYou: false));
      expect(all, isNotEmpty);
      expect(all.every((p) => p.match == null && p.distanceKm == null), isTrue);
      expect(await db.feed('nobody', missions), isEmpty);
    });
  });

  group('posts', () {
    test('a free employer may have 3 open posts', () async {
      expect(
        (await db.myPosts(cafe)).where((p) => p.status == PostStatus.open),
        hasLength(2),
      );
      await db.createPost(cafe, draft());
      await expectLater(
        db.createPost(cafe, draft()),
        throwsA(isA<PostLimitException>()),
      );
      final mine = await db.myPosts(cafe);
      await db.closePost(
        cafe,
        mine.firstWhere((p) => p.status == PostStatus.open).id,
      );
      await db.createPost(cafe, draft());
    });

    test('unpaid posts are events from verified employers only', () async {
      await expectLater(
        db.createPost(
          FakeSeed.unverifiedEmployer,
          draft(kind: PostKind.event, paid: false),
        ),
        throwsA(isA<UnpaidNeedsVerificationException>()),
      );
      await expectLater(
        db.createPost(cafe, draft(paid: false)),
        throwsA(isA<ServerException>()),
      );
      await db.createPost(cafe, draft(kind: PostKind.event, paid: false));
    });

    test(
      'contact details, past dates and a missing profile are refused',
      () async {
        await expectLater(
          db.createPost(
            cafe,
            draft(description: 'Appelle-moi au 0661 23 45 67 !'),
          ),
          throwsA(isA<ContactInfoException>()),
        );
        final past = Schedule.once(
          date: DateTime(2026, 11, 4),
          start: 480,
          end: 600,
        );
        await expectLater(
          db.createPost(cafe, draft(schedule: past)),
          throwsA(isA<PostInPastException>()),
        );
        await expectLater(
          db.createPost('nobody', draft()),
          throwsA(isA<ProfileIncompleteException>()),
        );
      },
    );

    test('closing is the only change and only once', () async {
      final id = await db.createPost(cafe, draft());
      await db.closePost(cafe, id);
      await expectLater(
        db.closePost(cafe, id),
        throwsA(isA<ServerException>()),
      );
      expect(
        (await db.post(me, id)),
        isNull,
        reason: 'closed and never applied to',
      );
    });

    test(
      'available students: onboarded, within 10 km, free at those hours',
      () async {
        expect(await db.availableStudents(cafe, draft()), greaterThan(0));
        final night = draft(
          schedule: const Schedule.recurring(days: 1, start: 1380, end: 300),
        );
        expect(await db.availableStudents(cafe, night), 0);
        expect(
          await db.availableStudents(me, draft()),
          0,
          reason: 'students get no count',
        );
      },
    );
  });

  group('applications', () {
    Future<Post> serveur() async => (await db.feed(
      me,
      missions,
    )).firstWhere((p) => p.title == 'Serveur·se en café');

    test('apply once, with a clean message, keeps the feed match', () async {
      final post = await serveur();
      await expectLater(
        db.apply(me, post.id, 'Écris-moi sur insta @yasmine'),
        throwsA(isA<ContactInfoException>()),
      );
      await db.apply(me, post.id, 'Disponible tous les week-ends.');
      await expectLater(
        db.apply(me, post.id, ''),
        throwsA(isA<AlreadyAppliedException>()),
      );
      final mine = await db.myApplications(me);
      final sent = mine.firstWhere((a) => a.postId == post.id);
      expect(sent.status, ApplicationStatus.sent);
      expect(sent.match, post.match);
      expect((await db.post(me, post.id))!.applied, isTrue);
    });

    test('closed, full posts and unfinished profiles are refused', () async {
      final post = await serveur();
      await expectLater(
        db.apply('nobody', post.id, ''),
        throwsA(isA<ProfileIncompleteException>()),
      );
      final id = await db.createPost(cafe, draft(places: 1));
      await db.apply(FakeSeed.otherStudent, id, '');
      final app = (await db.applicants(cafe, postId: id)).single;
      await db.decide(cafe, app.id, accept: true);
      expect((await db.post(cafe, id))!.status, PostStatus.filled);
      await expectLater(
        db.apply(me, id, ''),
        throwsA(isA<PostNotOpenException>()),
      );
      await db.closePost(cafe, post.id);
      await expectLater(
        db.apply(me, post.id, ''),
        throwsA(isA<PostNotOpenException>()),
      );
    });

    test('status flow and contact reveal', () async {
      final post = await serveur();
      await db.apply(me, post.id, '');
      final app = (await db.applicants(
        cafe,
        postId: post.id,
      )).firstWhere((a) => a.studentId == me);
      expect(await db.contact(me, app.id), isNull);
      await db.markViewed(cafe, app.id);
      await db.decide(cafe, app.id, accept: true);
      await expectLater(
        db.decide(cafe, app.id, accept: false),
        throwsA(isA<ServerException>()),
      );
      final employerSide = await db.contact(cafe, app.id);
      final studentSide = await db.contact(me, app.id);
      expect(employerSide!.phone, '+213661234567');
      expect(employerSide.name, 'Yasmine Belkacem');
      expect(studentSide!.name, 'Café Ezzahra');
      expect(await db.contact(FakeSeed.otherStudent, app.id), isNull);
    });

    test('accepting a full post fails', () async {
      final id = await db.createPost(cafe, draft(places: 1));
      await db.apply(me, id, '');
      await db.apply(FakeSeed.otherStudent, id, '');
      final apps = await db.applicants(cafe, postId: id);
      await db.decide(cafe, apps[0].id, accept: true);
      await expectLater(
        db.decide(cafe, apps[1].id, accept: true),
        throwsA(isA<PostNotOpenException>()),
      );
    });
  });

  test('offline: every call fails with NoConnectionException', () async {
    db.offline = true;
    await expectLater(
      db.feed(me, missions),
      throwsA(isA<NoConnectionException>()),
    );
    await expectLater(db.student(me), throwsA(isA<NoConnectionException>()));
  });

  test('deleting an account removes its rows', () async {
    await db.deleteAccount(me);
    expect(await db.student(me), isNull);
    expect(await db.myApplications(me), isEmpty);
    await db.deleteAccount(cafe);
    expect(await db.myPosts(cafe), isEmpty);
    expect((await db.applicants(cafe)), isEmpty);
  });

  test(
    'an accepted student who deletes their account frees the place',
    () async {
      for (final p in await db.myPosts(cafe)) {
        if (p.status != PostStatus.closed) await db.closePost(cafe, p.id);
      }
      final post = await db.createPost(cafe, draft());
      await db.apply(me, post, '');
      final app = (await db.applicants(cafe, postId: post)).single;
      await db.decide(cafe, app.id, accept: true);
      expect((await db.post(cafe, post))!.status, PostStatus.filled);
      await db.deleteAccount(me);
      final after = (await db.post(cafe, post))!;
      expect((after.acceptedCount, after.status), (0, PostStatus.open));
    },
  );
  group('F4 edit a post (parity: rules.sql 35.x, 79.x, 83.1)', () {
    Future<String> fresh({int places = 2}) async {
      for (final p in await db.myPosts(cafe)) {
        if (p.status != PostStatus.closed) await db.closePost(cafe, p.id);
      }
      return db.createPost(cafe, draft(places: places));
    }

    PostDraft edited({
      Schedule? schedule,
      int places = 2,
      String description = 'Aider en salle, service du soir et du week-end.',
      PostKind kind = PostKind.mission,
    }) => draft(
      schedule: schedule,
      places: places,
      description: description,
      kind: kind,
    );

    test('text and places change; the type never does', () async {
      final id = await fresh();
      await db.updatePost(cafe, id, edited(places: 3, kind: PostKind.job));
      final p = (await db.post(cafe, id))!;
      expect(p.description, 'Aider en salle, service du soir et du week-end.');
      expect(p.places, 3);
      expect(p.kind, PostKind.mission);
    });

    test('nobody else edits it; no phone number; no past date', () async {
      final id = await fresh();
      await db.updatePost('someone-else', id, edited(places: 9));
      expect((await db.post(cafe, id))!.places, 2);
      await expectLater(
        db.updatePost(
          cafe,
          id,
          edited(description: 'Appelle le 0661 23 45 67'),
        ),
        throwsA(isA<ContactInfoException>()),
      );
      await expectLater(
        db.updatePost(
          cafe,
          id,
          edited(
            schedule: Schedule.once(
              date: now.subtract(const Duration(days: 3)),
              start: 480,
              end: 600,
            ),
          ),
        ),
        throwsA(isA<PostInPastException>()),
      );
    });

    test('someone accepted: hours and pay stay, places >= accepted; '
        'the status follows the places', () async {
      final id = await fresh(places: 1);
      await db.apply(me, id, '');
      final app = (await db.applicants(cafe, postId: id)).single;
      await db.decide(cafe, app.id, accept: true);
      expect((await db.post(cafe, id))!.status, PostStatus.filled);
      await expectLater(
        db.updatePost(
          cafe,
          id,
          edited(
            places: 1,
            schedule: const Schedule.recurring(days: 96, start: 540, end: 840),
          ),
        ),
        throwsA(isA<PostHasAcceptedException>()),
      );
      await expectLater(
        db.updatePost(cafe, id, edited(places: 0)),
        throwsA(isA<PlacesBelowAcceptedException>()),
      );
      await db.updatePost(cafe, id, edited(places: 2));
      expect((await db.post(cafe, id))!.status, PostStatus.open);
      await db.updatePost(cafe, id, edited(places: 1));
      expect((await db.post(cafe, id))!.status, PostStatus.filled);
    });

    test('a closed post cannot change', () async {
      final id = await fresh();
      await db.closePost(cafe, id);
      await expectLater(
        db.updatePost(cafe, id, edited()),
        throwsA(isA<PostNotOpenException>()),
      );
    });
  });
}
