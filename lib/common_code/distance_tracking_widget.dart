import 'dart:async';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/config.dart';

class DistanceEtaWidget extends StatefulWidget {
  final double fromLat;
  final double fromLon;
  final double toLat;
  final double toLon;

  const DistanceEtaWidget({
    super.key,
    required this.fromLat,
    required this.fromLon,
    required this.toLat,
    required this.toLon,
  });

  @override
  State<DistanceEtaWidget> createState() => _DistanceEtaWidgetState();
}

class _DistanceEtaWidgetState extends State<DistanceEtaWidget> {
  IO.Socket? socket;
  String? distance;
  String? eta;
  bool loading = true;
  bool hasError = false;
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    print("📌 DistanceEtaWidget initState called");
    _initializeSocket();

    // Set a timeout in case socket doesn't respond
    _timeoutTimer = Timer(const Duration(seconds: 10), () {
      if (mounted && loading) {
        setState(() {
          loading = false;
          hasError = true;
        });
        print("[socket] ⏱️ Socket timeout - no response received");
      }
    });
  }

  void _initializeSocket() {
    try {
      print("[socket] 🔌 Connecting to socket URL: ${Config.imageurl}");

      socket = IO.io(Config.imageurl, <String, dynamic>{
        "transports": ["websocket"],
        "autoConnect": true,
        "reconnection": true,
        "reconnectionAttempts": 5,
        "reconnectionDelay": 2000,
      });

      socket?.onConnect((_) {
        print("[socket] ✅ Socket Connected for Distance/ETA");

        final data = {
          "from_lat": widget.fromLat,
          "from_lon": widget.fromLon,
          "to_lat": widget.toLat,
          "to_lon": widget.toLon,
        };

        print("[socket] 📤 Emitting calculate_distance_eta with data: $data");
        socket?.emit("calculate_distance_eta", data);
      });

      socket?.onReconnect((_) {
        print("[socket] ♻️ Socket Reconnected");
        // Re-emit the request on reconnection
        socket?.emit("calculate_distance_eta", {
          "from_lat": widget.fromLat,
          "from_lon": widget.fromLon,
          "to_lat": widget.toLat,
          "to_lon": widget.toLon,
        });
      });

      socket?.onConnectError((data) {
        print("[socket] ❌ Socket Connect Error: $data");
        if (mounted) {
          setState(() {
            loading = false;
            hasError = true;
          });
        }
      });

      socket?.onError((data) {
        print("[socket] ❗ Socket Error: $data");
        if (mounted) {
          setState(() {
            loading = false;
            hasError = true;
          });
        }
      });

      socket?.onDisconnect((_) {
        print("[socket] 🔌 Socket Disconnected");
      });

      // Listen for the response - might come with different event name
      socket?.on("distance_eta_response", (data) {
        _handleResponse(data);
      });

      // Also listen on the same event name in case server echoes back
      socket?.on("calculate_distance_eta", (data) {
        _handleResponse(data);
      });

    } catch (e) {
      print("[socket] ❌ Error initializing socket: $e");
      if (mounted) {
        setState(() {
          loading = false;
          hasError = true;
        });
      }
    }
  }

  void _handleResponse(dynamic data) {
    print("[socket] 📥 Response received:");
    print("[socket] ➡ $data");

    _timeoutTimer?.cancel();

    try {
      if (data != null && mounted) {
        // Handle nested structure: {success: true, data: {distance: {text: "6.2 km"}, eta: {text: "13 mins"}}}
        final responseData = data["data"];
        if (responseData != null) {
          setState(() {
            distance = responseData["distance"]?["text"]?.toString() ?? "N/A";
            eta = responseData["eta"]?["text"]?.toString() ?? "N/A";
            loading = false;
            hasError = false;
          });
          print("[socket] ✅ Distance: $distance, ETA: $eta");
        } else {
          // Fallback to direct format if nested structure not found
          setState(() {
            distance = data["distance"]?.toString() ?? "N/A";
            eta = data["eta"]?.toString() ?? "N/A";
            loading = false;
            hasError = false;
          });
        }
      }
    } catch (e) {
      print("[socket] ❌ Error parsing response: $e");
      if (mounted) {
        setState(() {
          loading = false;
          hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    print("🧹 DistanceEtaWidget dispose called");
    _timeoutTimer?.cancel();
    socket?.dispose();
    print("[socket] 🔌 Socket disposed");
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    print("🎨 DistanceEtaWidget build | loading=$loading, error=$hasError");

    if (loading) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: theamcolor.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: theamcolor.withOpacity(0.2),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                color: theamcolor,
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(theamcolor),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Calculating route...',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                color: theamcolor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (hasError) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.orange.withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.info_outline,
              color: Colors.orange,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              'Route info unavailable',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                color: Colors.orange[800],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theamcolor.withOpacity(0.1),
            theamcolor.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theamcolor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoColumn(
            icon: Icons.route,
            label: 'Distance',
            value: distance ?? 'N/A',
          ),
          Container(
            width: 1,
            height: 40,
            color: theamcolor.withOpacity(0.2),
          ),
          _buildInfoColumn(
            icon: Icons.access_time,
            label: 'ETA',
            value: eta ?? 'N/A',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoColumn({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: theamcolor,
          size: 24,
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
            fontSize: 16,
            color: theamcolor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
