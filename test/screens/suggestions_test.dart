import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/features/applications/student/my_applications_screen.dart';
import 'package:debrjournya/core/text/direction.dart';
import 'package:debrjournya/features/auth/data/profile_repository.dart';
import 'package:debrjournya/features/posts/employer/post_admin_screen.dart';
import 'package:debrjournya/features/posts/employer/suggestions_screen.dart';
import 'package:debrjournya/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const employer = FakeSeed.employer;
const student = FakeSeed.student;

/// C8 « Candidats suggérés »: the row on C5, the list and « Inviter à
/// postuler », the student's « Invitations » on B10 and « Visible par les
/// employeurs » on D2.
void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  final fr = lookupAppLocalizations(const Locale('fr'));

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('C5', () {
    testWidgets('« Candidats suggérés » counts them and opens C8', (
      tester,
    ) async {
      await tall(tester);
      final b = testBackend();
      final count = (await b.suggestions(employer, 'p1')).length;
      var opened = 0;
      await tester.pumpWidget(
        harness(
          PostAdminScreen(
            postId: 'p1',
            onBack: () {},
            onSeeCandidates: () {},
            onSeeSuggestions: () => opened++,
          ),
          overrides: signedInAs(employer, backend: b),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.c5Suggested), findsOneWidget);
      expect(find.text(fr.c5SuggestedCount(count)), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('c5-suggestions')));
      expect(opened, 1);
    });

    testWidgets('no row on a closed post', (tester) async {
      await tall(tester);
      final b = testBackend();
      await b.closePost(employer, 'p1');
      await tester.pumpWidget(
        harness(
          PostAdminScreen(
            postId: 'p1',
            onBack: () {},
            onSeeCandidates: () {},
            onSeeSuggestions: () {},
          ),
          overrides: signedInAs(employer, backend: b),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.c5Suggested), findsNothing);
    });
  });

  group('C8 Suggestions', () {
    Widget c8([String post = 'p1']) =>
        SuggestionsScreen(postId: post, onBack: () {});

    testWidgets('lists students with a short name and invites one', (
      tester,
    ) async {
      await tall(tester);
      final b = testBackend();
      await tester.pumpWidget(
        harness(c8(), overrides: signedInAs(employer, backend: b)),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.c8Title), findsOneWidget);
      expect(find.text(fr.c8Lead), findsOneWidget);
      expect(find.text('Yasmine B.'), findsOneWidget);
      expect(find.text('Yasmine Belkacem'), findsNothing);
      final card = find.byKey(const ValueKey('c8-$student'));
      await tester.tap(
        find.descendant(of: card, matching: find.text(fr.c8Invite)),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text(fr.c8Invited)),
        findsOneWidget,
      );
      // The short name ends with a full stop: no second one after it.
      expect(find.text('Invitation envoyée à Yasmine B.'), findsOneWidget);
      expect(
        (await tester.runAsync(() => b.myInvitations(student)))!,
        hasLength(1),
      );
    });

    // Seen on a phone (411 pt wide): a long « Libre … » pushed the button to
    // its own line and stayed squeezed to half the card. As in the mockup,
    // the text sits beside the button and wraps there.
    for (final width in [360.0, 411.0]) {
      testWidgets('« Libre … » sits beside the button at $width pt', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final b = testBackend();
        await tester.pumpWidget(
          harness(c8(), overrides: signedInAs(employer, backend: b)),
        );
        await tester.pumpAndSettle();
        final card = find.byKey(const ValueKey('c8-$student'));
        final free = tester.getRect(
          find.descendant(of: card, matching: find.textContaining('Libre')),
        );
        final button = tester.getRect(
          find.descendant(of: card, matching: find.text(fr.c8Invite)),
        );
        expect(free.top, lessThan(button.bottom));
        expect(free.bottom, greaterThan(button.top));
      });
    }

    testWidgets('empty state when nobody fits', (tester) async {
      await tall(tester);
      final b = testBackend();
      await b.closePost(employer, 'p1');
      await tester.pumpWidget(
        harness(c8(), overrides: signedInAs(employer, backend: b)),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.c8EmptyTitle), findsOneWidget);
    });

    robustnessTests('C8', c8, overrides: () => signedInAs(employer));
  });

  group('B10 invitations', () {
    testWidgets('an invitation sits on top and opens the post', (tester) async {
      await tall(tester);
      final b = testBackend();
      await b.invite(employer, 'p1', student);
      String? opened;
      await tester.pumpWidget(
        harness(
          MyApplicationsScreen(
            onOpen: (_) {},
            onSeeContact: (_) {},
            onBrowse: () {},
            onOpenInvitation: (id) => opened = id,
          ),
          overrides: signedInAs(student, backend: b),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(fr.b10InvitedBy(isolate('Café Ezzahra'))),
        findsOneWidget,
      );
      await tester.tap(find.text(fr.b10InvitationSee));
      expect(opened, 'p1');
    });
  });

  group('D2 « Visible par les employeurs »', () {
    testWidgets('a student turns it off and leaves C8', (tester) async {
      await tall(tester);
      final b = testBackend();
      await tester.pumpWidget(
        harness(
          SettingsScreen(
            role: UserRole.student,
            onEditProfile: () async {},
            onLanguage: () {},
            onSignOut: () async {},
          ),
          overrides: signedInAs(student, backend: b),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.d2Visible), findsOneWidget);
      final toggle = find.byKey(const ValueKey('d2-visible-switch'));
      expect(tester.widget<Switch>(toggle).value, isTrue);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(toggle).value, isFalse);
      final ids = (await tester.runAsync(() => b.suggestions(employer, 'p1')))!
          .map((s) => s.studentId);
      expect(ids, isNot(contains(student)));
    });

    testWidgets('employers have no such switch', (tester) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(
          SettingsScreen(
            role: UserRole.employer,
            onEditProfile: () async {},
            onLanguage: () {},
            onSignOut: () async {},
          ),
          overrides: signedInAs(employer),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.d2Visible), findsNothing);
    });
  });
}
