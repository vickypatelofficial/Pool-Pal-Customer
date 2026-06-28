import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/api_code/favorite_place_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;

class SaveAddressScreen extends StatefulWidget {
  final String placeName;
  final String address;
  final double latitude;
  final double longitude;

  const SaveAddressScreen({
    super.key,
    required this.placeName,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  @override
  State<SaveAddressScreen> createState() => _SaveAddressScreenState();
}

class _SaveAddressScreenState extends State<SaveAddressScreen> {
  final TextEditingController _placeNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  GoogleMapController? mapController;
  String selectedTag = "home"; // home, office, others
  var decodeUid;
  var userid;
  bool isLoading = false;

  final FavoritePlaceController _favoriteController =
      Get.put(FavoritePlaceController());

  @override
  void initState() {
    super.initState();
    _placeNameController.text = widget.placeName;
    _addressController.text = widget.address;
    _getUserData();
  }

  _getUserData() async {
    try {
      SharedPreferences preferences = await SharedPreferences.getInstance();
      var uid = preferences.getString("userLogin");
      if (uid != null && uid.isNotEmpty) {
        decodeUid = jsonDecode(uid);
        userid = decodeUid["id"];
        debugPrint("📌 User ID loaded: $userid");
        if (mounted) {
          setState(() {});
        }
      } else {
        debugPrint("⚠️ No user login data found in SharedPreferences");
      }
    } catch (e) {
      debugPrint("❌ Error loading user data: $e");
    }
  }

  @override
  void dispose() {
    _placeNameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _savePlace() async {
    if (_placeNameController.text.trim().isEmpty) {
      showAppToast("Please enter a place name".tr);
      return;
    }

    if (userid == null || userid.toString().isEmpty) {
      showAppToast("Please login to save a place".tr);
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final String customerId = userid.toString();
      final String subtitle = _placeNameController.text.trim();
      final String address = _addressController.text.trim().isEmpty
          ? widget.address
          : _addressController.text.trim();
      final String dropLat = widget.latitude.toString();
      final String dropLon = widget.longitude.toString();

      bool success = await _favoriteController.addCustomerLocationStore(
        cId: customerId,
        subtitle: subtitle,
        dropLon: dropLon,
        dropLat: dropLat,
        dropAddress: address,
        type: selectedTag,
        placeName: subtitle,
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      if (success) {
        Get.back(); // Pop Save Address screen
        Get.back(); // Pop Search Location screen
      }
    } catch (e) {
      debugPrint("Error saving place: $e");
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        showAppToast("Error: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Map at top (45% of screen)
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.95,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(widget.latitude, widget.longitude),
                zoom: 15,
              ),
              markers: {
                Marker(
                  markerId: const MarkerId("selected_location"),
                  position: LatLng(widget.latitude, widget.longitude),
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueOrange),
                ),
              },
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              onMapCreated: (GoogleMapController controller) {
                mapController = controller;
              },
            ),
          ),

          // Save Address Form Card
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Title
                    Text(
                      "Save Address".tr,
                      style: const TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Address Display with location icon
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.location_on,
                              color: Colors.orange, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.placeName,
                                style: const TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.address,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Place Name Input
                    Text(
                      "Place Name".tr,
                      style: const TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _placeNameController,
                      decoration: InputDecoration(
                        hintText: "e.g. Mom's House".tr,
                        hintStyle: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 14,
                          color: Colors.grey.shade400,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Choose Tag
                    Text(
                      "Choose Tag".tr,
                      style: const TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _tagButton(
                          icon: Icons.home,
                          label: "Home".tr,
                          tag: "home",
                          isSelected: selectedTag == "home",
                        ),
                        const SizedBox(width: 10),
                        _tagButton(
                          icon: Icons.business,
                          label: "Office".tr,
                          tag: "office",
                          isSelected: selectedTag == "office",
                        ),
                        const SizedBox(width: 10),
                        _tagButton(
                          icon: Icons.location_on,
                          label: "Others".tr,
                          tag: "others",
                          isSelected: selectedTag == "others",
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Save Place Button
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theamcolor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: isLoading ? null : _savePlace,
                        child: isLoading
                            ? const PleaseWaitWidget(
                                textColor: Colors.white,
                                fontSize: 15,
                              )
                            : Text(
                                "Save Place".tr,
                                style: const TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xff1F2937),
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),

          // Back button overlay
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        spreadRadius: 1,
                      )
                    ],
                  ),
                  child: const Icon(Icons.arrow_back_ios_new,
                      size: 18, color: Colors.black),
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tagButton({
    required IconData icon,
    required String label,
    required String tag,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          selectedTag = tag;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orange : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.orange : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey.shade600,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
