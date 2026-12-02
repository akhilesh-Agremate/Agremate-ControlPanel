import 'dart:async';
import 'dart:html' as html;
import 'dart:js' as js;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:agremate_admin/core/services/config_service.dart';
import 'package:agremate_admin/core/utils/responsive.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';
import '../../../../core/theme/app_colors.dart';

class PickedLocation {
  final String address;
  final double latitude;
  final double longitude;
  final String city;
  final String pincode;
  const PickedLocation(
      this.address,
      this.latitude,
      this.longitude, {
        this.city = '',
        this.pincode = '',
      });
}

void _pickerPlaceClicks(bool allow) {
  if (!kIsWeb) return;
  final js = allow
      ? '''
(function () {
  if (window.__agremateMap && window.google && google.maps) {
    google.maps.Map = window.__agremateMap;
  }
})();
'''
      : '''
(function () {
  if (!window.google || !google.maps || !google.maps.Map) return;
  if (!window.__agremateMap) window.__agremateMap = google.maps.Map;
  if (google.maps.Map !== window.__agremateMap) return;
  var Orig = window.__agremateMap;
  function PickerMap(el, opts) {
    opts = opts || {};
    opts.clickableIcons = false;
    return new Orig(el, opts);
  }
  PickerMap.prototype = Orig.prototype;
  google.maps.Map = PickerMap;
})();
''';
  final script = html.ScriptElement()..text = js;
  html.document.head?.append(script);
  script.remove();
}

String cleanAddress(String raw) {
  var s = raw.trim();
  s = s.replaceFirst(RegExp(r'^[A-Z0-9]{4,8}\+[A-Z0-9]{2,}\s*,?\s*'), '');
  final numericPart = RegExp(r'^#?\d+[A-Za-z]?([\-\/\.\s]\d+[A-Za-z]?)*$');
  final parts = s.split(',');
  if (parts.length > 1 && numericPart.hasMatch(parts.first.trim())) {
    s = parts.sublist(1).join(',').trim();
  }
  return s.isEmpty ? raw.trim() : s;
}

Future<PickedLocation?> fetchCurrentAddress() async {
  try {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 30),
      ),
    );
    final key = await ConfigService.googleMapsKey();
    final r = await Dio().get(
      'https://maps.googleapis.com/maps/api/geocode/json',
      queryParameters: {
        'latlng': '${pos.latitude},${pos.longitude}',
        'key': key,
      },
    );
    final results = r.data['results'] as List?;
    if (r.data['status'] != 'OK' || results == null || results.isEmpty) {
      return null;
    }
    final first = results.first as Map;
    final address = cleanAddress((first['formatted_address'] ?? '').toString());
    var city = '';
    var pin = '';
    final comps = first['address_components'] as List? ?? [];
    for (final c in comps) {
      if (c is! Map) continue;
      final types = (c['types'] as List? ?? []).map((e) => e.toString()).toList();
      final name = (c['long_name'] ?? '').toString();
      if (types.contains('postal_code')) pin = name;
      if (city.isEmpty &&
          (types.contains('locality') ||
              types.contains('administrative_area_level_3') ||
              types.contains('sublocality') ||
              types.contains('sublocality_level_1'))) {
        city = name;
      }
    }
    if (pin.isEmpty) {
      final m = RegExp(r'\b(\d{6})\b').firstMatch(address);
      if (m != null) pin = m.group(1)!;
    }
    return PickedLocation(
      address,
      pos.latitude,
      pos.longitude,
      city: city,
      pincode: pin,
    );
  } on PermissionDeniedException {
    _showLocationOff();
    return null;
  } on LocationServiceDisabledException {
    _showLocationOff();
    return null;
  } catch (e) {
    debugPrint('Current address failed: $e');
    final text = e.toString().toLowerCase();
    if (text.contains('permission') ||
        text.contains('denied') ||
        text.contains('location service')) {
      _showLocationOff();
    }
    return null;
  }
}

