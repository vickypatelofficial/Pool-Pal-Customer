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
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';

import '../api_code/add_vehical_api_controller.dart';
import '../api_code/remove_request.dart';
import '../api_code/resend_request_api_controller.dart';
import '../api_code/timeout_request_api_controller.dart';
import '../api_code/upcoming_request_controller.dart';
import '../api_code/vihical_calculate_api_controller.dart';
import '../common_code/colore_screen.dart';
import '../common_code/common_button.dart';
import '../common_code/common_flow_screen.dart';
import '../common_code/config.dart';
import 'home_screen.dart';
import 'package:poolpal/common_code/socket_service.dart' show socket;

List<double> percentValue = [];
int currentStoryIndex = 0;

/// Increment to signal CounterBottomSheet to restart its timer from zero.
/// Call resetSearchTimer() instead of touching this directly.
final ValueNotifier<int> searchTimerResetSignal = ValueNotifier(0);

/// Resets the persisted start time AND signals the live CounterBottomSheet
/// to restart its progress bar from zero.
Future<void> resetSearchTimer({required String requestId}) async {
  await saveSearchStart(requestId: requestId);
  searchTimerResetSignal.value++;
}

// Total search duration in seconds — default 180, overridden by SharedPreferences
// key "driver_search_time" set by the admin panel or settings API.
int _searchTotalSeconds = 180;

/// Public read accessor for use in other widgets (e.g. UpcomingWidget).
int get searchTotalSeconds => _searchTotalSeconds;

// Timer tick interval in milliseconds — computed from total seconds so that
// 4 segments × 100 ticks × interval ≈ totalSeconds * 1000.
// i.e. interval = (totalSeconds * 1000) / 400
int get durationn => (_searchTotalSeconds * 1000) ~/ 400;

// Keys for persisting search state across app background/foreground cycles
const _kSearchStartKey = 'search_start_epoch_ms';
const _kSearchRequestIdKey = 'search_request_id';

/// Persist the start of a new driver search so we can resume accurately.
Future<void> saveSearchStart({required String requestId}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(_kSearchStartKey, DateTime.now().millisecondsSinceEpoch);
  await prefs.setString(_kSearchRequestIdKey, requestId);
}

/// Clear the persisted search start (call after search ends or is cancelled).
Future<void> clearSearchStart() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_kSearchStartKey);
  await prefs.remove(_kSearchRequestIdKey);
}

/// Returns elapsed seconds for the current request_id, or null if not found / mismatch.
Future<int?> getSearchElapsedSeconds({required String requestId}) async {
  final prefs = await SharedPreferences.getInstance();
  final savedId = prefs.getString(_kSearchRequestIdKey);
  if (savedId != requestId) return null;
  final startMs = prefs.getInt(_kSearchStartKey);
  if (startMs == null) return null;
  return ((DateTime.now().millisecondsSinceEpoch - startMs) / 1000).floor();
}

class CounterBottomSheet extends StatefulWidget {
  const CounterBottomSheet({
    super.key,
  });

  @override
  State<CounterBottomSheet> createState() => _CounterBottomSheetState();
}

