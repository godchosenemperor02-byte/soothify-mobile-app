import 'package:flutter/material.dart';

import '../../../../core/app_export.dart';
import '../../../../data/models/explore_destination.dart';
import '../../../../data/models/media_item.dart';
import '../../../../data/services/session_service.dart';
import '../../../../data/services/theme_service.dart';
import '../../../../widgets/gradient_text.dart';
import '../../../../widgets/skeleton.dart';
import 'home_tab_controller.dart';
import 'widgets/content_pills.dart';
import 'widgets/recommended_card.dart';

/// Home — Figma "Home screen/Unsigned" (1051:8496).
///
/// Built from a plugin JSON export; measured values are recorded in
/// tool/figma_export/home_spec.md. The export resolved auto-layout rather than
/// absolute positions, so this is expressed as real Columns and Rows with the
/// design's own gaps and padding.
///
/// Two things the export could not supply, both marked at their use sites:
/// artwork (no image refs came through) and anything that was a component
/// instance — the icons, and the Mood Checker card's own background fill.
class HomeTab extends GetView<HomeTabController> {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appTheme.background,
      // The splash's ambience runs until somebody actually touches Home.
      // A Listener rather than a GestureDetector: every card, tile and
      // heart on this screen already owns its own tap, and a parent
      // recognizer would lose the arena to each of them -- the pointer
      // going down is the one signal that cannot be swallowed.
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => controller.stopAmbience(),
        child: SafeArea(
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: controller.reload,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24.h, 8.h, 24.h, 32.h),
                  children: [
                    const _Header(),
                    SizedBox(height: 24.h),
                    const _MoodCheckerCard(),
                    SizedBox(height: 40.h),
                    const _ExploreSection(),
                    SizedBox(height: 40.h),
                    const _RecommendedSection(),
                    SizedBox(height: 40.h),
                    const _PopularSection(),
                  ],
                ),
              ),
              // The AI assist button is mounted app-wide in AiAssistOverlay,
              // not here: parked on Home it used to disappear the moment any
              // other screen opened.
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    // Two frames: signed in (135:518) leads with the avatar and greets by
    // name; unsigned (135:705) has neither and greets by time of day. The
    // right-hand cluster is the same in both.
    //
    // The observable, read inside the Obx below: a session ending has to
    // take the portrait and the name with it here and now. Read plainly,
    // this header kept a signed-in greeting until something else rebuilt
    // it, while Profile had already dropped to its guest state.
    return Obx(() {
      final guest = Get.find<SessionService>().role.value == null;
      return _header(context, guest);
    });
  }

  Widget _header(BuildContext context, bool guest) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (!guest) ...[
          // The portrait is the way into Settings — the frame gives the
          // profile no other entry point from this tab.
          GestureDetector(
            onTap: () => Get.toNamed(AppRoutes.settings),
            behavior: HitTestBehavior.opaque,
            child: ClipOval(
              child: CustomImageView(
                imagePath: ImageConstant.imgHomeAvatar,
                height: 44.h,
                width: 44.h,
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(width: 7.h),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (guest)
                // The frame shows "Good morning"; a fixed one would be wrong
                // for most of the day, so it follows the clock.
                Text(
                  Get.find<HomeTabController>().greeting,
                  style: CustomTextStyles.homeGreeting.copyWith(
                    color: appTheme.soothifyBlue,
                  ),
                )
              else
                Obx(
                  () => GradientText(
                    Get.find<HomeTabController>().hello,
                    gradient: appTheme.titleGradient,
                    style: CustomTextStyles.homeGreeting,
                  ),
                ),
              SizedBox(height: 1.h),
              Text(
                'home.howAreYou'.tr,
                style: CustomTextStyles.homeGreetingSub,
              ),
            ],
          ),
        ),
        // The header's right cluster is the dark-mode toggle then the bell,
        // 8 apart — the toggle was missing, and dark mode was only reachable
        // by long-pressing the bell, which nothing advertised.
        GestureDetector(
          onTap: () => Get.find<ThemeService>().toggle(context),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.h, vertical: 10.v),
            child: CustomImageView(
              imagePath: ImageConstant.icDarkMode,
              height: 24.h,
              width: 24.h,
              color: appTheme.brandDeep,
            ),
          ),
        ),
        SizedBox(width: 8.h),
        GestureDetector(
          // The bell had no action at all — a dead control on every build so
          // far. It is what opens the notification feed.
          onTap: () => Get.toNamed(AppRoutes.notifications),
          child: Container(
            width: 44.h,
            height: 44.h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: appTheme.surface,
              shape: BoxShape.circle,
              border: Border.all(color: appTheme.bellBorder, width: 0.5),
            ),
            child: CustomImageView(
              imagePath: ImageConstant.icBell,
              height: 20.h,
              width: 20.h,
              // The brand blue the dark-mode toggle beside it uses, not the
              // near-black it was drawing in — the two are one cluster and
              // the design tints them alike.
              color: appTheme.brandDeep,
            ),
          ),
        ),
      ],
    );
  }
}

