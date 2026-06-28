import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:poolpal/app_screen/car_pooling/view/ride_cancelled_car_pooling.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/common_code/markers_const.dart';
import 'package:poolpal/common_code/theme_data.dart';

class CarPoolingRideDetailsScreen extends StatefulWidget {
  const CarPoolingRideDetailsScreen({super.key});

  @override
  _CarPoolingRideDetailsScreenState createState() =>
      _CarPoolingRideDetailsScreenState();
}

class _CarPoolingRideDetailsScreenState
    extends State<CarPoolingRideDetailsScreen> {
  GoogleMapController? mapController;

  final LatLng source = LatLng(17.4375, 78.4456); // Green marker
  final LatLng destination = LatLng(17.4239, 78.4500); // Red marker

  Set<Marker> markers = {};
  Set<Polyline> polylines = {};

  String? _selectedReason;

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
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Container(
          margin: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios,
              color: Colors.black,
              size: 16,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        title: Text(
          '#25',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: [
          Container(
            margin: EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange, size: 18),
                SizedBox(width: 5),
                Text(
                  'Waiting for approval',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.orange, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.35,
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: LatLng(17.43, 78.447),
                zoom: 14,
              ),
              markers: markers,
              polylines: polylines,
              onMapCreated: (controller) => mapController = controller,
            ),
          ),
          Expanded(
            // bottom: 0,
            // left: 0,
            // right: 0,
            child: SingleChildScrollView(
              child: Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(25),
                    topRight: Radius.circular(25),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Fri, Aug 08,2025',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Cash ₹350.00',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Timestamps column
                          Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('15:30',
                                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                      fontWeight: FontWeight.bold)),
                              Text('17:30',
                                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(width: 10),

                          // Timeline visualization column
                          Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                margin: const EdgeInsets.only(bottom: 4),
                                decoration: const BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Expanded(
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 2,
                                      color: Colors.grey,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '2hrs',
                                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                            color: Colors.grey, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 12,
                                height: 12,
                                margin: const EdgeInsets.only(top: 4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),

                          // Location details column
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Peddamma talli temple',
                                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Shri Peddamma talli Devalayam,\nHyderabad, Telangana',
                                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                          color: Colors.grey),
                                    ),
                                  ],
                                ),
                                const SizedBox(
                                  height: 24,
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Madhapur Bus stand',
                                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Madhapur metro station, madhapur,\nTelangana',
                                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                          color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20),
                    Container(
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theamcolor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ride Details',
                            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 15),
                          _buildDetailRow(
                              Icons.person_outline, '1 seat', '₹350.00'),
                          SizedBox(height: 10),
                          _buildDetailRow(
                              Icons.payments_outlined, 'Payment mode', 'Cash'),
                          SizedBox(height: 10),
                          Text(
                            'Note : Pay in the car',
                            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                color: Colors.grey[700], fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20),
                    _buildProfileRow('Suresh Kumar', '4.5/ 6'),
                    SizedBox(height: 10),
                    _buildCarRow('Mahindra thar', 'Vehicle'),
                    SizedBox(height: 10),
                    Divider(color: Colors.grey[300]),
                    SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Other Passengers',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: theamcolor),
                        ),
                        Icon(Icons.arrow_forward, color: theamcolor),
                      ],
                    ),
                    SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'I need support ?',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Contact Us',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: theamcolor),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                builder: (BuildContext context) {
                  String? selectedReason = _selectedReason; // local copy

                  return StatefulBuilder(
                    builder: (BuildContext context, StateSetter setModalState) {
                      return _buildCancellationReasonsModal(
                          context, selectedReason, (value) {
                        setModalState(() => selectedReason = value);
                        setState(() => _selectedReason =
                            value); // update parent too if needed
                      });
                    },
                  );
                },
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Cancel ride',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.red, fontSize: 18),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildCancellationReasonsModal(
    BuildContext context,
    String? selectedReason,
    Function(String?) onReasonChanged,
  ) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          SizedBox(height: 20),
          Text(
            'Why do you cancel a Booking',
            style:
                TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 20),
          _buildReasonOption('Change in travel plans', 'Change in travel plans',
              selectedReason, onReasonChanged),
          _buildReasonOption('Driver not responding', 'Driver not responding',
              selectedReason, onReasonChanged),
          _buildReasonOption('Wrong pickup location', 'Wrong pickup location',
              selectedReason, onReasonChanged),
          _buildReasonOption('Trip time doesn\'t suit me',
              'Trip time doesn\'t suit me', selectedReason, onReasonChanged),
          _buildReasonOption('Emergency came up', 'Emergency came up',
              selectedReason, onReasonChanged),
          SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: GradientButton(
              onPressed: _selectedReason == null
                  ? null
                  : () {
                      // Handle 'Okay' button press
                      // For demonstration, navigate to the next screen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) =>
                                const RideCancelledCarPooling()),
                      );
                    },
              text: 'Okay',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReasonOption(String text, String value, String? selectedReason,
      Function(String?) onChanged) {
    return RadioListTile<String>(
      title: Text(text),
      value: value,
      groupValue: selectedReason,
      onChanged: onChanged,
      controlAffinity: ListTileControlAffinity.trailing,
      activeColor: theamcolor,
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.black),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16),
          ),
        ),
        Text(
          value,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontSize: 16,
              color: AppTheme.appColor,
              fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildProfileRow(String name, String rating) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 30,
          backgroundImage: NetworkImage(
              'https://i.pravatar.cc/150?img=3'), // Replace with actual image
        ),
        SizedBox(width: 10),
        Text(
          name,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Spacer(),
        Row(
          children: [
            Icon(Icons.star_border, color: Colors.grey, size: 20),
            Text(
              rating,
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCarRow(String name, String type) {
    return Row(
      children: [
        Image.asset(
          'assets/images/bike.png', // Replace with your image asset
          width: 50,
        ),
        SizedBox(width: 10),
        Text(
          name,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Spacer(),
        Text(
          type,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }
}
