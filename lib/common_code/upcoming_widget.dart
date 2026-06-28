import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:poolpal/app_screen/driver_detail_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_code/upcoming_request_controller.dart';
import 'package:poolpal/api_model/all_request_api_model.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/app_screen/ride_complete_payment_screen.dart';
import 'package:poolpal/app_screen/ride_completed_details_screen.dart';
import 'package:poolpal/api_code/vihical_driver_detail_api_controller.dart';
import 'package:poolpal/app_screen/counter_bottom_sheet.dart'
    show getSearchElapsedSeconds, clearSearchStart, searchTotalSeconds;
import 'package:poolpal/common_code/common_flow_screen.dart';
import 'package:poolpal/timer_screen.dart';

class UpcomingWidget extends StatefulWidget {
  final String uid;

  const UpcomingWidget({super.key, required this.uid});

  @override
  State<UpcomingWidget> createState() => UpcomingWidgetState();
}

class UpcomingWidgetState extends State<UpcomingWidget>
    with SingleTickerProviderStateMixin {
  final UpcomingRequestController controller = Get.find();
  final GlobalDriverAcceptClass globalDriverAcceptClass = Get.find();

  bool isCardLoading = false;
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  final PageController _pageController = PageController(viewportFraction: 0.95);
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    // Data is fetched by MapScreen._initializeUserData — do not duplicate here.
    // Ticker fires every frame; we rebuild once per second for the time chip
    _ticker = createTicker((elapsed) {
      final seconds = elapsed.inSeconds;
      if (seconds != _lastTick.inSeconds) {
        _lastTick = elapsed;
        if (mounted) setState(() {});
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Obx(() {
          if (controller.isLoading.value) {
            return _loadingCard();
          }

          final data = controller.allRequestDataModelupcoming.value;

          if (data == null ||
              data.reuqestList == null ||
              data.reuqestList!.isEmpty) {
            return _loadingCard();
          }

          // Active rides: exclude only completed/hidden statuses — show cancelled (4)
          const inactiveStatuses = {"8", "9", "10"};
          final activeRides = data.reuqestList!.where((ride) {
            return !inactiveStatuses.contains(ride.status?.toString() ?? "");
          }).toList();

          if (activeRides.isEmpty) {
            return _loadingCard(); // Return empty widget if no active rides
          }

          if (activeRides.length == 1) {
            final req = activeRides.first;
            return InkWell(
              onTap: () => handleTap(context, req, data),
              child: _buildCard(req, data),
            );
          }

          // Multiple rides — show as a horizontal page-snapping carousel with dots
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 78,
                child: PageView.builder(
                  itemCount: activeRides.length,
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (context, index) {
                    final req = activeRides[index];
                    return Padding(
                      padding: EdgeInsets.only(
                        right: index < activeRides.length - 1 ? 8 : 0,
                      ),
                      child: InkWell(
                        onTap: () => handleTap(context, req, data),
                        child: _buildCard(req, data),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(activeRides.length, (i) {
                  final isActive = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isActive ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xffEDCE0F)
                          : const Color(0xffEDCE0F).withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ],
          );
        }),
        if (isCardLoading)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Opening...'.tr,
                          style: const TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
      ],
    );
  }

  // -------------------------------------------------------------------
  //                    TAP HANDLING
  // -------------------------------------------------------------------
  /// Public entry point so external widgets (e.g. ActiveRideSheet) can drive
  /// the same status → screen routing without duplicating logic.
  void handleTap(
      BuildContext context, ReuqestList req, AllRequestDataModel data) async {
    setState(() => isCardLoading = true);

    // Capture context before the async gap so it's not used after await
    final scaffoldCtx = context;

    await Future.delayed(const Duration(milliseconds: 300)); // smooth feel
    _fillCommonVariables(req);

    if (!context.mounted) {
      if (mounted) setState(() => isCardLoading = false);
      return;
    }

    switch (req.status.toString()) {
      case "0":
        // Still searching — but first check if the timer already expired in bg
        latitudepick = double.tryParse(req.pickup?.latitude ?? '') ?? 0;
        longitudepick = double.tryParse(req.pickup?.longitude ?? '') ?? 0;
        latitudedrop = double.tryParse(req.drop?.latitude ?? '') ?? 0;
        longitudedrop = double.tryParse(req.drop?.longitude ?? '') ?? 0;
        {
          final elapsed =
              await getSearchElapsedSeconds(requestId: req.id.toString());
          if (!context.mounted) {
            if (mounted) setState(() => isCardLoading = false);
            return;
          }
          if (elapsed != null && elapsed >= searchTotalSeconds) {
            // Search time fully elapsed — clear stale state and show retry popup
            clearSearchStart();
            if (mounted) setState(() => isCardLoading = false);
            showNoRidesAvailableBottomSheet(scaffoldCtx);
            return;
          }
          // Time still remaining — reopen the searching sheet
          commonbottomsheetrequestsend(context: scaffoldCtx, uid: widget.uid);
        }
        if (mounted) setState(() => isCardLoading = false);
        return;

      case "1":
      case "2":
        _openDriverAccept(scaffoldCtx, req, data);
        break;

      case "3":
        otpstatus = true;
        _openDriverAccept(scaffoldCtx, req, data);
        break;

      case "4":
        // Cancelled ride — force-refresh so the card disappears
        if (mounted) setState(() => isCardLoading = false);
        controller.forceRefresh(uid: widget.uid);
        return;

      case "5":
      case "6":
        _openStartRide(scaffoldCtx, req);
        break;

      case "7":
        _openPayment(scaffoldCtx, req, data);
        break;

      default:
    }

    // remove loading once screen opens
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => isCardLoading = false);
    });
  }

  // -------------------------------------------------------------------
  //                  COMMON VARIABLES
  // -------------------------------------------------------------------
  void _fillCommonVariables(ReuqestList req) {
    driver_id = req.dId.toString();
    vihicalname = req.vehicleName ?? "";
    vihicalimage = req.vehicleImage ?? "";

    picktitle = req.pickup?.title ?? "";
    picksubtitle = req.pickup?.subtitle ?? "";
    droptitle = req.drop?.title ?? "";
    dropsubtitle = req.drop?.subtitle ?? "";

    vihicalrice = double.tryParse(req.price.toString()) ?? 0;

    tot_hour = req.runTime?.hour.toString() ?? "0";
    tot_time = req.runTime?.minute.toString() ?? "0";
    tot_secound = req.runTime?.second.toString() ?? "0";

    request_id = req.id.toString();

    droptitlelist
      ..clear()
      ..addAll(
        (req.dropList ?? []).map(
          (e) => {"title": e["title"], "subt": e["subtitle"]},
        ),
      );
  }

  // -------------------------------------------------------------------
  //               STATUS NAVIGATION FUNCTIONS
  // -------------------------------------------------------------------

  void _openDriverAccept(
      BuildContext context, ReuqestList req, AllRequestDataModel data) {
    extratime = data.driverWaitTime.toString();
    // The upcoming card is only visible when BottomNavBarScreen is on screen,
    // so DriverDetailScreen cannot already be open. Reset the guard so a
    // previously stuck-true value doesn't silently block this tap.
    isDriverDetailScreenOpen = false;

    globalDriverAcceptClass.driverdetailfunction(
      lat: double.parse(req.pickup!.latitude!),
      long: double.parse(req.pickup!.longitude!),
      d_id: req.dId.toString(),
      request_id: req.id.toString(),
      context: context,
      skipGetBack: true,
      noRetry: true, // user explicitly tapped — no race condition, fail fast
    );
  }

  void _openStartRide(BuildContext context, ReuqestList req) async {
    timervarable = (req.status.toString() == "5");

    livelat = double.parse(req.latitude.toString());
    livelong = double.parse(req.longitude.toString());
    imagenetwork = "${req.mapImg}";

    droppointstartscreen.add(
      PointLatLng(
        double.parse(req.drop!.latitude!),
        double.parse(req.drop!.longitude!),
      ),
    );

    drivername = "${req.firstName} ${req.lastName}";
    drivervihicalnumber = req.vehicleNumber ?? "";
    driverimage = "${req.profileImage}";
    driverrating = req.avgStar.toString();
    driverlanguage = req.language.toString();

    final driverDetailController = Get.put(VihicalDriverDetailApiController());
    await driverDetailController.vihicaldriverdetailapi(
      uid: widget.uid,
      d_id: driver_id,
      request_id: request_id,
    );
    drivercountrycode = driverDetailController
            .vihicalDriverDetailModel?.acceptedDDetail?.primaryCcode ??
        "";

    if (!context.mounted) return;
    // Use root navigator to avoid GoogleMap platform view ID conflict
    // (pushing on top of a screen that already has a GoogleMap causes
    //  PlatformException: recreating_view on iOS)
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => DriverDetailScreen(
          lat: double.parse(req.pickup!.latitude!),
          long: double.parse(req.pickup!.longitude!),
        ),
      ),
    );
  }

  void _openPayment(
      BuildContext context, ReuqestList req, AllRequestDataModel data) {
    total = double.parse(req.price.toString());
    finaltotal = double.parse(req.finalPrice.toString());
    coupontotal = double.parse(req.couponAmount.toString());
    additionaltotal = double.parse(req.addiTimePrice.toString());
    additionaltime = double.parse(req.addiTime.toString());
    platformfee = double.parse(req.platformFee.toString());
    whthercharge = double.parse(req.weatherPrice.toString());

    driverimage = "${req.profileImage}";

    final paymentLower = paymentname.trim().toLowerCase();
    final isWallet = (req.walletPrice ?? 0) > 0 || paymentLower.contains('wallet');
    final isCashOrWallet = paymentLower == 'cash' ||
        paymentLower.isEmpty ||
        isWallet;

    if (isCashOrWallet) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => RideCompletedDetailsScreen(
            requestId: req.id.toString(),
            bookingType: data.bookingType ?? "taxi",
          ),
        ),
      );
    } else {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => RideCompletePaymentScreen(
            requestId: req.id.toString(),
            bookingType: data.bookingType ?? "taxi",
          ),
        ),
      );
    }
  }

  // -------------------------------------------------------------------
  //                       CARD UI
  // -------------------------------------------------------------------
  String _statusLabel(String status) {
    switch (status) {
      case "0":
        return "Searching for driver...".tr;
      case "1":
        return "Driver on the way".tr;
      case "2":
        return "Captain arrived".tr;
      case "3":
      case "5":
        return "Ride in progress".tr;
      case "4":
        return "Ride Cancelled".tr;
      case "6":
        return "Heading to drop".tr;
      case "7":
        return "Payment pending".tr;
      default:
        return "Active ride".tr;
    }
  }

  // Returns (label, isExtra) for the time chip, or null if nothing to show
  ({String label, bool isExtra})? _timeChip(
      String status, ReuqestList req, AllRequestDataModel data) {
    switch (status) {
      case "1":
        final min = req.driverEtaMinutes?.toInt() ?? req.totMinute?.toInt() ?? 0;
        if (min <= 0) return null;
        return (label: "$min min away", isExtra: false);
      case "2":
      case "4":
        if (arrivedAtUtc != null) {
          final elapsed =
              DateTime.now().toUtc().difference(arrivedAtUtc!).inSeconds;
          final remaining = freeWaitSeconds - elapsed;
          if (remaining > 0) {
            final m = remaining ~/ 60;
            final s = remaining % 60;
            final label = m > 0 ? "${m}m ${s}s" : "${s}s";
            return (label: label, isExtra: false);
          } else {
            final over = -remaining;
            final m = over ~/ 60;
            final s = over % 60;
            final label = m > 0 ? "+${m}m ${s}s" : "+${s}s";
            return (label: label, isExtra: true);
          }
        }
        final wait = data.driverWaitTime ?? 0;
        if (wait <= 0) return null;
        return (label: "$wait min", isExtra: false);
      case "3":
      case "5":
      case "6":
        final h = req.runTime?.hour?.toInt() ?? 0;
        final m = req.runTime?.minute?.toInt() ?? 0;
        if (h == 0 && m == 0) return null;
        final label = h > 0 ? "${h}h ${m}m" : "${m}m";
        return (label: label, isExtra: false);
      default:
        return null;
    }
  }

  String _titleCase(String s) {
    final t = s.trim();
    if (t.isEmpty) return t;
    return t
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty
            ? w
            : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  Color _statusColor(String status) {
    switch (status) {
      case "0":
        return const Color(0xffF59E0B); // amber - searching
      case "1":
        return const Color(0xffEDCE0F); // yellow - on the way
      case "2":
        return const Color(0xff10B981); // green - arrived
      case "3":
      case "5":
      case "6":
        return const Color(0xff10B981); // green - in progress
      case "4":
        return const Color(0xffEF4444); // red - cancelled
      case "7":
        return const Color(0xffF97316); // orange - payment pending
      default:
        return const Color(0xffEDCE0F);
    }
  }

  Widget _buildCard(ReuqestList req, AllRequestDataModel data) {
    final status = req.status?.toString() ?? "1";
    final isCancelled = status == "4";
    const taxiYellow = Color(0xffEDCE0F);
    final accent = _statusColor(status);
    final chip = _timeChip(status, req, data);
    final fullName = _titleCase(
        "${req.firstName ?? ''} ${req.lastName ?? ''}".trim());
    final vehicleNo = (req.vehicleNumber ?? '').trim();
    final profileImg = (req.profileImage ?? '').trim();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xffE5E7EB),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Row(
          mainAxisSize: MainAxisSize.max,
          children: [
            // Left status accent strip
            Container(width: 4, height: 64, color: accent),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Driver avatar
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xffF3F4F6),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: accent.withValues(alpha: 0.35), width: 1.5),
                    ),
                    child: ClipOval(
                      child: profileImg.isNotEmpty
                          ? Image.network(
                              profileImg,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.person_rounded,
                                size: 26,
                                color: Colors.grey[500],
                              ),
                            )
                          : Icon(
                              Icons.person_rounded,
                              size: 26,
                              color: Colors.grey[500],
                            ),
                    ),
                  ),
                  // Pulse / online dot
                  if (!isCancelled)
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Status + name + meta
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _statusLabel(status).toUpperCase(),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: accent,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    fullName.isEmpty ? 'Your Captain' : fullName,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: const TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xff111827),
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (vehicleNo.isNotEmpty || chip != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (vehicleNo.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xffF3F4F6),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: const Color(0xffE5E7EB), width: 1),
                            ),
                            child: Text(
                              vehicleNo.toUpperCase(),
                              style: const TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xff374151),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        if (vehicleNo.isNotEmpty && chip != null)
                          const SizedBox(width: 6),
                        if (chip != null)
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  chip.isExtra
                                      ? Icons.timer_off_rounded
                                      : Icons.access_time_rounded,
                                  size: 11,
                                  color: chip.isExtra
                                      ? const Color(0xffEF4444)
                                      : const Color(0xff6B7280),
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    chip.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: chip.isExtra
                                          ? const Color(0xffEF4444)
                                          : const Color(0xff6B7280),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
                ),
              ),
            ),
            // Track button
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isCancelled ? const Color(0xffEF4444) : taxiYellow,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: (isCancelled
                              ? const Color(0xffEF4444)
                              : taxiYellow)
                          .withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------
  //                           LOADING UI
  // -------------------------------------------------------------------
  Widget _loadingCard() {
    return const SizedBox();
  }
}
