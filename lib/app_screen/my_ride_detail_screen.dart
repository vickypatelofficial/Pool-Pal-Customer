// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:poolpal/api_model/my_ride_detail_api_model.dart';
import 'package:poolpal/app_screen/pickup_drop_point.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code/my_ride_detail_api.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'dart:ui' as ui;
import '../common_code/common_flow_screen.dart';
import '../common_code/config.dart';
import 'package:flutter/rendering.dart';
import '../pdf/pdfpreview_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api_code/review_api_controller.dart';
import '../api_code/review_data_api_controller.dart';
import 'package:shimmer/shimmer.dart';

class MyRideDetailScreen extends StatefulWidget {
  final String request_id;
  final String status;
  final String? invoiceUrl;
  const MyRideDetailScreen(
      {super.key, required this.request_id, required this.status, this.invoiceUrl});

  @override
  State<MyRideDetailScreen> createState() => _MyRideDetailScreenState();
}

class _MyRideDetailScreenState extends State<MyRideDetailScreen> {
  static const Color _yellow = Color(0xFFF6C945);
  static const Color _darkCard = Color(0xFF1C1C1E);
  static const Color _darkSurface = Color(0xFF0A0A0A);

  @override
  void initState() {
    getdata();
    super.initState();
  }

  var decodeUid;
  var userid;
  var currencyy;

  MyRideDetailApiController myRideDetailApiController =
      Get.put(MyRideDetailApiController());

  getdata() async {
    // Reset state so a stale cached GetX controller doesn't show error UI
    myRideDetailApiController.myRideDetailApiModel = null;
    myRideDetailApiController.isLoading = true;
    myRideDetailApiController.update();

    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    var currency = preferences.getString("currenci");
    if (uid == null) return;
    decodeUid = jsonDecode(uid);
    currencyy = currency != null ? jsonDecode(currency) : "₹";
    userid = decodeUid['id'];

    print("++ MyRideDetailScreen ++:---  $userid");
    print("++ MyRideDetailScreen ++:---  $currencyy");
    print("++ request_id ++:---  ${widget.request_id}");
    print("++ widget.status ++:---  ${widget.status}");
    myRideDetailApiController
        .mydetailApi(
            uid: userid.toString(),
            request_id: widget.request_id,
            status: widget.status)
        .then(
      (value) {
        if (value == null ||
            value["Result"] != true ||
            myRideDetailApiController.myRideDetailApiModel == null ||
            myRideDetailApiController.myRideDetailApiModel!.reuqestList ==
                null) {
          return;
        }

        final dropList =
            myRideDetailApiController.myRideDetailApiModel!.reuqestList!.drop;
        for (int i = 0; i < (dropList?.length ?? 0); i++) {
          _dropOffPoints.add(PointLatLng(
              double.parse(dropList![i].latitude.toString()),
              double.parse(dropList[i].longitude.toString())));
          print("+++++:---- $_dropOffPoints");
        }

        final pickupMap = value["Reuqest_list"]?["pickup"];
        if (pickupMap == null) return;

        _addMarker(
            LatLng(double.parse(pickupMap["latitude"]),
                double.parse(pickupMap["longitude"])),
            "origin",
            BitmapDescriptor.defaultMarker);

        _addDropMarkers();

        getDirections(
            lat1: PointLatLng(double.parse(pickupMap["latitude"]),
                double.parse(pickupMap["longitude"])),
            dropOffPoints: _dropOffPoints);
      },
    );
    setState(() {});
  }

  List<PointLatLng> _dropOffPoints = [];

  GoogleMapController? mapController;
  Map<MarkerId, Marker> markers = {};
  Map<PolylineId, Polyline> polylines = {};
  List<LatLng> polylineCoordinates = [];
  PolylinePoints polylinePoints = PolylinePoints();
  // pickup + all drop coords, set after API returns, used for bounds
  List<LatLng> _allRoutePoints = [];

  void _onMapCreated(GoogleMapController controller) async {
    mapController = controller;
    // Route may already be loaded before map was ready — zoom now
    if (_allRoutePoints.length >= 2) {
      await Future.delayed(const Duration(milliseconds: 300));
      _zoomToRouteBounds();
    }
  }