class _MoodCheckerCard extends StatelessWidget {
  const _MoodCheckerCard();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.moodChecker),
      child: Container(
        // 122 in the current design, up from 88 — the body runs to three
        // lines and was being squeezed against the card's edges.
        height: 109.h,
        padding: EdgeInsets.symmetric(horizontal: 23.h),
        decoration: BoxDecoration(
          gradient: appTheme.moodCardGradient,
          borderRadius: BorderRadius.circular(8.h),
        ),
        child: Row(
          children: [
            // Straight image, not ArtworkPlaceholder: that paints a backing
            // block so a missing cover cannot blank a card, which is right
            // for artwork that fills its box but shows through a transparent
            // icon as a pale square behind it.
            CustomImageView(
              imagePath: ImageConstant.imgMoodCheckerIcon,
              height: 38.h,
              width: 38.h,
            ),
            SizedBox(width: 15.h),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('home.moodChecker'.tr, style: CustomTextStyles.homeCardTitle),
                  SizedBox(height: 2.h),
                  Text(
                    'Take a moment to check in with yourself. Be gentle and '
                    'kind, acknowledging how you truly feel.',
                    style: CustomTextStyles.homeCardBody,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            SizedBox(width: 24.h),
            CustomImageView(
              imagePath: ImageConstant.icArrowRight,
              height: 20.h,
              width: 20.h,
              color: appTheme.onPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreSection extends StatelessWidget {
  const _ExploreSection();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeTabController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('home.explore'.tr, style: CustomTextStyles.sectionTitle),
        SizedBox(height: 16.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          // Top, not centre. Centred, the one tile whose caption wraps is
          // taller than the other two and the row lifts its photo clear of
          // theirs — which is how "Book a Licensed Expert" ended up sitting
          // 7 above its neighbours.
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final destination in controller.explore)
              _ExploreTile(
                destination: destination,
                onTap: () => controller.openExplore(destination),
              ),
          ],
        ),
      ],
    );
  }
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({required this.destination, this.onTap});

  final ExploreDestination destination;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 100.h,
        child: Column(
          children: [
            // The photo is the tile: no card, no border, no badge inside a
            // box — the frame fills the 100x90 edge to edge.
            //
            // Flies into the library's header art. The tag is the
            // destination, so the three tiles can never collide.
            Hero(
              tag: 'explore-${destination.name}',
              // Covers and clips on its own, and keeps a flat block beneath
              // so a photo that is still decoding never leaves a hole.
              child: ArtworkPlaceholder(
                width: 100.h,
                height: 90.h,
                radius: 8.h,
                assetPath: destination.assetPath,
              ),
            ),
            SizedBox(height: 9.h),
            // Two lines, not one: the renamed destinations are far longer
            // than the words the frame was drawn with, and "Book a licensed
            // Expert" ellipsised to "Book a licensed Ex..." on one line.
            //
            // Two lines' worth of space whether or not the caption needs it,
            // so every tile in the row is the same height.
            SizedBox(
              height: CustomTextStyles.exploreLabelLine * 2.h,
              child: Text(
                destination.label,
                textAlign: TextAlign.center,
                style: CustomTextStyles.exploreLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendedSection extends StatelessWidget {
  const _RecommendedSection();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeTabController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "See more" sits on the heading's line, at the far end — the
        // same place every other section in the app puts its way through,
        // and where the eye already is when it has read the heading. It
        // used to sit under the last card, where it read as part of the
        // list rather than as the section's own action.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('home.recommended'.tr,
                style: CustomTextStyles.sectionTitle),
            Obx(
              () => controller.hasMoreRecommended.value
                  ? InkWell(
                      onTap: controller.seeAllRecommended,
                      child: Text('home.seeMore'.tr,
                          style: CustomTextStyles.seeAll),
                    )
                  // Only when there is more than the five shown: a link to
                  // the same five is worse than no link.
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        Obx(() {
          // Still loading: hold the rail's shape rather than leaving the
          // heading over blank space, which reads as a failed load.
          if (controller.recommended.isEmpty && controller.isLoading.value) {
            return const SkeletonShimmer(
              child: Column(
                children: [
                  Skeleton(width: 342, height: 122),
                  SizedBox(height: 8),
                  Skeleton(width: 342, height: 122),
                ],
              ),
            );
          }
          return Column(
            children: [
              for (final item in controller.recommended) ...[
                RecommendedCard(
                  item: item,
                  onHeart: () => controller.toggleHeart(item),
                  // A card opens the item; "See more" beside the heading
                  // opens the full page this row is a preview of.
                  onTap: () =>
                      controller.open(item, source: 'Recommended for you'),
                ),
                if (item != controller.recommended.last) SizedBox(height: 8.h),
              ],
            ],
          );
        }),
      ],
    );
  }
}

class _PopularSection extends StatelessWidget {
  const _PopularSection();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeTabController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('home.popular'.tr,
                style: CustomTextStyles.popularHeading),
            GestureDetector(
              onTap: controller.seeAllPopular,
              child: Text('home.seeAll'.tr, style: CustomTextStyles.seeAll),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height: 166.h,
          child: Obx(() {
            final loading =
                controller.popular.isEmpty && controller.isLoading.value;
            final rail = ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: loading ? const NeverScrollableScrollPhysics() : null,
              itemCount: loading ? 3 : controller.popular.length,
              separatorBuilder: (_, _) => SizedBox(width: 20.h),
              itemBuilder: (_, i) => loading
                  ? const Skeleton(width: 159, height: 166)
                  : _PopularCard(item: controller.popular[i]),
            );
            return loading ? SkeletonShimmer(child: rail) : rail;
          }),
        ),
      ],
    );
  }
}

class _PopularCard extends StatelessWidget {
  const _PopularCard({required this.item});

  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () =>
          Get.find<HomeTabController>().open(item, source: 'Popular Content'),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 159.h,
        height: 166.h,
        child: Stack(
          children: [
            ArtworkPlaceholder(
              width: 159.h,
              height: 166.h,
              radius: 8.h,
              assetPath: item.cover,
            ),
            Positioned(
              top: 8.h,
              left: 8.h,
              child: CategoryPill(label: item.title),
            ),
            Positioned(
              left: 8.h,
              right: 8.h,
              bottom: 8.h,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  DarkPill(
                    asset: ImageConstant.icPlay,
                    label:
                        '${item.duration.inMinutes.toString().padLeft(2, '0')}'
                        ':00',
                  ),
                  DarkPill(asset: ImageConstant.icStar, label: '4.6'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
