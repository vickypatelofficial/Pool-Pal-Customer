import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_code/upcoming_request_controller.dart';
import 'package:poolpal/common_code/upcoming_widget.dart';
import 'package:poolpal/utills/app_fonts.dart';

/// Draggable bottom sheet that surfaces the customer's active taxi ride.
/// Replaces the small fixed banner that used to sit above the bottom nav.
///
/// Snap points: peek (handle only) → half → full. Initial position is half
/// so the customer sees driver info + bike animation as soon as a ride is
/// in progress. Tap behaviour is delegated to [UpcomingWidget] which already
/// owns the status → screen routing logic.
///
/// Status filter: shows for everything except 8 (Completed), 9 (Rejected),
/// 10 (Closed). 4 (Cancelled) intentionally still surfaces so the customer
/// sees the cancel state and can dismiss.
class ActiveRideSheet extends StatefulWidget {
  final String uid;
  const ActiveRideSheet({super.key, required this.uid});

  @override
  State<ActiveRideSheet> createState() => _ActiveRideSheetState();
}

class _ActiveRideSheetState extends State<ActiveRideSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bikeController;
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  // Drives navigation: the embedded UpcomingWidget is kept offstage so any
  // tap on the sheet can route through its existing status → screen logic
  // via this key.
  final GlobalKey<UpcomingWidgetState> _upcomingKey =
      GlobalKey<UpcomingWidgetState>();

  static const double _peek = 0.12;
  static const double _half = 0.50;
  static const double _full = 0.90;

  @override
  void initState() {
    super.initState();
    _bikeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _bikeController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  String _statusTitle(String? s) {
    switch (s) {
      case '0':
        return 'Searching for a driver';
      case '1':
        return 'Captain is on the way';
      case '2':
        return 'Captain has arrived';
      case '3':
        return 'Verifying OTP';
      case '4':
        return 'Ride cancelled';
      case '5':
        return 'Ride in progress';
      case '6':
        return 'Reached destination';
      case '7':
        return 'Payment pending';
      default:
        return 'Active ride';
    }
  }

  String _titleCase(String s) {
    if (s.isEmpty) return s;
    return s.split(' ').map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1).toLowerCase();
    }).join(' ');
  }

  Color _statusColor(String? s) {
    switch (s) {
      case '4':
        return const Color(0xffEF4444);
      case '7':
        return const Color(0xffF59E0B);
      default:
        return const Color(0xff10B981);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<UpcomingRequestController>();

    return Obx(() {
      final data = ctrl.allRequestDataModelupcoming.value;
      const inactive = {'8', '9', '10'};
      final activeRides = data?.reuqestList?.where((r) {
        return !inactive.contains(r.status?.toString() ?? '');
      }).toList();

      if (activeRides == null || activeRides.isEmpty) {
        return const SizedBox.shrink();
      }

      final firstRide = activeRides.first;
      final firstStatus = firstRide.status?.toString();
      final isMulti = activeRides.length > 1;
      final pickupTitle = (firstRide.pickup?.title ?? '').trim();
      final pickupSub = (firstRide.pickup?.subtitle ?? '').trim();
      final dropTitle = (firstRide.drop?.title ?? '').trim();
      final dropSub = (firstRide.drop?.subtitle ?? '').trim();
      final driverName = _titleCase(
          "${firstRide.firstName ?? ''} ${firstRide.lastName ?? ''}".trim());
      final plate = (firstRide.vehicleNumber ?? '').trim();
      final photoUrl = (firstRide.profileImage ?? '').trim();

      void openRide() {
        _upcomingKey.currentState?.handleTap(context, firstRide, data!);
      }

      return DraggableScrollableSheet(
        controller: _sheetController,
        initialChildSize: _half,
        minChildSize: _peek,
        maxChildSize: _full,
        snap: true,
        snapSizes: const [_peek, _half, _full],
        builder: (context, scrollController) {
          return Material(
            color: Colors.transparent,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 18,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: openRide,
                child: SingleChildScrollView(
                  controller: scrollController,
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Drag handle (centered)
                      Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        margin: const EdgeInsets.only(top: 10, bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),

                    // Brand-yellow status hero — anchors the sheet
                    // visually so the customer immediately reads the ride
                    // state. Dark text on yellow gives the strongest
                    // contrast in the palette without breaking brand.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xffFFE873),
                              Color(0xffEDCE0F),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xffEDCE0F)
                                  .withValues(alpha: 0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            _PulseDot(color: _statusColor(firstStatus)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'YOUR RIDE',
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xff7A5A00),
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _statusTitle(firstStatus).tr,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xff1F2937),
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isMulti)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xff1F2937),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${activeRides.length} rides',
                                  style: const TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Bike-coming animation strip — commented per request.
                    // Padding(
                    //   padding: const EdgeInsets.symmetric(horizontal: 16),
                    //   child: _BikeRoute(controller: _bikeController),
                    // ),
                    // const SizedBox(height: 14),

                      // Trip itinerary card — pickup → drop. Meta strip
                      // (ETA · distance · fare) is intentionally hidden;
                      // tapping the sheet routes to the full ride screen.
                      if (pickupTitle.isNotEmpty || dropTitle.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          child: _TripItinerary(
                            pickupTitle: pickupTitle,
                            pickupSub: pickupSub,
                            dropTitle: dropTitle,
                            dropSub: dropSub,
                          ),
                        ),

                      // Clean driver tile — photo · name · plate. Tap is
                      // handled by the outer GestureDetector.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        child: _DriverTile(
                          photoUrl: photoUrl,
                          name: driverName,
                          plate: plate,
                          accent: _statusColor(firstStatus),
                        ),
                      ),

                      // Embedded UpcomingWidget kept offstage purely as the
                      // navigation delegate — its handleTap() is invoked via
                      // _upcomingKey when the user taps anywhere on the sheet.
                      // Captain Arrived badge / 1 min chip from this widget
                      // are no longer shown (per request).
                      Offstage(
                        offstage: true,
                        child: UpcomingWidget(
                          key: _upcomingKey,
                          uid: widget.uid,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

/// Pickup → drop itinerary card. Two stop rows joined by a dashed vertical
/// connector, with an optional meta strip (ETA · distance · fare) along the
/// bottom. Each row truncates so the sheet stays compact even on long
/// addresses; the customer can tap the embedded driver card below to open
/// the full ride screen.
class _TripItinerary extends StatelessWidget {
  final String pickupTitle;
  final String pickupSub;
  final String dropTitle;
  final String dropSub;

  const _TripItinerary({
    required this.pickupTitle,
    required this.pickupSub,
    required this.dropTitle,
    required this.dropSub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xffFAFAFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffE5E7EB)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pickupTitle.isNotEmpty || pickupSub.isNotEmpty)
            _StopRow(
              dotColor: const Color(0xff10B981),
              label: 'PICKUP',
              title: pickupTitle.isEmpty ? '—' : pickupTitle,
              subtitle: pickupSub,
            ),
          if ((pickupTitle.isNotEmpty || pickupSub.isNotEmpty) &&
              (dropTitle.isNotEmpty || dropSub.isNotEmpty))
            const Padding(
              padding: EdgeInsets.only(left: 5, top: 4, bottom: 4),
              child: _DashedVerticalLine(height: 16),
            ),
          if (dropTitle.isNotEmpty || dropSub.isNotEmpty)
            _StopRow(
              dotColor: const Color(0xffEF4444),
              label: 'DROP',
              title: dropTitle.isEmpty ? '—' : dropTitle,
              subtitle: dropSub,
              isDrop: true,
            ),
        ],
      ),
    );
  }
}

/// Clean driver tile: avatar (with fallback person icon) · driver full name
/// · vehicle plate in a soft chip. Tap routing is handled by the outer
/// GestureDetector — this widget is purely presentational.
class _DriverTile extends StatelessWidget {
  final String photoUrl;
  final String name;
  final String plate;
  final Color accent;

  const _DriverTile({
    required this.photoUrl,
    required this.name,
    required this.plate,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left brand accent stripe — runs the full height so it
            // visually anchors the tile back to the yellow status hero.
            Container(width: 5, color: const Color(0xffEDCE0F)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    // Avatar with status accent ring
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xffF3F4F6),
              shape: BoxShape.circle,
              border: Border.all(color: accent, width: 2),
            ),
            child: ClipOval(
              child: photoUrl.isNotEmpty
                  ? Image.network(
                      photoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.person_rounded,
                        size: 28,
                        color: Color(0xff9CA3AF),
                      ),
                    )
                  : const Icon(
                      Icons.person_rounded,
                      size: 28,
                      color: Color(0xff9CA3AF),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          // Name + plate
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name.isEmpty ? 'Your Captain' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xff111827),
                    letterSpacing: -0.3,
                  ),
                ),
                if (plate.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xffFFF7DA),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xffEDCE0F)),
                    ),
                    child: Text(
                      plate,
                      style: const TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xff7A5A00),
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Trailing chevron — visual cue the whole tile is tappable.
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xff1F2937),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: Color(0xffEDCE0F),
            ),
          ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  final Color dotColor;
  final String label;
  final String title;
  final String subtitle;
  final bool isDrop;

  const _StopRow({
    required this.dotColor,
    required this.label,
    required this.title,
    required this.subtitle,
    this.isDrop = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: isDrop
              ? Icon(Icons.location_on_rounded, size: 14, color: dotColor)
              : Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: dotColor, width: 3),
                    shape: BoxShape.circle,
                  ),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: Color(0xff9CA3AF),
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xff111827),
                  letterSpacing: -0.2,
                  height: 1.2,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xff6B7280),
                    height: 1.2,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DashedVerticalLine extends StatelessWidget {
  final double height;
  const _DashedVerticalLine({required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 2,
      height: height,
      child: CustomPaint(painter: _DashedVerticalPainter()),
    );
  }
}

