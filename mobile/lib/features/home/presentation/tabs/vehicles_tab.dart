import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/locale_provider.dart';
import '../../../../core/user_state_service.dart';
import '../../../../shared/theme/app_theme.dart';

/// Exact "My Vehicles" screen matching attached screenshot:
/// - Bold "My Vehicles" heading + "Manage your registered vehicles" subtitle
/// - Top-right dark circular "+" button
/// - Clean empty state: "No registered vehicles found." / "Add a vehicle to enable parking spot bookings."
class VehiclesTab extends StatelessWidget {
  const VehiclesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, __) => ListenableBuilder(
        listenable: UserStateService.instance,
        builder: (context, _) {
        final vehicles = UserStateService.instance.vehicles;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.tr('my_vehicles'),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.inkText(context),
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.tr('manage_vehicles_sub'),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            color: AppTheme.subText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.push('/add-vehicle'),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppTheme.charcoalDark,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_rounded, color: AppTheme.white, size: 26),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Expanded(
                child: vehicles.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 160),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppStrings.tr('no_vehicles'),
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.inkText(context),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppStrings.tr('add_vehicle_hint'),
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14.5,
                                  color: AppTheme.subText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 112),
                        itemCount: vehicles.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final v = vehicles[i];
                          final isDark = AppTheme.isDark(context);
                          return Container(
                            padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                            decoration: BoxDecoration(
                              color: AppTheme.surface(context),
                              borderRadius: BorderRadius.circular(18),
                              border: v.isDefault
                                  ? Border.all(color: AppTheme.yellow, width: 1.5)
                                  : (isDark ? Border.all(color: AppTheme.hairline(context)) : null),
                              boxShadow: isDark ? null : AppTheme.cardShadow,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: v.isDefault
                                        ? (isDark ? AppTheme.yellow.withValues(alpha: 0.16) : AppTheme.yellowSoft)
                                        : AppTheme.mutedSurface(context),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.directions_car_filled_rounded,
                                    color: v.isDefault ? AppTheme.yellow : AppTheme.inkText(context),
                                    size: 25,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              '${v.make} ${v.model}'.trim(),
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.inkText(context),
                                              ),
                                            ),
                                          ),
                                          if (v.isVerified) ...[
                                            const SizedBox(width: 5),
                                            const Icon(Icons.verified_rounded, size: 16, color: AppTheme.success),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        v.rtoOffice != null && v.rtoOffice!.isNotEmpty
                                            ? '${v.plateNumber} · ${v.rtoOffice}'
                                            : '${v.plateNumber} · ${v.type}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 12.8,
                                          color: AppTheme.subText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Set Default',
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                                  icon: Icon(
                                    v.isDefault ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                    color: v.isDefault ? AppTheme.yellow : AppTheme.subText(context),
                                    size: 22,
                                  ),
                                  onPressed: () => UserStateService.instance.setActiveVehicle(v),
                                ),
                                IconButton(
                                  tooltip: 'Remove',
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                                  icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.error, size: 20),
                                  onPressed: () => UserStateService.instance.removeVehicle(v.id),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
      ),
    );
  }
}
