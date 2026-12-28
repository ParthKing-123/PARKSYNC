import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/parksync_toast.dart';

/// Exact "Vehicle Sharing" screen & "Share Vehicle" bottom sheet matching screenshots:
/// - Top bar: "← Vehicle Sharing"
/// - Rounded segmented pill toggle: "My Delegations" | "Shared With Me" (active yellow)
/// - Empty states matching exact wording
/// - Bottom pinned yellow button: "+ Share Vehicle"
/// - Modal sheet: "Select Vehicle to Share" (red italic warning if none),
///   "Delegate Details" (Name Optional + Phone Number), "Request Share" CTA
class VehicleSharingScreen extends StatefulWidget {
  const VehicleSharingScreen({super.key});

  @override
  State<VehicleSharingScreen> createState() => _VehicleSharingScreenState();
}

class _VehicleSharingScreenState extends State<VehicleSharingScreen> {
  bool _showMyDelegations = true;

  void _openShareSheet() {
    final vehicles = UserStateService.instance.vehicles;
    UserVehicle? selectedVehicle = vehicles.isNotEmpty ? vehicles.first : null;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final hasVehicles = vehicles.isNotEmpty && selectedVehicle != null;
          final phoneDigits = phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
          final canSubmit = hasVehicles && phoneDigits.length >= 10;

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                22,
                12,
                22,
                MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 24,
              ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Share Vehicle',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: AppTheme.ink, size: 22),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Select Vehicle to Share
                Text(
                  'Select Vehicle to Share',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 10),

                if (vehicles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'You have no vehicles registered.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontStyle: FontStyle.italic,
                        color: const Color(0xFFDC2626),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD1D5DB)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<UserVehicle>(
                        value: selectedVehicle,
                        isExpanded: true,
                        items: vehicles
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Row(
                                    children: [
                                      const Icon(Icons.directions_car_filled_rounded,
                                          size: 18, color: AppTheme.ink),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${v.make} ${v.model} · ${v.plateNumber}',
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.ink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) => setModalState(() => selectedVehicle = v),
                      ),
                    ),
                  ),

                const SizedBox(height: 20),

                // Delegate Details
                Text(
                  'Delegate Details',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  style: GoogleFonts.plusJakartaSans(fontSize: 15, color: AppTheme.ink),
                  decoration: InputDecoration(
                    hintText: 'Name (Optional)',
                    hintStyle: GoogleFonts.plusJakartaSans(color: AppTheme.textSecondary),
                    prefixIcon: const Icon(Icons.person_outline_rounded, color: AppTheme.textSecondary, size: 20),
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.yellow, width: 1.6),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => setModalState(() {}),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  style: GoogleFonts.plusJakartaSans(fontSize: 15, color: AppTheme.ink),
                  decoration: InputDecoration(
                    hintText: 'Phone Number',
                    hintStyle: GoogleFonts.plusJakartaSans(color: AppTheme.textSecondary),
                    prefixIcon: const Icon(Icons.phone_outlined, color: AppTheme.textSecondary, size: 19),
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.yellow, width: 1.6),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Request Share button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: canSubmit
                        ? () async {
                            final dName = nameCtrl.text.trim().isEmpty
                                ? 'Family Member'
                                : nameCtrl.text.trim();
                            final v = selectedVehicle!;
                            await UserStateService.instance.addDelegation(
                              VehicleDelegation(
                                id: 'del_${DateTime.now().millisecondsSinceEpoch}',
                                vehicleId: v.id,
                                vehicleName: '${v.make} ${v.model}'.trim(),
                                plateNumber: v.plateNumber,
                                delegateName: dName,
                                delegatePhone: '+91 $phoneDigits',
                                ownerName: UserStateService.instance.userName,
                                status: 'ACTIVE',
                                isIncoming: false,
                                createdAt: DateTime.now(),
                              ),
                            );
                            await UserStateService.instance.addNotification(
                              'Vehicle Shared',
                              '${v.make} ${v.model} (${v.plateNumber}) shared with $dName.',
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ParkSyncToast.show(context, message: 'Vehicle shared with $dName!');
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.yellow,
                      disabledBackgroundColor: const Color(0xFF9CA3AF),
                      foregroundColor: AppTheme.ink,
                      disabledForegroundColor: AppTheme.ink,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      'Request Share',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.scaffold(context);
    final ink = AppTheme.inkText(context);
    final isDark = AppTheme.isDark(context);
    return Scaffold(
      backgroundColor: isDark ? bg : AppTheme.white,
      appBar: AppBar(
        backgroundColor: isDark ? bg : AppTheme.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: ink),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home', extra: 4);
            }
          },
        ),
        titleSpacing: 0,
        title: Text(
          'Vehicle Sharing',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: ink,
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: UserStateService.instance,
        builder: (context, _) {
          final items = _showMyDelegations
              ? UserStateService.instance.myDelegations
              : UserStateService.instance.sharedWithMe;

          return Column(
            children: [
              // Segmented toggle pill
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.mutedSurface(context),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ToggleSegment(
                          label: 'My Delegations',
                          selected: _showMyDelegations,
                          onTap: () => setState(() => _showMyDelegations = true),
                        ),
                      ),
                      Expanded(
                        child: _ToggleSegment(
                          label: 'Shared With Me',
                          selected: !_showMyDelegations,
                          onTap: () => setState(() => _showMyDelegations = false),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Content / Empty state
              Expanded(
                child: items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(24, 60, 24, 0),
                        child: Text(
                          _showMyDelegations
                              ? 'No active delegations. Share your vehicle below.'
                              : 'No vehicles have been shared with you yet.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final d = items[i];
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppTheme.borderLight),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: AppTheme.yellowSoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.directions_car_filled_rounded,
                                    color: AppTheme.yellow,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${d.vehicleName} · ${d.plateNumber}',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${d.delegateName} (${d.delegatePhone})',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 13,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Revoke',
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      color: AppTheme.error, size: 20),
                                  onPressed: () async {
                                    await UserStateService.instance.removeDelegation(d.id);
                                    if (context.mounted) {
                                      ParkSyncToast.show(context, message: 'Share revoked');
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),

              // Bottom pinned "+ Share Vehicle" button
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _openShareSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.yellow,
                        foregroundColor: AppTheme.ink,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.add_rounded, color: AppTheme.ink, size: 22),
                      label: Text(
                        'Share Vehicle',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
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

class _ToggleSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.yellow : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: selected ? AppTheme.ink : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