class _DashedVerticalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xffD1D5DB)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const dash = 3.0;
    const gap = 3.0;
    double y = 0;
    while (y < size.height) {
      final end = (y + dash).clamp(0, size.height).toDouble();
      canvas.drawLine(Offset(0, y), Offset(0, end), paint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ignore: unused_element
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xffE5E7EB)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xff6B7280)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xff374151),
            ),
          ),
        ],
      ),
    );
  }
}

/// Yellow bike sliding along a dashed road between a green pickup pin
/// (left) and a red drop pin (right). Loops via the parent's
/// AnimationController. Kept here so it can be re-enabled by
/// uncommenting the call site in [_ActiveRideSheetState.build].
// ignore: unused_element
class _BikeRoute extends StatelessWidget {
  final AnimationController controller;
  const _BikeRoute({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          const leftPad = 36.0;
          const rightPad = 36.0;
          return AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final t = controller.value;
              final bikeX = leftPad + (w - leftPad - rightPad) * t - 16;
              return Stack(
                children: [
                  // Dashed road
                  Positioned(
                    left: leftPad - 4,
                    right: rightPad - 4,
                    top: 28,
                    child: CustomPaint(
                      painter: _DashedLinePainter(),
                      size: const Size.fromHeight(2),
                    ),
                  ),
                  // Pickup pin (left)
                  const Positioned(
                    left: 14,
                    top: 16,
                    child: _PinDot(
                      color: Color(0xff10B981),
                      ring: true,
                    ),
                  ),
                  // Drop pin (right)
                  Positioned(
                    right: 14,
                    top: 8,
                    child: Icon(
                      Icons.location_on_rounded,
                      size: 28,
                      color: const Color(0xffEF4444),
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          offset: const Offset(0, 1),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  // Bike
                  Positioned(
                    left: bikeX,
                    top: 14,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xffFFE873), Color(0xffEDCE0F)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xffEDCE0F).withValues(alpha: 0.45),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.two_wheeler_rounded,
                        size: 18,
                        color: Color(0xff1F2937),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _PinDot extends StatelessWidget {
  final Color color;
  final bool ring;
  const _PinDot({required this.color, this.ring = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: ring ? Colors.white : color,
        border: Border.all(color: color, width: 3),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.25),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xffD1D5DB)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const dash = 6.0;
    const gap = 4.0;
    double x = 0;
    while (x < size.width) {
      final end = (x + dash).clamp(0, size.width).toDouble();
      canvas.drawLine(Offset(x, 0), Offset(end, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Small pulsing dot used in the status header — gives the sheet a quick
/// visual signal that the ride is live, even when fully collapsed.
class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final scale = 1.0 + _c.value * 0.6;
        final opacity = 0.4 + (1 - _c.value) * 0.6;
        return SizedBox(
          width: 14,
          height: 14,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 14 * scale,
                height: 14 * scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: opacity * 0.25),
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
