import 'package:flutter/material.dart';

import '../../../core/app_export.dart';
import '../../../widgets/content_search_row.dart';
import '../../../widgets/coming_soon.dart';
import '../../../data/models/library_section.dart';
import '../../../data/models/media_item.dart';
import '../../../widgets/skeleton.dart';
import '../discovery/widgets/discovery_card.dart';
import 'controller/library_controller.dart';

/// Meditation and Balance — Figma 135:11744 and 135:20551.
///
/// Structurally the same frame: a search field, then shelves of cover cards
/// under a heading with a See All link. The card itself is the Discovery card,
/// which the two frames reuse verbatim.
class LibraryScreen extends GetView<LibraryController> {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            padding: EdgeInsets.fromLTRB(24.h, 17.v, 24.h, 32.v),
            children: [
              _Header(title: controller.section.title),
              SizedBox(height: 27.v),
              Obx(
                () => ContentSearchRow(
                  hint: controller.section.searchHint,
                  filterCount: controller.filters.value.count,
                  onSearch: controller.openSearch,
                  // The real filter — it had no action at all.
                  onFilters: controller.openFilters,
                ),
              ),
              SizedBox(height: 27.v),
              // Rendered in the frame's own order: the blocks are not all
              // shelves, and Meditation interleaves a card between two of them.
              Obx(
                () {
                  // Which empty shelf carries the banner. The message is the
                  // same for every empty shelf, so repeating the whole card
                  // under each heading reads as a rendering fault; the first
                  // one speaks for the page and the rest say it in a line.
                  //
                  // Decided here rather than inside _Shelf because only the
                  // page knows the order of its blocks.
                  final unpublished = controller.section.shelves
                      .where((s) =>
                          (controller.shelves[s.title] ?? const []).isEmpty)
                      .toList();
                  final lead = unpublished.isEmpty
                      ? null
                      : unpublished.first.title;

                  return Column(
                    children: [
                      for (final block in controller.section.blocks) ...[
                        switch (block) {
                          LibraryShelf() => _Shelf(
                            title: block.title,
                            items: controller.shelves[block.title] ?? const [],
                            leads: block.title == lead,
                          ),
                          LibraryFeature() => _FeatureCard(block: block),
                          LibraryArticles() => const _Articles(),
                          LibraryPromo() => _PromoCard(block: block),
                        },
                        SizedBox(height: 32.v),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: Get.back,
          child: CustomImageView(
            imagePath: ImageConstant.icBack,
            height: 18.h,
            width: 18.h,
            color: appTheme.textPrimary,
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: CustomTextStyles.appBarTitle,
          ),
        ),
        // The design puts a filter glyph here; artwork was not exported.
        // The section's own art, matching its Explore tile on Home — and the
        // other end of that tile's flight.
        Hero(
          tag: 'explore-${Get.find<LibraryController>().section.id}',
          // A photograph now, like the tile it flies in from — clipped, since
          // a hard-cornered photo at this size reads as a stray thumbnail.
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6.h),
            child: CustomImageView(
              imagePath: Get.find<LibraryController>().section.artPath,
              height: 28.h,
              width: 28.h,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ],
    );
  }
}

class _Shelf extends StatelessWidget {
  const _Shelf({
    required this.title,
    required this.items,
    this.leads = false,
  });

  final String title;
  final List<MediaItem> items;

  /// Whether this is the first shelf on the page with nothing on it.
  ///
  /// One shelf explains the empty library in full; the others only say the
  /// same thing is still coming. Two identical cards stacked under two
  /// headings looked like a bug rather than a message.
  final bool leads;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LibraryController>();
    // Nothing on the shelf and nothing filtered out: the library has not
    // been published yet. "See All" would open the same nothing on another
    // page, so it goes with the row it was leading to.
    final unpublished = items.isEmpty &&
        !controller.isLoading.value &&
        controller.filters.value.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CustomTextStyles.shelfHeading,
              ),
            ),
            if (!unpublished)
              InkWell(
                onTap: () => controller.openShelf(title),
                child: Text('common.seeAll'.tr, style: CustomTextStyles.seeAll),
              ),
          ],
        ),
        SizedBox(height: 16.v),
        // Still loading: hold the shelf's shape rather than collapsing it,
        // so the page does not jump when the cards land.
        if (items.isEmpty && controller.isLoading.value)
          SizedBox(
            height: 166.v,
            child: SkeletonShimmer(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 3,
                separatorBuilder: (_, _) => SizedBox(width: 20.h),
                itemBuilder: (_, _) =>
                    const Skeleton(width: 159, height: 166),
              ),
            ),
          )
        // A filter can empty a shelf outright. Without this the heading sits
        // over 166 of blank and reads as a failed load.
        else if (items.isEmpty && !controller.filters.value.isEmpty)
          SizedBox(
            height: 166.v,
            child: Text(
              'library.noMatches'.tr,
              style: CustomTextStyles.emptyStateBody,
            ),
          )
        // Nothing filtered, nothing on the shelf: the library has not been
        // published yet. The first such shelf says so in full and offers the
        // two things that are live today — a reminder and a 1-on-1 session.
        // This used to fall through to the row below and draw an empty 166,
        // which is what made the page look broken rather than pending.
        else if (items.isEmpty && leads)
          ComingSoonBanner(
            // Named by its shelf, so a test can point at the one it means.
            key: ValueKey('coming-soon-$title'),
            onNotify: () => controller.notifyMe(context),
            onBook: controller.openSessions,
          )
        // The rest of the empty shelves only need to agree with it. A card
        // here would repeat the same headline and the same two buttons a
        // second time, which reads as a fault rather than as a message.
        else if (items.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 8.v),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'library.moreUnlocking'.tr,
                style: CustomTextStyles.emptyStateBody
                    .copyWith(color: appTheme.textSecondary),
              ),
            ),
          )
        else
          SizedBox(
            height: 166.v,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (_, _) => SizedBox(width: 20.h),
              itemBuilder: (context, i) => DiscoveryCard(
                item: items[i],
                onTap: () => controller.open(items[i]),
              ),
            ),
          ),
      ],
    );
  }
}

