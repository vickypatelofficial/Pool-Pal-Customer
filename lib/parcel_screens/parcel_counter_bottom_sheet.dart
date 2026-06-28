// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code_goods/parcel_add_vehical_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_calculate_api_controller.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/common_parcel_flow_screen.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';

import '../api_code/add_vehical_api_controller.dart';
import '../api_code/remove_request.dart';
import '../api_code/resend_request_api_controller.dart';
import '../api_code/timeout_request_api_controller.dart';
import '../common_code/colore_screen.dart';
import '../common_code/common_button.dart';
import '../common_code/common_flow_screen.dart';
import '../common_code/config.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

List<double> percentValue = [];
int currentStoryIndex = 0;

int _parcelSearchTotalSeconds = 180;

int get parcelDurationn => (_parcelSearchTotalSeconds * 1000) ~/ 400;

const _kParcelSearchStartKey = 'parcel_search_start_epoch_ms';
const _kParcelSearchRequestIdKey = 'parcel_search_request_id';

Future<void> saveParcelSearchStart({required String requestId}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(
      _kParcelSearchStartKey, DateTime.now().millisecondsSinceEpoch);
  await prefs.setString(_kParcelSearchRequestIdKey, requestId);
}

Future<void> clearParcelSearchStart() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_kParcelSearchStartKey);
  await prefs.remove(_kParcelSearchRequestIdKey);
}

Future<int?> getParcelSearchElapsedSeconds({required String requestId}) async {
  final prefs = await SharedPreferences.getInstance();
  final savedId = prefs.getString(_kParcelSearchRequestIdKey);
  if (savedId != requestId) return null;
  final startMs = prefs.getInt(_kParcelSearchStartKey);
  if (startMs == null) return null;
  return ((DateTime.now().millisecondsSinceEpoch - startMs) / 1000).floor();
}

class ParcelCounterBottomSheet extends StatefulWidget {
  const ParcelCounterBottomSheet({
    super.key,
  });

  @override
  State<ParcelCounterBottomSheet> createState() =>
      _ParcelCounterBottomSheetState();
}

