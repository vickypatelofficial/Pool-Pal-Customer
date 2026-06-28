import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/common_code/config.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/common_code/markers_const.dart';

class GoodsRideDetailsScreen extends StatefulWidget {
  const GoodsRideDetailsScreen({super.key});

  @override
  _GoodsRideDetailsScreenState createState() => _GoodsRideDetailsScreenState();
}

class _GoodsRideDetailsScreenState extends State<GoodsRideDetailsScreen> {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Booking PIN'),
                        Text(
                          '1234',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 18,
                              color: theamcolor,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 8),
                        )
                      ],
                    ),
                    _buildSectionTitle('Receiver Details'),
                    _buildDetailRow('Receiver name', 'Aravind'),
                    _buildDetailRow('Mobile number', '+91643765757'),
                    _buildDetailRow('Drop at', 'Home'),
                    SizedBox(height: 24),
                    _buildSectionTitle('Order Details'),
                    _buildDetailRow('Vehicle type', '2- Wheeler ( 20 kg )'),
                    _buildDetailRow('Hours/minutes', '0 hours 5 minutes'),
                    _buildDetailRow('Date & time', '10 :30 AM  12/07/2025'),
                    _buildDetailRow('Ride ID', 'PL23434585746546'),
                    SizedBox(height: 24),
                    _buildSectionTitle('Payment Details'),
                    _buildPaymentDetailRow('Ride fair', '₹45'),
                    _buildPaymentDetailRow('Coupon', '₹0'),
                    _buildPaymentDetailRow('Payment pay ( cash )', '₹45'),
                    SizedBox(height: 24),
                    Divider(color: Colors.grey[300]),
                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'I need support ?',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                        Text(
                          'Contact us',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              color: theamcolor,
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey[600]),
          ),
          Text(
            value,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            value,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
