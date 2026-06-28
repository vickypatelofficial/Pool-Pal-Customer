// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:poolpal/app_screen/dosti/dosti_booking_screen.dart';
import 'package:poolpal/app_screen/dosti/dosti_history_screen.dart';
import 'package:poolpal/app_screen/dosti/dosti_ride_detail_screen.dart';
import 'package:poolpal/app_screen/dosti/modern_date_picker.dart';

import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/utills/app_fonts.dart';

const Color _kDostiOrange = Color(0xFFF47024);

enum _DostiTab { all, quick, advance }

class _TabSpec {
  final _DostiTab tab;
  final String label;
  final int count;
  const _TabSpec(this.tab, this.label, this.count);
}

// ─────────────────────────────────────────────────────────────
// Model
// ─────────────────────────────────────────────────────────────
class DostiRide {
  final int id;
  final String fromAddress;
  final double fromLat;
  final double fromLng;
  final String toAddress;
  final double toLat;
  final double toLng;
  final String departureDateTime;
  final int totalSeats;
  final int bookedSeats;
  final double pricePerSeat;
  final String distanceText;
  final String durationText;
  final String? polyline;
  final bool autoApprove;
  final List<Map<String, dynamic>> waypoints;
  final Map<String, dynamic>? vehicle;
  final Map<String, dynamic>? driver;
  final String matchType; // 'direct', 'partial_from', 'partial_to', 'waypoint'
  /// Total route duration in seconds (from API, more accurate than parsing durationText)
  final int routeDurationS;
  /// Duration in seconds from the last waypoint to the destination (for accurate ETA)
  final int destLegDuration;

  // ── Searched-leg fields (populated when the search resolved both from
  //    and to to actual stops on this ride). Null when the customer is
  //    browsing nearby rides without a from/to query.
  final String? searchedFromAddress;
  final double? searchedFromLat;
  final double? searchedFromLng;
  final String? searchedToAddress;
  final double? searchedToLat;
  final double? searchedToLng;
  final String? legDistanceText;
  final String? legDurationText;
  final double? legPricePerSeat;
  final int? freeSeatsOnLeg;
  final bool isPartialLeg;

  const DostiRide({
    required this.id,
    required this.fromAddress,
    required this.fromLat,
    required this.fromLng,
    required this.toAddress,
    required this.toLat,
    required this.toLng,
    required this.departureDateTime,
    required this.totalSeats,
    required this.bookedSeats,
    required this.pricePerSeat,
    required this.distanceText,
    required this.durationText,
    this.polyline,
    required this.autoApprove,
    required this.waypoints,
    this.vehicle,
    this.driver,
    required this.matchType,
    this.routeDurationS = 0,
    this.destLegDuration = 0,
    this.searchedFromAddress,
    this.searchedFromLat,
    this.searchedFromLng,
    this.searchedToAddress,
    this.searchedToLat,
    this.searchedToLng,
    this.legDistanceText,
    this.legDurationText,
    this.legPricePerSeat,
    this.freeSeatsOnLeg,
    this.isPartialLeg = false,
  });

  int get availableSeats => totalSeats - bookedSeats;

  factory DostiRide.fromJson(Map<String, dynamic> j, {String matchType = 'direct'}) {
    return DostiRide(
      id: _int(j['id']),
      fromAddress: j['from_address'] as String? ?? '',
      fromLat: _dbl(j['from_lat']),
      fromLng: _dbl(j['from_lng']),
      toAddress: j['to_address'] as String? ?? '',
      toLat: _dbl(j['to_lat']),
      toLng: _dbl(j['to_lng']),
      departureDateTime: j['departure_datetime'] as String? ?? '',
      totalSeats: _int(j['total_seats']),
      bookedSeats: _int(j['booked_seats']),
      pricePerSeat: _dbl(j['price_per_seat']),
      distanceText: j['route_distance_text'] as String? ?? '',
      durationText: j['route_duration_text'] as String? ?? '',
      polyline: j['polyline'] as String?,
      autoApprove: (j['auto_approve'] == 1 || j['auto_approve'] == true),
      waypoints: (j['waypoints'] as List? ?? []).cast<Map<String, dynamic>>(),
      vehicle: j['vehicle'] as Map<String, dynamic>?,
      driver: j['driver'] as Map<String, dynamic>?,
      matchType: matchType,
      routeDurationS: _int(j['route_duration_s']),
      destLegDuration: _int(j['dest_leg_duration']),
      searchedFromAddress: j['searched_from_address'] as String?,
      searchedFromLat: j['searched_from_lat'] != null ? _dbl(j['searched_from_lat']) : null,
      searchedFromLng: j['searched_from_lng'] != null ? _dbl(j['searched_from_lng']) : null,
      searchedToAddress: j['searched_to_address'] as String?,
      searchedToLat: j['searched_to_lat'] != null ? _dbl(j['searched_to_lat']) : null,
      searchedToLng: j['searched_to_lng'] != null ? _dbl(j['searched_to_lng']) : null,
      legDistanceText: j['leg_distance_text'] as String?,
      legDurationText: j['leg_duration_text'] as String?,
      legPricePerSeat: j['leg_price_per_seat'] != null ? _dbl(j['leg_price_per_seat']) : null,
      freeSeatsOnLeg: j['free_seats_on_leg'] != null ? _int(j['free_seats_on_leg']) : null,
      isPartialLeg: j['is_partial_leg'] == true,
    );
  }