Future<PickedLocation?> addressFromCoordinates(double lat, double lng) async {
  try {
    final key = await ConfigService.googleMapsKey();
    final r = await Dio().get(
      'https://maps.googleapis.com/maps/api/geocode/json',
      queryParameters: {
        'latlng': '$lat,$lng',
        'key': key,
      },
    );
    final results = r.data['results'] as List?;
    if (r.data['status'] != 'OK' || results == null || results.isEmpty) {
      return null;
    }
    final address =
        cleanAddress((results.first['formatted_address'] ?? '').toString());
    if (address.isEmpty) return null;
    return PickedLocation(address, lat, lng);
  } catch (e) {
    debugPrint('Address from coordinates failed: $e');
    return null;
  }
}

void _showLocationOff() {
  AppToast.warning(
    'Location is turned off. Please enable location access in your device and browser settings to continue.',
  );
}

Future<PickedLocation?> showMapPicker(BuildContext context,
    {double? lat, double? lng}) {
  return showDialog<PickedLocation>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (ctx) => Dialog(
      insetPadding: Responsive.isMobile(ctx)
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 16)
          : const EdgeInsets.all(24),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 600),
        child: _MapPicker(
            initial: lat != null && lng != null ? LatLng(lat, lng) : null),
      ),
    ),
  );
}

enum _GeoIssue { blocked, timeout }

class _MapPicker extends StatefulWidget {
  final LatLng? initial;
  const _MapPicker({this.initial});

  @override
  State<_MapPicker> createState() => _MapPickerState();
}

class _MapPickerState extends State<_MapPicker> {
  _GeoIssue? _geoIssue;
  static const _defaultCenter = LatLng(12.9716, 77.5946);

  final _dio = Dio();
  final _searchC = TextEditingController();
  GoogleMapController? _map;
  late LatLng _pos = widget.initial ?? _defaultCenter;
  String _address = '';
  String _city = '';
  String _pincode = '';
  String? _error;
  bool _loading = false;
  late bool _hasPick = widget.initial != null;
  bool _showMobileMap = false;
  bool _mapsReady = false;

