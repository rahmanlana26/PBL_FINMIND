import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/feature_tutorial.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/assets/app_images.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/presentation/choses_mode/pages/profile_page.dart';

/// AppBar reusable FinMind yang mendukung mode halaman utama/analitik
/// serta mode halaman sub/form (dengan tombol kembali).
class FinMindAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Mode halaman utama/analitik: menampilkan merek **FinMind**, badge semester
  /// (default `Smtr Genap`), tombol notifikasi, dan avatar profil bulat.
  const FinMindAppBar({
    super.key,
    this.title = AppConstants.appName,
    this.badgeText = AppConstants.defaultSemesterBadge,
    this.showLogo = false,
    this.showNotificationButton = true,
    this.hasUnreadNotification = false,
    this.onNotificationTap,
    this.showProfileButton = true,
    this.onProfileTap,
    this.extraActions,
    this.backgroundColor,
  }) : isSubPage = false,
       pageIcon = null,
       onBackTap = null;

  /// Mode halaman sub/form: menampilkan tombol kembali, ikon/logo opsional,
  /// judul halaman, dan tombol profil bulat opsional.
  const FinMindAppBar.subPage({
    super.key,
    required this.title,
    this.pageIcon,
    this.showLogo = false,
    this.onBackTap,
    this.showProfileButton = true,
    this.onProfileTap,
    this.extraActions,
    this.backgroundColor,
  }) : isSubPage = true,
       badgeText = null,
       showNotificationButton = false,
       hasUnreadNotification = false,
       onNotificationTap = null;

  final String title;
  final String? badgeText;
  final bool isSubPage;
  final IconData? pageIcon;
  final bool showLogo;
  final VoidCallback? onBackTap;
  final bool showNotificationButton;
  final bool hasUnreadNotification;
  final VoidCallback? onNotificationTap;
  final bool showProfileButton;
  final VoidCallback? onProfileTap;
  final List<Widget>? extraActions;
  final Color? backgroundColor;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? AppColors.background;
    const horizontalPad = AppConstants.horizontalPadding;

    return AppBar(
      backgroundColor: bgColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      leading: isSubPage
          ? Padding(
              padding: EdgeInsets.only(left: horizontalPad - 12),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                  size: 22,
                ),
                tooltip: 'Kembali',
                onPressed: onBackTap ?? () => Navigator.maybePop(context),
              ),
            )
          : null,
      leadingWidth: isSubPage ? (horizontalPad + 36) : null,
      titleSpacing: isSubPage ? 4 : horizontalPad,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLogo) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                AppImages.logo,
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
          ] else if (isSubPage && pageIcon != null) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.lightBlueBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(pageIcon, size: 17, color: AppColors.primary),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isSubPage ? 18 : 20,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
                letterSpacing: -0.2,
              ),
            ),
          ),
          if (!isSubPage && badgeText != null && badgeText!.isNotEmpty) ...[
            const SizedBox(width: 8),
            PillTag(
              label: badgeText!,
              variant: PillTagVariant.info,
              fontSize: 10.5,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
            ),
          ],
        ],
      ),
      actions: [
        ...?extraActions,
        if (!isSubPage && showNotificationButton)
          Padding(
            padding: EdgeInsets.only(
              right: showProfileButton ? 6.0 : horizontalPad,
            ),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    key: TutorialTargets.maybeOf(context)?.notifications,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 40,
                      height: 40,
                    ),
                    icon: const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.textPrimary,
                      size: 22,
                    ),
                    tooltip: 'Notifikasi',
                    onPressed:
                        onNotificationTap ??
                        () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Tidak ada pemberitahuan baru.'),
                            ),
                          );
                        },
                  ),
                  if (hasUnreadNotification)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          shape: BoxShape.circle,
                          border: Border.all(color: bgColor, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (showProfileButton)
          Padding(
            padding: EdgeInsets.only(right: horizontalPad),
            child: Center(
              child: Material(
                key: TutorialTargets.maybeOf(context)?.profile,
                color: AppColors.primaryDark,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap:
                      onProfileTap ??
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ProfilePage(),
                          ),
                        );
                      },
                  child: const Tooltip(
                    message: 'Profil Saya',
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(
                        Icons.person,
                        color: AppColors.textOnPrimary,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