class _ParcelCounterBottomSheetState extends State<ParcelCounterBottomSheet>
    with WidgetsBindingObserver {
  Timer? _storyTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  var decodeUid;
  var userid;
  var currencyy;

  TimeoutRequestApiController timeoutRequestApiController =
      Get.put(TimeoutRequestApiController());
  ResendRequestApiController resendRequestApiController =
      Get.put(ResendRequestApiController());
  ParcelCalculateApiController vihicalCalculateController =
      Get.put(ParcelCalculateApiController());
  ParcelAddVehicalCalculateController addVihicalCalculateController =
      Get.put(ParcelAddVehicalCalculateController());
  RemoveRequest removeRequest = Get.put(RemoveRequest());

  late IO.Socket socket;

  Future<void> _init() async {
    await _loadSettings();
    await _loadUserData();
    _initSocket();
    await _resumeFromElapsed();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt('driver_search_time');
    _parcelSearchTotalSeconds = (saved != null && saved > 0) ? saved : 180;
  }

  Future<void> _loadUserData() async {
    final preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    var currency = preferences.getString("currenci");
    if (uid == null) return;
    decodeUid = jsonDecode(uid);
    currencyy = currency != null ? jsonDecode(currency) : "₹";
    userid = decodeUid['id'];
    print("****ParcelCounterBottomSheet*****:--- ($userid)");
  }

  void _initSocket() {
    socket = IO.io(Config.imageurl, <String, dynamic>{
      'autoConnect': false,
      'transports': ['websocket'],
    });
    socket.connect();
    socket.onConnect((_) {
      print('[socket] Parcel counter socket connected');
    });
  }

  Future<void> _resumeFromElapsed() async {
    final reqId = parcel_request_id;
    if (reqId.isEmpty) {
      _resetProgress();
      _watchStories();
      return;
    }

    final elapsed = await getParcelSearchElapsedSeconds(requestId: reqId);

    if (elapsed == null) {
      await saveParcelSearchStart(requestId: reqId);
      _resetProgress();
      _watchStories();
      return;
    }

    if (elapsed >= _parcelSearchTotalSeconds) {
      if (!mounted) return;
      _triggerTimeout();
      return;
    }

    final secondsPerSegment = _parcelSearchTotalSeconds / 4;
    final segIdx = (elapsed / secondsPerSegment).floor().clamp(0, 3);
    final progressInSegment =
        ((elapsed - segIdx * secondsPerSegment) / secondsPerSegment)
            .clamp(0.0, 1.0);

    if (!mounted) return;
    setState(() {
      percentValue = List.generate(4, (_) => 0.0, growable: true);
      for (int i = 0; i < segIdx; i++) {
        percentValue[i] = 1.0;
      }
      percentValue[segIdx] = progressInSegment;
      currentStoryIndex = segIdx;
    });

    _watchStories();
  }

  void _resetProgress() {
    currentStoryIndex = 0;
    percentValue = List.generate(4, (_) => 0.0, growable: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onAppResumed();
    }
  }

  void _onAppResumed() async {
    if (parcel_loadertimer) return;
    final reqId = parcel_request_id;
    if (reqId.isEmpty) return;

    final elapsed = await getParcelSearchElapsedSeconds(requestId: reqId);
    if (elapsed == null) return;

    if (elapsed >= _parcelSearchTotalSeconds) {
      _storyTimer?.cancel();
      if (!mounted) return;
      _triggerTimeout();
      return;
    }

    _storyTimer?.cancel();
    final secondsPerSegment = _parcelSearchTotalSeconds / 4;
    final segIdx = (elapsed / secondsPerSegment).floor().clamp(0, 3);
    final progressInSegment =
        ((elapsed - segIdx * secondsPerSegment) / secondsPerSegment)
            .clamp(0.0, 1.0);

    if (!mounted) return;
    setState(() {
      percentValue = List.generate(4, (_) => 0.0, growable: true);
      for (int i = 0; i < segIdx; i++) {
        percentValue[i] = 1.0;
      }
      percentValue[segIdx] = progressInSegment;
      currentStoryIndex = segIdx;
    });

    _watchStories();
  }

  void _watchStories() {
    _storyTimer?.cancel();
    _storyTimer =
        Timer.periodic(Duration(milliseconds: parcelDurationn), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _syncProgressFromElapsed(timer);
    });
  }

  void _syncProgressFromElapsed(Timer timer) async {
    if (!mounted) {
      timer.cancel();
      return;
    }
    if (parcel_loadertimer) {
      timer.cancel();
      return;
    }

    final reqId = parcel_request_id;
    if (reqId.isEmpty) return;

    final elapsed = await getParcelSearchElapsedSeconds(requestId: reqId);
    if (elapsed == null) return;

    if (elapsed >= _parcelSearchTotalSeconds) {
      timer.cancel();
      if (!mounted) return;
      _triggerTimeout();
      return;
    }

    final secondsPerSegment = _parcelSearchTotalSeconds / 4;
    final segIdx = (elapsed / secondsPerSegment).floor().clamp(0, 3);
    final progressInSegment =
        ((elapsed - segIdx * secondsPerSegment) / secondsPerSegment)
            .clamp(0.0, 1.0);

    final prevIndex = currentStoryIndex;

    if (!mounted) return;
    setState(() {
      for (int i = 0; i < segIdx; i++) {
        percentValue[i] = 1.0;
      }
      if (segIdx < 4) {
        percentValue[segIdx] = progressInSegment;
      }
      currentStoryIndex = segIdx;
    });

    if (prevIndex == 1 && segIdx == 2) {
      Fluttertoast.showToast(
        msg: "Add more tip to get a faster response 💸",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.black87,
        textColor: Colors.white,
        fontSize: 16.0,
      );
    }
  }

  void _triggerTimeout() {
    if (parcel_loadertimer) return;

    if (mounted) {
      setState(() {
        percentValue = List.generate(4, (_) => 1.0, growable: true);
        currentStoryIndex = 3;
      });
    }

    clearParcelSearchStart();

    timeoutRequestApiController
        .timeoutrequestApi(
            uid: userid?.toString() ?? parcel_useridgloable?.toString() ?? '',
            request_id: parcel_request_id.toString())
        .then(
      (value) {
        if (parcel_loadertimer) return;
        print("*****parcel timeout value data******:--- $value");
        // Note: no client-side RequestTimeOut socket emit here —
        // the HTTP timeout_vehicle_request endpoint above already
        // notifies drivers server-side, so emitting again would be
        // a duplicate (and was firing with stale/null request_id).

        // Show the older parcel "no rides" bottom sheet
        final ctx = Get.context;
        if (ctx != null && Navigator.of(ctx).canPop()) {
          Navigator.of(ctx).pop();
        }
        if (ctx != null) {
          _showParcelNoRidesSheet(ctx);
        }
      },
    );
  }

  void _showParcelNoRidesSheet(BuildContext context) {
    Get.bottomSheet(StatefulBuilder(
      builder: (context, setState) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(15), topRight: Radius.circular(15)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(left: 15, right: 15),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 20),
                Row(
                  children: [
                    SvgPicture.asset(
                      "assets/svgpicture/exclamation-circle.svg",
                      height: 25,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Captains are busy".tr,
                      style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                CommonButton(
                    containcolore: theamcolor,
                    onPressed1: () {
                      resendRequestApiController
                          .resendrequestApi(
                        uid: userid.toString(),
                        driverid:
                            vihicalCalculateController.parcelCalculateModel!.driverId!,
                        tip: int.tryParse(parcelTipPrice.toString()) ?? 0,
                      )
                          .then(
                        (value) {
                          print(
                              "+++ parcel resendrequestApi +++ :- ${value["driver_list"]}");
                          Get.back();
                          socket.emit('vehiclerequest', {
                            'requestid': addVihicalCalculateController
                                .addParcelVehicalCalculateModel!.id,
                            'driverid': value["driver_list"],
                            'c_id': parcel_useridgloable,
                            'tip': parcelTipPrice,
                          });
                          saveParcelSearchStart(requestId: parcel_request_id);
                          parcelcommonbottomsheetrequestsend(
                              context: context, uid: userid.toString());
                        },
                      );
                    },
                    txt1: "Try Again",
                    context: context),
                const SizedBox(height: 10),
                CommonOutLineButton(
                    bordercolore: theamcolor,
                    onPressed1: () {
                      clearParcelSearchStart();
                      removeRequest
                          .removeApi(uid: userid.toString())
                          .then((value) {
                        Get.back();
                      });
                    },
                    clore: theamcolor,
                    txt1: "Cancel",
                    context: context),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    ));
  }

  @override
  void dispose() {
    _storyTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    try {
      socket.dispose();
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          for (int i = 0; i < 4; i++)
            Expanded(
              child: LinearPercentIndicator(
                lineHeight: 5,
                padding: const EdgeInsets.only(right: 10),
                alignment: MainAxisAlignment.start,
                barRadius: const Radius.circular(30),
                curve: Curves.bounceInOut,
                percent: percentValue[i],
                progressColor: theamcolor,
                backgroundColor: theamcolor.withOpacity(0.4),
              ),
            )
        ],
      ),
    );
  }
}
