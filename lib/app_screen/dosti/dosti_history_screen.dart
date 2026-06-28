// ignore_for_file: avoid_print
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:poolpal/app_screen/dosti/dosti_live_track_screen.dart';
import 'package:poolpal/common_code/config.dart';

import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/common_code/dosti_active_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color _kDostiOrange = Color(0xFFF47024);

class DostiCancelReason {
  final int id;
  final String label;
  const DostiCancelReason({required this.id, required this.label});
}

class DostiCancelChoice {
  final int? reasonId;
  final String? otherText;
  const DostiCancelChoice({this.reasonId, this.otherText});

  bool get isValid => reasonId != null || (otherText != null && otherText!.trim().isNotEmpty);
}

class DostiCancelReasonSheet extends StatefulWidget {
  final String title;
  final Color accent;
  final List<DostiCancelReason> reasons;
  final double penaltyAmount;
  final String? penaltyHint;
  final String confirmLabel;

  const DostiCancelReasonSheet({
    super.key,
    required this.title,
    required this.accent,
    required this.reasons,
    this.penaltyAmount = 0,
    this.penaltyHint,
    this.confirmLabel = 'Confirm Cancel',
  });

  @override
  State<DostiCancelReasonSheet> createState() => _DostiCancelReasonSheetState();
}

class _DostiCancelReasonSheetState extends State<DostiCancelReasonSheet> {
  int? _selectedId;
  bool _otherChecked = false;
  final TextEditingController _otherCtrl = TextEditingController();

  @override
  void dispose() {
    _otherCtrl.dispose();
    super.dispose();
  }

