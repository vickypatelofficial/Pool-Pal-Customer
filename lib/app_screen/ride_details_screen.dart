import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/common_code/config.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/common_code/markers_const.dart';

class RideDetailsScreen extends StatefulWidget {
  const RideDetailsScreen({super.key});

  @override
  _RideDetailsScreenState createState() => _RideDetailsScreenState();
}

class _RideDetailsScreenState extends State<RideDetailsScreen> {
  GoogleMapController? mapController;

  final LatLng source = LatLng(17.4375, 78.4456); // Green marker
  final LatLng destination = LatLng(17.4239, 78.4500); // Red marker

  Set<Marker> markers = {};
  Set<Polyline> polylines = {};

  @override
  void initState() {
    super.initState();
    _addMarkers();
    _getRoutePath();
  }

  void _addMarkers() {
    markers.addAll([
      Marker(
        markerId: MarkerId("source"),
        position: source,
        icon: pickupIconDescriptor!,
      ),
      Marker(
        markerId: MarkerId("destination"),
        position: destination,
        icon: dropIconDescriptor!,
      ),
    ]);
  }

  Future<void> _getRoutePath() async {
    PolylinePoints polylinePoints = PolylinePoints();
    PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(request: PolylineRequest(origin: PointLatLng(source.latitude, source.longitude), destination: PointLatLng(destination.latitude, destination.longitude), mode: TravelMode.driving), googleApiKey: Config.mapkey);

    if (result.points.isNotEmpty) {
      List<LatLng> path = result.points
          .map((point) => LatLng(point.latitude, point.longitude))
          .toList();

      setState(() {
        polylines.add(
          Polyline(
            polylineId: PolylineId("route"),
            color: Colors.blue,
            width: 5,
            points: path,
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.5,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: LatLng(17.43, 78.447),
                    zoom: 14,
                  ),
                  markers: markers,
                  polylines: polylines,
                  onMapCreated: (controller) => mapController = controller,
                ),
                Positioned(
                  top: 60,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(color: Colors.white),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            InkWell(
                                onTap: () {
                                  Get.back();
                                },
                                child: Icon(Icons.arrow_back_ios)),
                            SizedBox(
                              width: 16,
                            ),
                            Text("#25",
                                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                    fontSize: 20, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Image.asset(
                                "assets/images/SealCheck.png",
                                color: Colors.white,
                                height: 24,
                              ),
                              SizedBox(width: 8),
                              Text("Completed",
                                  style:
                                      TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.white)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // DraggableScrollableSheet(
                //   initialChildSize: 0.35,
                //   minChildSize: 0.25,
                //   maxChildSize: 0.6,
                //   builder: (context, scrollController) {
                //     return Container(
                //       padding: const EdgeInsets.symmetric(horizontal: 16),
                //       decoration: const BoxDecoration(
                //         color: Colors.white,
                //         borderRadius:
                //             BorderRadius.vertical(top: Radius.circular(20)),
                //         boxShadow: [
                //           BoxShadow(
                //             color: Colors.black26,
                //             blurRadius: 10,
                //             offset: Offset(0, -3),
                //           )
                //         ],
                //       ),
                //       child: ListView(
                //         controller: scrollController,
                //         children: [
                //           Center(
                //             child: Container(
                //               height: 5,
                //               width: 50,
                //               margin: EdgeInsets.only(bottom: 10),
                //               decoration: BoxDecoration(
                //                 color: Colors.grey[300],
                //                 borderRadius: BorderRadius.circular(10),
                //               ),
                //             ),
                //           ),
                //           SizedBox(
                //             height: 16,
                //           ),
                //           Text("Ride Details",
                //               style: TextStyle(
                      // fontFamily: AppFonts.fontFamily,
                //                   fontSize: 16.sp, fontWeight: FontWeight.bold)),
                //           SizedBox(height: 8),
                //           _infoRow("Vehicle type", "Bike"),
                //           _infoRow("Hours/minutes", "0 hours 5 minutes"),
                //           _infoRow("Date & time", "10:30 AM  12/07/2025"),
                //           SizedBox(height: 16),
                //           Text("Payment Details",
                //               style: TextStyle(
                      // fontFamily: AppFonts.fontFamily,
                //                   fontSize: 16.sp, fontWeight: FontWeight.bold)),
                //           SizedBox(height: 8),
                //           _infoRow("Ride fair", "₹45"),
                //           _infoRow("Coupon", "₹0"),
                //           _infoRow("Platform fee", "₹6"),
                //           _infoRow("Wallet", "-₹10"),
                //           _infoRow("Payment pay (cash)", "₹41"),
                //           SizedBox(height: 24),
                //           GradientButton(
                //             text: 'Invoice',
                //             onPressed: () {},
                //             height: 50,
                //           ),
                //         ],
                //       ),
                //     );
                //   },
                // ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, -3),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    const SizedBox(
                      height: 16,
                    ),
                    Center(
                      child: Container(
                        height: 5,
                        width: 50,
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    Text("Ride Details",
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 16.sp, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    _infoRow("Vehicle type", "Bike"),
                    _infoRow("Hours/minutes", "0 hours 5 minutes"),
                    _infoRow("Date & time", "10:30 AM  12/07/2025"),
                    SizedBox(height: 16),
                    Text("Payment Details",
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 16.sp, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    _infoRow("Ride fair", "₹45"),
                    _infoRow("Coupon", "₹0"),
                    _infoRow("Platform fee", "₹6"),
                    _infoRow("Wallet", "-₹10"),
                    _infoRow("Payment pay (cash)", "₹41"),
                    SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: GradientButton(
            text: 'Invoice',
            onPressed: () {},
            height: 50,
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontWeight: FontWeight.w400, fontSize: 14.sp)),
          Text(value,
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontWeight: FontWeight.bold, fontSize: 14.sp)),
        ],
      ),
    );
  }
}
