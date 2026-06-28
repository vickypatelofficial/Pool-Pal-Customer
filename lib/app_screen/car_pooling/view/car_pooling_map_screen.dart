import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';

class CarPoolingMapScreen extends StatefulWidget {
  final String locationType; // "pickup" or "drop"
  const CarPoolingMapScreen({super.key, required this.locationType});

  @override
  _CarPoolingMapScreenState createState() => _CarPoolingMapScreenState();
}

class _CarPoolingMapScreenState extends State<CarPoolingMapScreen> {
  GoogleMapController? mapController;
  LatLng selectedLatLng = const LatLng(17.385044, 78.486671); // Default Hyderabad

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Select ${widget.locationType} location"),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () async {
              // Reverse geocode the selected LatLng
              List<Placemark> placemarks = await placemarkFromCoordinates(
                selectedLatLng.latitude,
                selectedLatLng.longitude,
              );
              String address = "${placemarks.first.name}, "
                  "${placemarks.first.locality}, "
                  "${placemarks.first.administrativeArea}";

              Navigator.pop(context, address); // Pass back the address
            },
          ),
        ],
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(target: selectedLatLng, zoom: 14),
        onMapCreated: (GoogleMapController controller) {
          mapController = controller;
        },
        onTap: (LatLng tappedLatLng) {
          setState(() {
            selectedLatLng = tappedLatLng;
          });
        },
        markers: {
          Marker(
            markerId: const MarkerId("selected"),
            position: selectedLatLng,
            draggable: true,
            onDragEnd: (LatLng newPos) {
              setState(() {
                selectedLatLng = newPos;
              });
            },
          )
        },
      ),
    );
  }
}