  bool get _canConfirm =>
      _selectedId != null ||
      (_otherChecked && _otherCtrl.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF111827);
    final textMuted = isDark ? Colors.white60 : const Color(0xFF6B7280);
    final divider = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFEEEFF2);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // grabber
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(
                color: textMuted.withOpacity(0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
              child: Row(
                children: [
                  Icon(Icons.cancel_outlined, color: widget.accent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.penaltyHint != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.penaltyAmount > 0
                        ? widget.accent.withOpacity(0.07)
                        : const Color(0xFF34C759).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: widget.penaltyAmount > 0
                          ? widget.accent.withOpacity(0.18)
                          : const Color(0xFF34C759).withOpacity(0.25),
                    ),
                  ),
                  child: Text(
                    widget.penaltyHint!,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 12,
                      color: textPrimary,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Row(
                children: [
                  Text(
                    'Please tell us why',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('*',
                      style: TextStyle(
                          color: widget.accent, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                children: [
                  if (widget.reasons.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No predefined reasons. Please use the "Other" option below.',
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 12.5,
                          color: textMuted,
                        ),
                      ),
                    ),
                  ...widget.reasons.map((r) {
                    final selected = _selectedId == r.id;
                    return InkWell(
                      onTap: () => setState(() {
                        _selectedId = r.id;
                        _otherChecked = false;
                      }),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: selected
                              ? widget.accent.withOpacity(0.08)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? widget.accent.withOpacity(0.45)
                                : divider,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              size: 18,
                              color: selected ? widget.accent : textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                r.label,
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 13.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  // "Other" with free text
                  InkWell(
                    onTap: () => setState(() {
                      _otherChecked = true;
                      _selectedId = null;
                    }),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 11),
                      margin: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: _otherChecked
                            ? widget.accent.withOpacity(0.08)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _otherChecked
                              ? widget.accent.withOpacity(0.45)
                              : divider,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                _otherChecked
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                size: 18,
                                color:
                                    _otherChecked ? widget.accent : textMuted,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Other (please specify)',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 13.5,
                                  fontWeight: _otherChecked
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: textPrimary,
                                ),
                              ),
                            ],
                          ),
                          if (_otherChecked) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: _otherCtrl,
                              maxLength: 160,
                              maxLines: 2,
                              onChanged: (_) => setState(() {}),
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 13,
                                color: textPrimary,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'Type your reason…',
                                hintStyle: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  color: textMuted,
                                  fontSize: 13,
                                ),
                                counterText: '',
                                filled: true,
                                fillColor: isDark
                                    ? Colors.white10
                                    : const Color(0xFFF6F7F9),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: divider),
                        foregroundColor: textMuted,
                      ),
                      child: Text('Keep Booking',
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _canConfirm
                          ? () => Navigator.pop(
                                context,
                                DostiCancelChoice(
                                  reasonId: _selectedId,
                                  otherText:
                                      _otherChecked ? _otherCtrl.text : null,
                                ),
                              )
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.accent,
                        disabledBackgroundColor: widget.accent.withOpacity(0.35),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(widget.confirmLabel,
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontWeight: FontWeight.w800,
                              fontSize: 14)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<List<DostiCancelReason>> fetchDostiCancelReasons(String audience) async {
  try {
    final res = await ApiHandler.get(
      Uri.parse('${Config.imageurl}dosti/cancel_reasons')
          .replace(queryParameters: {'audience': audience}).toString(),
      context: null,
      showErrorSnackbar: false,
      timeout: const Duration(seconds: 10),
    );
    if (res.success && res.dataAsMap != null) {
      final list = (res.dataAsMap!['reasons'] as List? ?? []);
      return list
          .map((e) {
            final m = e as Map<String, dynamic>;
            return DostiCancelReason(
              id: int.tryParse('${m['id']}') ?? 0,
              label: (m['label'] ?? '').toString(),
            );
          })
          .where((r) => r.id > 0 && r.label.isNotEmpty)
          .toList();
    }
  } catch (_) {}
  return const [];
}

// ─────────────────────────────────────────────────────────────
// Model
// ─────────────────────────────────────────────────────────────
class DostiBooking {
  final int id;
  final int rideId;
  final String fromAddress;
  final String toAddress;
  final String departureDateTime;
  final double pricePerSeat;
  final int seats;
  final String status; // pending / confirmed / completed / cancelled
  final int rideStatus; // 0=upcoming, 1=ongoing, 2=completed, 3=cancelled
  final String distanceText;
  final String durationText;
  final List<Map<String, dynamic>> waypoints;
  final Map<String, dynamic>? vehicle;
  final String? otp;
  final double? pickupLat;
  final double? pickupLng;
  final double? dropLat;
  final double? dropLng;
  // Customer's actual boarding/alighting points (may differ from ride origin/dest)
  final String? boardingAddress;
  final double? boardingLat;
  final double? boardingLng;
  final String? alightingAddress;
  final double? alightingLat;
  final double? alightingLng;
  final String? driverName;
  final String? driverPhone;
  final String? driverPhoto;
  final String? driverVehicleImage;
  final String? pickupAddress;
  final double? pickupOfferAmount;
  final String? pickupOfferStatus;
  final String? cancelReason;

  const DostiBooking({
    required this.id,
    required this.rideId,
    required this.fromAddress,
    required this.toAddress,
    required this.departureDateTime,
    required this.pricePerSeat,
    required this.seats,
    required this.status,
    required this.rideStatus,
    required this.distanceText,
    required this.durationText,
    required this.waypoints,
    this.vehicle,
    this.otp,
    this.pickupLat,
    this.pickupLng,
    this.dropLat,
    this.dropLng,
    this.boardingAddress,
    this.boardingLat,
    this.boardingLng,
    this.alightingAddress,
    this.alightingLat,
    this.alightingLng,
    this.driverName,
    this.driverPhone,
    this.driverPhoto,
    this.driverVehicleImage,
    this.pickupAddress,
    this.pickupOfferAmount,
    this.pickupOfferStatus,
    this.cancelReason,
  });

  double get totalPrice => pricePerSeat * seats;

  bool get isOngoing => rideStatus == 1 && status == 'confirmed';

  factory DostiBooking.fromJson(Map<String, dynamic> j) {
    return DostiBooking(
      id: j['id'] as int? ?? 0,
      rideId: j['ride_id'] as int? ?? 0,
      fromAddress: j['from_address'] as String? ?? '',
      toAddress: j['to_address'] as String? ?? '',
      departureDateTime: j['departure_datetime'] as String? ?? '',
      pricePerSeat: double.tryParse('${j['price_per_seat'] ?? 0}') ?? 0,
      seats: j['seats'] as int? ?? 1,
      status: j['status'] as String? ?? 'pending',
      rideStatus: j['ride_status'] as int? ?? 0,
      distanceText: j['route_distance_text'] as String? ?? '',
      durationText: j['route_duration_text'] as String? ?? '',
      waypoints: (j['waypoints'] as List? ?? []).cast<Map<String, dynamic>>(),
      vehicle: j['vehicle'] as Map<String, dynamic>?,
      otp: j['otp'] as String?,
      pickupLat: double.tryParse('${j['pickup_lat'] ?? ''}'),
      pickupLng: double.tryParse('${j['pickup_lng'] ?? ''}'),
      dropLat: double.tryParse('${j['drop_lat'] ?? ''}'),
      dropLng: double.tryParse('${j['drop_lng'] ?? ''}'),
      boardingAddress: j['boarding_address'] as String?,
      boardingLat: double.tryParse('${j['boarding_lat'] ?? ''}'),
      boardingLng: double.tryParse('${j['boarding_lng'] ?? ''}'),
      alightingAddress: j['alighting_address'] as String?,
      alightingLat: double.tryParse('${j['alighting_lat'] ?? ''}'),
      alightingLng: double.tryParse('${j['alighting_lng'] ?? ''}'),
      driverName: j['driver_name'] as String?,
      driverPhone: j['driver_phone'] as String?,
      driverPhoto: j['driver_photo'] as String?,
      driverVehicleImage: (j['map_img'] ??
          (j['vehicle'] as Map?)?['map_img'] ??
          j['driver_vehicle_image']) as String?,
      pickupAddress: j['pickup_address'] as String?,
      pickupOfferAmount: double.tryParse('${j['pickup_offer_amount'] ?? ''}'),
      pickupOfferStatus: j['pickup_offer_status'] as String?,
      cancelReason: (j['cancel_reason'] as String?)?.trim().isEmpty == true
          ? null
          : j['cancel_reason'] as String?,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Screen — used as a tab content widget inside MyRidesNewScreen
// ─────────────────────────────────────────────────────────────
class DostiHistoryScreen extends StatefulWidget {
  final bool isDark;
  /// Show a back arrow in the header (pass true when pushed as a standalone route)
  final bool showBack;
  const DostiHistoryScreen({super.key, required this.isDark, this.showBack = false});

  @override
  State<DostiHistoryScreen> createState() => _DostiHistoryScreenState();
}

class _DostiHistoryScreenState extends State<DostiHistoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  static const _tabs = ['Upcoming', 'Completed', 'Cancelled'];
  static String get _dostiBase => '${Config.imageurl}dosti/';

  final _bookings = <String, List<DostiBooking>>{
    'upcoming': [],
    'completed': [],
    'cancelled': [],
  };
  final _loaded = <String>{};
  final _loading = <String, bool>{};
  String? _userId;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tabCtrl.indexIsChanging)
          _loadTab(_tabs[_tabCtrl.index].toLowerCase());
      });
    DostiActiveRideState().addListener(_onRideStateChanged);
    _init();
  }

  @override
  void dispose() {
    DostiActiveRideState().removeListener(_onRideStateChanged);
    _tabCtrl.dispose();
    super.dispose();
  }

  /// Auto-refresh when a dosti ride starts, completes, or is cancelled
  void _onRideStateChanged() {
    _loaded.clear();
    _loadTab(_tabs[_tabCtrl.index].toLowerCase());
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('userLogin');
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      _userId = '${decoded['id'] ?? ''}';
    } catch (_) {}
    _loadTab('upcoming');
  }

  Future<void> _loadTab(String status) async {
    if (_loaded.contains(status) || _userId == null) return;
    if (_loading[status] == true) return;
    setState(() => _loading[status] = true);
    try {
      final url = Uri.parse('${_dostiBase}my_bookings').replace(
          queryParameters: {
            'customer_id': _userId!,
            'status': status
          }).toString();
      final res = await ApiHandler.get(
        url,
        context: context,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 15),
      );
      if (!mounted) return;
      if (res.success) {
        final list = ((res.dataAsMap?['bookings'] as List?) ?? [])
            .map((e) => DostiBooking.fromJson(e as Map<String, dynamic>))
            .toList();
        setState(() {
          _bookings[status] = list;
          _loaded.add(status);
        });
      }
    } catch (e) {
      print('DostiHistory error: $e');
    } finally {
      if (mounted) setState(() => _loading[status] = false);
    }
  }

  Future<void> _cancelBooking(DostiBooking booking) async {
    if (_userId == null) return;

    // Fetch penalty preview first
    double penalty = 0;
    String feeType = 'per_seat';
    double feeAmount = 0;
    bool isPending = booking.status == 'pending';

    try {
      final previewUrl = Uri.parse('${_dostiBase}cancel_booking_preview')
          .replace(queryParameters: {
        'booking_id': '${booking.id}',
        'customer_id': _userId!,
      }).toString();
      final previewRes = await ApiHandler.get(
        previewUrl,
        context: context,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 10),
      );
      if (previewRes.success) {
        final d = previewRes.dataAsMap ?? {};
        if (d['Result'] == true) {
          penalty = double.tryParse('${d['penalty'] ?? 0}') ?? 0;
          feeType = d['fee_type']?.toString() ?? 'per_seat';
          feeAmount = double.tryParse('${d['fee_amount'] ?? 0}') ?? 0;
          isPending = d['is_free'] == true;
        }
      }
    } catch (_) {}

    final reasons = await fetchDostiCancelReasons('customer');

    final choice = await showModalBottomSheet<DostiCancelChoice>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DostiCancelReasonSheet(
        title: 'Cancel Booking',
        accent: Colors.red,
        reasons: reasons,
        penaltyAmount: !isPending && penalty > 0 ? penalty : 0,
        penaltyHint: !isPending && penalty > 0
            ? '₹${feeAmount.toStringAsFixed(0)} ${feeType == 'per_seat' ? '× ${booking.seats} seat${booking.seats > 1 ? 's' : ''}' : '(flat fee)'} will be deducted and credited to the driver.'
            : (isPending ? 'No cancellation fee — booking not yet confirmed.' : null),
        confirmLabel: 'Confirm Cancel',
      ),
    );
    if (choice == null || !choice.isValid || _userId == null) return;

    try {
      final res = await ApiHandler.post(
        '${_dostiBase}cancel_booking',
        context: context,
        showErrorSnackbar: false,
        body: jsonEncode({
          'booking_id': booking.id,
          'customer_id': _userId,
          if (choice.reasonId != null) 'reason_id': choice.reasonId,
          if (choice.otherText != null && choice.otherText!.trim().isNotEmpty)
            'reason_other': choice.otherText!.trim(),
        }),
        headers: {'Content-Type': 'application/json'},
        timeout: const Duration(seconds: 15),
      );
      if (!mounted) return;
      final data = res.dataAsMap ?? {};
      if (res.success && data['Result'] == true) {
        _loaded.remove('upcoming');
        _loaded.remove('cancelled');
        _bookings['upcoming']?.remove(booking);
        setState(() {});
        _loadTab('upcoming');
        _loadTab('cancelled');
        final penaltyCharged =
            double.tryParse('${data['penalty_charged'] ?? 0}') ?? 0;
        final msg = penaltyCharged > 0
            ? 'Booking cancelled. ₹${penaltyCharged.toStringAsFixed(0)} deducted from wallet.'
            : 'Booking cancelled';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(msg, style: TextStyle(fontFamily: AppFonts.fontFamily)),
          backgroundColor: const Color(0xFF34C759),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(data['message'] as String? ?? 'Cancellation failed',
              style: TextStyle(fontFamily: AppFonts.fontFamily)),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final bg = isDark ? const Color(0xFF1A1A1C) : const Color(0xFFF5F6FA);
    final textPrimary = isDark ? Colors.white : const Color(0xFF111827);
    final textMuted = isDark ? Colors.white54 : Colors.grey.shade600;
    final cardBg = isDark ? const Color(0xFF252527) : Colors.white;

    final tabColors = [
      _kDostiOrange,
      const Color(0xFF16A34A),
      const Color(0xFFDC2626)
    ];

    return Scaffold(
      backgroundColor: bg,
      body: Column(
      children: [
        if (widget.showBack) ...[
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    color: textPrimary,
                  ),
                  Text('My Dosti Rides',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: textPrimary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
        // Sub-tab bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: widget.isDark
                  ? const Color(0xFF2C2C2E)
                  : const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.isDark
                    ? const Color(0xFF3A3A3C)
                    : Colors.black.withOpacity(0.06),
              ),
            ),
            child: Row(
              children: List.generate(3, (i) {
                final selected = _tabCtrl.index == i;
                final color = tabColors[i];
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _tabCtrl.animateTo(i);
                      setState(() {});
                      _loadTab(_tabs[i].toLowerCase());
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: selected ? color : color.withOpacity(0.09),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _tabs[i],
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.white : color,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Tab content
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            physics: const NeverScrollableScrollPhysics(),
            children: _tabs.map((tab) {
              final status = tab.toLowerCase();
              final isLoading = _loading[status] == true;
              final list = _bookings[status] ?? [];

              if (isLoading) {
                return Center(
                    child: CircularProgressIndicator(color: _kDostiOrange));
              }
              if (list.isEmpty) {
                return RefreshIndicator(
                  color: _kDostiOrange,
                  onRefresh: () async {
                    _loaded.remove(status);
                    await _loadTab(status);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: 400,
                      child: _buildEmpty(tab, textMuted),
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                color: _kDostiOrange,
                onRefresh: () async {
                  _loaded.remove(status);
                  await _loadTab(status);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _DostiBookingCard(
                    booking: list[i],
                    cardBg: cardBg,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                    onCancel: status == 'upcoming'
                        ? () => _cancelBooking(list[i])
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    ),
    );
  }

  Widget _buildEmpty(String tab, Color textMuted) {
    final icons = {
      'Upcoming': Icons.event_available_rounded,
      'Completed': Icons.check_circle_outline_rounded,
      'Cancelled': Icons.cancel_outlined
    };
    final msgs = {
      'Upcoming': 'No upcoming Dosti bookings.\nSearch and book a ride!',
      'Completed': 'No completed rides yet.',
      'Cancelled': 'No cancelled bookings.',
    };
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icons[tab], size: 64, color: textMuted.withOpacity(0.35)),
          const SizedBox(height: 16),
          Text(msgs[tab]!,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                  color: textMuted,
                  height: 1.6)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Booking card
// ─────────────────────────────────────────────────────────────
class _DostiBookingCard extends StatelessWidget {
  final DostiBooking booking;
  final Color cardBg;
  final Color textPrimary;
  final Color textMuted;
  final VoidCallback? onCancel;

  const _DostiBookingCard({
    required this.booking,
    required this.cardBg,
    required this.textPrimary,
    required this.textMuted,
    this.onCancel,
  });

  String _formatDateTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour < 12 ? 'AM' : 'PM';
      return '${DateFormat('EEE, d MMM').format(dt)}  •  $h:$m $ampm';
    } catch (_) {
      return iso;
    }
  }

  String _shortAddr(String addr) {
    if (addr.isEmpty) return '';
    return addr.split(',').take(2).join(',').trim();
  }

  Color _statusColor(String status, {bool isOngoing = false}) {
    if (isOngoing) return const Color(0xFFF47024);
    switch (status) {
      case 'confirmed':
        return const Color(0xFF34C759);
      case 'completed':
        return const Color(0xFF007AFF);
      case 'cancelled':
        return const Color(0xFFFF3B30);
      default:
        return const Color(0xFFFF9500); // pending
    }
  }

  String _statusLabel(String status, {bool isOngoing = false}) {
    if (isOngoing) return 'Live Now';
    switch (status) {
      case 'confirmed':
        return 'Confirmed';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Pending';
    }
  }

  void _showDetailSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final border = isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFE8E8E8);
    final statusColor = _statusColor(booking.status, isOngoing: booking.isOngoing);
    final vehicleName = booking.vehicle != null
        ? '${booking.vehicle!['make'] ?? ''} ${booking.vehicle!['model'] ?? ''}'.trim()
        : '';
    final vehicleColor = booking.vehicle?['color']?.toString() ?? '';
    final plate = booking.vehicle?['plate_number']?.toString() ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2)))),

                // Status + booking ID
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (booking.isOngoing) const _PulsingDot()
                      else Container(width: 7, height: 7,
                          decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                      const SizedBox(width: 5),
                      Text(_statusLabel(booking.status, isOngoing: booking.isOngoing),
                          style: TextStyle(fontFamily: AppFonts.fontFamily,
                              fontSize: 12, fontWeight: FontWeight.w700, color: statusColor)),
                    ]),
                  ),
                  const Spacer(),
                  Text('Booking #${booking.id}',
                      style: TextStyle(fontFamily: AppFonts.fontFamily,
                          fontSize: 12, color: textMuted)),
                ]),
                const SizedBox(height: 18),

                // Your Journey (boarding → alighting)
                if ((booking.boardingAddress ?? '').isNotEmpty || (booking.alightingAddress ?? '').isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF007AFF).withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF007AFF).withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.train_rounded, size: 14, color: const Color(0xFF007AFF)),
                          const SizedBox(width: 6),
                          Text('Your Journey',
                              style: TextStyle(fontFamily: AppFonts.fontFamily,
                                  fontSize: 12, fontWeight: FontWeight.w700,
                                  color: const Color(0xFF007AFF))),
                        ]),
                        const SizedBox(height: 12),
                        // Boarding stop
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Column(children: [
                            Container(width: 20, height: 20,
                              decoration: const BoxDecoration(
                                color: Color(0xFF34C759), shape: BoxShape.circle),
                              child: const Icon(Icons.arrow_upward_rounded,
                                  size: 12, color: Colors.white)),
                            Container(width: 2, height: 28, color: Colors.grey.shade300),
                          ]),
                          const SizedBox(width: 10),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Boarding',
                                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                                      fontSize: 11, fontWeight: FontWeight.w600,
                                      color: const Color(0xFF34C759))),
                              const SizedBox(height: 2),
                              Text(booking.boardingAddress ?? booking.fromAddress,
                                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                                      fontSize: 13, fontWeight: FontWeight.w600,
                                      color: textPrimary, height: 1.3)),
                            ],
                          )),
                        ]),
                        // Alighting stop
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(width: 20, height: 20,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFF3B30), shape: BoxShape.circle),
                            child: const Icon(Icons.arrow_downward_rounded,
                                size: 12, color: Colors.white)),
                          const SizedBox(width: 10),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Alighting',
                                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                                      fontSize: 11, fontWeight: FontWeight.w600,
                                      color: const Color(0xFFFF3B30))),
                              const SizedBox(height: 2),
                              Text(booking.alightingAddress ?? booking.toAddress,
                                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                                      fontSize: 13, fontWeight: FontWeight.w600,
                                      color: textPrimary, height: 1.3)),
                            ],
                          )),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Full Route
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg, borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.route_rounded, size: 14, color: textMuted),
                        const SizedBox(width: 6),
                        Text('Full Route',
                            style: TextStyle(fontFamily: AppFonts.fontFamily,
                                fontSize: 12, fontWeight: FontWeight.w600, color: textMuted)),
                      ]),
                      const SizedBox(height: 10),
                      _detailRoute(Icons.circle, const Color(0xFF34C759), 'From', booking.fromAddress),
                      Padding(padding: const EdgeInsets.only(left: 4),
                          child: Container(width: 1.5, height: 16, color: Colors.grey.shade300)),
                      if (booking.waypoints.isNotEmpty) ...[
                        ...booking.waypoints.map((w) {
                          final addr = w['address']?.toString() ?? '';
                          if (addr.isEmpty) return const SizedBox.shrink();
                          return Column(children: [
                            _detailRoute(Icons.radio_button_unchecked, Colors.grey.shade400, 'Stop', addr),
                            Padding(padding: const EdgeInsets.only(left: 4),
                                child: Container(width: 1.5, height: 16, color: Colors.grey.shade300)),
                          ]);
                        }),
                      ],
                      _detailRoute(Icons.circle, const Color(0xFFFF3B30), 'To', booking.toAddress),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Details grid
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg, borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border)),
                  child: Column(children: [
                    _detailItem(Icons.schedule_rounded, 'Departure',
                        _formatDateTime(booking.departureDateTime)),
                    _divider(border),
                    _detailItem(Icons.event_seat_rounded, 'Seats',
                        '${booking.seats} seat${booking.seats > 1 ? 's' : ''}'),
                    _divider(border),
                    _detailItem(Icons.currency_rupee_rounded, 'Price',
                        '₹${booking.pricePerSeat.toStringAsFixed(0)}/seat  ·  Total ₹${booking.totalPrice.toStringAsFixed(0)}'),
                    if (vehicleName.isNotEmpty) ...[
                      _divider(border),
                      _detailItem(Icons.directions_car_rounded, 'Vehicle',
                          [vehicleName, if (vehicleColor.isNotEmpty) vehicleColor].join(' · ')),
                    ],
                    if (plate.isNotEmpty) ...[
                      _divider(border),
                      _detailItem(Icons.credit_card_rounded, 'Plate', plate),
                    ],
                    if (booking.driverName != null) ...[
                      _divider(border),
                      _detailItem(Icons.person_rounded, 'Driver', booking.driverName!),
                    ],
                    if (booking.status == 'confirmed' && booking.driverPhone != null && booking.driverPhone!.isNotEmpty) ...[
                      _divider(border),
                      _detailItem(Icons.phone_rounded, 'Driver Phone', booking.driverPhone!),
                    ],
                    if (booking.otp != null && booking.otp!.isNotEmpty) ...[
                      _divider(border),
                      _detailItem(Icons.lock_rounded, 'OTP', booking.otp!),
                    ],
                    if (booking.distanceText.isNotEmpty) ...[
                      _divider(border),
                      _detailItem(Icons.straighten_rounded, 'Distance',
                          '${booking.distanceText}  ·  ${booking.durationText}'),
                    ],
                  ]),
                ),
                if (booking.pickupAddress != null && booking.pickupAddress!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.amber.withOpacity(0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.hail_rounded, size: 16, color: Colors.amber.shade700),
                          const SizedBox(width: 8),
                          Expanded(child: Text('Door Pickup Request',
                              style: TextStyle(fontFamily: AppFonts.fontFamily,
                                  fontSize: 13, fontWeight: FontWeight.w700,
                                  color: Colors.amber.shade800))),
                          if (booking.pickupOfferStatus != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: booking.pickupOfferStatus == 'accepted'
                                    ? const Color(0xFF34C759).withOpacity(0.12)
                                    : booking.pickupOfferStatus == 'declined'
                                        ? Colors.red.withOpacity(0.12)
                                        : Colors.amber.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                booking.pickupOfferStatus == 'accepted' ? 'Accepted'
                                    : booking.pickupOfferStatus == 'declined' ? 'Declined'
                                    : 'Pending',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 11, fontWeight: FontWeight.w700,
                                  color: booking.pickupOfferStatus == 'accepted'
                                      ? const Color(0xFF34C759)
                                      : booking.pickupOfferStatus == 'declined'
                                          ? Colors.red
                                          : Colors.amber.shade700,
                                ),
                              ),
                            ),
                        ]),
                        const SizedBox(height: 8),
                        Row(children: [
                          Icon(Icons.location_on_rounded, size: 14, color: textMuted),
                          const SizedBox(width: 6),
                          Expanded(child: Text(booking.pickupAddress!,
                              style: TextStyle(fontFamily: AppFonts.fontFamily,
                                  fontSize: 13, color: textMuted, height: 1.4))),
                        ]),
                        if (booking.pickupOfferAmount != null && booking.pickupOfferAmount! > 0) ...[
                          const SizedBox(height: 6),
                          Row(children: [
                            Icon(Icons.currency_rupee_rounded, size: 14, color: textMuted),
                            const SizedBox(width: 6),
                            Text('Offer: ₹${booking.pickupOfferAmount!.toStringAsFixed(0)}',
                                style: TextStyle(fontFamily: AppFonts.fontFamily,
                                    fontSize: 13, fontWeight: FontWeight.w600,
                                    color: Colors.amber.shade700)),
                          ]),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),

                // Actions
                if (booking.isOngoing)
                  SizedBox(width: double.infinity, height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => DostiLiveTrackScreen(
                            rideId: booking.rideId, bookingId: booking.id, customerId: 0,
                            driverName: booking.driverName ?? 'Driver',
                            driverPhone: booking.driverPhone ?? '',
                            driverPhoto: booking.driverPhoto ?? '',
                            vehicleImageUrl: booking.driverVehicleImage ?? '',
                            vehicle: vehicleName, otp: booking.otp ?? '----',
                            pickupLat: booking.boardingLat ?? booking.pickupLat,
                            pickupLng: booking.boardingLng ?? booking.pickupLng,
                            dropLat: booking.alightingLat ?? booking.dropLat,
                            dropLng: booking.alightingLng ?? booking.dropLng,
                            pickupAddress: booking.boardingAddress ?? booking.fromAddress,
                            dropAddress: booking.alightingAddress ?? booking.toAddress,
                          ),
                        ));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kDostiOrange, foregroundColor: Colors.white,
                        elevation: 0, shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                      icon: const Icon(Icons.navigation_rounded, size: 18),
                      label: Text('Track Live',
                          style: TextStyle(fontFamily: AppFonts.fontFamily,
                              fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                  ),
                if (onCancel != null && !booking.isOngoing) ...[
                  SizedBox(width: double.infinity, height: 44,
                    child: OutlinedButton(
                      onPressed: () { Navigator.pop(ctx); onCancel!(); },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFF3B30),
                        side: const BorderSide(color: Color(0xFFFF3B30)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                      child: Text('Cancel Booking',
                          style: TextStyle(fontFamily: AppFonts.fontFamily,
                              fontWeight: FontWeight.w600, fontSize: 14)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRoute(IconData icon, Color color, String label, String address) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 4),
          child: Container(width: 10, height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle))),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontFamily: AppFonts.fontFamily,
            fontSize: 11, color: textMuted, fontWeight: FontWeight.w500)),
        Text(address, style: TextStyle(fontFamily: AppFonts.fontFamily,
            fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary, height: 1.3)),
      ])),
    ]);
  }

  Widget _detailItem(IconData icon, String label, String value) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, size: 16, color: textMuted),
        const SizedBox(width: 10),
        SizedBox(width: 70, child: Text(label,
            style: TextStyle(fontFamily: AppFonts.fontFamily,
                fontSize: 13, color: textMuted))),
        Expanded(child: Text(value,
            style: TextStyle(fontFamily: AppFonts.fontFamily,
                fontSize: 13, fontWeight: FontWeight.w600, color: textPrimary),
            textAlign: TextAlign.right)),
      ]),
    );
  }

  Widget _divider(Color border) => Divider(height: 1, color: border);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFE8E8E8);
    final statusColor = _statusColor(booking.status, isOngoing: booking.isOngoing);

    return GestureDetector(
      onTap: () => _showDetailSheet(context),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
          boxShadow: isDark ? [] : [
            BoxShadow(color: Colors.black.withOpacity(0.04),
                blurRadius: 10, offset: const Offset(0, 2))
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status + date row
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (booking.isOngoing) const _PulsingDot()
                  else Container(width: 6, height: 6,
                      decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                  const SizedBox(width: 4),
                  Text(_statusLabel(booking.status, isOngoing: booking.isOngoing),
                      style: TextStyle(fontFamily: AppFonts.fontFamily,
                          fontSize: 11, fontWeight: FontWeight.w600, color: statusColor)),
                ]),
              ),
              const Spacer(),
              Text(_formatDateTime(booking.departureDateTime),
                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                      fontSize: 12, color: textMuted)),
            ]),
            const SizedBox(height: 14),

            // Route — from / to with timeline
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.trip_origin_rounded, size: 14, color: const Color(0xFF34C759)),
              const SizedBox(width: 10),
              Expanded(child: Text(booking.boardingAddress ?? booking.fromAddress,
                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                      fontSize: 14, fontWeight: FontWeight.w600,
                      color: textPrimary, height: 1.3),
                  maxLines: 2, overflow: TextOverflow.ellipsis)),
            ]),
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Container(width: 1.5, height: 10, color: Colors.grey.shade300),
            ),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.location_on_rounded, size: 14, color: const Color(0xFFFF3B30)),
              const SizedBox(width: 10),
              Expanded(child: Text(booking.alightingAddress ?? booking.toAddress,
                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                      fontSize: 14, fontWeight: FontWeight.w600,
                      color: textPrimary, height: 1.3),
                  maxLines: 2, overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 14),

            // Bottom row — seats + price + arrow
            Row(children: [
              Text('${booking.seats} seat${booking.seats > 1 ? 's' : ''}',
                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                      fontSize: 13, color: textMuted)),
              const SizedBox(width: 12),
              Text('₹${booking.totalPrice.toStringAsFixed(0)}',
                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                      fontSize: 15, fontWeight: FontWeight.w800, color: _kDostiOrange)),
              const Spacer(),
              if (booking.isOngoing)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _kDostiOrange, borderRadius: BorderRadius.circular(8)),
                  child: Text('Track Live',
                      style: TextStyle(fontFamily: AppFonts.fontFamily,
                          fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                )
              else
                Icon(Icons.chevron_right_rounded, size: 20, color: textMuted),
            ]),
            if (booking.status == 'cancelled' &&
                (booking.cancelReason?.isNotEmpty ?? false)) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3B30).withOpacity(0.07),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: const Color(0xFFFF3B30).withOpacity(0.15)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 13, color: Color(0xFFFF3B30)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 11.5,
                            color: textMuted,
                            height: 1.35,
                          ),
                          children: [
                            const TextSpan(
                              text: 'Reason: ',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            TextSpan(text: booking.cancelReason),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Animated pulsing dot for "Live Now" status
// ─────────────────────────────────────────────────────────────
class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.6, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
            color: Color(0xFFF47024), shape: BoxShape.circle),
      ),
    );
  }
}
