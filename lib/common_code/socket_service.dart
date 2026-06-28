import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/app_screen/home_screen.dart' show useridgloable;
import 'package:poolpal/common_code/announcement_overlay.dart';
import 'package:poolpal/main.dart' show navigationKey;

// ---------------------------------------------------------------------------
// Shared socket instance — single connection used across the entire app.
// ---------------------------------------------------------------------------

IO.Socket socket = IO.io('', <String, dynamic>{
  'autoConnect': false,
  'transports': ['websocket'],
});

bool socketInitialized = false;

/// Set to true before Get.offAll on ride completion so dispose() keeps the socket alive.
bool keepSocketAlive = false;

/// Periodic socket health monitor — reconnects and re-joins the room if needed.
Timer? socketHealthTimer;

/// Top-level flag — true while the app is in the foreground.
bool appInForeground = true;

// ---------------------------------------------------------------------------
// UI lock — driven by customer_ui_lock socket event from the backend.
// Disable tip/cancel/resend buttons while locked to prevent double-submits
// during the accept race or an in-flight resend.
// ---------------------------------------------------------------------------

/// Reactive lock flag. Bind button onPressed to this — null disables the button.
final RxBool uiLocked = false.obs;

Timer? _autoUnlockTimer;

void _applyLock() {
  uiLocked.value = true;
  // Hard safety timeout — auto-unlocks even if the backend forgets to send
  // the unlock event (dropped packet, server crash, etc.).
  _autoUnlockTimer?.cancel();
  _autoUnlockTimer = Timer(const Duration(seconds: 10), () {
    uiLocked.value = false;
  });
}

void _applyUnlock() {
  _autoUnlockTimer?.cancel();
  uiLocked.value = false;
}

/// Registers (idempotently) the customer_ui_lock listener.
/// Call once from ensureCustomerSocketConnected() so it survives reconnects.
void _registerUiLockListener() {
  socket.off('customer_ui_lock');
  socket.on('customer_ui_lock', (data) {
    if (data == null) return;
    final action = data['action']?.toString();
    if (action == 'lock') {
      _applyLock();
    } else if (action == 'unlock') {
      _applyUnlock();
    }
  });
}

/// Call after ride cancellation to reset socket state.
/// Instead of disconnecting (which causes a ~5s reconnection gap), we keep
/// the connection alive and simply re-join the customer room so the socket
/// is immediately ready for the next booking.
void resetSocketState() {
  // Re-join the customer room to ensure we're in the right state
  if (useridgloable != null && socket.connected) {
    try {
      socket.emit("join_customer_room", {"customer_id": useridgloable});
    } catch (_) {}
  } else {
    // Socket not connected — reconnect and the onConnect handler will rejoin
    try {
      socket.connect();
    } catch (_) {}
  }
  startSocketHealthMonitor();
}

/// Ensures a single shared socket instance is connected and joined to the
/// current customer room. Safe to call from any screen.
Future<void> ensureCustomerSocketConnected() async {
  if (!socketInitialized) {
    socket = IO.io(Config.imageurl, <String, dynamic>{
      'autoConnect': false,
      'transports': ['websocket'],
      'reconnection': true,
      'reconnectionAttempts': double.infinity,
      'reconnectionDelay': 2000,
      'reconnectionDelayMax': 10000,
      'pingInterval': 10000,
      'pingTimeout': 8000,
    });
    socketInitialized = true;

    // Join room as soon as the socket connects for the first time
    socket.onConnect((_) {
      if (useridgloable != null) {
        try {
          socket.emit("join_customer_room", {"customer_id": useridgloable});
        } catch (_) {}
      }
    });
  }

  if (!socket.connected) {
    try {
      socket.connect();
    } catch (_) {}
  } else {
    // Already connected — join immediately
    if (useridgloable != null) {
      try {
        socket.emit("join_customer_room", {"customer_id": useridgloable});
      } catch (_) {}
    }
  }

  keepSocketAlive = true;
  _registerUiLockListener();
  _registerAnnouncementListener();
  _registerDropLocationChangedListener();
  startSocketHealthMonitor();
}

/// Registers (idempotently) the Drop_Location_Changed listener. Fires when
/// the driver completes the ride beyond the booked drop point — the fare has
/// been recalculated server-side and we surface that to the customer
/// immediately so they understand the bill change before payment.
void _registerDropLocationChangedListener() {
  socket.off('Drop_Location_Changed');
  socket.on('Drop_Location_Changed', (data) {
    if (data == null || data is! Map) return;
    final extra = (data['extra_fare'] is num)
        ? (data['extra_fare'] as num).toDouble()
        : double.tryParse('${data['extra_fare']}') ?? 0.0;
    final direction = data['direction']?.toString() ?? '';
    final distM = (data['distance_from_original_drop_m'] is num)
        ? (data['distance_from_original_drop_m'] as num).toInt()
        : int.tryParse('${data['distance_from_original_drop_m']}') ?? 0;
    final distText = distM >= 1000
        ? '${(distM / 1000).toStringAsFixed(1)} km'
        : '$distM m';
    final absExtra = extra.abs().toStringAsFixed(2);

    String title;
    String body;
    Color bg;
    if (direction == 'beyond_destination' || extra > 0) {
      title = 'Extra Distance Fare'.tr;
      body =
          '${'You travelled'.tr} $distText ${'beyond the booked drop. Extra fare:'.tr} ₹$absExtra';
      bg = const Color(0xFFB45309);
    } else if (direction == 'early_end' || extra < 0) {
      title = 'Early End Refund'.tr;
      body =
          '${'Ride ended before destination. Fare reduced by'.tr} ₹$absExtra';
      bg = const Color(0xFF15803D);
    } else {
      title = 'Drop Location Changed'.tr;
      body = '${'Final destination updated. Distance:'.tr} $distText';
      bg = const Color(0xFF4B5563);
    }

    final ctx = navigationKey.currentContext;
    if (ctx == null) return;
    try {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          backgroundColor: bg,
          duration: const Duration(seconds: 6),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(body, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    } catch (_) {}
  });
}

/// Registers (idempotently) the admin_announcement listener.
void _registerAnnouncementListener() {
  socket.off('admin_announcement');
  socket.on('admin_announcement', (data) {
    if (data == null || data is! Map) return;
    final title   = data['title']?.toString() ?? '';
    final raw     = data['bullet_points'];
    final bullets = raw is List
        ? raw.map((e) => e.toString()).toList()
        : <String>[];
    final ctx = navigationKey.currentContext;
    if (ctx != null) {
      AnnouncementOverlay.show(
          context: ctx, title: title, bulletPoints: bullets);
    }
  });
}

/// Starts a periodic timer that reconnects and re-joins the customer room if needed.
void startSocketHealthMonitor() {
  if (socketHealthTimer?.isActive == true) return;
  socketHealthTimer = Timer.periodic(const Duration(seconds: 5), (_) {
    if (!socketInitialized) return;
    if (!appInForeground) return;

    if (!socket.connected) {
      try {
        socket.connect();
      } catch (_) {}
    }
  });
}
