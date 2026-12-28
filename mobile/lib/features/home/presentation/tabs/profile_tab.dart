import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/locale_provider.dart';
import '../../../../core/parking_service.dart';
import '../../../../core/theme_provider.dart';
import '../../../../core/user_state_service.dart';
import '../../../../shared/theme/app_theme.dart';

/// Exact "Profile" screen matching attached screenshot:
/// - Bold "Profile" header
/// - User card with grey avatar, bold name, "Welcome to ParkSync", circular edit pencil button
/// - Group 1 card: My Bookings ("View your past orders"), Manage Vehicles, Saved Locations, Vehicle Sharing
/// - Group 2 card: Contact Us, Terms & Conditions, Privacy Policy, Frequently Asked Questions (FAQ)
/// - Red "Log out" action row
class ProfileTab extends StatelessWidget {
  final List<ParkingLotItem> spots;
  final ValueChanged<int> onSwitchTab;
  final VoidCallback? onReplayTour;

  const ProfileTab({
    super.key,
    required this.spots,
    required this.onSwitchTab,
    this.onReplayTour,
  });

  void _showSavedLocationsSheet(BuildContext context) {
    final savedIds = UserStateService.instance.savedLocationIds;
    final savedSpots = spots.where((s) => savedIds.contains(s.id)).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(22, 18, 22, MediaQuery.of(ctx).padding.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Saved Locations',
              style: GoogleFonts.plusJakartaSans(fontSize: 19, fontWeight: FontWeight.w800, color: AppTheme.ink),
            ),
            const SizedBox(height: 12),
            if (savedSpots.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No saved parking locations yet.\nTap the heart icon on any lot to save it.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(color: AppTheme.textSecondary, height: 1.45),
                  ),
                ),
              )
            else
              ...savedSpots.map((s) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.favorite_rounded, color: AppTheme.error),
                    title: Text(s.name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                    subtitle: Text(s.area, style: GoogleFonts.plusJakartaSans(fontSize: 12.5)),
                    onTap: () {
                      Navigator.pop(ctx);
                      context.push('/parking-detail', extra: s.id);
                    },
                  )),
          ],
        ),
      ),
      ),
    );
  }

  void _showSimpleInfoSheet(BuildContext context, String title, String message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 18, 24, MediaQuery.of(ctx).padding.bottom + 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(fontSize: 19, fontWeight: FontWeight.w800, color: AppTheme.ink),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: GoogleFonts.plusJakartaSans(fontSize: 14.5, color: AppTheme.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Got it'),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, _) => ListenableBuilder(
        listenable: UserStateService.instance,
        builder: (context, _) {
        final state = UserStateService.instance;
        final isLoggedIn = state.isLoggedIn;
        Uint8List? avatarBytes;
        if (state.avatarBase64.isNotEmpty) {
          try {
            avatarBytes = base64Decode(state.avatarBase64);
          } catch (_) {}
        }

        final langLabel = locale.languageCode == 'hi'
            ? 'हिन्दी'
            : (locale.languageCode == 'mr' ? 'मराठी' : 'English');

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 118),
          children: [
            Text(
              AppStrings.tr('profile'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppTheme.inkText(context),
                letterSpacing: -0.6,
              ),
            ),

            const SizedBox(height: 18),

            // User Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: AppTheme.surface(context),
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: AppTheme.mutedSurface(context),
                      shape: BoxShape.circle,
                      image: avatarBytes != null
                          ? DecorationImage(
                              image: MemoryImage(avatarBytes),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: avatarBytes == null
                        ? const Icon(Icons.person_rounded, size: 32, color: Color(0xFF9CA3AF))
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isLoggedIn ? state.userName : 'Guest User',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.inkText(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppStrings.tr('welcome_to_parksync'),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            color: AppTheme.subText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => context.push('/edit-profile'),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.hairline(context), width: 1.2),
                      ),
                      child: Icon(Icons.edit_outlined, size: 17, color: AppTheme.inkText(context)),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Group 1 Card
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surface(context),
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  _ProfileMenuTile(
                    icon: Icons.description_outlined,
                    title: AppStrings.tr('my_bookings'),
                    subtitle: AppStrings.tr('view_past_orders'),
                    onTap: () => onSwitchTab(2),
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.directions_car_outlined,
                    title: AppStrings.tr('manage_vehicles'),
                    onTap: () => onSwitchTab(3),
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.favorite_border_rounded,
                    title: AppStrings.tr('saved_locations'),
                    onTap: () => _showSavedLocationsSheet(context),
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.share_outlined,
                    title: AppStrings.tr('vehicle_sharing'),
                    onTap: () => context.push('/vehicle-sharing'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Group 2 Card
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surface(context),
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: appThemeMode,
                    builder: (context, mode, _) {
                      final isDark = mode == ThemeMode.dark;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                        child: Row(
                          children: [
                            Icon(
                              isDark ? Icons.dark_mode_rounded : Icons.dark_mode_outlined,
                              size: 22,
                              color: AppTheme.inkText(context),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                AppStrings.tr('dark_mode'),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.inkText(context),
                                ),
                              ),
                            ),
                            Switch(
                              value: isDark,
                              activeThumbColor: AppTheme.ink,
                              activeTrackColor: AppTheme.yellow,
                              onChanged: (_) => toggleThemeMode(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.translate_rounded,
                    title: AppStrings.tr('language'),
                    subtitle: langLabel,
                    onTap: () => showLanguagePickerSheet(context),
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.call_outlined,
                    title: AppStrings.tr('contact_us'),
                    onTap: () => _showSimpleInfoSheet(
                      context,
                      'Contact ParkSync',
                      'Phone: +91 98765 43210\nEmail: support@parksync.in\nHours: 24/7 Support across India',
                    ),
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.article_outlined,
                    title: AppStrings.tr('terms'),
                    onTap: () => context.push('/privacy-policy', extra: 1),
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.verified_user_outlined,
                    title: AppStrings.tr('privacy'),
                    onTap: () => context.push('/privacy-policy', extra: 0),
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.help_outline_rounded,
                    title: AppStrings.tr('faq'),
                    onTap: () => context.push('/faqs'),
                  ),
                  const _TileDivider(),
                  _ProfileMenuTile(
                    icon: Icons.school_outlined,
                    title: 'Replay App Tutorial',
                    onTap: () => onReplayTour?.call(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Log out row (never shows "Log in" at bottom of Profile)
            if (isLoggedIn)
              InkWell(
                onTap: () async {
                  await UserStateService.instance.logout();
                  if (context.mounted) context.go('/login');
                },
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.logout_rounded, color: AppTheme.error, size: 22),
                      const SizedBox(width: 14),
                      Text(
                        AppStrings.tr('log_out'),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppTheme.inkText(context)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.inkText(context),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppTheme.subText(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppTheme.subText(context), size: 21),
          ],
        ),
      ),
    );
  }
}

class _TileDivider extends StatelessWidget {
  const _TileDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 56, right: 18),
      child: Divider(height: 1, color: AppTheme.hairline(context)),
    );
  }
}