  bool _mapsLoaded() {
    try {
      final google = js.context['google'];
      if (google == null) return false;
      final maps = google['maps'];
      if (maps == null) return false;
      return maps['Map'] != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _ensureMapsJs() async {
    if (_mapsLoaded()) return;
    final key = (await ConfigService.googleMapsKey()).trim();
    if (key.isEmpty) {
      throw Exception('Maps key missing');
    }
    if (_mapsLoaded()) return;
    final existing = html.document.querySelector('script[data-agremate-maps]');
    if (existing != null) {
      for (var i = 0; i < 50; i++) {
        if (_mapsLoaded()) return;
        await Future.delayed(const Duration(milliseconds: 100));
      }
      throw Exception('Maps did not load');
    }
    final boot = html.ScriptElement()
      ..text =
          'window.agremateMapsReady=function(){window.__agremateMapsReady=1;};';
    html.document.head?.append(boot);
    final script = html.ScriptElement()
      ..async = true
      ..src =
          'https://maps.googleapis.com/maps/api/js?key=$key&libraries=marker&callback=agremateMapsReady';
    script.setAttribute('data-agremate-maps', '1');
    html.document.head?.append(script);
    for (var i = 0; i < 50; i++) {
      if (_mapsLoaded()) return;
      await Future.delayed(const Duration(milliseconds: 100));
    }
    throw Exception('Maps did not load');
  }

  Future<void> _prepareMaps() async {
    try {
      await _ensureMapsJs();
      _pickerPlaceClicks(false);
      if (mounted) setState(() => _mapsReady = true);
    } catch (e) {
      debugPrint('Maps load failed: $e');
      if (mounted) {
        setState(() => _error = 'Map could not be loaded. Please try again.');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _prepareMaps();
    if (widget.initial != null) {
      _reverse(_pos);
    } else {
      _useCurrentLocation(silent: true);
    }
  }

  @override
  void dispose() {
    _pickerPlaceClicks(true);
    try {
      _map = null;
    } catch (_) {}
    _searchC.dispose();
    super.dispose();
  }

  Future<void> _reverse(LatLng p) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final key = await ConfigService.googleMapsKey();
      final r = await _dio.get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {
          'latlng': '${p.latitude},${p.longitude}',
          'key': key,
        },
      );
      if (!mounted) return;
      final status = r.data['status'];
      final results = r.data['results'] as List?;
      if (status == 'OK' && results != null && results.isNotEmpty) {
        setState(() => _applyGeoResult(results.first as Map));
      } else {
        setState(() {
          _address = '';
          _error = status == 'ZERO_RESULTS'
              ? 'No address found here. Try another spot.'
              : 'Could not get address ($status)';
        });
      }
    } catch (e) {
      debugPrint('MapPicker error: $e');
      if (mounted) setState(() => _error = _friendly(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _search() async {
    final q = _searchC.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final key = await ConfigService.googleMapsKey();
      final r = await _dio.get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {'address': q, 'key': key},
      );
      if (!mounted) return;
      final results = r.data['results'] as List?;
      if (r.data['status'] == 'OK' && results != null && results.isNotEmpty) {
        final loc = results.first['geometry']['location'];
        final p = LatLng(
            (loc['lat'] as num).toDouble(), (loc['lng'] as num).toDouble());
        setState(() {
          _pos = p;
          _hasPick = true;
          _applyGeoResult(results.first as Map);
          if (_address.isEmpty) _address = cleanAddress(q);
        });
        _map?.animateCamera(CameraUpdate.newLatLngZoom(p, 16));
      } else {
        setState(() => _error = 'No results for "$q"');
      }
    } catch (e) {
      debugPrint('MapPicker error: $e');
      if (mounted) setState(() => _error = _friendly(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _moveTo(LatLng p) async {
    final map = _map;
    if (map == null) return;
    try {
      await map.animateCamera(CameraUpdate.newLatLngZoom(p, 17));
    } catch (_) {}
  }

  Future<void> _useCurrentLocation({bool silent = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      _geoIssue = null;
    });
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 30),
        ),
      );
      if (!mounted) return;
      final p = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _pos = p;
        _hasPick = true;
      });
      await _moveTo(p);
      await _reverse(p);
    } on PermissionDeniedException {
      _failLocation(_GeoIssue.blocked);
    } on TimeoutException {
      _failLocation(_GeoIssue.timeout);
    } catch (e) {
      debugPrint('Current location error: $e');
      if (!mounted) return;
      final text = e.toString().toLowerCase();
      if (text.contains('permission') || text.contains('denied')) {
        _failLocation(_GeoIssue.blocked);
        return;
      }
      setState(() {
        _loading = false;
        if (!silent) _error = 'Could not get current location.';
      });
    }
  }

