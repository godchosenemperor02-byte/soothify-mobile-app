import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:soothifyafrica/app/core/utils/pref_utils.dart';
import 'package:soothifyafrica/app/core/utils/wellness_entry.dart';
import 'package:soothifyafrica/app/data/models/library_section.dart';
import 'package:soothifyafrica/app/data/models/media_item.dart';
import 'package:soothifyafrica/app/data/models/wellness_kyc.dart';
import 'package:soothifyafrica/app/data/repositories/content_repository.dart';
import 'package:soothifyafrica/app/data/repositories/mock_content_repository.dart';
import 'package:soothifyafrica/app/modules/user/library/controller/library_controller.dart';
import 'package:soothifyafrica/app/modules/user/library/library_screen.dart';
import 'package:soothifyafrica/app/routes/app_routes.dart';
import 'package:soothifyafrica/app/widgets/coming_soon.dart';

import 'helpers.dart';

/// A library whose media shelves are published but empty — what Pilates &
/// Core looks like against the live API today, while only its articles exist.
///
/// The mock fixtures all have content, which is exactly why no test saw the
/// page draw 166 of blank under each heading and say nothing.
class _EmptyMedia extends MockContentRepository {
  @override
  Future<List<MediaItem>> getShelf(
    String query, {
    Map<String, String> filters = const {},
  }) async {
    if (query.endsWith('-articles')) {
      return super.getShelf(query, filters: filters);
    }
    return const [];
  }
}

/// Movement has content but Audio & Mindset does not — the banner has to move
/// down to the shelf that is actually empty, not stay where it first appeared.
class _AudioOnlyEmpty extends MockContentRepository {
  @override
  Future<List<MediaItem>> getShelf(
    String query, {
    Map<String, String> filters = const {},
  }) async {
    if (query == 'pilates-audio') return const [];
    return super.getShelf(query, filters: filters);
  }
}

/// The Stretch & Restore equivalent: Movement is published, Rest & Sleep is
/// not. Both libraries draw the same widgets, so this is the case that proves
/// the banner is placed by content and not by position on one page.
class _BalanceRestEmpty extends MockContentRepository {
  @override
  Future<List<MediaItem>> getShelf(
    String query, {
    Map<String, String> filters = const {},
  }) async {
    if (query == 'balance-rest') return const [];
    return super.getShelf(query, filters: filters);
  }
}

