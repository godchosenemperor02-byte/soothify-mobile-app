import 'package:flutter/material.dart';

import '../core/app_export.dart';
import 'custom_elevated_button.dart';
import 'custom_ghost_button.dart';

/// What an empty media shelf says instead of nothing.
///
/// Pilates & Core and Stretch & Restore both open on shelves whose guided
/// video and audio have not been published yet. Those shelves used to draw a
/// blank 166 — the same height a real row takes — which read as a failed
/// load rather than as "there is nothing here yet". This fills that space
/// with what is actually true, and with the two things a member can do about
/// it in the meantime.
///
/// It sits inside the shelf, under that shelf's heading, so it disappears on
/// its own the moment the shelf has a card to show.
class ComingSoonBanner extends StatelessWidget {
  const ComingSoonBanner({
    super.key,
    required this.onNotify,
    required this.onBook,
  });

  /// "Notify Me" — the confirmation in [ComingSoonDialog].
  final VoidCallback onNotify;

  /// "Book 1-on-1" — the section's live sessions.
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.h),
      decoration: BoxDecoration(
        color: appTheme.surface,
        // The same 4% hairline every resting card takes. A banner is a card
        // here, not an alert, so it must not shout louder than the shelves
        // that will replace it.
        borderRadius: BorderRadius.circular(12.h),
        border: Border.all(color: appTheme.optionBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Glyph(asset: ImageConstant.icVideo, size: 34, icon: 16),
              SizedBox(width: 12.h),
              Expanded(
                child: Text(
                  'library.comingSoonTitle'.tr,
                  style: CustomTextStyles.comingSoonTitle,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.v),
          Text(
            'library.comingSoonBody'.tr,
            style: CustomTextStyles.comingSoonShelfBody, // CHANGED
          ),
          SizedBox(height: 16.v),
          // Side by side rather than stacked: two full-width 52s under a
          // paragraph would make the banner taller than the row it stands in
          // for. 13 on the labels, since these are card actions rather than
          // the page action [CustomTextStyles.buttonLabel]'s 16 is sized for.
          // At 14 the longer one wrapped on a 360-wide phone.
          Row(
            children: [
              Expanded(
                child: CustomElevatedButton(
                  key: const ValueKey('coming-soon-notify'),
                  text: 'library.notifyMe'.tr,
                  labelStyle: _label,
                  onPressed: onNotify,
                ),
              ),
              SizedBox(width: 10.h),
              Expanded(
                child: CustomGhostButton(
                  key: const ValueKey('coming-soon-book'),
                  text: 'library.bookOneOnOne'.tr,
                  textStyle: _label,
                  onPressed: onBook,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static TextStyle get _label =>
      CustomTextStyles.buttonLabel.copyWith(fontSize: 13.fSize);
}

/// The blue disc a media banner leads with.
///
/// Shared with [ComingSoonDialog] so the two read as the same message at two
/// sizes, rather than as a card that opens an unrelated pop-up.
class _Glyph extends StatelessWidget {
  const _Glyph({required this.asset, required this.size, required this.icon});

  final String asset;
  final double size;
  final double icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size.h,
      width: size.h,
      decoration: BoxDecoration(
        color: appTheme.brandWash,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: CustomImageView(
          imagePath: asset,
          height: icon.h,
          width: icon.h,
          color: appTheme.soothifyBlue,
        ),
      ),
    );
  }
}

/// The confirmation "Notify Me" opens.
///
/// There is no notification service to file an address with yet, so this
/// does not pretend to subscribe anyone — it confirms the intent and hands
/// over the two routes the copy promises. When a real subscription endpoint
/// exists, the call belongs here and this dialog stays as it is.
///
/// Pops with the route the member chose, or null if they dismissed it.
class ComingSoonDialog extends StatelessWidget {
  const ComingSoonDialog({super.key});

  static Future<ComingSoonChoice?> show(BuildContext context) =>
      showDialog<ComingSoonChoice>(
        context: context,
        builder: (_) => const ComingSoonDialog(),
      );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: appTheme.surface,
      insetPadding: EdgeInsets.symmetric(horizontal: 32.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.h),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24.h, 28.v, 24.h, 12.v),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: _Glyph(
                asset: ImageConstant.icBell,
                size: 56,
                icon: 26,
              ),
            ),
            SizedBox(height: 18.v),
            Text(
              'library.notifiedTitle'.tr,
              textAlign: TextAlign.center,
              style: CustomTextStyles.confirmDialogTitle,
            ),
            SizedBox(height: 12.v),
            Text(
              'library.notifiedBody'.tr,
              textAlign: TextAlign.center,
              style: CustomTextStyles.confirmDialogBody,
            ),
            SizedBox(height: 24.v),
            CustomElevatedButton(
              key: const ValueKey('coming-soon-explore'),
              text: 'library.exploreSessions'.tr,
              onPressed: () =>
                  Navigator.of(context).pop(ComingSoonChoice.sessions),
            ),
            SizedBox(height: 4.v),
            // A link, not a second button: the dialog has one action, and
            // going home is the way out of it rather than an alternative to
            // it.
            TextButton(
              key: const ValueKey('coming-soon-home'),
              onPressed: () => Navigator.of(context).pop(ComingSoonChoice.home),
              child: Text(
                'library.backToHome'.tr,
                style: CustomTextStyles.seeAll,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the member chose in [ComingSoonDialog].
enum ComingSoonChoice { sessions, home }