  void _failLocation(_GeoIssue issue) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _geoIssue = issue;
    });
  }

  String _friendly(Object e) {
    if (e is DioException) {
      final code = e.response?.statusCode;
      if (code == 401 || code == 403) {
        return 'Not authorised to load map config ($code). Check the login token.';
      }
      if (code != null) return 'Server error ($code) while loading the address.';
      return 'Request blocked or offline (${e.requestOptions.uri.host}). Check CORS / network.';
    }
    return 'Could not load address: $e';
  }
  void _onTap(LatLng p) {
    setState(() {
      _pos = p;
      _hasPick = true;
    });
    _reverse(p);
  }

  void _applyGeoResult(Map result) {
    _address = cleanAddress((result['formatted_address'] ?? '').toString());
    var locality = '';
    var area2 = '';
    var area3 = '';
    var sublocality = '';
    var pin = '';
    final comps = result['address_components'] as List? ?? [];
    for (final c in comps) {
      if (c is! Map) continue;
      final types =
      (c['types'] as List? ?? []).map((e) => e.toString()).toList();
      final name = (c['long_name'] ?? '').toString();
      if (types.contains('postal_code')) pin = name;
      if (types.contains('locality')) locality = name;
      if (types.contains('administrative_area_level_3')) area3 = name;
      if (types.contains('administrative_area_level_2')) area2 = name;
      if (types.contains('sublocality') ||
          types.contains('sublocality_level_1')) {
        if (sublocality.isEmpty) sublocality = name;
      }
    }
    _city = locality.isNotEmpty
        ? locality
        : (area3.isNotEmpty
        ? area3
        : (sublocality.isNotEmpty ? sublocality : area2));
    if (pin.isEmpty) {
      final m = RegExp(r'\b(\d{6})\b').firstMatch(_address);
      if (m != null) pin = m.group(1)!;
    }
    _pincode = pin;
  }

  void _confirm() => Navigator.pop(
    context,
    PickedLocation(
      _address,
      _pos.latitude,
      _pos.longitude,
      city: _city,
      pincode: _pincode,
    ),
  );

  Widget _geoBanner() {
    final timeout = _geoIssue == _GeoIssue.timeout;
    final mobile = defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_off_outlined,
                  color: Colors.orange, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  timeout
                      ? 'Could not get your location in time. Tap on the map to pick it manually, or try again.'
                      : 'Location is turned off. Please enable location access in your device settings and browser settings to continue.',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
          if (!timeout) ...[
            const SizedBox(height: 6),
            Text(
              mobile
                  ? '1. Turn on Location in your phone settings.\n'
                  '2. In Chrome, tap the lock icon by the address bar > Permissions > Location > Allow.\n'
                  '3. Reload the page and tap Try again.'
                  : '1. Click the lock icon at the left of the address bar > Site settings > Location > Allow.\n'
                  '2. Make sure your computer\'s location service is on.\n'
                  '3. Reload the page and click Try again.',
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => _useCurrentLocation(),
              child: const Text('Try again'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.isMobile(context);
    final screenH = MediaQuery.sizeOf(context).height;
    final mapHeight = mobile ? (screenH * 0.35).clamp(200.0, 280.0) : 280.0;
    final sidePad = mobile ? 14.0 : 20.0;

    return Column(mainAxisSize: MainAxisSize.min, children: [
      _header(),
      Flexible(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(sidePad, 0, sidePad, 0),
          child: Column(children: [
            SizedBox(height: mapHeight, child: _mapArea()),
            const SizedBox(height: 14),
            _addressBox(),
            const SizedBox(height: 16),
            _buttons(),
            SizedBox(height: mobile ? 14 : 20),
          ]),
        ),
      ),
    ]);
  }

  Widget _header() {
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 560;

      if (compact) {
        return Container(
          color: AppColors.primaryBlue,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                const Icon(Icons.location_on, color: Colors.white, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Pick Property Location',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                  splashRadius: 20,
                  padding: EdgeInsets.zero,
                  constraints:
                  const BoxConstraints(minWidth: 40, minHeight: 40),
                ),
              ]),
              const SizedBox(height: 6),
              _searchBar(),
            ],
          ),
        );
      }

      return Container(
        color: AppColors.primaryBlue,
        padding: const EdgeInsets.fromLTRB(22, 10, 10, 10),
        child: Row(children: [
          const Icon(Icons.location_on, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          const Text('Pick Property Location',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(width: 16),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: _searchBar(),
              ),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, color: Colors.white),
            splashRadius: 20,
          ),
        ]),
      );
    });
  }

  Widget _mapArea() {
    final mobile = Responsive.isMobile(context);
    if (mobile && !_showMobileMap) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _showMobileMap = true);
      });
      return const Padding(
        padding: EdgeInsets.only(top: 14),
        child: ColoredBox(
          color: Color(0xFFE8EEF8),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }
    if (!_mapsReady) {
      return const Padding(
        padding: EdgeInsets.only(top: 14),
        child: ColoredBox(
          color: Color(0xFFE8EEF8),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(children: [
          GoogleMap(
            mapId: 'DEMO_MAP_ID',
            markerType: GoogleMapMarkerType.advancedMarker,
            initialCameraPosition: CameraPosition(target: _pos, zoom: 15),
            onMapCreated: (c) {
              _map = c;
              if (_hasPick) _moveTo(_pos);
            },
            onTap: _onTap,
            gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
              Factory<OneSequenceGestureRecognizer>(
                      () => EagerGestureRecognizer()),
            },
            markers: _hasPick
                ? <Marker>{
              AdvancedMarker(
                markerId: const MarkerId('p'),
                position: _pos,
                draggable: true,
                onDragEnd: _onTap,
              ),
            }
                : <Marker>{},
            myLocationButtonEnabled: false,
            mapToolbarEnabled: false,
            zoomControlsEnabled: true,
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Material(
              elevation: 4,
              shape: const CircleBorder(),
              color: Colors.white,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _useCurrentLocation,
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.my_location, size: 22, color: AppColors.primaryBlue),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _searchBar() {
    return Material(
      elevation: 4,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(24),
      color: Colors.white,
      child: TextField(
        controller: _searchC,
        onSubmitted: (_) => _search(),
        textInputAction: TextInputAction.search,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search address or place',
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
          isDense: true,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical:8),
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.blueMuted),
          suffixIcon: Padding(
            padding: const EdgeInsets.all(4),
            child: InkWell(
              onTap: _search,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration:
                const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
                child: const Icon(Icons.arrow_forward,
                    size: 16, color: Colors.white),
              ),
            ),
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _addressBox() {
    final hasAddress = _address.isNotEmpty && _error == null;
    final isError = _error != null;

    final Color bg = isError
        ? const Color(0xFFFEF2F2)
        : hasAddress
        ? const Color(0xFFF1F8F1)
        : const Color(0xFFF1F5FF);
    final Color border = isError
        ? const Color(0xFFFCA5A5)
        : hasAddress
        ? const Color(0xFFBFE3C0)
        : const Color(0xFFD3DFFB);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(children: [
        if (_loading)
          const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5))
        else
          Icon(
            isError
                ? Icons.error
                : hasAddress
                ? Icons.check_circle
                : Icons.touch_app_outlined,
            color: isError
                ? Colors.red.shade600
                : hasAddress
                ? AppColors.chatGreen
                : AppColors.primaryBlue,
            size: 18,
          ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isError
                    ? _error!
                    : hasAddress
                    ? _address
                    : _loading
                    ? 'Finding your location...'
                    : 'Tap on the map to pick a location',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isError ? Colors.red.shade700 : AppColors.navy,
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buttons() {
    final canConfirm = _address.isNotEmpty && _error == null && !_loading;
    final mobile = Responsive.isMobile(context);
    final vPad = mobile ? 14.0 : 18.0;
    return Row(children: [
      Expanded(
        flex: 2,
        child: OutlinedButton(
          onPressed: () => Navigator.pop(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.blueMuted,
            side: const BorderSide(color: Color(0xFFC9D6F5)),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            padding: EdgeInsets.symmetric(vertical: vPad),
          ),
          child: const Text('Cancel',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        ),
      ),
      SizedBox(width: mobile ? 10 : 14),
      Expanded(
        flex: 5,
        child: ElevatedButton.icon(
          onPressed: canConfirm ? _confirm : null,
          icon: const Icon(Icons.location_on, size: 20),
          label: const Text('Confirm Location',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFCBD5E1),
            disabledForegroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            padding: EdgeInsets.symmetric(vertical: vPad),
          ),
        ),
      ),
    ]);
  }
}