void main() {
  setUp(() async {
    PrefUtils.resetForTesting();
    SharedPreferences.setMockInitialValues({});
    // The booking gate reads the questionnaire's completion off prefs, and
    // its store asserts that init has run.
    await PrefUtils().init();
    Get.testMode = true;
  });
  tearDown(Get.reset);

  List<GetPage<dynamic>> routes() => [
        GetPage(
          name: AppRoutes.wellnessKyc,
          // Renders the track it was opened with, so a test can tell
          // Stretch & Restore's questionnaire from Pilates & Core's. A bare
          // "questionnaire" would pass even if the wrong track were passed.
          // Parsed the way WellnessKycBinding parses it: either a KycEntry or
          // a bare track, depending on the caller.
          page: () {
            final entry = switch (Get.arguments) {
              KycEntry e => e,
              WellnessTrack t => KycEntry(t),
              _ => const KycEntry(WellnessTrack.meditation),
            };
            return Text('questionnaire ${entry.track.name}');
          },
        ),
        GetPage(name: AppRoutes.booking, page: () => const Text('booking')),
        GetPage(name: AppRoutes.shell, page: () => const Text('home')),
      ];

  Future<void> mount(
    WidgetTester tester, {
    ContentRepository? repository,
    LibrarySection section = LibrarySection.meditation,
  }) async {
    useDesignFrame(tester);
    await loadAppFonts();
    Get.put<ContentRepository>(repository ?? _EmptyMedia());
    Get.lazyPut(
      () => LibraryController(
        Get.find<ContentRepository>(),
        section,
      ),
    );
    await pumpScreen(tester, const LibraryScreen(), pages: routes());
    await settleLoads(tester);
  }

  testWidgets('one banner speaks for the page, the rest agree in a line',
      (tester) async {
    await mount(tester);

    // Movement and Audio & Mindset are both empty on Pilates & Core, but the
    // card appears once — a second identical card reads as a fault.
    expect(find.byKey(const ValueKey('coming-soon-Movement')), findsOneWidget);
    expect(find.byKey(const ValueKey('coming-soon-Audio & Mindset')),
        findsNothing);
    expect(find.text('Unlocking Soon'), findsOneWidget);
    expect(find.text('Notify Me'), findsOneWidget);
    expect(find.text('Book 1-on-1'), findsOneWidget);

    expect(find.text('More guided sessions are unlocking soon.'),
        findsOneWidget);
    expect(find.text('Audio & Mindset'), findsOneWidget,
        reason: 'the heading stays; only the second card goes');
  });

  testWidgets('a shelf with content is left alone', (tester) async {
    // The stock mock fills every shelf, so nothing on this page should be
    // talking about the library arriving.
    await mount(tester, repository: MockContentRepository());

    expect(find.byType(ComingSoonBanner), findsNothing);
    expect(find.text('Unlocking Soon'), findsNothing);
  });

  testWidgets('the banner moves to whichever shelf is empty', (tester) async {
    await mount(tester, repository: _AudioOnlyEmpty());

    expect(find.byKey(const ValueKey('coming-soon-Movement')), findsNothing,
        reason: 'Movement has cards, so it has nothing to explain');
    expect(find.byKey(const ValueKey('coming-soon-Audio & Mindset')),
        findsOneWidget);
    expect(find.text('Unlocking Soon'), findsOneWidget);
  });

  // ---------------------------------------------------------------------
  // Stretch & Restore. It is the same screen with a different section, so
  // these are the cases that would catch the two drifting apart — the
  // section is picked by content and by track, never by which page it is.
  // ---------------------------------------------------------------------

  testWidgets('Stretch & Restore gets the same flow', (tester) async {
    await mount(tester, section: LibrarySection.balance);

    expect(find.byKey(const ValueKey('coming-soon-Movement')), findsOneWidget);
    expect(find.byKey(const ValueKey('coming-soon-Rest & Sleep')),
        findsNothing,
        reason: 'Rest & Sleep is the second empty shelf, so it gets the note');
    expect(find.text('Unlocking Soon'), findsOneWidget);
    expect(find.text('Notify Me'), findsOneWidget);
    expect(find.text('Book 1-on-1'), findsOneWidget);

    expect(find.text('More guided sessions are unlocking soon.'),
        findsOneWidget);
    expect(find.text('Rest & Sleep'), findsOneWidget,
        reason: 'the heading stays; only the second card goes');
    // The header and the closing promo both carry the section's name.
    expect(find.text('Stretch & Restore'), findsWidgets);
  });

  testWidgets('the banner moves on Stretch & Restore too', (tester) async {
    await mount(
      tester,
      section: LibrarySection.balance,
      repository: _BalanceRestEmpty(),
    );

    expect(find.byKey(const ValueKey('coming-soon-Movement')), findsNothing,
        reason: 'Movement has cards, so it has nothing to explain');
    expect(find.byKey(const ValueKey('coming-soon-Rest & Sleep')),
        findsOneWidget);
    expect(find.text('Unlocking Soon'), findsOneWidget);
  });

  testWidgets('Stretch & Restore books its own questionnaire', (tester) async {
    await mount(tester, section: LibrarySection.balance);

    await tester.tap(find.byKey(const ValueKey('coming-soon-book')));
    await tester.pumpAndSettle();

    // Balance's questionnaire, not Pilates & Core's: the two are gated
    // separately and sharing one would ask the wrong questions.
    expect(find.text('questionnaire balance'), findsOneWidget);
    expect(find.text('questionnaire meditation'), findsNothing);
  });

  testWidgets('the Stretch & Restore dialog goes to its own sessions',
      (tester) async {
    await mount(tester, section: LibrarySection.balance);

    await tester.tap(find.byKey(const ValueKey('coming-soon-notify')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('coming-soon-explore')));
    await tester.pumpAndSettle();

    expect(find.text('questionnaire balance'), findsOneWidget);
    expect(find.text('You’re on the List'), findsNothing);
  });

  testWidgets('Notify Me confirms and offers the live sessions', (tester) async {
    await mount(tester);

    await tester.tap(find.byKey(const ValueKey('coming-soon-notify')).first);
    await tester.pumpAndSettle();

    expect(find.text('You’re on the List'), findsOneWidget);
    expect(find.text('Explore 1-on-1 Sessions'), findsOneWidget);
    expect(find.text('Back to home page'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('coming-soon-explore')));
    await tester.pumpAndSettle();

    // Meditation's questionnaire has not been answered, so that is where the
    // booking flow starts.
    expect(find.text('questionnaire meditation'), findsOneWidget);
    expect(find.text('You’re on the List'), findsNothing,
        reason: 'the dialog closes before the route is pushed');
  });

  testWidgets('the dialog can send you home instead', (tester) async {
    await mount(tester);

    await tester.tap(find.byKey(const ValueKey('coming-soon-notify')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('coming-soon-home')));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.byType(LibraryScreen), findsNothing,
        reason: 'home replaces the stack rather than stacking on it');
  });

  testWidgets('Book 1-on-1 skips the dialog entirely', (tester) async {
    await mount(tester);

    await tester.tap(find.byKey(const ValueKey('coming-soon-book')).first);
    await tester.pumpAndSettle();

    expect(find.text('questionnaire meditation'), findsOneWidget);
    expect(find.text('You’re on the List'), findsNothing);
  });
}