  static int _int(dynamic v) => int.tryParse(v?.toString() ?? '') ?? 0;
  static double _dbl(dynamic v) => double.tryParse(v?.toString() ?? '') ?? 0.0;
}

// ─────────────────────────────────────────────────────────────
// Autocomplete location field widget
// ─────────────────────────────────────────────────────────────
class _LocationAutocompleteField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final Color iconColor;
  final ValueChanged<String> onSelected; // called with the display name

  const _LocationAutocompleteField({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.iconColor,
    required this.onSelected,
  });

  @override
  State<_LocationAutocompleteField> createState() =>
      _LocationAutocompleteFieldState();
}

class _LocationAutocompleteFieldState
    extends State<_LocationAutocompleteField> {
  final _focusNode = FocusNode();
  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  List<Map<String, dynamic>> _predictions = [];
  Timer? _debounce;
  bool _fetching = false;
  bool _suppressNextSearch = false; // skip onChanged after selection

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) _removeOverlay();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeOverlay();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _fetchPredictions(String input) async {
    if (input.trim().length < 2) {
      setState(() => _predictions = []);
      _removeOverlay();
      return;
    }

    setState(() => _fetching = true);
    try {
      final url =
          'https://maps.googleapis.com/maps/api/place/autocomplete/json'
          '?input=${Uri.encodeQueryComponent(input)}'
          '&key=${Config.mapkey}'
          '&components=country:in'
          '&types=(regions)';
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final preds = (data['predictions'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        setState(() => _predictions = preds);
        _showOverlay();
      }
    } catch (_) {
      // ignore network errors silently
    } finally {
      if (mounted) setState(() => _fetching = false);
    }
  }

  void _onTap(Map<String, dynamic> prediction) {
    final description = prediction['description'] as String? ?? '';
    _suppressNextSearch = true; // prevent onChanged from re-searching
    _debounce?.cancel();
    widget.controller.text = description;
    widget.onSelected(description);
    setState(() => _predictions = []);
    _removeOverlay();
    _focusNode.unfocus();
  }

  void _showOverlay() {
    _removeOverlay();
    if (_predictions.isEmpty) return;

    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final dropBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        return Positioned(
          width: MediaQuery.of(context).size.width - 32,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 48),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxHeight: 220),
                decoration: BoxDecoration(
                  color: dropBg,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shrinkWrap: true,
                  itemCount: _predictions.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    indent: 44,
                    endIndent: 12,
                    color: Colors.grey.shade200,
                  ),
                  itemBuilder: (_, i) {
                    final pred = _predictions[i];
                    final main = (pred['structured_formatting']
                            ?['main_text'] as String?) ??
                        (pred['description'] as String? ?? '');
                    final secondary = (pred['structured_formatting']
                            ?['secondary_text'] as String?) ??
                        '';
                    return InkWell(
                      onTap: () => _onTap(pred),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 18, color: _kDostiOrange),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    main,
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF1A1A1A),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (secondary.isNotEmpty)
                                    Text(
                                      secondary,
                                      style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 11,
                                        color: Colors.grey.shade500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CompositedTransformTarget(
      link: _layerLink,
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        style: TextStyle(
          fontFamily: AppFonts.fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
        ),
        onChanged: (v) {
          // After a place is selected, the controller.text change fires
          // onChanged — skip that one search so the dropdown doesn't reappear.
          if (_suppressNextSearch) {
            _suppressNextSearch = false;
            return;
          }
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 350), () {
            _fetchPredictions(v);
          });
          // clear overlay if field cleared
          if (v.trim().isEmpty) {
            setState(() => _predictions = []);
            _removeOverlay();
          }
        },
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: isDark ? Colors.white38 : Colors.grey.shade400),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 14, right: 8),
            child: Icon(widget.icon, color: widget.iconColor,
                size: widget.icon == Icons.circle ? 10 : 18),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 32),
          suffixIcon: _fetching
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(width: 14, height: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.grey.shade400),
                  ),
                )
              : widget.controller.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        widget.controller.clear();
                        widget.onSelected('');
                        setState(() => _predictions = []);
                        _removeOverlay();
                      },
                      child: Icon(Icons.close_rounded,
                          size: 16, color: Colors.grey.shade400),
                    )
                  : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────
class DostiSearchScreen extends StatefulWidget {
  const DostiSearchScreen({super.key});

  @override
  State<DostiSearchScreen> createState() => _DostiSearchScreenState();
}

class _DostiSearchScreenState extends State<DostiSearchScreen> {
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();

  // Stores the selected display strings (from autocomplete or manual text)
  String _fromValue = '';
  String _toValue = '';

  DateTime _selectedDate = DateTime.now();
  // Advance tab spans all upcoming dates by default. Once the user picks
  // a specific date on the Advance tab we set this true so the date
  // filter is sent to the backend; tapping the clear (X) on the pill
  // resets it to false so the pill shows "Any date" again. Quick tab
  // ignores this flag — it always sends today/_selectedDate.
  bool _advanceDateExplicit = false;
  String? _selectedVehicleType; // null = any

  bool _loading = false;
  List<DostiRide> _rides = [];
  bool _searched = false;
  String? _error;

  // Nearby rides (shown before any search)
  bool _nearbyLoading = false;
  List<DostiRide> _nearbyRides = [];
  double? _currentLat;
  double? _currentLng;
  String? _currentCityHint; // e.g. "Hyderabad" for the subtitle

