import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../core/api_client.dart';

/// Unified Parking Lot model used across Home, Map, Detail & Saved screens.
class ParkingLotItem {
  final String id;
  final String name;
  final String area;
  final String city;
  final String address;
  final double latitude;
  final double longitude;
  final double pricePerHour;
  final int totalBays;
  final int availableBays;
  final bool covered;
  final bool cctv;
  final bool security;
  final bool hasEv;
  final bool isOpenNow;
  final String status; // 'available', 'full', 'closed'
  final String spaceType;
  final String hostName;
  final String hostPhone;
  final String hostEmail;
  final String operatingHours;
  final double bayLengthM;
  final double bayWidthM;
  final double? bayHeightM; // null = Open Sky (unlimited height)
  final String? imageUrl;
  final double? distanceKm;
  final double rating;

  const ParkingLotItem({
    required this.id,
    required this.name,
    required this.area,
    required this.city,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.pricePerHour,
    required this.totalBays,
    required this.availableBays,
    this.covered = false,
    this.cctv = false,
    this.security = false,
    this.hasEv = false,
    this.isOpenNow = true,
    this.status = 'available',
    this.spaceType = 'Covered',
    this.hostName = 'Verified Host',
    this.hostPhone = '+91 98765 43210',
    this.hostEmail = 'support@parksync.in',
    this.operatingHours = '6:00 AM - 11:00 PM',
    this.bayLengthM = 5.0,
    this.bayWidthM = 2.5,
    this.bayHeightM = 2.3,
    this.imageUrl,
    this.distanceKm,
    this.rating = 4.6,
  });

  LatLng get latLng => LatLng(latitude, longitude);

  ParkingLotItem withDistanceFrom(LatLng origin) {
    final km = ParkingService.haversineKm(origin.latitude, origin.longitude, latitude, longitude);
    return ParkingLotItem(
      id: id,
      name: name,
      area: area,
      city: city,
      address: address,
      latitude: latitude,
      longitude: longitude,
      pricePerHour: pricePerHour,
      totalBays: totalBays,
      availableBays: availableBays,
      covered: covered,
      cctv: cctv,
      security: security,
      hasEv: hasEv,
      isOpenNow: isOpenNow,
      status: status,
      spaceType: spaceType,
      hostName: hostName,
      hostPhone: hostPhone,
      hostEmail: hostEmail,
      operatingHours: operatingHours,
      bayLengthM: bayLengthM,
      bayWidthM: bayWidthM,
      bayHeightM: bayHeightM,
      imageUrl: imageUrl,
      distanceKm: km,
      rating: rating,
    );
  }

  factory ParkingLotItem.fromJson(Map<String, dynamic> map) {
    final total = (map['totalBays'] as num?)?.toInt() ?? 1;
    final avail = (map['availableBays'] as num?)?.toInt() ?? total;
    final rawStatus = map['status']?.toString().toUpperCase() ?? 'ACTIVE';
    String availabilityStatus = 'available';
    bool openNow = true;
    if (rawStatus == 'PAUSED' || rawStatus == 'CLOSED') {
      availabilityStatus = 'closed';
      openNow = false;
    } else if (avail <= 0) {
      availabilityStatus = 'full';
    }

    final title = map['title']?.toString() ?? 'ParkSync Space';
    final desc = (map['description']?.toString() ?? '').toLowerCase();
    final images = map['images'] as List<dynamic>?;
    final firstImg = (images != null && images.isNotEmpty)
        ? (images.first as Map)['imageUrl']?.toString()
        : null;

    return ParkingLotItem(
      id: map['id']?.toString() ?? '',
      name: title,
      area: map['area']?.toString() ?? map['city']?.toString() ?? 'Central Area',
      city: map['city']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 18.5204,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 73.8567,
      pricePerHour: (map['pricePerHour'] as num?)?.toDouble() ?? 40.0,
      totalBays: total,
      availableBays: avail,
      covered: map['covered'] == true,
      cctv: map['cctv'] == true,
      security: map['security'] == true,
      hasEv: map['hasEv'] == true || desc.contains('ev') || title.toLowerCase().contains('ev'),
      isOpenNow: openNow,
      status: availabilityStatus,
      spaceType: map['spaceType']?.toString() ?? 'Standard',
      hostName: map['provider']?['displayName']?.toString() ??
          map['provider']?['user']?['name']?.toString() ??
          map['hostDisplayName']?.toString() ??
          'ParkSync Host',
      imageUrl: firstImg,
      distanceKm: map['distance_meters'] != null
          ? ((map['distance_meters'] as num).toDouble() / 1000.0)
          : null,
      rating: (map['rating'] as num?)?.toDouble() ?? 4.6,
    );
  }
}

