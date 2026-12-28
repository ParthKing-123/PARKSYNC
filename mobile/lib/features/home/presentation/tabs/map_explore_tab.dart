import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../../../../core/app_strings.dart';
import '../../../../core/locale_provider.dart';
import '../../../../core/parking_service.dart';
import '../../../../shared/theme/app_theme.dart';

/// Exact Dark-Mode Map Screen matching attached screenshots:
/// - Full-screen open-source dark navy map (CartoDB Dark Matter, zero API key!)
/// - Floating white pill search bar with Nominatim autocomplete
/// - Floating white rounded address card: "PARKING NEAR · AT YOUR LOCATION" / "X KM FROM YOU"
/// - Circular black/white car markers with green (Available), yellow (Full), red (Closed) dots
/// - Yellow/black teardrop target pin + blue user GPS dot
/// - Dismissible legend card (bottom-left) + list-toggle button when dismissed
/// - Circular white locate/recenter button (bottom-right)
class MapExploreTab extends StatefulWidget {
  final List<ParkingLotItem> spots;
  final LatLng userLocation;
  final bool gpsActive;
  final String? focusSpotId;
  final int focusTrigger;
  final VoidCallback onRecenterGps;

  const MapExploreTab({
    super.key,
    required this.spots,
    required this.userLocation,
    this.gpsActive = false,
    this.focusSpotId,
    this.focusTrigger = 0,
    required this.onRecenterGps,
  });

  @override
  State<MapExploreTab> createState() => _MapExploreTabState();
}

class _MapExploreTabState extends State<MapExploreTab> {
  final _mapCtrl = MapController();
  final _searchCtrl = TextEditingController();