class _CounterBottomSheetState extends State<CounterBottomSheet>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ensure percentValue is populated before the first build frame,
    // since _init() is async and build() accesses percentValue[i].
    if (percentValue.length < 4) {
      percentValue = List.generate(4, (_) => 0.0, growable: true);
    }
    searchTimerResetSignal.addListener(_onTimerReset);
    _init();
  }

  void _onTimerReset() {
    if (!mounted) return;
    _storyTimer?.cancel();
    _resetProgress();
    if (mounted) setState(() {});
    _watchStories();
  }

  var decodeUid;
  var userid;
  var currencyy;
  Timer? _storyTimer;

  TimeoutRequestApiController timeoutRequestApiController =
      Get.put(TimeoutRequestApiController());
  ResendRequestApiController resendRequestApiController =
      Get.put(ResendRequestApiController());
  VihicalCalculateController vihicalCalculateController =
      Get.put(VihicalCalculateController());
  AddVihicalCalculateController addVihicalCalculateController =
      Get.put(AddVihicalCalculateController());
  RemoveRequest removeRequest = Get.put(RemoveRequest());

  Future<void> _init() async {
    await _loadSettings();
    await _loadUserData();
    await _resumeFromElapsed();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt('driver_search_time');
    if (saved != null && saved > 0) {
      _searchTotalSeconds = saved;
    } else {
      _searchTotalSeconds = 180;
    }
  }

  Future<void> _loadUserData() async {
    final preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    preferences.getString("currenci");
    if (uid == null) return;
    decodeUid = jsonDecode(uid);
    currencyy =  "₹";
    userid = decodeUid['id'];
    print("****CounterBottomSheet*****:--- ($userid)");
  }

  /// Resume progress bar from where we left off based on elapsed real time.
  Future<void> _resumeFromElapsed() async {
    final reqId = request_id;
    if (reqId.isEmpty) {
      // Fresh start
      _resetProgress();
      _watchStories();
      return;
    }

    final elapsed = await getSearchElapsedSeconds(requestId: reqId);

    if (elapsed == null) {
      // No saved state — save start time now and begin fresh
      await saveSearchStart(requestId: reqId);
      _resetProgress();
      _watchStories();
      return;
    }

    if (elapsed >= _searchTotalSeconds) {
      // Time already fully elapsed while app was in background
      // Don't restart the search UI — trigger timeout immediately
      if (!mounted) return;
      _triggerTimeout();
      return;
    }

    // Compute which segment and how far into it we are
    // 4 segments, each covers (totalSeconds / 4) seconds
    final secondsPerSegment = _searchTotalSeconds / 4;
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
      // App came back from background — recompute elapsed and fast-forward
      _onAppResumed();
    }
  }

  void _onAppResumed() async {
    // If driver already accepted, nothing to do
    if (loadertimer) return;

    final reqId = request_id;
    if (reqId.isEmpty) return;

    final elapsed = await getSearchElapsedSeconds(requestId: reqId);
    if (elapsed == null) return;

    if (elapsed >= _searchTotalSeconds) {
      // Timed out while in background
      _storyTimer?.cancel();
      if (!mounted) return;
      _triggerTimeout();
      return;
    }

    // Jump progress to current elapsed position, restart ticker from here
    _storyTimer?.cancel();
    final secondsPerSegment = _searchTotalSeconds / 4;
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
    _storyTimer = Timer.periodic(Duration(milliseconds: durationn), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // Re-check using real elapsed time (avoids drift)
      _syncProgressFromElapsed(timer);
    });
  }

  void _syncProgressFromElapsed(Timer timer) async {
    // Quick path: still mounting check
    if (!mounted) {
      timer.cancel();
      return;
    }

    // Driver already accepted — stop ticking
    if (loadertimer) {
      timer.cancel();
      return;
    }

    final reqId = request_id;
    if (reqId.isEmpty) return;

    final elapsed = await getSearchElapsedSeconds(requestId: reqId);
    if (elapsed == null) return;

    if (elapsed >= _searchTotalSeconds) {
      timer.cancel();
      if (!mounted) return;
      _triggerTimeout();
      return;
    }

    // Fill segments based on real elapsed time
    final secondsPerSegment = _searchTotalSeconds / 4;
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

    // Show "Please wait..." toast when we cross segment 1 → 2
    if (prevIndex == 1 && segIdx == 2) {
      showAppToast("Please wait...".tr);
    }
  }

  void _triggerTimeout() {
    if (loadertimer) return;

    // Capture the request_id at the moment timeout fires so we can detect
    // if a new request was sent while the timeout API was in flight.
    final timeoutRequestId = request_id.toString();

    if (mounted) {
      setState(() {
        percentValue = List.generate(4, (_) => 1.0, growable: true);
        currentStoryIndex = 3;
      });
    }

    clearSearchStart();

    timeoutRequestApiController
        .timeoutrequestApi(
            uid: userid?.toString() ?? useridgloable?.toString() ?? '',
            request_id: timeoutRequestId)
        .then(
      (value) async {
        print("*****timeout value data******:--- $value");

        // A driver accepted while the timeout API was in flight
        if (loadertimer) return;

        // A new request was sent while the timeout API was in flight —
        // the search is still active, don't show "No Rides Available"
        if (request_id.toString() != timeoutRequestId) return;

        // Timeout API returned failure (e.g. stale request_id from
        // a previous session) — don't show "No Rides Available"
        if (value == null || value["Result"] != true) return;

        // Final check: fetch fresh ride status to confirm no driver accepted
        // between when the timeout fired and now.
        try {
          final upcomingController = Get.find<UpcomingRequestController>();
          await upcomingController.upcomingRequestApi(
              uid: userid?.toString() ?? useridgloable?.toString() ?? '');
          final freshList =
              upcomingController.allRequestDataModelupcoming.value?.reuqestList;
          if (freshList != null) {
            for (final r in freshList) {
              final s = r.status?.toString() ?? '0';
              if (r.id?.toString() == timeoutRequestId && s != '0') {
                // Driver accepted — don't show timeout
                return;
              }
            }
          }
        } catch (_) {}

        // Double-check loadertimer after the async call
        if (loadertimer) return;

        // Note: no client-side RequestTimeOut socket emit here —
        // the HTTP timeout_vehicle_request endpoint above already
        // notifies drivers server-side, so emitting again would be
        // a duplicate (and was firing with stale/null request_id).

        // Close the finding-drivers sheet, then show no-rides sheet
        final ctx = Get.context;
        if (ctx != null && Navigator.of(ctx).canPop()) {
          Navigator.of(ctx).pop();
        }
        if (ctx != null) {
          showNoRidesAvailableBottomSheet(ctx);
        }
      },
    );
  }

  @override
  void dispose() {
    _storyTimer?.cancel();
    searchTimerResetSignal.removeListener(_onTimerReset);
    WidgetsBinding.instance.removeObserver(this);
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
                padding: i < 3
                    ? const EdgeInsets.only(right: 10)
                    : EdgeInsets.zero,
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
