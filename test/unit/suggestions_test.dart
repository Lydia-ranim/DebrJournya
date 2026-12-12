import 'package:debrjournya/core/backend/errors.dart';
import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/geo/geo.dart';
import 'package:debrjournya/core/matching/match.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/posts/domain/suggestion.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const employer = FakeSeed.employer;
const student = FakeSeed.student;

/// C8 « Candidats suggérés » and the invitations (fake backend, same rules
/// as `post_suggestions` / `invitations` in SQL).
void main() {
  group('suggestions', () {
    test('near, free on the slots, not applied, best match first', () async {
      final b = testBackend();
      final list = await b.suggestions(employer, 'p1');
      final ids = list.map((s) => s.studentId).toList();
      expect(ids, contains(student));
      // Sara and Amine already applied to p1 (C6 shows them instead).
      expect(ids, isNot(contains(FakeSeed.otherStudent)));
      expect(ids, isNot(contains('seed-amine')));
      for (var i = 1; i < list.length; i++) {
        expect(list[i - 1].match, greaterThanOrEqualTo(list[i].match));
      }
      final post = testGeo.commune(FakeSeed.batna)!;
      for (final s in list) {
        expect(
          Geo.km(post, testGeo.commune(s.communeId)!),
          lessThanOrEqualTo(feedMaxKm),
        );
        expect(s.matchingCells, isNot(0));
      }
    });

    test('only a first name and initial leave the server', () async {
      final list = await testBackend().suggestions(employer, 'p1');
      final yasmine = list.singleWhere((s) => s.studentId == student);
      expect(yasmine.shortName, 'Yasmine B.');
      expect(SuggestedStudent.shorten('Lina'), 'Lina');
      expect(SuggestedStudent.shorten('  hichem  aït ali '), 'hichem A.');
    });

    test('a student who turned « Visible » off is left out', () async {
      final b = testBackend();
      final me = (await b.student(student))!;
      await b.saveStudent(student, me.copyWith(visibleToEmployers: false));
      final ids = (await b.suggestions(employer, 'p1')).map((s) => s.studentId);
      expect(ids, isNot(contains(student)));
    });

    test(
      'nothing for someone else’s post, a closed one or a student',
      () async {
        final b = testBackend();
        expect(await b.suggestions(FakeSeed.unverifiedEmployer, 'p1'), isEmpty);
        expect(await b.suggestions(student, 'p1'), isEmpty);
        await b.closePost(employer, 'p1');
        expect(await b.suggestions(employer, 'p1'), isEmpty);
      },
    );
  });

  group('invitations', () {
    test('an invited student sees it until they apply', () async {
      final b = testBackend();
      await b.invite(employer, 'p1', student);
      await b.invite(employer, 'p1', student); // twice: kept once
      final mine = await b.myInvitations(student);
      expect(mine, hasLength(1));
      expect(mine.single.postId, 'p1');
      expect(mine.single.employerName, 'Café Ezzahra');
      expect(
        (await b.suggestions(
          employer,
          'p1',
        )).singleWhere((s) => s.studentId == student).invited,
        isTrue,
      );
      await b.apply(student, 'p1', '');
      expect(await b.myInvitations(student), isEmpty);
    });

    test('only students C8 shows may be invited', () async {
      final b = testBackend();
      // Sara applied already; another employer's post is out of reach.
      await expectLater(
        b.invite(employer, 'p1', FakeSeed.otherStudent),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        b.invite(FakeSeed.unverifiedEmployer, 'p1', student),
        throwsA(isA<ServerException>()),
      );
      expect(await b.myInvitations(FakeSeed.otherStudent), isEmpty);
    });

    test('deleting the account removes its invitations', () async {
      final b = testBackend();
      await b.invite(employer, 'p1', student);
      await b.deleteAccount(employer);
      expect(await b.myInvitations(student), isEmpty);
    });
  });

  group('nationwide sample data (the app without env/dev.json)', () {
    FakeBackend nation() => FakeBackend.seeded(
      geo: testGeo,
      clock: () => testNow,
      nationwide: true,
    );

    test('tests keep the Batna data only', () async {
      final posts = await testBackend().feed(
        student,
        const FeedQuery(kind: PostKind.job, forYou: false),
      );
      for (final p in posts) {
        expect(testGeo.commune(p.communeId)!.wilaya, 5); // Batna
      }
    });

    test('« Tout » shows posts from many wilayas', () async {
      final b = nation();
      final wilayas = <int>{};
      for (final kind in PostKind.values) {
        for (final p in await b.feed(
          student,
          FeedQuery(kind: kind, forYou: false),
        )) {
          wilayas.add(testGeo.commune(p.communeId)!.wilaya);
        }
      }
      expect(wilayas.length, greaterThanOrEqualTo(10));
    });

    test('« Pour toi » stays near the student’s commune', () async {
      final b = nation();
      // seed-nat-5: Yacine, Oran, free on weekend mornings and afternoons.
      const oranStudent = 'seed-nat-5';
      final here = testGeo.commune(FakeNation.oran)!;
      final near = <Post>[];
      for (final kind in PostKind.values) {
        near.addAll(
          await b.feed(oranStudent, FeedQuery(kind: kind, forYou: true)),
        );
      }
      expect(near, isNotEmpty);
      for (final p in near) {
        expect(
          Geo.km(here, testGeo.commune(p.communeId)!),
          lessThanOrEqualTo(feedMaxKm),
        );
      }
    });

    test('an employer in Alger gets suggestions from Alger', () async {
      final b = nation();
      final posts = await b.myPosts('seed-alg-cafe');
      final weekend = posts.firstWhere((p) => p.title.contains('week-end'));
      final list = await b.suggestions('seed-alg-cafe', weekend.id);
      expect(list, isNotEmpty);
      for (final s in list) {
        expect(testGeo.commune(s.communeId)!.wilaya, 16);
      }
    });

    test('every sample row is valid', () async {
      final b = nation();
      for (final kind in PostKind.values) {
        for (final p in await b.feed(
          student,
          FeedQuery(kind: kind, forYou: false),
        )) {
          expect(testGeo.commune(p.communeId), isNotNull, reason: p.title);
          expect(
            p.paid ? p.payAmount != null : p.kind == PostKind.event,
            isTrue,
            reason: p.title,
          );
          expect(p.schedule.isPast(testNow), isFalse, reason: p.title);
        }
      }
    });
  });
}
