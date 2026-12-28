import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/app_strings.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';

/// Exact "Notifications" screen matching attached screenshot (Light & Dark aware)
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.scaffold(context);
    final surface = AppTheme.surface(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark ? bg : AppTheme.white,
      appBar: AppBar(
        backgroundColor: isDark ? bg : AppTheme.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left_rounded, size: 30, color: ink),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        centerTitle: true,
        title: Text(
          AppStrings.tr('notifications'),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: ink),
            color: surface,
            onSelected: (value) {
              if (value == 'read') {
                UserStateService.instance.markAllNotificationsRead();
              } else if (value == 'clear') {
                UserStateService.instance.clearNotifications();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'read', child: Text('Mark all as read')),
              PopupMenuItem(value: 'clear', child: Text('Clear all')),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: UserStateService.instance,
        builder: (context, _) {
          final items = UserStateService.instance.notifications;

          if (items.isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 120),
              child: Align(
                alignment: Alignment.topCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 62,
                      color: sub,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.tr('no_notifications'),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: sub,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final n = items[i];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: n.read
                      ? surface
                      : (isDark ? const Color(0xFF2B2514) : AppTheme.yellowSoft.withValues(alpha: 0.65)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: n.read ? AppTheme.hairline(context) : AppTheme.yellow.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: n.read ? AppTheme.mutedSurface(context) : AppTheme.yellow,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.notifications_active_outlined,
                        size: 19,
                        color: n.read ? ink : AppTheme.ink,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            n.body,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              color: sub,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            DateFormat('MMM d, h:mm a').format(n.timestamp),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: sub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