  late LatLng _pinLocation;
  String _addressText = 'Finding address...';
  bool _showLegend = true;
  bool _isSearching = false;
  bool _mapReady = false;
  bool _hasCenteredOnRealGps = false;
  bool _handledInitialFocus = false;
  List<Map<String, dynamic>> _suggestions = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _pinLocation = widget.userLocation;
    _resolveAddress(_pinLocation);
  }

  void _moveMapSafely(LatLng target, double zoom) {
    if (!_mapReady) return;
    try {
      _mapCtrl.move(target, zoom);
    } catch (_) {}
  }

  void _tryFocusRequestedSpot() {
    final targetId = widget.focusSpotId;
    if (targetId == null || targetId.isEmpty || widget.spots.isEmpty) return;
    ParkingLotItem? match;
    for (final s in widget.spots) {
      if (s.id == targetId) {
        match = s;
        break;
      }
    }
    if (match == null) return;
    _handledInitialFocus = true;
    _hasCenteredOnRealGps = true;
    final focused = match;
    setState(() => _pinLocation = focused.latLng);
    _resolveAddress(focused.latLng);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _moveMapSafely(focused.latLng, 16.0);
    });
  }

  void _centerOnGpsIfNeeded() {
    if (!_mapReady) return;
    if (!_handledInitialFocus && widget.focusSpotId != null && widget.spots.isNotEmpty) {
      _tryFocusRequestedSpot();
      return;
    }
    if (widget.gpsActive && !_hasCenteredOnRealGps) {
      _hasCenteredOnRealGps = true;
      _pinLocation = widget.userLocation;
      _resolveAddress(_pinLocation);
      _moveMapSafely(widget.userLocation, 15.0);
    }
  }

  @override
  void didUpdateWidget(covariant MapExploreTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.focusTrigger != oldWidget.focusTrigger ||
            (oldWidget.spots.isEmpty && widget.spots.isNotEmpty)) &&
        widget.focusSpotId != null &&
        widget.focusSpotId!.isNotEmpty &&
        (!_handledInitialFocus || widget.focusTrigger != oldWidget.focusTrigger)) {
      _tryFocusRequestedSpot();
      return;
    }
    final gpsJustActivated = !oldWidget.gpsActive && widget.gpsActive;
    final locationChanged = oldWidget.userLocation != widget.userLocation;

    if (gpsJustActivated || (locationChanged && !_hasCenteredOnRealGps && widget.gpsActive)) {
      _hasCenteredOnRealGps = true;
      _pinLocation = widget.userLocation;
      _resolveAddress(_pinLocation);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _moveMapSafely(widget.userLocation, 15.0);
      });
    }
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    try {
      final cam = _mapCtrl.camera;
      final nextZoom = (cam.zoom + delta).clamp(3.0, 19.0);
      _mapCtrl.move(cam.center, nextZoom);
    } catch (_) {}
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _resolveAddress(LatLng pos) async {
    if (mounted) setState(() => _addressText = 'Finding address...');
    final addr = await ParkingService.reverseGeocode(pos);
    if (mounted) setState(() => _addressText = addr);
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    if (val.trim().length < 2) {
      setState(() {
        _suggestions = [];
        _isSearching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 420), () async {
      setState(() => _isSearching = true);
      final results = await ParkingService.searchPlaces(val);
      if (mounted) {
        setState(() {
          _suggestions = results;
          _isSearching = false;
        });
      }
    });
  }

  void _selectSuggestion(Map<String, dynamic> place) {
    final lat = double.tryParse(place['lat']?.toString() ?? '');
    final lon = double.tryParse(place['lon']?.toString() ?? '');
    if (lat == null || lon == null) return;
    final target = LatLng(lat, lon);
    setState(() {
      _pinLocation = target;
      _searchCtrl.text = place['display_name']?.toString().split(',').first ?? '';
      _suggestions = [];
    });
    _mapCtrl.move(target, 14.0);
    _resolveAddress(target);
    FocusScope.of(context).unfocus();
  }

  void _recenter() {
    widget.onRecenterGps();
    setState(() => _pinLocation = widget.userLocation);
    _mapCtrl.move(widget.userLocation, 14.5);
    _resolveAddress(widget.userLocation);
  }

  void _openSpotSheet(ParkingLotItem spot) {
    final statusColor = spot.status == 'available'
        ? AppTheme.success
        : spot.status == 'full'
            ? AppTheme.warning
            : AppTheme.error;
    final statusLabel = spot.status == 'available'
        ? 'Available'
        : spot.status == 'full'
            ? 'Full'
            : 'Closed today';

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            22,
            14,
            22,
            MediaQuery.of(ctx).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppTheme.hairline(ctx), borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 7, height: 7, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Text(
                          statusLabel,
                          style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: statusColor),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '₹${spot.pricePerHour.round()}/hr',
                    style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.inkText(ctx)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                spot.name,
                style: GoogleFonts.plusJakartaSans(fontSize: 19, fontWeight: FontWeight.w800, color: AppTheme.inkText(ctx)),
              ),
              const SizedBox(height: 4),
              Text(
                spot.address.isNotEmpty ? spot.address : '${spot.area}, ${spot.city}',
                style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: AppTheme.subText(ctx)),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MiniTag(icon: Icons.local_parking_rounded, label: '${spot.availableBays}/${spot.totalBays} bays'),
                  if (spot.cctv) const _MiniTag(icon: Icons.videocam_outlined, label: 'CCTV'),
                  if (spot.covered) const _MiniTag(icon: Icons.roofing_rounded, label: 'Covered'),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/parking-detail', extra: spot.id);
                  },
                  child: Text(AppStrings.tr('view_book_slot')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSpotsListSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.45,
          maxChildSize: 0.85,
          builder: (_, scrollCtrl) => Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).padding.bottom + 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppTheme.hairline(ctx), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Parking Lots (${widget.spots.length})',
                  style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.inkText(ctx)),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: widget.spots.isEmpty
                      ? Center(
                          child: Text(
                            'No parking lots available in this area yet.',
                            style: GoogleFonts.plusJakartaSans(color: AppTheme.subText(ctx)),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollCtrl,
                          itemCount: widget.spots.length,
                          separatorBuilder: (_, __) => Divider(color: AppTheme.hairline(ctx)),
                          itemBuilder: (_, i) {
                            final s = widget.spots[i];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(color: AppTheme.charcoalDark, shape: BoxShape.circle),
                                child: const Icon(Icons.directions_car_filled_rounded, color: AppTheme.white, size: 22),
                              ),
                              title: Text(
                                s.name,
                                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.inkText(ctx)),
                              ),
                              subtitle: Text(
                                '${s.area} · ₹${s.pricePerHour.round()}/hr',
                                style: GoogleFonts.plusJakartaSans(color: AppTheme.subText(ctx), fontSize: 12.5),
                              ),
                              trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.subText(ctx)),
                              onTap: () {
                                Navigator.pop(ctx);
                                _mapCtrl.move(s.latLng, 15.0);
                                _openSpotSheet(s);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final distanceKm = ParkingService.haversineKm(
      widget.userLocation.latitude,
      widget.userLocation.longitude,
      _pinLocation.latitude,
      _pinLocation.longitude,
    );
    final nearLabel = distanceKm < 0.25
        ? AppStrings.tr('parking_near_you')
        : AppStrings.tr('parking_near_dist').replaceAll('{km}', distanceKm.toStringAsFixed(1));

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final controlsBottom = bottomInset + 96.0;
    final maxLegendWidth = (MediaQuery.of(context).size.width - 96.0).clamp(180.0, 276.0);

    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, __) => Stack(
      children: [
        // ── Full-screen Dark Open-Source Map ────────────────────────────
        FlutterMap(
          mapController: _mapCtrl,
          options: MapOptions(
            initialCenter: _pinLocation,
            initialZoom: widget.gpsActive ? 15.0 : 13.5,
            minZoom: 3.0,
            maxZoom: 19.0,
            onMapReady: () {
              _mapReady = true;
              if (widget.focusSpotId != null && widget.spots.isNotEmpty) {
                _tryFocusRequestedSpot();
              } else if (widget.gpsActive) {
                _centerOnGpsIfNeeded();
              } else {
                _moveMapSafely(widget.userLocation, 14.5);
              }
            },
            onTap: (_, latLng) {
              setState(() {
                _pinLocation = latLng;
                _suggestions = [];
              });
              _resolveAddress(latLng);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: ParkingService.darkMapTiles,
              userAgentPackageName: 'in.parksync.app',
              maxNativeZoom: 16,
              maxZoom: 19,
              tileBuilder: (context, tileWidget, tile) => ColorFiltered(
                colorFilter: const ColorFilter.matrix([
                  0.82, 0,    0,    0, 0,
                  0,    0.88, 0,    0, 6,
                  0,    0,    1.12, 0, 26,
                  0,    0,    0,    1, 0,
                ]),
                child: tileWidget,
              ),
            ),
            TileLayer(
              urlTemplate: ParkingService.darkMapLabels,
              userAgentPackageName: 'in.parksync.app',
              maxNativeZoom: 16,
              maxZoom: 19,
            ),
            MarkerLayer(
              markers: [
                // User GPS blue dot
                Marker(
                  point: widget.userLocation,
                  width: 22,
                  height: 22,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.white, width: 3),
                      boxShadow: AppTheme.softPillShadow,
                    ),
                  ),
                ),

                // Parking lot circular black/white car markers with status dot
                ...widget.spots.map((spot) {
                  final dotColor = spot.status == 'available'
                      ? AppTheme.success
                      : spot.status == 'full'
                          ? AppTheme.warning
                          : AppTheme.error;
                  return Marker(
                    point: spot.latLng,
                    width: 54,
                    height: 54,
                    child: GestureDetector(
                      onTap: () => _openSpotSheet(spot),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.white, width: 2.5),
                              boxShadow: AppTheme.floatingShadow,
                            ),
                            child: const Icon(
                              Icons.directions_car_filled_rounded,
                              color: AppTheme.white,
                              size: 24,
                            ),
                          ),
                          Positioned(
                            right: 3,
                            top: 2,
                            child: Container(
                              width: 13,
                              height: 13,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppTheme.white, width: 1.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ],
        ),

        // ── Top Floating Search Bar & Address Pill ──────────────────────
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Search pill
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: AppTheme.floatingShadow,
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _onSearchChanged,
                    style: GoogleFonts.plusJakartaSans(fontSize: 15.5, color: AppTheme.ink),
                    decoration: InputDecoration(
                      hintText: AppStrings.tr('search_map'),
                      hintStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 15.5,
                        color: AppTheme.textSecondary,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      suffixIcon: _isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.ink),
                              ),
                            )
                          : (_searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded, color: AppTheme.textMuted),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _suggestions = []);
                                  },
                                )
                              : null),
                    ),
                  ),
                ),

                // Autocomplete dropdown
                if (_suggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: AppTheme.floatingShadow,
                    ),
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, color: AppTheme.borderLight),
                      itemBuilder: (_, i) {
                        final item = _suggestions[i];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.location_on_outlined, color: AppTheme.textSecondary, size: 20),
                          title: Text(
                            item['display_name']?.toString() ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: AppTheme.ink),
                          ),
                          onTap: () => _selectSuggestion(item),
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 10),

                // Address Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppTheme.floatingShadow,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: AppTheme.ink, size: 19),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nearLabel,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textSecondary,
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _addressText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Bottom-left Legend Card OR List Toggle Button ───────────────
        Positioned(
          left: 14,
          bottom: controlsBottom,
          child: _showLegend
              ? Container(
                  width: maxLegendWidth,
                  padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
                  decoration: BoxDecoration(
                    color: AppTheme.white.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.floatingShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _LegendDot(color: AppTheme.success, label: AppStrings.tr('available')),
                          const SizedBox(width: 12),
                          _LegendDot(color: AppTheme.warning, label: AppStrings.tr('full')),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => setState(() => _showLegend = false),
                            child: const Icon(Icons.close_rounded, size: 16, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _LegendDot(
                        color: AppTheme.error,
                        label: AppStrings.tr('closed_today'),
                        expand: true,
                      ),
                    ],
                  ),
                )
              : GestureDetector(
                  onTap: _openSpotsListSheet,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      shape: BoxShape.circle,
                      boxShadow: AppTheme.floatingShadow,
                    ),
                    child: const Icon(Icons.format_list_bulleted_rounded, color: AppTheme.ink, size: 23),
                  ),
                ),
        ),

        // ── Bottom-right Zoom In / Out + Recenter GPS Controls ──────────
        Positioned(
          right: 14,
          bottom: controlsBottom,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Zoom In / Zoom Out pill
              Container(
                width: 46,
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.floatingShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => _zoomBy(1.0),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      child: const SizedBox(
                        width: 46,
                        height: 44,
                        child: Icon(Icons.add_rounded, color: AppTheme.ink, size: 22),
                      ),
                    ),
                    const Divider(height: 1, thickness: 1, indent: 10, endIndent: 10, color: AppTheme.borderLight),
                    InkWell(
                      onTap: () => _zoomBy(-1.0),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                      child: const SizedBox(
                        width: 46,
                        height: 44,
                        child: Icon(Icons.remove_rounded, color: AppTheme.ink, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Recenter GPS button
              GestureDetector(
                onTap: _recenter,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.floatingShadow,
                  ),
                  child: const Icon(Icons.near_me_rounded, color: AppTheme.ink, size: 22),
                ),
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final bool expand;
  const _LegendDot({required this.color, required this.label, this.expand = false});

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 11.8,
        fontWeight: FontWeight.w600,
        color: AppTheme.textSecondary,
      ),
    );
    return Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        if (expand) Expanded(child: text) else text,
      ],
    );
  }
}

class _MiniTag extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MiniTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.bgScaffold,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.ink),
          const SizedBox(width: 5),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.ink)),
        ],
      ),
    );
  }
}
