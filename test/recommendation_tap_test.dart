import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:soothifyafrica/app/core/utils/pref_utils.dart';
import 'package:soothifyafrica/app/data/models/media_item.dart';
import 'package:soothifyafrica/app/data/repositories/content_repository.dart';
import 'package:soothifyafrica/app/data/repositories/mock_content_repository.dart';
import 'package:soothifyafrica/app/modules/user/recommendation/controller/recommendation_controller.dart';
import 'package:soothifyafrica/app/modules/user/recommendation/recommendation_screen.dart';
import 'package:soothifyafrica/app/modules/user/shell/tabs/widgets/recommended_card.dart';
import 'package:soothifyafrica/app/routes/app_routes.dart';

import 'helpers.dart';

/// A card on the full "Recommended for you" page opens its item.
///
/// The page Home's "See more" leads to lists the same [RecommendedCard] the
/// row does — but it built them without an `onTap`. The card draws that as a
/// `GestureDetector` with a null handler, which registers no recogniser at
/// all, so every card here was visible, tappable-looking and completely
/// inert: tapping one did nothing whatsoever, and said nothing about why.
void main() {
  setUp(() {
    PrefUtils.resetForTesting();
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(Get.reset);

  testWidgets('tapping a card opens the player', (tester) async {
    useDesignFrame(tester);
    await loadAppFonts();

    Map<String, dynamic>? opened;
    Get.put<ContentRepository>(MockContentRepository());
    Get.put(RecommendationController(Get.find<ContentRepository>()));

    await pumpScreen(
      tester,
      const RecommendationScreen(),
      pages: [
        GetPage(
          name: AppRoutes.media,
          page: () {
            opened = Map<String, dynamic>.from(Get.arguments as Map);
            return const Text('player');
          },
        ),
      ],
    );
    // The mock answers after a deliberate delay.
    await settleLoads(tester);

    expect(find.byType(RecommendedCard), findsWidgets);
    await tester.tap(find.byType(RecommendedCard).first);
    await tester.pumpAndSettle();

    expect(find.text('player'), findsOneWidget,
        reason: 'the card did not open anything');
    // The item that was tapped, not merely some route.
    expect((opened?['item'] as MediaItem?)?.title, 'Mindfulness');
    // The heading the player's header prints, worded as Home's row does.
    expect(opened?['source'], 'Recommended for you');
  });
}