/// The Sleep Stories block — a section heading over one wide card.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.block});

  final LibraryFeature block;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LibraryController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(block.heading, style: CustomTextStyles.shelfHeading),
        SizedBox(height: 16.v),
        InkWell(
          onTap: () => controller.openShelf(block.heading),
          borderRadius: BorderRadius.circular(12.h),
          child: Container(
            height: 122.v,
            padding: EdgeInsets.symmetric(horizontal: 12.h),
            decoration: BoxDecoration(
              color: appTheme.surface,
              borderRadius: BorderRadius.circular(12.h),
              // #000000 at 5% — at full strength this draws a black box.
              border: Border.all(color: appTheme.cardBorder),
            ),
            child: Row(
              children: [
                CustomImageView(
                  imagePath: block.asset,
                  height: 92.h,
                  width: 92.h,
                  radius: BorderRadius.circular(6.h),
                ),
                SizedBox(width: 16.h),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(block.title, style: CustomTextStyles.featureTitle),
                      SizedBox(height: 2.v),
                      Text(block.body, style: CustomTextStyles.featureBody),
                    ],
                  ),
                ),
                SizedBox(width: 9.h),
                CustomImageView(
                  imagePath: ImageConstant.icArrowRight,
                  height: 16.h,
                  width: 16.h,
                  color: appTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The closing sessions promo. No heading, smaller icon, radius 8.
class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.block});

  final LibraryPromo block;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LibraryController>();
    return InkWell(
      onTap: controller.openSessions,
      borderRadius: BorderRadius.circular(8.h),
      child: Container(
        height: 122.v,
        padding: EdgeInsets.symmetric(horizontal: 16.h),
        decoration: BoxDecoration(
          color: appTheme.surface,
          borderRadius: BorderRadius.circular(8.h),
          border: Border.all(color: appTheme.cardBorder),
        ),
        child: Row(
          children: [
            CustomImageView(
              imagePath: block.asset,
              height: block.iconSize.h,
              width: block.iconSize.h,
            ),
            SizedBox(width: 21.h),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(block.title, style: CustomTextStyles.promoTitle),
                  SizedBox(height: 2.v),
                  Text(block.body, style: CustomTextStyles.promoBody),
                ],
              ),
            ),
            SizedBox(width: 16.h),
            CustomImageView(
              imagePath: ImageConstant.icArrowRight,
              height: 24.h,
              width: 24.h,
              color: appTheme.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

/// The Articles shelf — two pieces side by side, cover above the title,
/// and a See All for the rest.
class _Articles extends StatelessWidget {
  const _Articles();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final articles = Get.find<LibraryController>().articles;
      // Nothing written for this section yet: the heading would announce
      // an empty row.
      if (articles.isEmpty) return const SizedBox.shrink();
      // Two, as the frames draw it. Every article used to go into the one
      // Row, so a library with three squeezed three into the width of two
      // and each cover shrank to fit. The rest are a See All away.
      return _list(articles.take(shown).toList());
    });
  }

  /// How many sit side by side. The rest are on the See All page.
  static const shown = 2;

  Widget _list(List<MediaItem> articles) {
    final controller = Get.find<LibraryController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The same heading row as every other shelf. The original frames
        // drew none here, which read as broken beside shelves that had one
        // -- and left no way to reach the third article at all.
        Row(
          children: [
            Expanded(
              child: Text('library.articles'.tr, style: CustomTextStyles.sectionTitle),
            ),
            GestureDetector(
              onTap: controller.openArticles,
              child: Text('common.seeAll'.tr, style: CustomTextStyles.seeAll),
            ),
          ],
        ),
        SizedBox(height: 16.v),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final article in articles) ...[
              Expanded(
                child: InkWell(
                  onTap: () =>
                      Get.toNamed(AppRoutes.article, arguments: article),
                  borderRadius: BorderRadius.circular(8.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The same shape as every other media card.
                      //
                      // An AspectRatio rather than a height, because the
                      // width here comes from Expanded and is whatever two
                      // cards and a gap leave of the screen. A fixed
                      // `136.v` against that was a landscape rectangle on
                      // a 375 phone and a different rectangle on every
                      // other size -- and it scaled by height while the
                      // width scaled by width, so the shape drifted with
                      // the device as well.
                      AspectRatio(
                        aspectRatio: DiscoveryCard.aspect,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8.h),
                          child: CustomImageView(
                            imagePath: article.cover,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      SizedBox(height: 12.v),
                      Text(
                        article.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: CustomTextStyles.articleCardTitle,
                      ),
                    ],
                  ),
                ),
              ),
              if (article != articles.last) SizedBox(width: 16.h),
            ],
          ],
        ),
      ],
    );
  }
}
