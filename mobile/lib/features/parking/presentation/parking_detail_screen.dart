import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/parking_service.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/parksync_toast.dart';
import '../../../shared/widgets/smart_dimension_card.dart';

enum _BookingMode { hourly, monthly }

/// ParkSync Parking Detail & Slide-to-Book interface:
/// - Real demo parking lot hero image with floating back & heart buttons
/// - Curved overlapping sheet with title, ₹/hr, location, "Show Me" map button, rating
/// - Facilities chips ("6 Slots", "6:00 AM - 11:00 PM", CCTV, Covered, EV)
/// - Select Vehicle (required before Slide-To-Book unlocks!)
/// - 2 Booking Modes: Hourly (custom Date + Time for Start & End) | Monthly (1 to 6 months max)
/// - Sliding opens a Payment Method Bottom Sheet (UPI / Card / Pay on Arrival) before confirming
class ParkingDetailScreen extends StatefulWidget {
  final String parkingId;
  const ParkingDetailScreen({super.key, required this.parkingId});

  @override
  State<ParkingDetailScreen> createState() => _ParkingDetailScreenState();
}

class _ParkingDetailScreenState extends State<ParkingDetailScreen> {
  ParkingLotItem? _space;
  bool _loading = true;
  _BookingMode _mode = _BookingMode.hourly;
  int _selectedMonths = 1; // 1 to 6 max
  late DateTime _startDateTime;
  late DateTime _endDateTime;
  double _sliderProgress = 0.0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final startHour = now.hour >= 18 ? (now.hour + 1) % 24 : 18;
    _startDateTime = DateTime(now.year, now.month, now.day, startHour, 0);
    _endDateTime = _startDateTime.add(const Duration(hours: 2));
    _loadSpace();
  }

  Future<void> _loadSpace() async {
    final loaded = await ParkingService.fetchSpaceById(widget.parkingId);
    if (!mounted) return;
    setState(() {
      _space = loaded ?? ParkingService.defaultSampleSpaces().first;
      _loading = false;
    });
  }

  double get _rate => _space?.pricePerHour ?? 40.0;

  int _discountPercentForMonths(int months) {
    switch (months) {
      case 1:
        return 20;
      case 2:
        return 22;
      case 3:
        return 25;
      case 4:
        return 26;
      case 5:
        return 28;
      case 6:
        return 30;
      default:
        return 20;
    }
  }

  double _monthlyUnitRate(int months) {
    final discount = _discountPercentForMonths(months) / 100.0;
    return (_rate * 5 * 30 * (1.0 - discount)).roundToDouble();
  }

  double get _durationHours {
    if (_mode == _BookingMode.monthly) return 24.0 * 30 * _selectedMonths;
    final mins = _endDateTime.difference(_startDateTime).inMinutes;
    return (mins <= 0 ? 60 : mins) / 60.0;
  }

  double get _totalAmount {
    if (_mode == _BookingMode.monthly) {
      return _monthlyUnitRate(_selectedMonths) * _selectedMonths;
    }
    return (_durationHours * _rate).roundToDouble();
  }

  String get _durationLabel {
    if (_mode == _BookingMode.monthly) {
      return '$_selectedMonths ${_selectedMonths == 1 ? 'Month' : 'Months'} (${_selectedMonths * 30} days)';
    }
    final totalMins = _endDateTime.difference(_startDateTime).inMinutes;
    if (totalMins >= 24 * 60) {
      final days = totalMins ~/ (24 * 60);
      final remHrs = (totalMins % (24 * 60)) / 60.0;
      if (remHrs == 0) return '$days ${days == 1 ? 'day' : 'days'}';
      return '${days}d ${remHrs.toStringAsFixed(1)}h';
    }
    final h = _durationHours;
    return '${h.toStringAsFixed(1)} hours';
  }

  String _formatDateOnly(DateTime dt) => DateFormat('EEE, d MMM').format(dt);
  String _formatTimeOnly(DateTime dt) => DateFormat('h:mm a').format(dt);

  static const _mapsChannel = MethodChannel('in.parksync.app/maps');

  Future<void> _openOnMap(ParkingLotItem space) async {
    bool openedExternal = false;
    try {
      final res = await _mapsChannel.invokeMethod<bool>('openGoogleMaps', {
        'lat': space.latitude,
        'lng': space.longitude,
        'label': space.name,
      });
      openedExternal = res == true;
    } catch (_) {
      openedExternal = false;
    }
    if (!openedExternal && mounted) {
      context.go('/home', extra: {
        'tab': 1,
        'focusSpotId': space.id,
      });
    }
  }

  /// Opens the Cupertino scroll-wheel "Select Start Time" / "Select End Time" modal
  Future<void> _openWheelTimePicker({required bool isStart}) async {
    final current = isStart ? _startDateTime : _endDateTime;
    int selectedHour12 = current.hour % 12 == 0 ? 12 : current.hour % 12;
    int selectedMinIdx = const [0, 15, 30, 45].indexOf(
      (current.minute ~/ 15) * 15,
    );
    if (selectedMinIdx < 0) selectedMinIdx = 0;
    int selectedPeriod = current.hour >= 12 ? 1 : 0; // 0 = AM, 1 = PM

    const minutes = [0, 15, 30, 45];
    final hourCtrl = FixedExtentScrollController(initialItem: selectedHour12 - 1);
    final minCtrl = FixedExtentScrollController(initialItem: selectedMinIdx);
    final periodCtrl = FixedExtentScrollController(initialItem: selectedPeriod);

    await showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final isDark = AppTheme.isDark(ctx);
        final ink = AppTheme.inkText(ctx);
        final sub = AppTheme.subText(ctx);
        final bottomSafe = MediaQuery.of(ctx).padding.bottom;

        return StatefulBuilder(
          builder: (ctx, setModalState) => SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(22, 12, 22, bottomSafe + 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF3A4150) : const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isStart ? 'Select Start Time' : 'Select End Time',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 196,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF232730) : const Color(0xFFFBF9F2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 78,
                              child: CupertinoPicker(
                                scrollController: hourCtrl,
                                itemExtent: 46,
                                selectionOverlay: const SizedBox.shrink(),
                                onSelectedItemChanged: (i) {
                                  setModalState(() => selectedHour12 = i + 1);
                                },
                                children: List.generate(12, (i) {
                                  final val = (i + 1).toString().padLeft(2, '0');
                                  final active = selectedHour12 == i + 1;
                                  return Center(
                                    child: Text(
                                      val,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: active ? 26 : 20,
                                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                        color: active ? ink : sub.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            Text(
                              ':',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                            SizedBox(
                              width: 78,
                              child: CupertinoPicker(
                                scrollController: minCtrl,
                                itemExtent: 46,
                                selectionOverlay: const SizedBox.shrink(),
                                onSelectedItemChanged: (i) {
                                  setModalState(() => selectedMinIdx = i);
                                },
                                children: List.generate(minutes.length, (i) {
                                  final val = minutes[i].toString().padLeft(2, '0');
                                  final active = selectedMinIdx == i;
                                  return Center(
                                    child: Text(
                                      val,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: active ? 26 : 20,
                                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                        color: active ? ink : sub.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            SizedBox(
                              width: 78,
                              child: CupertinoPicker(
                                scrollController: periodCtrl,
                                itemExtent: 46,
                                selectionOverlay: const SizedBox.shrink(),
                                onSelectedItemChanged: (i) {
                                  setModalState(() => selectedPeriod = i);
                                },
                                children: ['AM', 'PM'].asMap().entries.map((entry) {
                                  final active = selectedPeriod == entry.key;
                                  return Center(
                                    child: Text(
                                      entry.value,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: active ? 25 : 19,
                                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                        color: active ? ink : sub.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              int hour24 = selectedHour12 % 12;
                              if (selectedPeriod == 1) hour24 += 12;
                              final updated = DateTime(
                                current.year,
                                current.month,
                                current.day,
                                hour24,
                                minutes[selectedMinIdx],
                              );
                              setState(() {
                                if (isStart) {
                                  _startDateTime = updated;
                                  if (!_endDateTime.isAfter(_startDateTime)) {
                                    _endDateTime = _startDateTime.add(const Duration(hours: 2));
                                  }
                                } else {
                                  _endDateTime = updated.isAfter(_startDateTime)
                                      ? updated
                                      : updated.add(const Duration(days: 1));
                                }
                              });
                              Navigator.pop(ctx);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.yellow,
                              foregroundColor: AppTheme.ink,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: Text(
                              'Confirm',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = isStart ? _startDateTime : _endDateTime;
    final firstDate = isStart ? today : DateTime(_startDateTime.year, _startDateTime.month, _startDateTime.day);
    final safeInitial = initial.isBefore(firstDate) ? firstDate : initial;

    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: today.add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: AppTheme.yellow,
                onPrimary: AppTheme.ink,
              ),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _startDateTime.hour,
          _startDateTime.minute,
        );
        if (_mode == _BookingMode.monthly) {
          _endDateTime = _startDateTime.add(Duration(days: 30 * _selectedMonths));
        } else if (!_endDateTime.isAfter(_startDateTime)) {
          _endDateTime = _startDateTime.add(const Duration(hours: 2));
        }
      } else {
        final nextEnd = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _endDateTime.hour,
          _endDateTime.minute,
        );
        _endDateTime = nextEnd.isAfter(_startDateTime)
            ? nextEnd
            : _startDateTime.add(const Duration(hours: 2));
      }
    });
  }

  void _openPaymentSummary(UserVehicle vehicle) {
    final space = _space;
    if (space == null) return;
    context.push('/booking-checkout', extra: {
      'parkingId': space.id,
      'parkingName': space.name,
      'parkingArea': space.area,
      'parkingCity': space.city,
      'address': space.address,
      'latitude': space.latitude,
      'longitude': space.longitude,
      'providerName': space.hostName,
      'providerPhone': space.hostPhone,
      'providerEmail': space.hostEmail,
      'operatingHours': space.operatingHours,
      'bayNumber': space.availableBays > 0 ? 'Bay A${(space.totalBays - space.availableBays) + 1}' : 'Bay A1',
      'baseAmount': _totalAmount,
      'amount': '₹${_totalAmount.toInt()}',
      'duration': _durationLabel,
      'mode': _mode.name,
      'months': _mode == _BookingMode.monthly ? _selectedMonths : 0,
      'startTime': _startDateTime.toIso8601String(),
      'endTime': _endDateTime.toIso8601String(),
      'vehicleName': '${vehicle.make} ${vehicle.model}',
      'vehiclePlate': vehicle.plateNumber,
    });
  }

  Widget _buildHeroImage(ParkingLotItem space) {
    final img = space.imageUrl;
    if (img != null && img.isNotEmpty) {
      if (img.startsWith('assets/')) {
        return Image.asset(
          img,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _heroFallback(),
        );
      }
      return Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _heroFallback(),
      );
    }
    return _heroFallback();
  }

  Widget _heroFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1F0C0F), Color(0xFF14181F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.local_parking_rounded,
          size: 64,
          color: Colors.white.withValues(alpha: 0.25),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final surface = AppTheme.surface(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    if (_loading) {
      return Scaffold(
        backgroundColor: AppTheme.scaffold(context),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.yellow)),
      );
    }

    final space = _space!;

    return Scaffold(
      backgroundColor: surface,
      body: Column(
        children: [
          // ── Scrollable Hero + Overlapping Detail Sheet ───────────────
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Real Photo Hero Banner with top/bottom gradient scrim
                  SizedBox(
                    height: 214,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildHeroImage(space),
                        // Scrim so back/heart/dots remain legible over bright photos
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withValues(alpha: 0.45),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.42),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        // Top overlay controls
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _HeroCircleButton(
                                  icon: Icons.arrow_back_rounded,
                                  color: Colors.black.withValues(alpha: 0.52),
                                  iconColor: Colors.white,
                                  onTap: () {
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go('/home');
                                    }
                                  },
                                ),
                                ListenableBuilder(
                                  listenable: UserStateService.instance,
                                  builder: (context, _) {
                                    final saved = UserStateService.instance.savedLocationIds.contains(space.id);
                                    return _HeroCircleButton(
                                      icon: saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                      color: Colors.white,
                                      iconColor: saved ? AppTheme.error : AppTheme.ink,
                                      onTap: () => UserStateService.instance.toggleSavedLocation(space.id),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Bottom badge showing availability
                        Positioned(
                          bottom: 36,
                          left: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.62),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: space.availableBays > 0 ? AppTheme.success : AppTheme.warning,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${space.availableBays}/${space.totalBays} Bays Open',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Overlapping White / Dark Curved Sheet
                  Transform.translate(
                    offset: const Offset(0, -24),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF3A4150) : const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Title + Rate
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  space.name,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                    letterSpacing: -0.5,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '₹${space.pricePerHour.round()} ',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: ink,
                                      ),
                                    ),
                                    TextSpan(
                                      text: '/hr',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: sub,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          // Location + "Show Me" Map Button + Rating
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 16, color: AppTheme.yellow),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${space.area}, ${space.city}',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: sub),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _openOnMap(space),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppTheme.yellow.withValues(alpha: isDark ? 0.16 : 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppTheme.yellow, width: 1.2),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.near_me_rounded, size: 14, color: AppTheme.yellow),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Show Me',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: isDark ? AppTheme.yellow : AppTheme.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Icon(Icons.star_rounded, size: 18, color: AppTheme.yellow),
                              const SizedBox(width: 3),
                              Text(
                                space.rating.toStringAsFixed(1),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Facilities
                          Text(
                            'Facilities',
                            style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: ink),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _FacilityChip(
                                icon: Icons.directions_car_filled_rounded,
                                label: '${space.totalBays} Slots',
                              ),
                              _FacilityChip(
                                icon: Icons.access_time_filled_rounded,
                                label: space.operatingHours,
                              ),
                              if (space.cctv) const _FacilityChip(icon: Icons.videocam_rounded, label: 'CCTV'),
                              if (space.covered) const _FacilityChip(icon: Icons.roofing_rounded, label: 'Covered'),
                              if (space.hasEv) const _FacilityChip(icon: Icons.bolt_rounded, label: 'EV'),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Select Vehicle (Required!)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Select Vehicle',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                ),
                              ),
                              Text(
                                'Required',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.error,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ListenableBuilder(
                            listenable: UserStateService.instance,
                            builder: (context, _) {
                              final vehicles = UserStateService.instance.vehicles;
                              if (vehicles.isEmpty) {
                                return GestureDetector(
                                  onTap: () => context.push('/add-vehicle'),
                                  child: CustomPaint(
                                    painter: _DashedBorderPainter(color: AppTheme.yellow.withValues(alpha: 0.65)),
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                      alignment: Alignment.center,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.add_circle_outline_rounded, size: 19, color: AppTheme.yellow),
                                          const SizedBox(width: 8),
                                          Text(
                                            '+ Add a Vehicle to Book',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.yellow,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final active = UserStateService.instance.activeVehicle;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    height: 52,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: vehicles.length + 1,
                                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                                      itemBuilder: (_, i) {
                                        if (i == vehicles.length) {
                                          return GestureDetector(
                                            onTap: () => context.push('/add-vehicle'),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 14),
                                              decoration: BoxDecoration(
                                                color: AppTheme.mutedSurface(context),
                                                borderRadius: BorderRadius.circular(14),
                                                border: Border.all(color: AppTheme.yellow.withValues(alpha: 0.5)),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.add_rounded, size: 18, color: AppTheme.yellow),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Add',
                                                    style: GoogleFonts.plusJakartaSans(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppTheme.yellow,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }
                                        final v = vehicles[i];
                                        final sel = active?.id == v.id;
                                        return GestureDetector(
                                          onTap: () => UserStateService.instance.setActiveVehicle(v),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14),
                                            decoration: BoxDecoration(
                                              color: sel
                                                  ? AppTheme.yellow.withValues(alpha: isDark ? 0.16 : 0.2)
                                                  : AppTheme.mutedSurface(context),
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(
                                                color: sel ? AppTheme.yellow : AppTheme.hairline(context),
                                                width: sel ? 1.6 : 1,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.directions_car_filled_rounded,
                                                  size: 18,
                                                  color: sel ? AppTheme.yellow : ink,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  '${v.make} ${v.model} (${v.plateNumber})',
                                                  style: GoogleFonts.plusJakartaSans(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: ink,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  if (active != null) ...[
                                    const SizedBox(height: 14),
                                    SmartDimensionCard(space: space, vehicle: active),
                                  ],
                                ],
                              );
                            },
                          ),

                          const SizedBox(height: 22),

                          // Booking Mode Switcher (ONLY Hourly | Monthly)
                          Container(
                            height: 44,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppTheme.mutedSurface(context),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                _ModePill(
                                  label: 'Hourly',
                                  selected: _mode == _BookingMode.hourly,
                                  onTap: () => setState(() {
                                    _mode = _BookingMode.hourly;
                                    final diff = _endDateTime.difference(_startDateTime).inHours;
                                    if (diff <= 0 || diff > 24 * 7) {
                                      _endDateTime = _startDateTime.add(const Duration(hours: 2));
                                    }
                                  }),
                                ),
                                _ModePill(
                                  label: 'Monthly (1–6 Mo)',
                                  selected: _mode == _BookingMode.monthly,
                                  onTap: () => setState(() {
                                    _mode = _BookingMode.monthly;
                                    _endDateTime = _startDateTime.add(Duration(days: 30 * _selectedMonths));
                                  }),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          if (_mode == _BookingMode.hourly) ...[
                            Text(
                              'Select Date & Time',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              decoration: BoxDecoration(
                                color: AppTheme.mutedSurface(context),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                children: [
                                  Column(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: AppTheme.yellow,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      Container(
                                        width: 1.5,
                                        height: 52,
                                        color: isDark ? const Color(0xFF3A4150) : const Color(0xFFD1D5DB),
                                      ),
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444),
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        _DateTimeSelectorRow(
                                          label: 'Start',
                                          dateLabel: _formatDateOnly(_startDateTime),
                                          timeLabel: _formatTimeOnly(_startDateTime),
                                          onTapDate: () => _pickDate(isStart: true),
                                          onTapTime: () => _openWheelTimePicker(isStart: true),
                                        ),
                                        Divider(height: 20, color: AppTheme.hairline(context)),
                                        _DateTimeSelectorRow(
                                          label: 'End',
                                          dateLabel: _formatDateOnly(_endDateTime),
                                          timeLabel: _formatTimeOnly(_endDateTime),
                                          onTapDate: () => _pickDate(isStart: false),
                                          onTapTime: () => _openWheelTimePicker(isStart: false),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else ...[
                            // Monthly Pass: 1 to 6 Months Max with transparent rate breakdown
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Choose Pass Duration',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.successSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${_discountPercentForMonths(_selectedMonths)}% OFF PASS',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.success,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 1.55,
                              ),
                              itemCount: 6,
                              itemBuilder: (_, idx) {
                                final m = idx + 1;
                                final sel = _selectedMonths == m;
                                final perMo = _monthlyUnitRate(m).toInt();
                                return GestureDetector(
                                  onTap: () => setState(() {
                                    _selectedMonths = m;
                                    _endDateTime = _startDateTime.add(Duration(days: 30 * m));
                                  }),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: sel
                                          ? AppTheme.yellow.withValues(alpha: isDark ? 0.18 : 0.24)
                                          : AppTheme.mutedSurface(context),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: sel ? AppTheme.yellow : AppTheme.hairline(context),
                                        width: sel ? 1.7 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '$m ${m == 1 ? 'Month' : 'Months'}',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: ink,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '₹$perMo/mo',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: sel ? (isDark ? AppTheme.yellow : AppTheme.ink) : sub,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: AppTheme.mutedSurface(context),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Pass Start Date',
                                          style: GoogleFonts.plusJakartaSans(fontSize: 11.5, color: sub),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _formatDateOnly(_startDateTime),
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => _pickDate(isStart: true),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppTheme.hairline(context)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.calendar_today_rounded, size: 13, color: AppTheme.yellow),
                                          const SizedBox(width: 5),
                                          Text(
                                            'Change',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Valid until ${_formatDateOnly(_endDateTime)} • ₹${_monthlyUnitRate(_selectedMonths).toInt()}/mo × $_selectedMonths = ₹${_totalAmount.toInt()}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: sub,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom Pinned Summary + Vehicle-Gated Slide To Book ──────
          ListenableBuilder(
            listenable: UserStateService.instance,
            builder: (context, _) {
              final activeVehicle = UserStateService.instance.activeVehicle;
              final hasVehicle = activeVehicle != null && UserStateService.instance.vehicles.isNotEmpty;

              return Container(
                padding: EdgeInsets.fromLTRB(20, 12, 20, bottomSafe + 14),
                decoration: BoxDecoration(
                  color: surface,
                  border: Border(top: BorderSide(color: AppTheme.hairline(context))),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: RichText(
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              style: GoogleFonts.plusJakartaSans(fontSize: 13),
                              children: [
                                TextSpan(text: 'Duration: ', style: TextStyle(color: sub)),
                                TextSpan(
                                  text: _durationLabel,
                                  style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        RichText(
                          text: TextSpan(
                            style: GoogleFonts.plusJakartaSans(fontSize: 13),
                            children: [
                              TextSpan(text: 'Total: ', style: TextStyle(color: sub)),
                              TextSpan(
                                text: '₹${_totalAmount.toInt()}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16.5,
                                  color: AppTheme.yellow,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (!hasVehicle)
                      // Disabled / locked track until a vehicle is added & selected
                      GestureDetector(
                        onTap: () {
                          ParkSyncToast.show(
                            context,
                            message: 'Please add and select a vehicle before booking.',
                            isError: true,
                          );
                          context.push('/add-vehicle');
                        },
                        child: Container(
                          height: 56,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF232730) : const Color(0xFFE5E7EB),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: isDark ? const Color(0xFF3A4150) : const Color(0xFFD1D5DB),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 19,
                                color: sub,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Add a Vehicle to Unlock Booking',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: sub,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      // Active Draggable Slide-To-Book Track -> opens Payment Summary Screen!
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final trackWidth = constraints.maxWidth;
                          const knobSize = 48.0;
                          const pad = 4.0;
                          final maxTravel = (trackWidth - knobSize - pad * 2).clamp(1.0, 1000.0);

                          return Container(
                            height: 56,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: AppTheme.yellow,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Text(
                                  'Slide to Pay • ₹${_totalAmount.toInt()}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.ink,
                                  ),
                                ),
                                Positioned(
                                  right: 18,
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 19,
                                    color: AppTheme.ink.withValues(alpha: 0.45),
                                  ),
                                ),
                                Positioned(
                                  left: pad + _sliderProgress * maxTravel,
                                  child: GestureDetector(
                                    onHorizontalDragUpdate: (d) {
                                      setState(() {
                                        _sliderProgress =
                                            (_sliderProgress + d.delta.dx / maxTravel).clamp(0.0, 1.0);
                                      });
                                    },
                                    onHorizontalDragEnd: (_) {
                                      if (_sliderProgress >= 0.72) {
                                        setState(() => _sliderProgress = 0.0);
                                        _openPaymentSummary(activeVehicle);
                                      } else {
                                        setState(() => _sliderProgress = 0.0);
                                      }
                                    },
                                    child: Container(
                                      width: knobSize,
                                      height: knobSize,
                                      decoration: BoxDecoration(
                                        color: AppTheme.white,
                                        shape: BoxShape.circle,
                                        boxShadow: AppTheme.softPillShadow,
                                      ),
                                      child: const Icon(Icons.chevron_right_rounded, color: AppTheme.yellow, size: 28),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DateTimeSelectorRow extends StatelessWidget {
  final String label;
  final String dateLabel;
  final String timeLabel;
  final VoidCallback onTapDate;
  final VoidCallback onTapTime;

  const _DateTimeSelectorRow({
    required this.label,
    required this.dateLabel,
    required this.timeLabel,
    required this.onTapDate,
    required this.onTapTime,
  });

  @override
  Widget build(BuildContext context) {
    final surface = AppTheme.surface(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: sub,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: onTapDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.hairline(context)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 13.5, color: AppTheme.yellow),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          dateLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.8,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: onTapTime,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.hairline(context)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.access_time_rounded, size: 14.5, color: AppTheme.yellow),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          timeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.8,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroCircleButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  const _HeroCircleButton({
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: iconColor),
      ),
    );
  }
}

class _FacilityChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FacilityChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.mutedSurface(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.subText(context)),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.inkText(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModePill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppTheme.yellow : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppTheme.ink : AppTheme.subText(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  const _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        canvas.drawPath(metric.extractPath(dist, (dist + 6).clamp(0, metric.length)), paint);
        dist += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) => old.color != color;
}
