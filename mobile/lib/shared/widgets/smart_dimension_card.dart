import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/parking_service.dart';
import '../../core/user_state_service.dart';
import '../theme/app_theme.dart';

class VehicleDimensions {
  final double lengthM;
  final double widthM;
  final double heightM;

  const VehicleDimensions({
    required this.lengthM,
    required this.widthM,
    required this.heightM,
  });

  /// Realistic Indian vehicle dimension estimator by model name / type
  factory VehicleDimensions.forVehicle(UserVehicle v) {
    final m = '${v.make} ${v.model}'.toLowerCase();
    final t = v.type.toLowerCase();

    if (m.contains('dzire') || m.contains('aura') || m.contains('amaze') || m.contains('tigor')) {
      return const VehicleDimensions(lengthM: 3.99, widthM: 1.74, heightM: 1.52);
    }
    if (m.contains('swift') || m.contains('baleno') || m.contains('i20') || m.contains('altroz') || m.contains('tiago')) {
      return const VehicleDimensions(lengthM: 3.88, widthM: 1.74, heightM: 1.52);
    }
    if (m.contains('city') || m.contains('verna') || m.contains('ciaz') || m.contains('virtus') || m.contains('slavia')) {
      return const VehicleDimensions(lengthM: 4.54, widthM: 1.76, heightM: 1.49);
    }
    if (m.contains('nexon') || m.contains('brezza') || m.contains('venue') || m.contains('sonet') || m.contains('punch')) {
      return const VehicleDimensions(lengthM: 3.99, widthM: 1.80, heightM: 1.62);
    }
    if (m.contains('creta') || m.contains('seltos') || m.contains('hyryder') || m.contains('grand vitara')) {
      return const VehicleDimensions(lengthM: 4.33, widthM: 1.79, heightM: 1.64);
    }
    if (m.contains('fortuner') || m.contains('xuv700') || m.contains('safari') || m.contains('harrier') || m.contains('innova')) {
      return const VehicleDimensions(lengthM: 4.76, widthM: 1.88, heightM: 1.81);
    }
    if (m.contains('thar') || m.contains('scorpio')) {
      return const VehicleDimensions(lengthM: 4.42, widthM: 1.89, heightM: 1.85);
    }
    if (t.contains('2-wheeler') || t.contains('bike') || t.contains('scooter') || m.contains('activa')) {
      return const VehicleDimensions(lengthM: 1.90, widthM: 0.72, heightM: 1.15);
    }
    if (t.contains('suv') && t.contains('compact')) {
      return const VehicleDimensions(lengthM: 3.99, widthM: 1.79, heightM: 1.62);
    }
    if (t.contains('suv')) {
      return const VehicleDimensions(lengthM: 4.58, widthM: 1.86, heightM: 1.76);
    }
    if (t.contains('hatch')) {
      return const VehicleDimensions(lengthM: 3.85, widthM: 1.72, heightM: 1.52);
    }
    if (t.contains('ev')) {
      return const VehicleDimensions(lengthM: 4.10, widthM: 1.79, heightM: 1.58);
    }
    // Sedan default
    return const VehicleDimensions(lengthM: 4.20, widthM: 1.75, heightM: 1.52);
  }
}

/// Interactive Smart Dimension Compatibility Card comparing selected vehicle
/// dimensions (L × W × H) against the parking bay clearances in real time.
class SmartDimensionCard extends StatelessWidget {
  final ParkingLotItem space;
  final UserVehicle vehicle;

  const SmartDimensionCard({
    super.key,
    required this.space,
    required this.vehicle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);

    final vDim = VehicleDimensions.forVehicle(vehicle);
    final lenMarginCm = ((space.bayLengthM - vDim.lengthM) * 100).round();
    final widMarginCm = ((space.bayWidthM - vDim.widthM) * 100).round();
    final isOpenSky = space.bayHeightM == null;
    final hgtMarginCm = isOpenSky ? 999 : (((space.bayHeightM! - vDim.heightM) * 100).round());

    final bool tooLarge = lenMarginCm < 0 || widMarginCm < 0 || (!isOpenSky && hgtMarginCm < 0);
    final bool tightFit = !tooLarge && (lenMarginCm < 35 || widMarginCm < 25 || (!isOpenSky && hgtMarginCm < 20));

    final Color statusColor = tooLarge
        ? AppTheme.error
        : tightFit
            ? AppTheme.warning
            : AppTheme.success;
    final String statusLabel = tooLarge
        ? 'Too Large'
        : tightFit
            ? 'Tight Fit'
            : 'Perfect Fit ✓';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? statusColor.withValues(alpha: 0.08) : statusColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: statusColor.withValues(alpha: isDark ? 0.35 : 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.straighten_rounded, size: 18, color: statusColor),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Smart Dimension Check',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.8,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Comparing ${vehicle.make} ${vehicle.model} vs bay clearance',
            style: GoogleFonts.plusJakartaSans(fontSize: 11.5, color: sub),
          ),
          const SizedBox(height: 12),

          _DimRow(
            label: 'Length',
            vehicleVal: '${vDim.lengthM.toStringAsFixed(2)}m',
            bayVal: '${space.bayLengthM.toStringAsFixed(1)}m',
            marginText: lenMarginCm >= 0 ? '+$lenMarginCm cm' : '$lenMarginCm cm',
            ratio: (vDim.lengthM / space.bayLengthM).clamp(0.0, 1.0),
            color: lenMarginCm < 0 ? AppTheme.error : (lenMarginCm < 35 ? AppTheme.warning : AppTheme.success),
          ),
          const SizedBox(height: 8),
          _DimRow(
            label: 'Width',
            vehicleVal: '${vDim.widthM.toStringAsFixed(2)}m',
            bayVal: '${space.bayWidthM.toStringAsFixed(1)}m',
            marginText: widMarginCm >= 0 ? '+$widMarginCm cm' : '$widMarginCm cm',
            ratio: (vDim.widthM / space.bayWidthM).clamp(0.0, 1.0),
            color: widMarginCm < 0 ? AppTheme.error : (widMarginCm < 25 ? AppTheme.warning : AppTheme.success),
          ),
          const SizedBox(height: 8),
          _DimRow(
            label: 'Height',
            vehicleVal: '${vDim.heightM.toStringAsFixed(2)}m',
            bayVal: isOpenSky ? 'Open Sky' : '${space.bayHeightM!.toStringAsFixed(1)}m',
            marginText: isOpenSky ? 'Unlimited' : (hgtMarginCm >= 0 ? '+$hgtMarginCm cm' : '$hgtMarginCm cm'),
            ratio: isOpenSky ? 0.35 : (vDim.heightM / space.bayHeightM!).clamp(0.0, 1.0),
            color: isOpenSky
                ? AppTheme.success
                : (hgtMarginCm < 0 ? AppTheme.error : (hgtMarginCm < 20 ? AppTheme.warning : AppTheme.success)),
          ),
        ],
      ),
    );
  }
}

class _DimRow extends StatelessWidget {
  final String label;
  final String vehicleVal;
  final String bayVal;
  final String marginText;
  final double ratio;
  final Color color;

  const _DimRow({
    required this.label,
    required this.vehicleVal,
    required this.bayVal,
    required this.marginText,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 52,
              child: Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkText(context),
                ),
              ),
            ),
            Expanded(
              child: Text(
                '$vehicleVal / $bayVal',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  color: AppTheme.subText(context),
                ),
              ),
            ),
            Text(
              marginText,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: isDark ? const Color(0xFF2B303C) : const Color(0xFFE5E7EB),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