  // Vehicle types loaded from API
  List<String> _vehicleTypes = ['Any'];
  bool _vehicleTypesLoaded = false;

  // Tabs (All / Quick / Advance) — visible once a search has results
  _DostiTab _activeTab = _DostiTab.all;
  int _quickThresholdHours = 3;

  static String get _dostiBase => '${Config.imageurl}dosti/';

  @override
  void initState() {
    super.initState();
    _loadVehicleTypes();
    _loadDostiSettings();
    _loadNearbyRides();
  }

  Future<void> _loadDostiSettings() async {
    try {
      final res = await ApiHandler.get(
        '${_dostiBase}settings_public',
        context: null,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 8),
      );
      if (!mounted) return;
      if (res.success && res.dataAsMap != null) {
        final s = res.dataAsMap!['settings'] as Map<String, dynamic>?;
        final h = int.tryParse('${s?['quick_ride_threshold_hours']}') ?? 3;
        if (h > 0) setState(() => _quickThresholdHours = h);
      }
    } catch (_) {}
  }

  bool _isQuickRide(DostiRide r) {
    try {
      final dep = DateTime.parse(r.departureDateTime).toLocal();
      final now = DateTime.now();
      if (dep.isBefore(now)) return false;
      return dep.isBefore(now.add(Duration(hours: _quickThresholdHours)));
    } catch (_) {
      return false;
    }
  }

  List<DostiRide> get _filteredRides {
    switch (_activeTab) {
      case _DostiTab.all:
        return _rides;
      case _DostiTab.quick:
        return _rides.where(_isQuickRide).toList();
      case _DostiTab.advance:
        return _rides.where((r) => !_isQuickRide(r)).toList();
    }
  }

  Future<void> _onTabChanged(_DostiTab tab) async {
    if (tab == _activeTab) return;
    // Tabs are pure client-side filters over the already-fetched _rides
    // list. NO refetch on tab change — refetching with different params
    // (e.g. Advance dropping the date filter) caused inconsistent counts
    // across tabs because each tab saw a different underlying set.
    // Refetch is only triggered by Search, date change, or vehicle-type
    // change so all tabs always agree on the source data.
    setState(() {
      _activeTab = tab;
      if (tab == _DostiTab.advance) _advanceDateExplicit = false;
    });
  }

  Future<void> _loadVehicleTypes() async {
    if (_vehicleTypesLoaded) return;
    try {
      final res = await ApiHandler.get(
        '${_dostiBase}vehicle-types',
        context: null,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 10),
      );
      if (!mounted) return;
      if (res.success && res.dataAsMap != null) {
        final list = (res.dataAsMap!['data'] as List? ?? res.dataAsMap!['vehicle_types'] as List? ?? []);
        final names = list
            .map((e) => (e['name'] ?? '').toString())
            .where((n) => n.isNotEmpty)
            .toList();
        if (names.isNotEmpty) {
          setState(() {
            _vehicleTypes = ['Any', ...names];
            _vehicleTypesLoaded = true;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadNearbyRides() async {
    if (!mounted) return;
    setState(() => _nearbyLoading = true);

    // Fetch current location (best-effort, non-blocking)
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.whileInUse ||
            perm == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.low,
            timeLimit: const Duration(seconds: 6),
          );
          if (mounted) {
            setState(() {
              _currentLat = pos.latitude;
              _currentLng = pos.longitude;
            });
          }
        }
      }
    } catch (_) {}

    // Fetch all of today's rides (no from/to filter)
    try {
      final params = {
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'nearby': '1',
      };
      final res = await ApiHandler.get(
        Uri.parse('${_dostiBase}search_rides')
            .replace(queryParameters: params)
            .toString(),
        context: null,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 15),
      );
      if (!mounted) return;
      if (res.success) {
        final ridesRaw = res.dataAsMap?['rides'] as List? ?? [];
        var rides = ridesRaw
            .map((e) => DostiRide.fromJson(e as Map<String, dynamic>))
            .toList();

        // Sort by distance from current position if available, otherwise by departure time
        if (_currentLat != null && _currentLng != null) {
          rides.sort((a, b) {
            final da = Geolocator.distanceBetween(
                _currentLat!, _currentLng!, a.fromLat, a.fromLng);
            final db = Geolocator.distanceBetween(
                _currentLat!, _currentLng!, b.fromLat, b.fromLng);
            return da.compareTo(db);
          });
          // Derive city hint from the closest ride's from address
          if (rides.isNotEmpty) {
            final city = rides.first.fromAddress.split(',').first.trim();
            if (mounted) setState(() => _currentCityHint = city);
          }
        } else {
          // No GPS — sort by soonest departure
          rides.sort((a, b) =>
              a.departureDateTime.compareTo(b.departureDateTime));
        }

        if (mounted) {
          setState(() => _nearbyRides = rides.take(10).toList());
        }
      }
    } catch (_) {}

    if (mounted) setState(() => _nearbyLoading = false);
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => DostiDatePicker(
        initialDate: _selectedDate,
        firstDay: now,
        lastDay: now.add(const Duration(days: 365)),
        accentColor: _kDostiOrange,
        title: 'Travel Date',
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        if (_activeTab == _DostiTab.advance) _advanceDateExplicit = true;
      });
      if (_searched) await _search();
    }
  }

  void _clearAdvanceDate() {
    setState(() => _advanceDateExplicit = false);
    if (_searched) _search();
  }

  Future<void> _search() async {
    // Use either selected autocomplete value or whatever was typed
    final from = _fromValue.isNotEmpty ? _fromValue : _fromCtrl.text.trim();
    final to = _toValue.isNotEmpty ? _toValue : _toCtrl.text.trim();

    if (from.isEmpty && to.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Enter at least a from or to location'),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _rides = [];
    });

    try {
      // Advance tab spans all upcoming dates UNLESS the user explicitly
      // picked one. Quick tab always sends the selected date. Backend
      // treats missing `date` as ">= NOW()".
      final sendDate = _activeTab != _DostiTab.advance || _advanceDateExplicit;
      final params = <String, String>{
        if (sendDate) 'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
        if (from.isNotEmpty) 'from': from,
        if (to.isNotEmpty) 'to': to,
        if (_selectedVehicleType != null && _selectedVehicleType != 'Any')
          'vehicle_type': _selectedVehicleType!,
      };

      final res = await ApiHandler.get(
        Uri.parse('${_dostiBase}search_rides')
            .replace(queryParameters: params)
            .toString(),
        context: null,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 15),
      );

      if (!mounted) return;

      if (res.success) {
        final ridesRaw = res.dataAsMap?['rides'] as List? ?? [];
        final rides = ridesRaw
            .map((e) => DostiRide.fromJson(
                  e as Map<String, dynamic>,
                  matchType: _matchType(e, from, to),
                ))
            .toList();

        rides.sort((a, b) =>
            _matchScore(a.matchType).compareTo(_matchScore(b.matchType)));

        setState(() {
          _rides = rides;
          _searched = true;
        });
      } else {
        setState(() {
          _error = 'No rides found. Try different locations or date.';
          _searched = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Connection error. Please try again.';
          _searched = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _matchType(Map<String, dynamic> ride, String from, String to) {
    final rFrom = (ride['from_address'] as String? ?? '').toLowerCase();
    final rTo = (ride['to_address'] as String? ?? '').toLowerCase();
    final waypoints = (ride['waypoints'] as List? ?? [])
        .map((w) => (w['address'] as String? ?? '').toLowerCase())
        .toList();
    final fLow = from.toLowerCase();
    final tLow = to.toLowerCase();

    final fromMatch = fLow.isEmpty ||
        rFrom.contains(fLow) ||
        waypoints.any((w) => w.contains(fLow));
    final toMatch = tLow.isEmpty ||
        rTo.contains(tLow) ||
        waypoints.any((w) => w.contains(tLow));

    if (fromMatch && toMatch) return 'direct';
    if (fromMatch) return 'partial_from';
    if (toMatch) return 'partial_to';
    return 'waypoint';
  }

  int _matchScore(String type) {
    switch (type) {
      case 'direct':
        return 0;
      case 'partial_from':
        return 1;
      case 'partial_to':
        return 2;
      default:
        return 3;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF2F3F7);
    final cardBg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF111827);
    final textMuted = isDark ? Colors.white54 : const Color(0xFF6B7280);

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          _buildHeader(isDark, cardBg, textPrimary, textMuted),
          Expanded(
            child: _loading
                ? _buildLoadingState()
                : _error != null
                    ? _buildErrorState(_error!, textMuted)
                    : _searched
                        ? _buildSearchResultsSection(
                            cardBg, textPrimary, textMuted, isDark)
                        : _buildNearbySection(cardBg, textPrimary, textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40, height: 40,
            child: CircularProgressIndicator(
              strokeWidth: 3, color: _kDostiOrange,
            ),
          ),
          const SizedBox(height: 16),
          Text('Finding rides…',
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 14, color: Colors.grey.shade500,
              )),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark, Color cardBg, Color textPrimary, Color textMuted) {
    final border = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E7EB);
    final fieldBg = isDark ? const Color(0xFF2A2A2E) : const Color(0xFFF3F4F6);
    final isToday = DateFormat('yyyy-MM-dd').format(_selectedDate) ==
        DateFormat('yyyy-MM-dd').format(DateTime.now());
    // In Advance mode the pill reads "Any date" until the user explicitly
    // picks one. Quick mode always shows a concrete date. The pill is
    // always tappable now — Advance no longer disables it.
    final isAdvance = _activeTab == _DostiTab.advance;
    final showAnyDate = isAdvance && !_advanceDateExplicit;
    final isAccented = isToday && !showAnyDate;

    return Container(
      color: cardBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
           
            // ── Top bar ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.arrow_back_rounded,
                        size: 24, color: textPrimary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 30, height: 30,
                          decoration: BoxDecoration(
                            color: _kDostiOrange,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.people_alt_rounded,
                              size: 16, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Poolpal Dosti',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                  letterSpacing: -0.4,
                                )),
                            Text('Share rides · Save money',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 10,
                                  color: textMuted,
                                )),
                          ],
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => DostiHistoryScreen(isDark: isDark, showBack: true))),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: fieldBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.history_rounded, size: 15, color: textMuted),
                          const SizedBox(width: 4),
                          Text('History',
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: textMuted,
                              )),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Route input card ──────────────────────────────────
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: fieldBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  // From field
                  Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: Column(
                          children: [
                            Container(
                              width: 9, height: 9,
                              decoration: const BoxDecoration(
                                color: _kDostiOrange,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Container(
                              width: 1.5, height: 18,
                              color: Colors.grey.shade300,
                              margin: const EdgeInsets.symmetric(vertical: 2),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _LocationAutocompleteField(
                          controller: _fromCtrl,
                          hint: 'Leaving from…',
                          icon: Icons.circle,
                          iconColor: Colors.transparent,
                          onSelected: (v) => setState(() => _fromValue = v),
                        ),
                      ),
                      // Swap button on right
                      GestureDetector(
                        onTap: () => setState(() {
                          final t = _fromCtrl.text;
                          final v = _fromValue;
                          _fromCtrl.text = _toCtrl.text;
                          _fromValue = _toValue;
                          _toCtrl.text = t;
                          _toValue = v;
                        }),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Container(
                            width: 30, height: 30,
                            decoration: BoxDecoration(
                              color: cardBg,
                              shape: BoxShape.circle,
                              border: Border.all(color: border),
                            ),
                            child: Icon(Icons.swap_vert_rounded,
                                size: 16, color: textMuted),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Divider(height: 1, indent: 38, color: border),
                  // To field
                  Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: Container(
                          width: 9, height: 9,
                          decoration: const BoxDecoration(
                            color: Color(0xFF22C55E),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _LocationAutocompleteField(
                          controller: _toCtrl,
                          hint: 'Going to…',
                          icon: Icons.circle,
                          iconColor: Colors.transparent,
                          onSelected: (v) => setState(() => _toValue = v),
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── Date + vehicle row ────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  // Date chip
                  GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: isAccented
                            ? _kDostiOrange.withOpacity(0.08)
                            : fieldBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isAccented
                              ? _kDostiOrange.withOpacity(0.3)
                              : border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today_rounded,
                              size: 13,
                              color:
                                  isAccented ? _kDostiOrange : textMuted),
                          const SizedBox(width: 6),
                          Text(
                            showAnyDate
                                ? 'Any date'
                                : (isToday
                                    ? 'Today'
                                    : DateFormat('EEE, d MMM').format(_selectedDate)),
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isAccented
                                  ? _kDostiOrange
                                  : textPrimary,
                            ),
                          ),
                          // Clear (X) only in Advance mode after the user
                          // has explicitly picked a date — lets them go
                          // back to "Any date" without switching tabs.
                          if (isAdvance && _advanceDateExplicit) ...[
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: _clearAdvanceDate,
                              child: Icon(Icons.close_rounded,
                                  size: 14, color: textMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Vehicle type
                  Expanded(
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: fieldBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedVehicleType ?? 'Any',
                          isExpanded: true,
                          icon: Icon(Icons.keyboard_arrow_down_rounded,
                              color: textMuted, size: 16),
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                          dropdownColor: cardBg,
                          items: _vehicleTypes
                              .map((t) => DropdownMenuItem(
                                  value: t, child: Text(t)))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedVehicleType = v),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Search button ─────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _search,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kDostiOrange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _kDostiOrange.withOpacity(0.5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.search_rounded, size: 18),
                            const SizedBox(width: 8),
                            Text('Search Rides',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2,
                                )),
                          ],
                        ),
                ),
              ),
            ),

            // Bottom divider
            Divider(height: 1, color: border),
          ],
        ),
      ),
    );
  }


  // ── Results section (tab bar + filtered list / empty state) ─────────────
  Widget _buildSearchResultsSection(
      Color cardBg, Color textPrimary, Color textMuted, bool isDark) {
    final filtered = _filteredRides;
    return Column(
      children: [
        _buildResultsTabBar(textPrimary, textMuted, isDark),
        Expanded(
          child: filtered.isEmpty
              ? _buildEmptyState(textMuted, message: _emptyMessageForTab())
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _DostiRideCard(
                    ride: filtered[i],
                    cardBg: cardBg,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                    searchFrom:
                        _fromValue.isNotEmpty ? _fromValue : _fromCtrl.text.trim(),
                    searchTo:
                        _toValue.isNotEmpty ? _toValue : _toCtrl.text.trim(),
                    onTap: () => _openDetail(filtered[i]),
                    onBook: () => _openBooking(filtered[i]),
                  ),
                ),
        ),
      ],
    );
  }

  String _emptyMessageForTab() {
    switch (_activeTab) {
      case _DostiTab.quick:
        return 'No rides leaving within the next $_quickThresholdHours hours.\nTry the All or Advance tab.';
      case _DostiTab.advance:
        return 'No upcoming advance rides for this route.\nTry a different city.';
      case _DostiTab.all:
        return 'No rides found for this route.\nTry a different date or city.';
    }
  }

  Widget _buildResultsTabBar(Color textPrimary, Color textMuted, bool isDark) {
    final quickCount = _rides.where(_isQuickRide).length;
    final advanceCount = _rides.length - quickCount;
    final tabs = <_TabSpec>[
      _TabSpec(_DostiTab.all, 'All', _rides.length),
      _TabSpec(_DostiTab.quick, 'Quick Rides', quickCount),
      _TabSpec(_DostiTab.advance, 'Advance Rides', advanceCount),
    ];
    final trackBg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final border = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E7EB);
    return Container(
      color: isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF2F3F7),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: trackBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          children: tabs.map((t) {
            final active = t.tab == _activeTab;
            return Expanded(
              child: GestureDetector(
                onTap: () => _onTabChanged(t.tab),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: active ? _kDostiOrange : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Tooltip(
                    message: '${t.label} (${t.count})',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // FittedBox keeps the full label visible by scaling
                        // it down on narrow screens instead of clipping with
                        // ellipsis ("Advance Ride…"). Tooltip is the fallback
                        // when the scaled-down text becomes hard to read.
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.center,
                            child: Text(
                              t.label,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : textPrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: active
                                ? Colors.white.withOpacity(0.22)
                                : (isDark
                                    ? Colors.white12
                                    : const Color(0xFFF2F3F7)),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${t.count}',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: active ? Colors.white : textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  void _openDetail(DostiRide ride) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DostiRideDetailScreen(ride: ride)),
    );
  }

  void _openBooking(DostiRide ride) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DostiBookingScreen(ride: ride)),
    );
  }

  Widget _buildNearbySection(Color cardBg, Color textPrimary, Color textMuted) {
    if (_nearbyLoading) {
      return Center(child: CircularProgressIndicator(color: _kDostiOrange));
    }

    if (_nearbyRides.isEmpty) {
      return _buildEmptyState(textMuted,
          message: 'No rides available today.\nCheck back later or search for a specific route.');
    }

    final subtitle = _currentCityHint != null
        ? 'Near $_currentCityHint · Today'
        : 'Today · Sorted by departure time';

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
      itemCount: _nearbyRides.length + 1, // +1 for header
      separatorBuilder: (_, i) => i == 0 ? const SizedBox.shrink() : const SizedBox(height: 12),
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _kDostiOrange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.near_me_rounded, color: _kDostiOrange, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rides near you',
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 12,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kDostiOrange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_nearbyRides.length} rides',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _kDostiOrange,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final ride = _nearbyRides[i - 1];
        return _DostiRideCard(
          ride: ride,
          cardBg: cardBg,
          textPrimary: textPrimary,
          textMuted: textMuted,
          searchFrom: '',
          searchTo: '',
          onTap: () => _openDetail(ride),
          onBook: () => _openBooking(ride),
        );
      },
    );
  }

  Widget _buildEmptyState(Color textMuted, {String? message}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.directions_car_outlined,
                size: 56, color: textMuted.withOpacity(0.3)),
            const SizedBox(height: 16),
            Text(
              message ?? 'Where are you going?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 15, fontWeight: FontWeight.w600,
                color: textMuted, height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String msg, Color textMuted) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded,
              size: 64, color: textMuted.withOpacity(0.4)),
          const SizedBox(height: 16),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14,
              color: textMuted,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: _search,
            child: Text('Retry',
                style: TextStyle(
                    color: _kDostiOrange,
                    fontFamily: AppFonts.fontFamily,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Ride card widget
// ─────────────────────────────────────────────────────────────
class _DostiRideCard extends StatefulWidget {
  final DostiRide ride;
  final Color cardBg;
  final Color textPrimary;
  final Color textMuted;
  final String searchFrom;
  final String searchTo;
  final VoidCallback onTap;
  final VoidCallback onBook;

  const _DostiRideCard({
    required this.ride,
    required this.cardBg,
    required this.textPrimary,
    required this.textMuted,
    required this.searchFrom,
    required this.searchTo,
    required this.onTap,
    required this.onBook,
  });

  @override
  State<_DostiRideCard> createState() => _DostiRideCardState();
}

class _DostiRideCardState extends State<_DostiRideCard> {
  bool _routeExpanded = false;

  // ── Helpers ────────────────────────────────────────────────

  DateTime? get _depDt {
    try {
      return DateTime.parse(widget.ride.departureDateTime).toLocal();
    } catch (_) {
      return null;
    }
  }

  String _fmt(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $ap';
  }

  String _fmtDate(DateTime dt) => DateFormat('EEE, d MMM').format(dt);

  /// Estimate arrival time at each stop by dividing total duration evenly
  /// across all stops (origin + waypoints + destination).
  List<DateTime> _stopEtas() {
    final dep = _depDt;
    if (dep == null) return [];
    // Prefer routeDurationS (from API), fall back to parsing durationText
    int? totalSecs;
    if (widget.ride.routeDurationS > 0) {
      totalSecs = widget.ride.routeDurationS;
    } else if (widget.ride.durationText.isNotEmpty) {
      final parsed = _parseDurationToSeconds(widget.ride.durationText);
      if (parsed > 0) totalSecs = parsed;
    }
    // Exclude __dest_leg__ entries — those are metadata, not real stops
    final realWaypoints = widget.ride.waypoints
        .where((w) => w['__dest_leg__'] != true)
        .toList();
    final stops = 1 + realWaypoints.length + 1;
    final results = <DateTime>[];
    for (int i = 0; i < stops; i++) {
      if (totalSecs != null && totalSecs > 0 && stops > 1) {
        final frac = totalSecs * i ~/ (stops - 1);
        results.add(dep.add(Duration(seconds: frac)));
      } else {
        results.add(dep);
      }
    }
    return results;
  }

  int _parseDurationToSeconds(String text) {
    // Handles "2 hours 30 mins", "45 mins", "1 hour" etc.
    int total = 0;
    final hourMatch = RegExp(r'(\d+)\s*h').firstMatch(text);
    final minMatch = RegExp(r'(\d+)\s*m').firstMatch(text);
    if (hourMatch != null) total += int.parse(hourMatch.group(1)!) * 3600;
    if (minMatch != null) total += int.parse(minMatch.group(1)!) * 60;
    return total > 0 ? total : 3600;
  }



  // Returns true only when this specific stop's address closely matches
  // what the customer searched. Checks first segment of address to avoid
  // false positives when city name appears in every stop.
  bool _isSearchMatch(String addr, String type) {
    // Only origin and destination can match the customer's search terms.
    // Intermediate waypoints are driver stops, not customer boarding points.
    if (type == 'stop') return false;

    final addrFirst = addr.split(',').first.trim().toLowerCase();
    final fromFirst = widget.searchFrom.split(',').first.trim().toLowerCase();
    final toFirst   = widget.searchTo.split(',').first.trim().toLowerCase();

    if (type == 'origin' && fromFirst.isNotEmpty) {
      return addrFirst.contains(fromFirst) || fromFirst.contains(addrFirst);
    }
    if (type == 'dest' && toFirst.isNotEmpty) {
      return addrFirst.contains(toFirst) || toFirst.contains(addrFirst);
    }
    return false;
  }

  Color get _badgeColor {
    switch (widget.ride.matchType) {
      case 'direct':
        return const Color(0xFF34C759);
      case 'partial_from':
      case 'partial_to':
        return const Color(0xFFFF9500);
      default:
        return const Color(0xFF007AFF);
    }
  }

  String get _badgeLabel {
    switch (widget.ride.matchType) {
      case 'direct':
        return 'Direct Match';
      case 'partial_from':
        return 'Passes near your start';
      case 'partial_to':
        return 'Passes near your end';
      default:
        return 'Route nearby';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ride = widget.ride;
    final dep = _depDt;
    // Segment-based capacity: prefer the leg's free-seat count when the
    // search resolved a partial leg; otherwise fall back to the ride-wide
    // counter (which may read 0 even when some sub-leg is still free).
    final effectiveAvailable =
        ride.freeSeatsOnLeg ?? ride.availableSeats;
    final hasSeats = effectiveAvailable > 0;
    final etas = _stopEtas();
    final border = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFEEEFF2);

    final driverName = ride.driver?['name']?.toString() ??
        ride.driver?['first_name']?.toString() ?? '';
    final driverPhoto = ride.driver?['profile_image']?.toString() ??
        ride.driver?['image']?.toString() ?? '';
    final driverRating = double.tryParse('${ride.driver?['rating'] ?? ''}') ?? 0;

    final vehicleName = ride.vehicle != null
        ? '${ride.vehicle!['make'] ?? ''} ${ride.vehicle!['model'] ?? ''}'.trim()
        : '';
    final plate = ride.vehicle?['plate_number']?.toString() ?? '';
    final vehicleType = ride.vehicle?['type']?.toString() ?? '';

    // When the search resolved to a partial leg of the ride (e.g. customer
    // searched Hyd→Nalgonda on a Hyd→Vijayawada ride), show the customer's
    // searched leg as the primary from→to and render the full destination
    // as a "continues to …" hint below the green dot. Otherwise show the
    // ride's full route as before.
    final showPartial = ride.isPartialLeg
        && (ride.searchedFromAddress?.isNotEmpty ?? false)
        && (ride.searchedToAddress?.isNotEmpty ?? false);
    final continuesTo = showPartial ? ride.toAddress : null;

    final allStops = showPartial
        ? [
            {'label': ride.searchedFromAddress!, 'type': 'origin'},
            {'label': ride.searchedToAddress!, 'type': 'dest'},
          ]
        : [
            {'label': ride.fromAddress, 'type': 'origin'},
            ...ride.waypoints.map((w) => {'label': w['address'] ?? '', 'type': 'stop'}),
            {'label': ride.toAddress, 'type': 'dest'},
          ];

    // Seat dot indicators (max 6 shown). When the search resolved a leg,
    // use leg occupancy so the dots match what the customer can actually
    // book; otherwise fall back to the ride-wide bookedSeats counter.
    final totalShow = ride.totalSeats.clamp(0, 6);
    final bookedShow = (ride.totalSeats - effectiveAvailable).clamp(0, totalShow);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: widget.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 3)),
                ],
        ),
        child: Column(
          children: [
            // ── Top section: time + route + price ─────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Departure time column
                  if (dep != null)
                    Column(
                      children: [
                        Text(
                          _fmt(dep),
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: widget.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _fmtDate(dep),
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 10,
                            color: widget.textMuted,
                          ),
                        ),
                      ],
                    ),
                  if (dep != null) const SizedBox(width: 12),

                  // Route timeline
                  Expanded(child: _buildCompactTimeline(allStops, etas, isDark, continuesTo: continuesTo)),

                  const SizedBox(width: 10),

                  // Price column — shows the leg's prorated fare when the
                  // customer searched a partial route, otherwise the ride's
                  // full per-seat price. When the searched leg is fully
                  // booked we replace the price with a prominent FULL pill
                  // so the customer immediately sees the ride exists but
                  // can't be booked on this leg, rather than the card
                  // looking like any other bookable result.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!hasSeats) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: const Color(0xFFEF4444)
                                    .withOpacity(0.35)),
                          ),
                          child: const Text(
                            'FULL',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 0.6,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${(ride.legPricePerSeat ?? ride.pricePerSeat).toStringAsFixed(0)} / seat',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 11,
                            color: widget.textMuted,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ] else ...[
                        Text(
                          '₹${(ride.legPricePerSeat ?? ride.pricePerSeat).toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: _kDostiOrange,
                          ),
                        ),
                        Text(
                          'per seat',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 10,
                            color: widget.textMuted,
                          ),
                        ),
                      ],
                      if (showPartial && ride.legDistanceText != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          ride.legDistanceText!,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 10,
                            color: widget.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // ── Divider ────────────────────────────────────────────
            Divider(height: 1, color: border),

            // ── Bottom section: driver + seats + book ──────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Row(
                children: [
                  // Driver avatar
                  Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _kDostiOrange.withOpacity(0.1),
                      image: driverPhoto.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(
                                  Config.imageurl.replaceAll(RegExp(r'/$'), '') +
                                      (driverPhoto.startsWith('/')
                                          ? driverPhoto
                                          : '/$driverPhoto')),
                              fit: BoxFit.cover,
                              onError: (_, __) {},
                            )
                          : null,
                    ),
                    child: driverPhoto.isEmpty
                        ? const Icon(Icons.person_rounded,
                            color: _kDostiOrange, size: 18)
                        : null,
                  ),
                  const SizedBox(width: 8),

                  // Driver name + vehicle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (driverName.isNotEmpty)
                              Text(driverName,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: widget.textPrimary,
                                  )),
                            if (driverRating > 0) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.star_rounded,
                                  size: 11, color: Color(0xFFFFCC00)),
                              const SizedBox(width: 2),
                              Text(driverRating.toStringAsFixed(1),
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: widget.textMuted,
                                  )),
                            ],
                          ],
                        ),
                        Row(
                          children: [
                            if (vehicleName.isNotEmpty) ...[
                              Text(vehicleName,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 11,
                                    color: widget.textMuted,
                                  )),
                            ],
                            if (vehicleType.isNotEmpty) ...[
                              Text(' · $vehicleType',
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 11,
                                    color: widget.textMuted,
                                  )),
                            ],
                            if (plate.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white12
                                      : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(plate,
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: widget.textMuted,
                                      letterSpacing: 0.8,
                                    )),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Seat dots + book button
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Seat dots
                      Row(
                        children: List.generate(totalShow, (i) {
                          final filled = i < bookedShow;
                          return Container(
                            width: 8, height: 8,
                            margin: const EdgeInsets.only(left: 3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled
                                  ? Colors.grey.shade300
                                  : const Color(0xFF22C55E),
                              border: filled
                                  ? null
                                  : Border.all(
                                      color: const Color(0xFF22C55E),
                                      width: 1),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      // Book button
                      GestureDetector(
                        onTap: hasSeats ? widget.onBook : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: hasSeats
                                ? _kDostiOrange
                                : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            hasSeats ? 'Book' : 'Full',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: hasSeats
                                  ? Colors.white
                                  : Colors.grey.shade500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Match badge + meta chips ───────────────────────────
            if (widget.searchFrom.isNotEmpty || widget.searchTo.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: _badgeColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(_badgeLabel,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _badgeColor,
                          )),
                    ),
                    // Show leg-specific distance/duration when the customer
                    // searched a partial route, otherwise show full ride stats.
                    if ((showPartial ? ride.legDistanceText : ride.distanceText)?.isNotEmpty ?? false) ...[
                      const SizedBox(width: 6),
                      _metaChip(Icons.straighten_rounded,
                          (showPartial ? ride.legDistanceText! : ride.distanceText),
                          widget.textMuted),
                    ],
                    if ((showPartial ? ride.legDurationText : ride.durationText)?.isNotEmpty ?? false) ...[
                      const SizedBox(width: 6),
                      _metaChip(Icons.timer_outlined,
                          (showPartial ? ride.legDurationText! : ride.durationText),
                          widget.textMuted),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _metaChip(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text(label,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 11,
              color: color,
            )),
      ],
    );
  }

  // ── Compact two-line route (from → to, with stop count pill) ──
  Widget _buildCompactTimeline(
      List<Map<String, dynamic>> stops, List<DateTime> etas, bool isDark,
      {String? continuesTo}) {
    final from = stops.first['label'] as String? ?? '';
    final to = stops.last['label'] as String? ?? '';
    final stopCount = stops.length - 2; // intermediate stops only
    final depEta = etas.isNotEmpty ? etas.first : null;
    final arrEta = etas.length > 1 ? etas.last : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // From row
        Row(
          children: [
            Container(
              width: 8, height: 8,
              decoration: const BoxDecoration(
                color: _kDostiOrange,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                from,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: widget.textPrimary,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (depEta != null)
              Text(_fmt(depEta),
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 11,
                    color: widget.textMuted,
                  )),
          ],
        ),
        // Connecting line + stop count
        Padding(
          padding: const EdgeInsets.only(left: 3),
          child: Row(
            children: [
              Container(width: 2, height: 14, color: Colors.grey.shade300),
              if (stopCount > 0) ...[
                const SizedBox(width: 9),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFF007AFF).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$stopCount stop${stopCount > 1 ? 's' : ''}',
                    style: const TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF007AFF),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // To row
        Row(
          children: [
            Container(
              width: 8, height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF22C55E),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                to,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: widget.textPrimary,
                  height: 1.3,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (arrEta != null)
              Text(_fmt(arrEta),
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 11,
                    color: widget.textMuted,
                  )),
          ],
        ),
        // "Ride continues to …" hint — only shown when the customer is
        // booking a partial leg and the driver's actual destination lies
        // further along the route.
        if (continuesTo != null && continuesTo.isNotEmpty) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              children: [
                Icon(Icons.arrow_downward_rounded,
                    size: 11, color: widget.textMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Continues to $continuesTo',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                      color: widget.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

}