/// Shared service for parking API calls, Haversine distance, free keyless
/// open-source map tiles (ESRI & OpenStreetMap), Nominatim geocoding, and
/// free vehicle plate/chassis verification (NHTSA vPIC + Indian RTO/WMI).
class ParkingService {
  static final Dio _geoDio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 6),
    receiveTimeout: const Duration(seconds: 6),
    headers: {'User-Agent': 'ParkSyncMobileApp/1.0'},
  ));

  /// Open-source / keyless map tile URLs (zero API key required — CARTO now requires a key!)
  static const String lightMapTiles =
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';
  static const String darkMapTiles =
      'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}';
  static const String darkMapLabels =
      'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}';
  static const String osmFallbackTiles =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static double haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_deg2rad(lat1)) * math.cos(_deg2rad(lat2)) * math.sin(dLon / 2) * math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  static double _deg2rad(double deg) => deg * (math.pi / 180.0);

  /// Ready-to-use demo parking bays around Kolhapur so the map & Home screen
  /// always show realistic interactive slots when the DB has no listings yet.
  static List<ParkingLotItem> defaultSampleSpaces() => const [
        ParkingLotItem(
          id: 'demo_rankala_plaza',
          name: 'Rankala Lake Plaza Parking',
          area: 'Rankala Lake',
          city: 'Kolhapur',
          address: 'Phulewadi Rankala Rd, Near Padpath, Kolhapur',
          latitude: 16.6928,
          longitude: 74.2122,
          pricePerHour: 30,
          totalBays: 6,
          availableBays: 4,
          covered: true,
          cctv: true,
          security: true,
          hasEv: false,
          isOpenNow: true,
          status: 'available',
          spaceType: 'Covered',
          hostName: 'Rankala Plaza Host',
          hostPhone: '+91 98230 11223',
          hostEmail: 'rankala.host@parksync.in',
          operatingHours: '6:00 AM - 11:00 PM',
          bayLengthM: 5.0,
          bayWidthM: 2.5,
          bayHeightM: 2.2,
          imageUrl: 'assets/images/lot_rankala.jpg',
          rating: 4.8,
        ),
        ParkingLotItem(
          id: 'demo_tarabai_ev',
          name: 'Tarabai Park EV Hub',
          area: 'Shivaji Peth',
          city: 'Kolhapur',
          address: 'Near Netaji Chowk, Tarabai Rd, Kolhapur',
          latitude: 16.7016,
          longitude: 74.2226,
          pricePerHour: 50,
          totalBays: 4,
          availableBays: 2,
          covered: true,
          cctv: true,
          security: true,
          hasEv: true,
          isOpenNow: true,
          status: 'available',
          spaceType: 'Covered · EV',
          hostName: 'ParkSync Verified Host',
          hostPhone: '+91 98230 44556',
          hostEmail: 'tarabai.ev@parksync.in',
          operatingHours: 'Open 24 Hours',
          bayLengthM: 5.2,
          bayWidthM: 2.6,
          bayHeightM: 2.3,
          imageUrl: 'assets/images/lot_tarabai_ev.jpg',
          rating: 4.6,
        ),
        ParkingLotItem(
          id: 'demo_gangavesh_bay',
          name: 'Gangavesh SafePark Bay',
          area: 'Gangavesh',
          city: 'Kolhapur',
          address: 'Main Station Rd, Gangavesh, Kolhapur',
          latitude: 16.7052,
          longitude: 74.2180,
          pricePerHour: 40,
          totalBays: 3,
          availableBays: 0,
          covered: false,
          cctv: true,
          security: true,
          hasEv: false,
          isOpenNow: true,
          status: 'full',
          spaceType: 'Open',
          hostName: 'SafePark Kolhapur',
          hostPhone: '+91 98230 77889',
          hostEmail: 'gangavesh@parksync.in',
          operatingHours: '6:00 AM - 10:00 PM',
          bayLengthM: 4.8,
          bayWidthM: 2.3,
          bayHeightM: null,
          imageUrl: 'assets/images/lot_gangavesh.jpg',
          rating: 4.4,
        ),
      ];

  /// Fetch real parking spaces from the backend API.
  /// Falls back to realistic sample bays if the database has no active spaces yet.
  static Future<List<ParkingLotItem>> fetchSpaces({LatLng? near}) async {
    try {
      final response = await ApiClient().dio.get('/parking');
      if (response.data is List && (response.data as List).isNotEmpty) {
        final items = (response.data as List)
            .map((e) => ParkingLotItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (near != null) {
          final withDist = items.map((i) => i.withDistanceFrom(near)).toList();
          withDist.sort((a, b) => (a.distanceKm ?? 999).compareTo(b.distanceKm ?? 999));
          return withDist;
        }
        return items;
      }
    } catch (e) {
      debugPrint('[ParkingService] Backend /parking fetch error: $e');
    }
    final fallback = defaultSampleSpaces();
    if (near != null) {
      final withDist = fallback.map((i) => i.withDistanceFrom(near)).toList();
      withDist.sort((a, b) => (a.distanceKm ?? 999).compareTo(b.distanceKm ?? 999));
      return withDist;
    }
    return fallback;
  }

  /// Fetch a single parking space by ID.
  static Future<ParkingLotItem?> fetchSpaceById(String id) async {
    if (id.isEmpty) return null;
    for (final sample in defaultSampleSpaces()) {
      if (sample.id == id) return sample;
    }
    try {
      final response = await ApiClient().dio.get('/parking/single/$id');
      if (response.data is Map) {
        return ParkingLotItem.fromJson(Map<String, dynamic>.from(response.data as Map));
      }
    } catch (e) {
      debugPrint('[ParkingService] fetchSpaceById error: $e');
    }
    return null;
  }

  /// Reverse-geocode coordinates via OpenStreetMap Nominatim (no API key).
  static Future<String> reverseGeocode(LatLng pos) async {
    try {
      final res = await _geoDio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': pos.latitude,
          'lon': pos.longitude,
          'format': 'json',
          'addressdetails': 1,
        },
      );
      if (res.data is Map) {
        final name = res.data['display_name']?.toString();
        if (name != null && name.isNotEmpty) {
          final parts = name.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          return parts.take(3).join(', ');
        }
      }
    } catch (e) {
      debugPrint('[ParkingService] reverseGeocode error: $e');
    }
    return '${pos.latitude.toStringAsFixed(4)}°, ${pos.longitude.toStringAsFixed(4)}°';
  }

  /// Search places via OpenStreetMap Nominatim (no API key).
  static Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    if (query.trim().length < 2) return [];
    try {
      final res = await _geoDio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query.trim(),
          'format': 'json',
          'limit': 5,
          'countrycodes': 'in',
        },
      );
      if (res.data is List) {
        return (res.data as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (e) {
      debugPrint('[ParkingService] searchPlaces error: $e');
    }
    return [];
  }

  /// Verify Indian License Plate & Chassis (VIN) via backend API
  /// (which calls free keyless NHTSA vPIC + Indian RTO/WMI registry),
  /// with direct client fallback if the backend is offline.
  static Future<Map<String, dynamic>> verifyVehicle({
    required String plateNumber,
    required String chassisNumber,
    String? make,
    String? model,
  }) async {
    final plate = plateNumber.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final chassis = chassisNumber.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

    try {
      final res = await ApiClient().dio.post('/vehicles/verify', data: {
        'plateNumber': plate,
        'chassisNumber': chassis,
        'make': make?.trim(),
        'model': model?.trim(),
      });
      if (res.data is Map) {
        return Map<String, dynamic>.from(res.data as Map);
      }
    } catch (e) {
      debugPrint('[ParkingService] Backend /vehicles/verify fallback: $e');
    }

    // Direct client-side fallback calling free keyless NHTSA vPIC + local RTO check
    final stdPlate = RegExp(r'^([A-Z]{2})(\d{2})([A-Z]{1,3})(\d{4})$').firstMatch(plate);
    final bhPlate = RegExp(r'^(\d{2})BH(\d{4})([A-Z]{1,2})$').firstMatch(plate);
    final plateValid = stdPlate != null || bhPlate != null;
    final chassisValid = RegExp(r'^[A-HJ-NPR-Z0-9]{17}$').hasMatch(chassis);
    String? decodedMake;
    String? decodedModel;
    String? decodedYear;

    if (chassis.length == 17) {
      try {
        final vpic = await _geoDio.get(
          'https://vpic.nhtsa.dot.gov/api/vehicles/decodevinvalues/$chassis',
          queryParameters: {'format': 'json'},
        );
        if (vpic.data is Map && vpic.data['Results'] is List && (vpic.data['Results'] as List).isNotEmpty) {
          final row = vpic.data['Results'][0] as Map;
          if ((row['Make']?.toString() ?? '').isNotEmpty) decodedMake = row['Make'].toString();
          if ((row['Model']?.toString() ?? '').isNotEmpty) decodedModel = row['Model'].toString();
          if ((row['ModelYear']?.toString() ?? '').isNotEmpty) decodedYear = row['ModelYear'].toString();
        }
      } catch (_) {}
    }

    const rtoMap = {
      'MH12': 'Pune RTO',
      'MH14': 'Pimpri-Chinchwad RTO',
      'MH09': 'Kolhapur RTO',
      'MH01': 'Mumbai Central RTO',
      'MH02': 'Mumbai West RTO',
      'MH04': 'Thane RTO',
      'KA01': 'Bengaluru Central RTO',
      'DL01': 'Delhi North RTO',
      'GJ01': 'Ahmedabad RTO',
    };
    final rtoCode = stdPlate != null ? '${stdPlate.group(1)}${stdPlate.group(2)}' : (bhPlate != null ? '${bhPlate.group(1)}BH' : null);
    final rtoOffice = rtoCode != null ? (rtoMap[rtoCode] ?? 'RTO $rtoCode') : null;
    final verified = plateValid && chassisValid;

    return {
      'verified': verified,
      'plateValid': plateValid,
      'chassisValid': chassisValid,
      'plateNumber': plate,
      'chassisNumber': chassis,
      'rtoCode': rtoCode,
      'rtoOffice': rtoOffice,
      'decodedMake': decodedMake,
      'decodedModel': decodedModel,
      'decodedYear': decodedYear,
      'verificationSource': 'NHTSA vPIC + Indian RTO Format Check',
      'message': verified
          ? 'Verified format${rtoOffice != null ? " ($rtoOffice)" : ""}${decodedMake != null ? " · $decodedMake" : ""}.'
          : !plateValid
              ? 'Invalid plate format (use e.g. MH14HZ4329 or 22BH1234AA).'
              : 'Chassis number must be 17 alphanumeric characters (no I, O, Q).',
    };
  }
}
