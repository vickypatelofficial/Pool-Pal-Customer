import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';
import 'app_screen/home_screen.dart';
import 'app_screen/map_screen.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'app_screen/my_ride_screen.dart';
import 'app_screen/bottom_navigation_bar_screen.dart';
import 'common_code/common_flow_screen.dart';
import 'common_code/ride_completed_popup.dart';

String extraststus = "";

bool timervarable = false;

class TimerScreen extends StatefulWidget {
  final int hours;
  final int minutes;
  final int secound;
  final String bookingType;

  /// Called when the free-wait countdown reaches 0 and count-up begins.
  final VoidCallback? onTimeUp;
  final Color? textColor;
  const TimerScreen(
      {super.key,
      required this.hours,
      required this.minutes,
      required this.secound,
      required this.bookingType,
      this.onTimeUp,
      this.textColor});
  @override
  _TimerScreenState createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  @override
  void initState() {
    super.initState();
    socketConnect();
    hours1 = widget.hours;
    minutes1 = widget.minutes;
    seconds = widget.secound;
    _startTick();
  }

  socateempt() {
    socket.emit('Vehicle_Time_Request', {
      'uid': useridgloable,
      'd_id': driver_id,
    });
  }

  int? hours1;
  int? minutes1;
  int seconds = 00;
  int countdownStart = 0;

  sur() {
    if (!mounted) return;
    setState(() {
      countdownStart = (hours1! * 3600) + (minutes1! * 60) + seconds;
      _remainingTime = countdownStart;
    });
  }

  int _remainingTime = 0;
  Timer? _timer;
  bool isloading = false;
  // Tracks whether we already fired the onTimeUp callback this session
  bool _timeUpFired = false;

  /// Compute the current display value from the UTC arrival timestamp.
  /// Returns the signed value: positive = seconds remaining (countdown),
  /// zero or negative = seconds elapsed after free wait (count-up).
  int _computeFromUtc() {
    if (arrivedAtUtc == null) return _remainingTime;
    final elapsed = DateTime.now().toUtc().difference(arrivedAtUtc!).inSeconds;
    return freeWaitSeconds - elapsed; // positive = remaining, ≤0 = over
  }

  void _startTick() {
    // Seed initial display value
    if (arrivedAtUtc != null) {
      final v = _computeFromUtc();
      _remainingTime = v > 0 ? v : -v; // abs; isloading decides sign direction
      isloading = v <= 0;
      if (isloading && extraststus.isEmpty) {
        extraststus = "Time's up. Extra charges apply";
      }
    } else {
      // No UTC timestamp yet (backend not updated) — fall back to widget params
      sur();
      isloading = extraststus.isNotEmpty;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (otpstatus) {
        timer.cancel();
        return;
      }

      setState(() {
        if (arrivedAtUtc != null) {
          // UTC path — always accurate, never drifts
          final v = _computeFromUtc();
          if (v > 0) {
            _remainingTime = v;
            isloading = false;
          } else {
            _remainingTime = -v; // count-up value (elapsed past free wait)
            if (!isloading) {
              isloading = true;
              extraststus = "Time's up. Extra charges apply";
              if (!_timeUpFired) {
                _timeUpFired = true;
                socateempt();
                widget.onTimeUp?.call();
              }
            }
          }
        } else {
          // Legacy path — fallback when arrived_at_utc not available
          if (!isloading) {
            if (_remainingTime > 0) {
              _remainingTime--;
            } else {
              isloading = true;
              extraststus = "Time's up. Extra charges apply";
              if (!_timeUpFired) {
                _timeUpFired = true;
                socateempt();
                widget.onTimeUp?.call();
              }
              _remainingTime++;
            }
          } else {
            _remainingTime++;
          }
        }
      });
      // Vibrate once every full minute tick
      if (_remainingTime % 60 == 0 && _remainingTime > 0) {
        HapticFeedback.mediumImpact();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Keep _startTimer / _startTimer1 for Vehicle_Time_update socket compat
  void _startTimer() {
    _timer?.cancel();
    isloading = false;
    _startTick();
  }

  void _startTimer1({bool resume = false}) {
    _timer?.cancel();
    if (!resume) {
      extraststus = "Time's up. Extra charges apply";
      isloading = true;
      if (!_timeUpFired) {
        _timeUpFired = true;
        widget.onTimeUp?.call();
      }
    }
    _startTick();
  }

  String _formatTime(int seconds) {
    int hours = seconds ~/ 3600;
    int minutes = (seconds % 3600) ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  socketConnect() async {
    setState(() {});
    socket.connect();
    _connectSocket();
  }

  _connectSocket() async {
    setState(() {});

    // Clear stacked listeners before re-adding
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    socket.onConnect((data) {});
    socket.onConnectError((data) {});
    socket.onDisconnect((data) {});

    socket.on('Vehicle_Time_update$useridgloable', (Vehicle_Time_update) {
      if (!mounted) return;
      hours1 = 0;
      minutes1 = int.parse(Vehicle_Time_update["time"]);

      if (_remainingTime > 0) {
        sur();
      } else {
        sur();
        _startTimer();
      }
    });

    socket.on('Parcel_Ride_Complete_Notify', (data) {
      try {} catch (e, s) {}
    });

    socket.on('Vehicle_Ride_Start_End$useridgloable', (Vehicle_Ride_Start_End) {
      if (!mounted) return;
      statusridestart = "";
      totaldropmint = "";
      plusetimer = "";

      if (driver_id == Vehicle_Ride_Start_End["uid"].toString() ||
          parcel_driver_id == Vehicle_Ride_Start_End["uid"].toString()) {
        statusridestart = Vehicle_Ride_Start_End["status"];
        totaldropmint = Vehicle_Ride_Start_End["tot_min"].toString();
        totaldrophour = Vehicle_Ride_Start_End["tot_hour"].toString();
        totaldropsecound = Vehicle_Ride_Start_End["tot_second"].toString();
        otpstatus = false;

        timeincressstatus = "2";

        if (statusridestart == "5") {
          timervarable = true;
          // Navigation is handled by DriverDetailScreen — timer only updates time
          minutes1 = int.parse(totaldropmint);
          hours1 = int.parse(totaldrophour);
          seconds = int.parse(totaldropsecound);

          if (_remainingTime > 0) {
            sur();
          } else {
            sur();
            _startTimer();
          }
        } else if (statusridestart == "6") {
          timervarable = false;
          droppointstartscreen = [];
          listdrop = [];
          listdrop = Vehicle_Ride_Start_End["drop_list"];
          for (int i = 0; i < listdrop.length; i++) {
            droppointstartscreen.add(PointLatLng(
                double.parse(
                    Vehicle_Ride_Start_End["drop_list"][i]["latitude"]),
                double.parse(
                    Vehicle_Ride_Start_End["drop_list"][i]["longitude"])));
          }
        } else if (statusridestart == "7") {
          if (!mounted) return;
          if (Get.isBottomSheetOpen == true) Get.back();
          // Status 7 = ride ended, wait for Ride_Complete_Notify to open payment
          print(
              "Timer: Status 7 — navigating home, waiting for Ride_Complete_Notify");
          Get.offAll(() => BottomNavBarScreen(selectvihical: false));
        } else {}
      } else {
        statusridestart = "";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: EdgeInsets.zero,
        decoration: const BoxDecoration(),
        child: Text(
          _formatTime(_remainingTime),
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color:
                widget.textColor ?? (isloading ? Colors.white : Colors.white),
            height: 1,
          ),
        ),
      ),
    );
  }
}
