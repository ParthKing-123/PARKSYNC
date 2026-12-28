import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:parksync/l10n/app_localizations.dart';
import '../../../core/api_client.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/neumorphic_container.dart';
import '../../../shared/widgets/sweet_popup.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Model
// ─────────────────────────────────────────────────────────────────────────────
class SearchParkingSpot {
  final String id;
  final String name;
  final String area;
  final double distanceKm;
  final double ratePerHour;
  final bool isCovered;
  final bool hasCctv;
  final bool isVerified;
  final LatLng position;
  final int availableBays;
  final bool isOnRoute;
  final int detourMeters;
  final String? routeHint;

  SearchParkingSpot({
    required this.id,
    required this.name,
    required this.area,
    required this.distanceKm,
    required this.ratePerHour,
    required this.isCovered,
    required this.hasCctv,
    required this.isVerified,
    required this.position,
    required this.availableBays,
    this.isOnRoute = false,
    this.detourMeters = 0,
    this.routeHint,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Transport mode (Google Maps tabs)
// ─────────────────────────────────────────────────────────────────────────────
enum TransportMode { car, bike, bus, walk }

extension TransportModeExt on TransportMode {
  String get label {
    switch (this) {
      case TransportMode.car: return 'Car';
      case TransportMode.bike: return 'Bike';
      case TransportMode.bus: return 'Bus';
      case TransportMode.walk: return 'Walk';
    }
  }
  IconData get icon {
    switch (this) {
      case TransportMode.car: return Icons.directions_car_rounded;
      case TransportMode.bike: return Icons.two_wheeler_rounded;
      case TransportMode.bus: return Icons.directions_bus_rounded;
      case TransportMode.walk: return Icons.directions_walk_rounded;
    }
  }
  String get osrmProfile {
    switch (this) {
      case TransportMode.car: return 'driving';
      case TransportMode.bike: return 'driving'; // OSRM demo only has driving/cycling/foot
      case TransportMode.bus: return 'driving';
      case TransportMode.walk: return 'foot';
    }
  }
  double get speedFactor {
    switch (this) {
      case TransportMode.car: return 1.0;
      case TransportMode.bike: return 0.85;
      case TransportMode.bus: return 1.25;
      case TransportMode.walk: return 4.0;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────
class SearchScreen extends StatefulWidget {
  final String destination;
  const SearchScreen({super.key, required this.destination});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // ── Coordinates ────────────────────────────────────────────────────────
  LatLng _sourceLatLng = const LatLng(18.5018, 73.8586);
  LatLng _destLatLng = const LatLng(18.4485, 73.8587);
  LatLng? _userDeviceLocation;

  late TextEditingController _sourceCtrl;
  late TextEditingController _destCtrl;
  String _sourceTitle = 'Your location';
  String _destTitle = '';

  // ── Route state ────────────────────────────────────────────────────────
  TransportMode _transportMode = TransportMode.car;
  List<LatLng> _routePoints = [];
  double _routeDistanceKm = 0.0;
  int _routeDurationMinutes = 0;
  bool _isCalculatingRoute = false;
  SearchParkingSpot? _routedSpot;
  String? _selectedSpotId;
  bool _isNavigating = false;

  String get _etaString {
    final now = DateTime.now().add(Duration(minutes: _routeDurationMinutes));
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final ampm = now.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  int _getDurationForMode(TransportMode mode) {
    if (_routeDistanceKm <= 0) {
      switch (mode) {
        case TransportMode.bike: return 4;
        case TransportMode.bus: return 8;
        case TransportMode.walk: return 18;
        case TransportMode.car: return 5;
      }
    }
    return math.max(1, (_routeDistanceKm * 2.6 * mode.speedFactor).round());
  }

  void _startJourney() {
    setState(() {
      _isNavigating = true;
    });
    _mapController.move(_sourceLatLng, 17.0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.navigation_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Navigation started toward $_destTitle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: _gmGreen,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _endJourney() {
    setState(() {
      _isNavigating = false;
    });
    _fitBounds(_routePoints);
    SweetPopup.show(
      context,
      title: 'Journey Ended',
      message: 'You have arrived near $_destTitle. Select any nearby parking bay to book your slot.',
      icon: Icons.check_circle_rounded,
      iconColor: _gmGreen,
    );
  }

  // ── Search UI ──────────────────────────────────────────────────────────
  String _activeSearchField = 'none'; // 'source' | 'dest' | 'none'
  bool _isSearchingLocation = false;
  bool _isDetectingGps = false;
  List<Map<String, dynamic>> _searchResults = [];

  // ── Spots ──────────────────────────────────────────────────────────────
  List<SearchParkingSpot> _allSpots = [];
  List<dynamic> _backendRawSpots = [];
  String _spotFilter = 'on_route'; // 'on_route' | 'all'
  bool _filterCovered = false;

  final MapController _mapController = MapController();

  // Reliable ESRI World Street Map (Akamai CDN – no key, no watermark)
  static const String _tileUrl =
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';

  // ── Google Maps colours ────────────────────────────────────────────────
  static const _gmBlue    = Color(0xFF4285F4);
  static const _gmGreen   = Color(0xFF34A853);
  static const _gmRed     = Color(0xFFEA4335);
  static const _gmYellow  = Color(0xFFFBBC05);
  static const _gmDarkBg  = Color(0xFF1E1E1E);

  // ─────────────────────────────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    final initialDest = widget.destination.trim().isNotEmpty
        ? widget.destination.trim()
        : 'Katraj, Pune';
    _destTitle = initialDest.split(',').first.trim();

    _sourceCtrl = TextEditingController(text: 'Your location');
    _destCtrl = TextEditingController(text: initialDest);

    _generateCorridorSpots(_sourceLatLng, _destLatLng);
    _initRoute(initialDest);
    _fetchLiveBackendSpots();
  }

  Future<void> _initRoute(String destQuery) async {
    await _resolveCoordinates(destQuery, 'dest');
    await _detectCurrentLocation(silent: true, updateRoute: false);
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _calculateRoute();
    });
  }

  @override
  void dispose() {
    _sourceCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────
  // Backend spots
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _fetchLiveBackendSpots() async {
    try {
      final res = await ApiClient().dio.get('/parking');
      if (res.data is List && (res.data as List).isNotEmpty) {
        _backendRawSpots = res.data as List;
        _mergeBackendSpots();
      }
    } catch (e) {
      debugPrint('[SearchScreen] backend: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // OSRM Routing
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _calculateRoute({LatLng? toDest, SearchParkingSpot? targetSpot}) async {
    final from = _sourceLatLng;
    final to = toDest ?? _destLatLng;

    setState(() {
      _isCalculatingRoute = true;
      if (targetSpot != null) {
        _routedSpot = targetSpot;
        _selectedSpotId = targetSpot.id;
      }
    });

    // Instant fallback line
    const distCalc = Distance();
    final straightM = distCalc.as(LengthUnit.Meter, from, to);
    final estKm = math.max(0.3, (straightM / 1000) * 1.25);
    final estMin = math.max(1, (estKm * 2.6 * _transportMode.speedFactor).round());

    final prelim = _curvedInterpolation(from, to);
    setState(() {
      _routePoints = prelim;
      _routeDistanceKm = double.parse(estKm.toStringAsFixed(1));
      _routeDurationMinutes = estMin;
    });
    _fitBounds(prelim);
    _generateCorridorSpots(from, to);

    // OSRM real geometry
    try {
      final profile = _transportMode.osrmProfile;
      final url = 'https://router.project-osrm.org/route/v1/$profile/'
          '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
          '?overview=full&geometries=geojson&steps=true';

      final res = await Dio().get(url, options: Options(
        headers: kIsWeb ? null : {'User-Agent': 'ParkSync/1.0'},
        sendTimeout: const Duration(seconds: 4),
        receiveTimeout: const Duration(seconds: 4),
      ));

      if (res.data != null &&
          res.data['routes'] != null &&
          (res.data['routes'] as List).isNotEmpty) {
        final route = res.data['routes'][0];
        final distM = (route['distance'] as num?)?.toDouble() ?? straightM;
        final durS = (route['duration'] as num?)?.toDouble() ?? (estMin * 60);
        final geo = route['geometry'];
        if (geo != null && geo['coordinates'] != null) {
          final List raw = geo['coordinates'];
          final pts = raw.map<LatLng>((c) =>
              LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble())).toList();
          if (mounted && pts.isNotEmpty) {
            final adjustedDur = (durS / 60.0 * _transportMode.speedFactor).round();
            setState(() {
              _routePoints = pts;
              _routeDistanceKm = double.parse((distM / 1000).toStringAsFixed(1));
              _routeDurationMinutes = math.max(1, adjustedDur);
              _isCalculatingRoute = false;
            });
            _fitBounds(pts);
            _mergeBackendSpots();
          }
        }
      }
    } catch (e) {
      debugPrint('[OSRM] fallback: $e');
      if (mounted) setState(() => _isCalculatingRoute = false);
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // Corridor spots generator
  // ─────────────────────────────────────────────────────────────────────
  void _generateCorridorSpots(LatLng start, LatLng end) {
    const distCalc = Distance();
    final totalM = distCalc.as(LengthUnit.Meter, start, end);

    LatLng pointAlong(double t, double lateralM) {
      final lat = start.latitude + (end.latitude - start.latitude) * t;
      final lng = start.longitude + (end.longitude - start.longitude) * t;
      final dLat = end.latitude - start.latitude;
      final dLng = end.longitude - start.longitude;
      final n = math.sqrt(dLat * dLat + dLng * dLng);
      final pLat = (n > 0) ? (-dLng / n) * (lateralM / 111139) : 0.0;
      final pLng = (n > 0) ? (dLat / n) * (lateralM / (111139 * math.cos(lat * math.pi / 180))) : 0.0;
      return LatLng(lat + pLat, lng + pLng);
    }

    double km(LatLng p) {
      final m = distCalc.as(LengthUnit.Meter, start, p);
      return double.parse(((m / 1000) * 1.2).toStringAsFixed(1));
    }

    final totalKm = totalM / 1000;
    final spots = [
      _makeSpot('er1', pointAlong(0.18, 60), km, '${_sourceTitle} Transit Bay',
          '${_sourceTitle} Corridor', 35, 8, 60, true,
          '${math.max(1, (km(pointAlong(0.18, 60)) * 2.5).round())} min into drive • 60m off'),
      _makeSpot('er2', pointAlong(0.42, -85), km, 'Midway Highway Lot',
          'Central Ring Road', 30, 14, 85, true,
          'Midway (${(totalKm * 0.42).toStringAsFixed(1)} km) • 85m off'),
      _makeSpot('er3', pointAlong(0.65, 70), km, 'Corridor Basement Bay',
          'Metro Link Junction', 40, 6, 70, true,
          '${(totalKm * 0.65).toStringAsFixed(1)} km mark • 70m off'),
      _makeSpot('er4', pointAlong(0.88, -40), km, '$_destTitle Gate Parking',
          '$_destTitle Central', 50, 5, 40, true,
          'Near destination • 40m off'),
      _makeSpot('er5', pointAlong(0.55, 110), km, 'Junction Smart Park',
          'Expressway Exit', 25, 11, 110, true,
          'Midway value lot • 110m off'),
    ];

    setState(() {
      _allSpots = spots;
      _selectedSpotId ??= spots.first.id;
    });
  }

  SearchParkingSpot _makeSpot(String id, LatLng pos, double Function(LatLng) km,
      String name, String area, double rate, int bays, int detour, bool onRoute, String hint) {
    return SearchParkingSpot(
      id: id, position: pos, name: name, area: area,
      distanceKm: km(pos), ratePerHour: rate, isCovered: rate >= 35,
      hasCctv: true, isVerified: true, availableBays: bays,
      isOnRoute: onRoute, detourMeters: detour, routeHint: hint,
    );
  }

  void _mergeBackendSpots() {
    if (_backendRawSpots.isEmpty) return;
    const distCalc = Distance();
    final src = _sourceLatLng;

    final bSpots = _backendRawSpots.map((item) {
      final m = Map<String, dynamic>.from(item as Map);
      final lat = (m['latitude'] as num?)?.toDouble() ?? _destLatLng.latitude;
      final lng = (m['longitude'] as num?)?.toDouble() ?? _destLatLng.longitude;
      final pos = LatLng(lat, lng);
      final distM = distCalc.as(LengthUnit.Meter, src, pos);
      final distKm = (distM / 1000) * 1.25;

      double minDist = double.infinity;
      if (_routePoints.isNotEmpty) {
        final step = math.max(1, _routePoints.length ~/ 30);
        for (int i = 0; i < _routePoints.length; i += step) {
          final d = distCalc.as(LengthUnit.Meter, _routePoints[i], pos);
          if (d < minDist) minDist = d;
        }
      }
      final onRoute = minDist <= 1200;

      return SearchParkingSpot(
        id: m['id']?.toString() ?? 'be_${DateTime.now().millisecondsSinceEpoch}',
        name: m['title']?.toString() ?? 'ParkSync Bay',
        area: m['area']?.toString() ?? m['city']?.toString() ?? _destTitle,
        distanceKm: double.parse(distKm.toStringAsFixed(1)),
        ratePerHour: (m['pricePerHour'] as num?)?.toDouble() ?? 40,
        isCovered: m['covered'] == true,
        hasCctv: m['cctv'] == true,
        isVerified: true,
        position: pos,
        availableBays: (m['availableBays'] as num?)?.toInt() ?? 2,
        isOnRoute: onRoute,
        detourMeters: minDist.isFinite ? minDist.round() : 200,
        routeHint: onRoute ? 'En-route • ${minDist.round()}m off road' : '${distKm.toStringAsFixed(1)} km from origin',
      );
    }).toList();

    setState(() {
      final ids = bSpots.map((s) => s.id).toSet();
      final gen = _allSpots.where((s) => !ids.contains(s.id)).toList();
      _allSpots = [...bSpots, ...gen];
    });
  }

  // ─────────────────────────────────────────────────────────────────────
  // Geocoding & GPS
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _searchLocation(String query, String field) async {
    if (query.trim().isEmpty) { setState(() => _searchResults.clear()); return; }
    setState(() { _isSearchingLocation = true; _activeSearchField = field; _searchResults.clear(); });

    try {
      final url = 'https://nominatim.openstreetmap.org/search'
          '?q=${Uri.encodeComponent(query.trim())}&format=json&addressdetails=1&limit=5&countrycodes=in';
      final res = await Dio().get(url, options: Options(
        headers: kIsWeb ? null : {'User-Agent': 'ParkSync/1.0 (contact@parksync.app)'},
      ));
      if (res.data is List && (res.data as List).isNotEmpty) {
        setState(() {
          _searchResults = (res.data as List).map<Map<String, dynamic>>((i) => {
            'name': i['display_name'] ?? '',
            'lat': double.tryParse(i['lat'].toString()) ?? 0.0,
            'lon': double.tryParse(i['lon'].toString()) ?? 0.0,
          }).toList();
          _isSearchingLocation = false;
        });
      } else {
        if (mounted) setState(() => _isSearchingLocation = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isSearchingLocation = false);
    }
  }

  Future<void> _resolveCoordinates(String query, String field) async {
    if (query.trim().isEmpty) return;
    try {
      final url = 'https://nominatim.openstreetmap.org/search'
          '?q=${Uri.encodeComponent(query.trim())}&format=json&limit=1&countrycodes=in';
      final res = await Dio().get(url, options: Options(
        headers: kIsWeb ? null : {'User-Agent': 'ParkSync/1.0'},
      ));
      if (res.data is List && (res.data as List).isNotEmpty) {
        final f = res.data.first;
        final lat = double.tryParse(f['lat'].toString());
        final lon = double.tryParse(f['lon'].toString());
        if (lat != null && lon != null) {
          setState(() {
            if (field == 'source') { _sourceLatLng = LatLng(lat, lon); }
            else { _destLatLng = LatLng(lat, lon); }
          });
        }
      }
    } catch (_) {}
  }

  void _selectResult(Map<String, dynamic> item) {
    final pos = LatLng(item['lat'] as double, item['lon'] as double);
    final short = item['name'].toString().split(',').first.trim();
    setState(() {
      if (_activeSearchField == 'source') {
        _sourceLatLng = pos; _sourceTitle = short; _sourceCtrl.text = short;
      } else {
        _destLatLng = pos; _destTitle = short; _destCtrl.text = short;
      }
      _activeSearchField = 'none'; _searchResults.clear();
    });
    _calculateRoute();
  }

  Future<void> _detectCurrentLocation({bool silent = false, bool updateRoute = true}) async {
    setState(() => _isDetectingGps = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.deniedForever) { setState(() => _isDetectingGps = false); return; }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 6),
      );
      final ll = LatLng(pos.latitude, pos.longitude);
      String area = 'Your location';
      try {
        final r = await Dio().get(
          'https://nominatim.openstreetmap.org/reverse?lat=${pos.latitude}&lon=${pos.longitude}&format=json',
          options: Options(headers: kIsWeb ? null : {'User-Agent': 'ParkSync/1.0'}),
        );
        if (r.data?['address'] != null) {
          final a = r.data['address'];
          area = a['suburb'] ?? a['neighbourhood'] ?? a['city_district'] ?? a['city'] ?? 'Your location';
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _userDeviceLocation = ll; _sourceLatLng = ll;
          _sourceTitle = area; _sourceCtrl.text = area;
          _isDetectingGps = false;
        });
        if (updateRoute) _calculateRoute();
        if (!silent) {
          SweetPopup.show(context, title: 'GPS Locked', message: 'Start: $area', icon: Icons.my_location_rounded);
        }
      }
    } catch (_) { if (mounted) setState(() => _isDetectingGps = false); }
  }

  void _swapSourceDest() {
    setState(() {
      final tt = _sourceCtrl.text; _sourceCtrl.text = _destCtrl.text; _destCtrl.text = tt;
      final tn = _sourceTitle; _sourceTitle = _destTitle; _destTitle = tn;
      final tp = _sourceLatLng; _sourceLatLng = _destLatLng; _destLatLng = tp;
    });
    _calculateRoute();
  }

  // ─────────────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────────────
  void _fitBounds(List<LatLng> pts) {
    if (pts.isEmpty || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || pts.isEmpty) return;
      try {
        _mapController.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(pts),
          padding: const EdgeInsets.only(top: 180, bottom: 200, left: 40, right: 40),
        ));
      } catch (_) {}
    });
  }

  List<LatLng> _curvedInterpolation(LatLng s, LatLng e) {
    final pts = <LatLng>[];
    const n = 20;
    final mLat = (s.latitude + e.latitude) / 2;
    final mLng = (s.longitude + e.longitude) / 2;
    final dx = e.longitude - s.longitude;
    final dy = e.latitude - s.latitude;
    final norm = math.sqrt(dx * dx + dy * dy);
    final off = (norm > 0) ? norm * 0.06 : 0.001;
    final cLat = mLat - (dx / (norm > 0 ? norm : 1)) * off;
    final cLng = mLng + (dy / (norm > 0 ? norm : 1)) * off;
    for (int i = 0; i <= n; i++) {
      final t = i / n;
      pts.add(LatLng(
        (1 - t) * (1 - t) * s.latitude + 2 * (1 - t) * t * cLat + t * t * e.latitude,
        (1 - t) * (1 - t) * s.longitude + 2 * (1 - t) * t * cLng + t * t * e.longitude,
      ));
    }
    return pts;
  }

  List<SearchParkingSpot> get _displayedSpots {
    return _allSpots.where((s) {
      if (_filterCovered && !s.isCovered) return false;
      if (_spotFilter == 'on_route' && !s.isOnRoute) return false;
      return true;
    }).toList();
  }

  void _zoomIn() { try { final z = _mapController.camera.zoom; if (z < 18) _mapController.move(_mapController.camera.center, z + 1); } catch (_) {} }
  void _zoomOut() { try { final z = _mapController.camera.zoom; if (z > 3) _mapController.move(_mapController.camera.center, z - 1); } catch (_) {} }

  // ─────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final spots = _displayedSpots;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onRouteCount = _allSpots.where((s) => s.isOnRoute).length;
    final panelBg = isDark ? const Color(0xFF0F201C) : Colors.white;
    final subtitleC = isDark ? const Color(0xFFAAC7BF) : const Color(0xFF5A7A72);

    // ── Markers ──────────────────────────────────────────────────────────
    final markers = <Marker>[
      // Source – Google Maps blue pulsing dot style
      Marker(
        point: _sourceLatLng,
        width: 28, height: 28,
        child: IgnorePointer(
          child: Center(
            child: Container(
              width: 22, height: 22,
              decoration: BoxDecoration(
                color: _gmBlue,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [BoxShadow(color: _gmBlue.withValues(alpha: 0.4), blurRadius: 12, spreadRadius: 2)],
              ),
            ),
          ),
        ),
      ),

      // Destination – Google Maps red pin
      Marker(
        point: _destLatLng,
        width: 44,
        height: 52,
        alignment: Alignment.topCenter,
        child: IgnorePointer(
          child: Icon(
            Icons.location_pin,
            size: 48,
            color: _gmRed,
            shadows: const [
              Shadow(
                color: Colors.black38,
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
        ),
      ),

      // Parking spots along route (Google Maps style POI badges)
      ...spots.map((spot) {
        final isSelected = _selectedSpotId == spot.id;
        return Marker(
          point: spot.position,
          width: isSelected ? 76 : 68,
          height: 38,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                _selectedSpotId = spot.id;
                _routedSpot = spot;
              });
              _mapController.move(spot.position, 16.0);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _gmGreen
                        : (isDark ? const Color(0xFF1B3830) : Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white
                          : (spot.isOnRoute ? _gmGreen : const Color(0xFFBDC1C6)),
                      width: isSelected ? 2.0 : 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isSelected ? 0.35 : 0.2),
                        blurRadius: isSelected ? 8 : 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_parking_rounded,
                        size: 13,
                        color: isSelected
                            ? Colors.white
                            : (spot.isOnRoute ? _gmGreen : (isDark ? AppTheme.butter : AppTheme.forestGreen)),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '₹${spot.ratePerHour.toInt()}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? AppTheme.butter : AppTheme.forestGreen),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _gmGreen
                        : (spot.isOnRoute ? _gmGreen : (isDark ? Colors.grey.shade400 : Colors.grey.shade700)),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    ];

    return Scaffold(
      body: Stack(
        children: [
          // ═══════════════════════════════════════════════════════════════
          // 1. MAP
          // ═══════════════════════════════════════════════════════════════
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _destLatLng,
                initialZoom: 14.0,
                minZoom: 3, maxZoom: 19,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
                onTap: (_, __) {
                  // Dismiss search results on map tap
                  if (_searchResults.isNotEmpty) setState(() { _searchResults.clear(); _activeSearchField = 'none'; });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: _tileUrl,
                  userAgentPackageName: 'com.parksync.app',
                  maxNativeZoom: 19, maxZoom: 19,
                  panBuffer: 1, keepBuffer: 5,
                  tileDisplay: const TileDisplay.instantaneous(),
                  evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                ),
                if (_routePoints.isNotEmpty)
                  IgnorePointer(
                    child: PolylineLayer(polylines: [
                      Polyline(points: _routePoints, strokeWidth: 8, color: _gmBlue.withValues(alpha: 0.3), strokeCap: StrokeCap.round, strokeJoin: StrokeJoin.round),
                      Polyline(points: _routePoints, strokeWidth: 5, color: _gmBlue, strokeCap: StrokeCap.round, strokeJoin: StrokeJoin.round),
                    ]),
                  ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),

          // ESRI attribution
          Positioned(
            right: 8, bottom: _isNavigating ? 95 : 210,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(3)),
              child: const Text('© Esri, OpenStreetMap', style: TextStyle(color: Colors.white60, fontSize: 8)),
            ),
          ),

          // ═══════════════════════════════════════════════════════════════
          // 2. TOP PANEL — Google Maps style
          // ═══════════════════════════════════════════════════════════════
          if (!_isNavigating)
            Positioned(
              top: 0, left: 0, right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Dual search card ───────────────────────────────────
                    Container(
                      decoration: BoxDecoration(
                        color: panelBg,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.15), blurRadius: 16, offset: const Offset(0, 4))],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 6, 8, 4),
                            child: Row(
                              children: [
                                // Back arrow
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                  icon: Icon(Icons.arrow_back_rounded, size: 22, color: isDark ? AppTheme.butter : AppTheme.forestGreen),
                                  onPressed: () {
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go('/guest-home');
                                    }
                                  },
                                  splashRadius: 18,
                                ),
                                // Vertical dots column (Google Maps style)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 10, height: 10,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(color: _gmBlue, width: 2.5),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Container(width: 2, height: 3, color: isDark ? Colors.grey.shade600 : Colors.grey.shade400),
                                      const SizedBox(height: 2),
                                      Container(width: 2, height: 3, color: isDark ? Colors.grey.shade600 : Colors.grey.shade400),
                                      const SizedBox(height: 2),
                                      Container(width: 2, height: 3, color: isDark ? Colors.grey.shade600 : Colors.grey.shade400),
                                      const SizedBox(height: 3),
                                      const Icon(Icons.location_on, size: 13, color: _gmRed),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                // Source & Destination inputs
                                Expanded(
                                  child: Column(
                                    children: [
                                      _buildSearchField(
                                        controller: _sourceCtrl,
                                        hint: 'Choose starting point',
                                        isDark: isDark,
                                        field: 'source',
                                        trailing: _isDetectingGps
                                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                          : IconButton(
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                              icon: Icon(Icons.my_location_rounded, size: 18, color: _gmBlue),
                                              onPressed: () => _detectCurrentLocation(),
                                              splashRadius: 16,
                                              tooltip: 'Use GPS',
                                            ),
                                      ),
                                      Divider(height: 1, indent: 0, endIndent: 0, color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                                      _buildSearchField(
                                        controller: _destCtrl,
                                        hint: 'Choose destination',
                                        isDark: isDark,
                                        field: 'dest',
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                // Swap button with circular touch container
                                Container(
                                  width: 34, height: 34,
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF1E3A32) : const Color(0xFFF0F4F8),
                                    shape: BoxShape.circle,
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                                    icon: Icon(Icons.swap_vert_rounded, size: 20, color: isDark ? AppTheme.accentGold : _gmBlue),
                                    onPressed: _swapSourceDest,
                                    splashRadius: 17,
                                    tooltip: 'Swap locations',
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Hairline divider above transport tabs
                          Divider(height: 1, thickness: 0.6, color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),

                          // ── Transport Mode Tabs (Google Maps Exact Style with Durations) ───────
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Row(
                              children: TransportMode.values.map((mode) {
                                final active = _transportMode == mode;
                                final modeDuration = _getDurationForMode(mode);
                                return Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      setState(() => _transportMode = mode);
                                      _calculateRoute();
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      margin: const EdgeInsets.symmetric(horizontal: 2),
                                      padding: const EdgeInsets.symmetric(vertical: 6),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? (isDark ? _gmBlue.withValues(alpha: 0.25) : const Color(0xFFE8F0FE))
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: active ? _gmBlue : Colors.transparent,
                                          width: active ? 1.5 : 0,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            mode.icon,
                                            size: 20,
                                            color: active ? _gmBlue : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '$modeDuration min',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                              color: active ? _gmBlue : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Search suggestions dropdown ────────────────────────
                    if (_searchResults.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        constraints: const BoxConstraints(maxHeight: 220),
                        decoration: BoxDecoration(
                          color: panelBg,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          children: _searchResults.map((item) {
                            return ListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              leading: Icon(
                                Icons.location_on_outlined,
                                size: 20,
                                color: _activeSearchField == 'source' ? _gmBlue : _gmRed,
                              ),
                              title: Text(
                                item['name'],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87),
                              ),
                              onTap: () => _selectResult(item),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ═══════════════════════════════════════════════════════════════
          // 2B. ACTIVE IN-DRIVE NAVIGATION HEADER (Turn-by-Turn Mode)
          // ═══════════════════════════════════════════════════════════════
          if (_isNavigating)
            Positioned(
              top: 0, left: 0, right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D5E36),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.turn_right_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'In 150 m',
                              style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Head toward $_destTitle',
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.speed_rounded, color: Colors.white, size: 14),
                            SizedBox(width: 4),
                            Text('28 km/h', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ═══════════════════════════════════════════════════════════════
          // 3. ROUTE INFO PILL (Google Maps green banner)
          // ═══════════════════════════════════════════════════════════════
          if (_routePoints.isNotEmpty && _searchResults.isEmpty && !_isNavigating)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 160,
              left: 12, right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF13382E) : const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _gmGreen.withValues(alpha: 0.35),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(_transportMode.icon, size: 19, color: _gmGreen),
                    const SizedBox(width: 8),
                    Text(
                      '$_routeDurationMinutes min',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '($_routeDistanceKm km)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? const Color(0xFFAAC7BF) : const Color(0xFF558B6E),
                        ),
                      ),
                    ),
                    if (_isCalculatingRoute) ...[
                      const SizedBox(width: 6),
                      const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: _gmGreen)),
                    ],
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _startJourney,
                      icon: const Icon(Icons.navigation_rounded, color: Colors.white, size: 14),
                      label: const Text('Start', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gmGreen,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        minimumSize: const Size(0, 30),
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _fitBounds(_routePoints),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.crop_free_rounded, size: 16, color: isDark ? Colors.white70 : Colors.black54),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ═══════════════════════════════════════════════════════════════
          // 4. FLOATING MAP CONTROLS
          // ═══════════════════════════════════════════════════════════════
          Positioned(
            right: 12,
            bottom: _isNavigating ? 95 : 180,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _fab(Icons.my_location_rounded, isDark, () => _detectCurrentLocation(), highlight: true),
                const SizedBox(height: 6),
                _fab(Icons.add_rounded, isDark, _zoomIn),
                const SizedBox(height: 4),
                _fab(Icons.remove_rounded, isDark, _zoomOut),
              ],
            ),
          ),

          // ═══════════════════════════════════════════════════════════════
          // 5. BOTTOM SECTION — Parking Bays Along Corridor (Google Maps POI Carousel)
          // ═══════════════════════════════════════════════════════════════
          if (!_isNavigating)
            Positioned(
              left: 0, right: 0, bottom: 8,
              child: SafeArea(
                child: Container(
                  color: Colors.transparent,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Action Row: Filter Chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            _filterChip('🚗 On Route ($onRouteCount)', _spotFilter == 'on_route', () => setState(() => _spotFilter = 'on_route'), isDark),
                            const SizedBox(width: 6),
                            _filterChip('All (${_allSpots.length})', _spotFilter == 'all', () => setState(() => _spotFilter = 'all'), isDark),
                            const SizedBox(width: 6),
                            _filterChip('🏠 Covered', _filterCovered, () => setState(() => _filterCovered = !_filterCovered), isDark),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Floating Parking Carousel Cards
                      SizedBox(
                        height: 128,
                        child: spots.isEmpty
                            ? Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF0F2B25) : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6)],
                                  ),
                                  child: Text('No parking bays found on this segment.', style: TextStyle(color: subtitleC, fontWeight: FontWeight.w600, fontSize: 12)),
                                ),
                              )
                            : ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                itemCount: spots.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 8),
                                itemBuilder: (_, i) => _spotCard(spots[i], isDark),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ═══════════════════════════════════════════════════════════════
          // 5B. ACTIVE IN-DRIVE NAVIGATION BOTTOM CARD (End Journey)
          // ═══════════════════════════════════════════════════════════════
          if (_isNavigating)
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: SafeArea(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F2B25) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _etaString,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: _gmGreen.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'ETA',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: _gmGreen,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$_routeDurationMinutes min • $_routeDistanceKm km remaining',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark ? const Color(0xFFAAC7BF) : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // End Journey Button
                      ElevatedButton.icon(
                        onPressed: _endJourney,
                        icon: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                        label: const Text(
                          'End Journey',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD32F2F),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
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
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // Sub-widgets
  // ─────────────────────────────────────────────────────────────────────
  Widget _buildSearchField({
    required TextEditingController controller,
    required String hint,
    required bool isDark,
    required String field,
    Widget? trailing,
  }) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                hintStyle: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w400),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) => _searchLocation(v, field),
              onSubmitted: (v) => _searchLocation(v, field),
              onTap: () => setState(() { _activeSearchField = field; }),
            ),
          ),
          if (trailing != null) trailing,
          if (controller.text.isNotEmpty && trailing == null)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: Icon(Icons.clear_rounded, size: 16, color: isDark ? Colors.grey.shade500 : Colors.grey.shade600),
              onPressed: () { controller.clear(); setState(() => _searchResults.clear()); },
              splashRadius: 14,
            ),
        ],
      ),
    );
  }

  Widget _fab(IconData icon, bool isDark, VoidCallback onTap, {bool highlight = false}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 42, height: 42,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B3830) : Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Icon(icon, size: 20, color: highlight ? _gmBlue : (isDark ? AppTheme.butter : AppTheme.forestGreen)),
      ),
    );
  }

  Widget _filterChip(String label, bool active, VoidCallback onTap, bool isDark) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? (isDark ? _gmGreen.withValues(alpha: 0.2) : _gmGreen.withValues(alpha: 0.12))
              : (isDark ? const Color(0xFF1B3830) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? _gmGreen : (isDark ? const Color(0xFF2A5A4E) : const Color(0xFFD0D5DD)), width: active ? 1.5 : 1),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4, offset: const Offset(0, 1))],
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? _gmGreen : (isDark ? AppTheme.butter : AppTheme.forestGreen))),
      ),
    );
  }

  Widget _spotCard(SearchParkingSpot spot, bool isDark) {
    final isSelected = _selectedSpotId == spot.id;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedSpotId = spot.id;
          _routedSpot = spot;
        });
        _mapController.move(spot.position, 16.0);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 272,
        height: 124,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF14402F) : const Color(0xFFF0FDF4))
              : (isDark ? const Color(0xFF13362E) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _gmGreen : (isDark ? const Color(0xFF2E6556) : const Color(0xFFE0E0E0)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top: On-route badge + Price
            Row(
              children: [
                if (spot.isOnRoute)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _gmGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.route_rounded, size: 10, color: _gmGreen),
                        const SizedBox(width: 3),
                        Text(
                          'ON ROUTE • ${spot.detourMeters}m off',
                          style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: _gmGreen),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    '${spot.distanceKm} km away',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFAAC7BF) : Colors.grey.shade600,
                    ),
                  ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.accentGold.withValues(alpha: 0.15) : const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '₹${spot.ratePerHour.toInt()}/hr',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                      color: isDark ? AppTheme.accentGold : const Color(0xFFE65100),
                    ),
                  ),
                ),
              ],
            ),

            // Middle: Name & route hint
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  spot.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  spot.routeHint ?? '${spot.distanceKm} km • ${spot.area}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: isDark ? const Color(0xFFAAC7BF) : Colors.grey.shade600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),

            // Bottom row: bays counter + actions
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: _gmGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle_rounded, size: 11, color: _gmGreen),
                      const SizedBox(width: 3),
                      Text('${spot.availableBays} bays', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: _gmGreen)),
                    ],
                  ),
                ),
                if (spot.isCovered) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.roofing_rounded, size: 13, color: isDark ? AppTheme.butter : AppTheme.forestGreen),
                ],
                const Spacer(),
                SizedBox(
                  height: 26,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      side: BorderSide(color: _gmBlue.withValues(alpha: 0.6)),
                      foregroundColor: _gmBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _calculateRoute(toDest: spot.position, targetSpot: spot),
                    icon: const Icon(Icons.directions_rounded, size: 12),
                    label: const Text('Route', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 10)),
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  height: 26,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      backgroundColor: _gmBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => context.push('/parking-detail', extra: spot.id),
                    child: const Text('Book', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 10)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