  Future<Uint8List> getImages(String path, int width) async {
    ByteData data = await rootBundle.load(path);
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
        targetHeight: width);
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
  }

  _addMarker(LatLng position, String id, BitmapDescriptor descriptor) async {
    final Uint8List markIcon = await getImages("assets/pickup.png", 80);
    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      onTap: () {},
    );
    if (mounted) setState(() => markers[markerId] = marker);
  }

  _addDropMarkers() async {
    for (int a = 0; a < _dropOffPoints.length; a++) {
      final Uint8List markIcon = await getImages("assets/drop.png", 80);
      MarkerId markerId = MarkerId("destination$a");
      LatLng position =
          LatLng(_dropOffPoints[a].latitude, _dropOffPoints[a].longitude);
      Marker marker = Marker(
        markerId: markerId,
        icon: BitmapDescriptor.fromBytes(markIcon),
        position: position,
        onTap: () {},
      );
      if (mounted) setState(() => markers[markerId] = marker);
    }
  }

  addPolyLine(List<LatLng> coords) {
    PolylineId id = const PolylineId("poly");
    Polyline polyline = Polyline(
      polylineId: id,
      color: const Color(0xFF4285F4),
      points: coords,
      width: 5,
    );
    if (mounted) setState(() => polylines[id] = polyline);
  }

  Future getDirections(
      {required PointLatLng lat1,
      required List<PointLatLng> dropOffPoints}) async {
    List<LatLng> coords = [];
    List<PointLatLng> allPoints = [lat1, ...dropOffPoints];

    for (int i = 0; i < allPoints.length - 1; i++) {
      PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(request: PolylineRequest(origin: allPoints[i], destination: allPoints[i + 1], mode: TravelMode.driving), googleApiKey: Config.mapkey);
      if (result.points.isNotEmpty) {
        for (var point in result.points) {
          coords.add(LatLng(point.latitude, point.longitude));
        }
      }
    }

    addPolyLine(coords);

    // Build _allRoutePoints from pickup + drops for bounds calculation
    _allRoutePoints = [
      LatLng(lat1.latitude, lat1.longitude),
      ...dropOffPoints.map((p) => LatLng(p.latitude, p.longitude)),
    ];

    // Wait for map to be ready then zoom
    await Future.delayed(const Duration(milliseconds: 800));
    _zoomToRouteBounds();
  }

  void _zoomToRouteBounds() {
    if (mapController == null || _allRoutePoints.length < 2) return;
    try {
      double minLat = _allRoutePoints.first.latitude;
      double maxLat = _allRoutePoints.first.latitude;
      double minLng = _allRoutePoints.first.longitude;
      double maxLng = _allRoutePoints.first.longitude;
      for (var p in _allRoutePoints) {
        minLat = min(minLat, p.latitude);
        maxLat = max(maxLat, p.latitude);
        minLng = min(minLng, p.longitude);
        maxLng = max(maxLng, p.longitude);
      }
      final bounds = LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      );
      mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 80),
      );
    } catch (e) {
      print("Error zooming to route bounds: $e");
    }
  }

  LatLngBounds calculateBounds(List<LatLng> points) {
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    for (var point in points) {
      minLat = min(minLat, point.latitude);
      maxLat = max(maxLat, point.latitude);
      minLng = min(minLng, point.longitude);
      maxLng = max(maxLng, point.longitude);
    }
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  ColorNotifier notifier = ColorNotifier();

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    final isDark = notifier.isDark;
    final cardColor = isDark ? _darkCard : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textSecondary = isDark ? Colors.white60 : const Color(0xFF757575);

    return GetBuilder<MyRideDetailApiController>(
      builder: (myRideDetailApiController) {
        if (myRideDetailApiController.isLoading) {
          return Scaffold(
            backgroundColor: isDark ? _darkSurface : const Color(0xFFF5F5F5),
            appBar: _buildAppBar(cardColor, textPrimary),
            body: _buildShimmer(isDark, cardColor),
          );
        }

        if (myRideDetailApiController.myRideDetailApiModel == null ||
            myRideDetailApiController.myRideDetailApiModel!.reuqestList ==
                null) {
          return Scaffold(
            backgroundColor: isDark ? _darkSurface : const Color(0xFFFFFFFF),
            appBar: _buildAppBar(cardColor, textPrimary),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text("Details unavailable",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: textPrimary)),
                  const SizedBox(height: 8),
                  Text("We couldn't load the ride details.",
                      style: TextStyle(fontSize: 14, color: textSecondary)),
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 14),
                      decoration: BoxDecoration(
                        color: _yellow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text("Go Back",
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.black)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final rd = myRideDetailApiController.myRideDetailApiModel!.reuqestList!;
        final pickup = rd.pickup;
        final drop = rd.drop;
        final pickupTitle = pickup?.title ?? "";
        final dropTitle =
            (drop != null && drop.isNotEmpty) ? (drop[0].title ?? "") : "";
        final pickupSubtitle = pickup?.subtitle ?? "";
        final dropSubtitle = drop?[0].subtitle ?? "";

        return Scaffold(
          backgroundColor: isDark ? _darkSurface : const Color(0xFFFFFFFF),
          appBar: _buildAppBar(cardColor, textPrimary),
          bottomNavigationBar: widget.status == "cancel"
              ? const SizedBox()
              : SafeArea(
                  top: false,
                  left: false,
                  right: false,
                  child: Container(
                    color: cardColor,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final modelUrl = myRideDetailApiController.myRideDetailApiModel?.reuqestList?.invoiceUrl;
                          final url = (modelUrl != null && modelUrl.isNotEmpty) ? modelUrl : widget.invoiceUrl;
                          if (url != null && url.isNotEmpty) {
                            final uri = Uri.tryParse(url);
                            if (uri != null) {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                              return;
                            }
                          }
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PdfPreviewPage()));
                        },
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text("Download Receipt"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textSecondary,
                          side: BorderSide(
                            color: isDark
                                ? Colors.white.withOpacity(0.12)
                                : Colors.grey.shade300,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Banner ──────────────────────────────────────────────
                _buildBanner(
                    rd.id?.toString() ?? widget.request_id, widget.status),
                const SizedBox(height: 20),

                // ── Route Card ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: RouteCard(
                    pickupTitle: pickupTitle,
                    pickupSubtitle: pickupSubtitle,
                    dropTitle: dropTitle,
                    dropSubtitle: dropSubtitle,
                    isDark: isDark,
                    pickupDistance: rd.totKm?.toStringAsFixed(2) ?? "0",
                    pickupDuration: (rd.totHour?.toStringAsFixed(0) ?? "0") +
                            "hr " +
                            (rd.totMinute?.toStringAsFixed(0) ?? "0") +
                            "min" ??
                        "0",
                  ),
                ),
                // _buildRouteCard(
                //     pickupTitle,
                //     dropTitle,
                //     rd.totKm ?? 0,
                //     rd.totMinute ?? 0,
                //     isDark,
                //     cardColor,
                //     textPrimary,
                //     textSecondary),
                const SizedBox(height: 24),

                // ── Map ─────────────────────────────────────────────────
                if (pickup != null)
                  Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: GoogleMap(
                      initialCameraPosition: CameraPosition(
                          target: LatLng(
                              double.parse(pickup.latitude?.toString() ?? "0"),
                              double.parse(
                                  pickup.longitude?.toString() ?? "0")),
                          zoom: 14),
                      myLocationEnabled: false,
                      compassEnabled: false,
                      zoomControlsEnabled: false,
                      scrollGesturesEnabled: true,
                      zoomGesturesEnabled: true,
                      onMapCreated: _onMapCreated,
                      markers: Set<Marker>.of(markers.values),
                      polylines: Set<Polyline>.of(polylines.values),
                    ),
                  ),
                const SizedBox(height: 24),

                // ── Driver Details ───────────────────────────────────────
                _sectionLabel("Driver Details", textPrimary),
                const SizedBox(height: 12),
                _buildDriverCard(
                    rd, isDark, cardColor, textPrimary, textSecondary),
                const SizedBox(height: 24),

                // ── Trip Summary ─────────────────────────────────────────
                _sectionLabel("Trip Summary", textPrimary),
                const SizedBox(height: 12),
                _buildSummaryCard(
                    rd, isDark, cardColor, textPrimary, textSecondary),
                const SizedBox(height: 24),

                // ── Payment Details ──────────────────────────────────────
                _sectionLabel("Payment Details", textPrimary),
                const SizedBox(height: 12),
                _buildPaymentCard(
                    rd, isDark, cardColor, textPrimary, textSecondary),
                const SizedBox(height: 24),

                // ── Rate Your Trip ───────────────────────────────────────
                if (rd.reviewCheck == 0) ...[
                  _sectionLabel("Rate Your Trip", textPrimary),
                  const SizedBox(height: 12),
                  _buildRateCard(isDark, cardColor, textPrimary, textSecondary),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Shimmer Skeleton ──────────────────────────────────────────────────────
  Widget _buildShimmer(bool isDark, Color cardColor) {
    final base = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE0E0E0);
    final highlight =
        isDark ? const Color(0xFF3A3A3C) : const Color(0xFFF5F5F5);

    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: highlight,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner skeleton
            _sBox(height: 110, radius: 20),
            const SizedBox(height: 20),

            // Route card skeleton
            _sCard(
              cardColor: cardColor,
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    _sBox(width: 36, height: 36, radius: 10),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sBox(width: 60, height: 11, radius: 6),
                          const SizedBox(height: 6),
                          _sBox(height: 14, radius: 7),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 17),
                    child: _sBox(width: 2, height: 24, radius: 2),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    _sBox(width: 36, height: 36, radius: 10),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sBox(width: 60, height: 11, radius: 6),
                          const SizedBox(height: 6),
                          _sBox(height: 14, radius: 7),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _sBox(width: 160, height: 34, radius: 10),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Map skeleton
            _sBox(height: 200, radius: 16),
            const SizedBox(height: 24),

            // Section label + driver card
            _sLabelRow(),
            const SizedBox(height: 12),
            _sCard(
              cardColor: cardColor,
              isDark: isDark,
              child: Row(children: [
                _sBox(width: 56, height: 56, radius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sBox(width: 140, height: 15, radius: 8),
                      const SizedBox(height: 8),
                      _sBox(width: 90, height: 12, radius: 6),
                      const SizedBox(height: 6),
                      _sBox(width: 70, height: 12, radius: 6),
                    ],
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 24),

            // Section label + trip summary card
            _sLabelRow(),
            const SizedBox(height: 12),
            _sCard(
              cardColor: cardColor,
              isDark: isDark,
              child: Column(
                children: List.generate(
                    5,
                    (i) => Padding(
                          padding: EdgeInsets.only(bottom: i < 4 ? 16 : 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(children: [
                                _sBox(width: 28, height: 28, radius: 8),
                                const SizedBox(width: 10),
                                _sBox(width: 80, height: 13, radius: 7),
                              ]),
                              _sBox(width: 100, height: 13, radius: 7),
                            ],
                          ),
                        )),
              ),
            ),
            const SizedBox(height: 24),

            // Section label + payment card
            _sLabelRow(),
            const SizedBox(height: 12),
            _sCard(
              cardColor: cardColor,
              isDark: isDark,
              child: Column(
                children: [
                  ...List.generate(
                      3,
                      (i) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _sBox(width: 100, height: 13, radius: 7),
                                _sBox(width: 70, height: 13, radius: 7),
                              ],
                            ),
                          )),
                  _sBox(height: 1, radius: 0),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        _sBox(width: 28, height: 28, radius: 8),
                        const SizedBox(width: 10),
                        _sBox(width: 60, height: 16, radius: 8),
                      ]),
                      _sBox(width: 90, height: 32, radius: 10),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    _sBox(width: 16, height: 16, radius: 8),
                    const SizedBox(width: 6),
                    _sBox(width: 120, height: 12, radius: 6),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Rate section skeleton
            _sLabelRow(),
            const SizedBox(height: 12),
            _sCard(
              cardColor: cardColor,
              isDark: isDark,
              child: Column(
                children: [
                  _sBox(width: 160, height: 14, radius: 8),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                        5,
                        (i) => Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: _sBox(width: 36, height: 36, radius: 4),
                            )),
                  ),
                  const SizedBox(height: 10),
                  _sBox(width: 100, height: 11, radius: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shimmer helper — solid white box (shimmer colours it)
  Widget _sBox({double? width, required double height, double radius = 8}) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  // Shimmer helper — card wrapper matching real cards
  Widget _sCard(
      {required bool isDark, required Color cardColor, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
        ),
      ),
      child: child,
    );
  }

  // Shimmer helper — section label row (vertical bar + text block)
  Widget _sLabelRow() {
    return Row(children: [
      Container(
        width: 3,
        height: 18,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 10),
      Container(
        width: 130,
        height: 17,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ]);
  }

  // ─── AppBar ────────────────────────────────────────────────────────────────
  AppBar _buildAppBar(Color cardColor, Color textPrimary) {
    return AppBar(
      elevation: 0,
      backgroundColor: cardColor,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      centerTitle: true,
      leading: Container(
        margin: const EdgeInsets.only(left: 12),
        child: Center(
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _yellow.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon:
                  Icon(Icons.arrow_back_ios_new, color: textPrimary, size: 18),
              onPressed: () => Get.back(),
            ),
          ),
        ),
      ),
      title: Text(
        "Ride Details",
        style: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
    );
  }

  // ─── Banner ────────────────────────────────────────────────────────────────
  Widget _buildBanner(String rideId, String status) {
    final isCancelled = status == "cancel";
    final label = isCancelled ? "Ride Cancelled" : "Ride Completed";
    final bannerColor = isCancelled ? Colors.red.shade400 : _yellow;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bannerColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isCancelled ? Icons.cancel : Icons.check_circle,
              size: 16,
              color: Colors.black87,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "#$rideId",
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Route Card ────────────────────────────────────────────────────────────
  Widget _buildRouteCard(String pickup, String drop, num km, num durationMin,
      bool isDark, Color cardColor, Color textPrimary, Color textSecondary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _routeRow(Icons.trip_origin, "Pickup", pickup, isDark, textPrimary,
              textSecondary),
          Padding(
            padding: const EdgeInsets.only(left: 17, top: 8, bottom: 8),
            child: Container(
              width: 2,
              height: 24,
              color: _yellow.withOpacity(0.4),
            ),
          ),
          _routeRow(Icons.location_on, "Drop-off", drop, isDark, textPrimary,
              textSecondary),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _yellow.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.navigation, size: 15, color: _yellow),
                const SizedBox(width: 6),
                Text(
                  "${km.toStringAsFixed(1)} km",
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textPrimary),
                ),
                const SizedBox(width: 14),
                const Icon(Icons.access_time, size: 15, color: _yellow),
                const SizedBox(width: 6),
                Text(
                  "$durationMin min",
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _routeRow(IconData icon, String label, String value, bool isDark,
      Color textPrimary, Color textSecondary) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _yellow.withOpacity(0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _yellow, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary)),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Section Label ─────────────────────────────────────────────────────────
  Widget _sectionLabel(String text, Color textPrimary) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: _yellow,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          text,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: textPrimary,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  // ─── Driver Card ───────────────────────────────────────────────────────────
  Widget _buildDriverCard(dynamic rd, bool isDark, Color cardColor,
      Color textPrimary, Color textSecondary) {
    final firstName = (rd.firstName as String?) ?? "";
    final lastName = (rd.lastName as String?) ?? "";
    final driverName = "$firstName $lastName".trim().isEmpty
        ? "Driver"
        : "$firstName $lastName".trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: _yellow,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: Image.network(
                "${rd.profileImage}",
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    driverName.isNotEmpty ? driverName[0].toUpperCase() : "D",
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(driverName,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textPrimary)),
                const SizedBox(height: 4),
                Text(rd.vehicleName ?? "",
                    style: TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                        fontWeight: FontWeight.w600)),
                if (rd.vehicleNumber != null)
                  Text(rd.vehicleNumber,
                      style: TextStyle(
                          fontSize: 12,
                          color: _yellow,
                          fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Trip Summary Card ─────────────────────────────────────────────────────
  Widget _buildSummaryCard(dynamic rd, bool isDark, Color cardColor,
      Color textPrimary, Color textSecondary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          _detailRow(
              Icons.tag, "Ride ID", "#${rd.id}", textPrimary, textSecondary),
          const SizedBox(height: 12),
          _detailRow(Icons.calendar_today, "Date", "${rd.startTime}",
              textPrimary, textSecondary),
          const SizedBox(height: 12),
          _detailRow(Icons.timer, "Duration", () {
            final h = rd.totHour?.toInt() ?? 0;
            final m = rd.totMinute?.toInt() ?? 0;
            if (h > 0) return "$h hr $m min";
            return "$m min";
          }(), textPrimary, textSecondary),
          const SizedBox(height: 12),
          _detailRow(Icons.straighten, "Distance", "${rd.totKm} km",
              textPrimary, textSecondary),
          const SizedBox(height: 12),
          _detailRow(Icons.directions_car, "Vehicle", "${rd.vehicleName}",
              textPrimary, textSecondary,
              valueColor: _yellow),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value,
      Color textPrimary, Color textSecondary,
      {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _yellow.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 14, color: _yellow),
            ),
            const SizedBox(width: 10),
            Text(label,
                style: TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                    fontWeight: FontWeight.w600)),
          ],
        ),
        Text(value,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: valueColor ?? textPrimary)),
      ],
    );
  }

  // ─── Payment Card ──────────────────────────────────────────────────────────
  Widget _buildPaymentCard(ReuqestList rd, bool isDark, Color cardColor,
      Color textPrimary, Color textSecondary) {
    final currency = currencyy?.toString() ?? "₹";
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          _payRow(
              "Base Fare",
              "$currency${rd.priceBreakdown?.basePrice ?? '0'}",
              textPrimary,
              textSecondary),
          const SizedBox(height: 12),
          if ((num.tryParse(rd.addiTimePrice?.toString() ?? '0') ?? 0) !=
              0) ...[
            _payRow("Waiting Charges", "$currency${rd.addiTimePrice}",
                textPrimary, textSecondary),
            const SizedBox(height: 12),
          ],
          if ((num.tryParse(rd.platformFee?.toString() ?? '0') ?? 0) != 0) ...[
            _payRow("Platform Fee", "$currency${rd.platformFee}", textPrimary,
                textSecondary,
                valueColor: Colors.red.shade400),
            const SizedBox(height: 12),
          ],
          if (rd.rideGst != null && rd.rideGst != 0) ...[
            const SizedBox(height: 12),
            _payRow(
              rd.rideGstPercentage != null && rd.rideGstPercentage != 0
                  ? "Ride GST (${(rd.rideGstPercentage as num).toStringAsFixed(0)}%)"
                  : "Ride GST",
              "$currency${(rd.rideGst as num).toStringAsFixed(2)}",
              textPrimary,
              textSecondary,
            ),
            if (rd.rideCgst != null && rd.rideCgst != 0) ...[
              const SizedBox(height: 6),
              _payRow(
                rd.rideGstPercentage != null && rd.rideGstPercentage != 0
                    ? "  CGST (${((rd.rideGstPercentage as num) / 2).toStringAsFixed(1)}%)"
                    : "  CGST",
                "$currency${(rd.rideCgst as num).toStringAsFixed(2)}",
                textSecondary,
                textSecondary,
                isSubRow: true,
              ),
            ],
            if (rd.rideSgst != null && rd.rideSgst != 0) ...[
              const SizedBox(height: 4),
              _payRow(
                rd.rideGstPercentage != null && rd.rideGstPercentage != 0
                    ? "  SGST (${((rd.rideGstPercentage as num) / 2).toStringAsFixed(1)}%)"
                    : "  SGST",
                "$currency${(rd.rideSgst as num).toStringAsFixed(2)}",
                textSecondary,
                textSecondary,
                isSubRow: true,
              ),
            ],
          ],
          if (rd.userPlatformGst != null && rd.userPlatformGst != 0) ...[
            const SizedBox(height: 12),
            _payRow(
              rd.userPlatformGstPercentage != null &&
                      rd.userPlatformGstPercentage != 0
                  ? "Platform GST (${(rd.userPlatformGstPercentage as num).toStringAsFixed(0)}%)"
                  : "Platform GST",
              "$currency${(rd.userPlatformGst as num).toStringAsFixed(2)}",
              textPrimary,
              textSecondary,
            ),
            if (rd.userPlatformCgst != null && rd.userPlatformCgst != 0) ...[
              const SizedBox(height: 6),
              _payRow(
                rd.userPlatformGstPercentage != null && rd.userPlatformGstPercentage != 0
                    ? "  CGST (${((rd.userPlatformGstPercentage as num) / 2).toStringAsFixed(1)}%)"
                    : "  CGST",
                "$currency${(rd.userPlatformCgst as num).toStringAsFixed(2)}",
                textSecondary,
                textSecondary,
                isSubRow: true,
              ),
            ],
            if (rd.userPlatformSgst != null && rd.userPlatformSgst != 0) ...[
              const SizedBox(height: 4),
              _payRow(
                rd.userPlatformGstPercentage != null && rd.userPlatformGstPercentage != 0
                    ? "  SGST (${((rd.userPlatformGstPercentage as num) / 2).toStringAsFixed(1)}%)"
                    : "  SGST",
                "$currency${(rd.userPlatformSgst as num).toStringAsFixed(2)}",
                textSecondary,
                textSecondary,
                isSubRow: true,
              ),
            ],
          ],
          if (rd.tipPrice != null && rd.tipPrice != 0) ...[
            const SizedBox(height: 12),
            _payRow(
                "Tip", "$currency${rd.tipPrice}", textPrimary, textSecondary,
                valueColor: Colors.green.shade400),
          ],
          const SizedBox(height: 16),
          Divider(
              height: 1, color: isDark ? Colors.white12 : Colors.grey.shade200),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _yellow.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.account_balance_wallet,
                        size: 14, color: _yellow),
                  ),
                  const SizedBox(width: 10),
                  Text("Total",
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: textPrimary)),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _yellow.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  // Use finalPrice so the Total equals the sum of the
                  // breakdown rows above (base + waiting + platform fee +
                  // GST + tip - coupon). paidAmount can lag behind when
                  // waiting/tip were added after the ride was first stored.
                  "$currency${rd.finalPrice ?? rd.paidAmount ?? 0}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: _yellow,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.check_circle, size: 16, color: Colors.green),
              const SizedBox(width: 6),
              Text(
                "Paid with ${rd.pName}",
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _payRow(
      String label, String value, Color textPrimary, Color textSecondary,
      {Color? valueColor, bool isSubRow = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: isSubRow ? 12 : 14,
                color: textSecondary,
                fontWeight: isSubRow ? FontWeight.w400 : FontWeight.w600)),
        Text(value,
            style: TextStyle(
                fontSize: isSubRow ? 12 : 14,
                fontWeight: isSubRow ? FontWeight.w400 : FontWeight.w700,
                color: valueColor ?? (isSubRow ? textSecondary : textPrimary))),
      ],
    );
  }

  // ─── Rate Card ─────────────────────────────────────────────────────────────
  int _selectedRating = 0;

  Widget _buildRateCard(
      bool isDark, Color cardColor, Color textPrimary, Color textSecondary) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          Text("How was your trip?",
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: textPrimary)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedRating = index + 1);
                  rateBottomSheet();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    index < _selectedRating ? Icons.star : Icons.star_border,
                    size: 36,
                    color: _yellow,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Text("Tap a star to rate",
              style: TextStyle(fontSize: 12, color: textSecondary)),
        ],
      ),
    );
  }

  void rateBottomSheet() {
    final rd = myRideDetailApiController.myRideDetailApiModel?.reuqestList;
    final driverId = rd?.dId ?? '';
    final driverName = '${rd?.firstName ?? ''} ${rd?.lastName ?? ''}'.trim();
    final driverImage = rd?.profileImage ?? '';
    final requestId = widget.request_id;

    final DriverReviewDetailApiController reviewCtrl =
        Get.put(DriverReviewDetailApiController());
    final ReviewDataApiController reviewDataCtrl =
        Get.put(ReviewDataApiController());
    final TextEditingController textCtrl = TextEditingController();

    // Fetch tags
    reviewDataCtrl.isLoading = true;
    reviewDataCtrl.update();
    reviewDataCtrl.reviewdataApi();

    List reviewids = [];
    bool isSubmitting = false;

    final isDark = notifier.isDark;
    final sheetBg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textSecondary = isDark ? Colors.white60 : const Color(0xFF757575);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => GetBuilder<ReviewDataApiController>(
          builder: (rdCtrl) {
            if (rdCtrl.isLoading) {
              return Container(
                height: 200,
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: const Center(child: CircularProgressIndicator()),
              );
            }
            final reviewList = rdCtrl.reviewDataApiModel?.reviewList ?? [];
            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Handle + header
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: Column(
                      children: [
                        Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: textPrimary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(ctx),
                              child: Icon(Icons.close,
                                  size: 22, color: textPrimary),
                            ),
                            Expanded(
                              child: Text(
                                'Rate Your Trip',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                    letterSpacing: -0.4),
                              ),
                            ),
                            const SizedBox(width: 22),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Scrollable body
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          // Driver photo
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: _yellow, width: 3),
                            ),
                            child: ClipOval(
                              child: driverImage.isNotEmpty
                                  ? Image.network(driverImage,
                                      height: 72,
                                      width: 72,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          _avatarFallback())
                                  : _avatarFallback(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (driverName.isNotEmpty)
                            Text(driverName,
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary)),
                          const SizedBox(height: 4),
                          Text('How was your experience?',
                              style: TextStyle(
                                  fontSize: 13, color: textSecondary)),
                          const SizedBox(height: 20),
                          // Stars
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (index) {
                              return GestureDetector(
                                onTap: () =>
                                    setSheet(() => _selectedRating = index + 1),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  child: Icon(
                                    index < _selectedRating
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    size: 44,
                                    color: _yellow,
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 24),
                          // Tags
                          if (reviewList.isNotEmpty) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text('What went well?',
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary)),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: reviewList.map((r) {
                                final selected = reviewids.contains(r.id);
                                return GestureDetector(
                                  onTap: () => setSheet(() => selected
                                      ? reviewids.remove(r.id)
                                      : reviewids.add(r.id)),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? _yellow.withOpacity(0.15)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: selected
                                            ? _yellow
                                            : (isDark
                                                ? Colors.white24
                                                : Colors.grey.shade300),
                                        width: selected ? 1.5 : 1,
                                      ),
                                    ),
                                    child: Text(
                                      r.title ?? '',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: selected
                                            ? (isDark
                                                ? _yellow
                                                : const Color(0xFF92700A))
                                            : textPrimary,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 20),
                          ],
                          // Text input
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white24
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: TextField(
                              controller: textCtrl,
                              maxLines: 4,
                              style:
                                  TextStyle(fontSize: 14, color: textPrimary),
                              decoration: InputDecoration(
                                hintText: 'Write a compliment or suggestion...',
                                hintStyle: TextStyle(
                                    color: textSecondary, fontSize: 14),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.all(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
                  // Bottom buttons
                  Container(
                    padding: EdgeInsets.fromLTRB(20, 12, 20,
                        MediaQuery.of(context).viewInsets.bottom + 24),
                    decoration: BoxDecoration(
                      color: sheetBg,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 8,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Submit
                        GestureDetector(
                          onTap: isSubmitting
                              ? null
                              : () async {
                                  if (_selectedRating == 0) return;
                                  setSheet(() => isSubmitting = true);
                                  // Close sheet first to clear the modal from
                                  // the navigator before Get.offAll runs
                                  Navigator.pop(ctx);
                                  await reviewCtrl.reviewapi(
                                    uid: userid?.toString() ?? '',
                                    d_id: driverId,
                                    review: textCtrl.text,
                                    def_review: reviewids,
                                    tot_star: '$_selectedRating',
                                    request_id: requestId,
                                    context: ctx,
                                  );
                                  if (mounted) setState(() {});
                                },
                          child: Container(
                            width: double.infinity,
                            height: 52,
                            decoration: BoxDecoration(
                              color: _selectedRating == 0
                                  ? _yellow.withOpacity(0.4)
                                  : _yellow,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.black),
                                    )
                                  : const Text(
                                      'Submit Review',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.black87,
                                          letterSpacing: -0.3),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Skip
                        GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            width: double.infinity,
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.12)
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Center(
                              child: Text('Skip',
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: textSecondary)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _avatarFallback() => Container(
        height: 72,
        width: 72,
        decoration:
            BoxDecoration(color: Colors.grey[200], shape: BoxShape.circle),
        child: Icon(Icons.person, size: 40, color: Colors.grey[400]),
      );
}
