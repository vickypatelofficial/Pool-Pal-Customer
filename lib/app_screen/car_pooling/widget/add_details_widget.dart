import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:poolpal/app_screen/car_pooling/controller/car_pooling_search_controller.dart';
import 'package:poolpal/app_screen/car_pooling/view/car_pooling_map_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import '../view/car_pooling_search_screen.dart';

class AddDetailsBottomSheet extends StatefulWidget {
  const AddDetailsBottomSheet({super.key});

  @override
  _AddDetailsBottomSheetState createState() => _AddDetailsBottomSheetState();
}

class _AddDetailsBottomSheetState extends State<AddDetailsBottomSheet> {
  String selectedVehicle = 'car';
  final carPoolingSearchController = Get.put(CarPoolingSearchController());

  final TextEditingController dateController = TextEditingController();
  final TextEditingController passengerController = TextEditingController();

  String pickupLocation = "Fetching current location...";
  String dropLocation = "Select your drop location";

  @override
  void initState() {
    super.initState();
    dateController.text = _formatDate(DateTime.now());
    carPoolingSearchController.selectedDate.value = DateTime.now();
    _setCurrentLocation();
  }

  Future<void> _setCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => pickupLocation = "Location services disabled");
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => pickupLocation = "Location permission denied");
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => pickupLocation = "Location permission permanently denied");
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.bestForNavigation,
    );

    List<Placemark> placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isNotEmpty) {
      Placemark place = placemarks.first;
      setState(() {
        pickupLocation =
            "${place.name}, ${place.locality}, ${place.administrativeArea}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Add Details',
              style:
                  TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _buildLocationInputsWithTimeline(),
            const SizedBox(height: 20),
            _buildDateField(),
            const SizedBox(height: 10),
            _buildPassengerField(),
            const SizedBox(height: 20),
            Text(
              'Select vehicle',
              style:
                  TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _buildVehicleSelection(),
            const SizedBox(height: 20),
            GradientButton(
              text: "Search",
              onPressed: () {
                Get.to(() => const CarPoolingSearchScreen());
              },
              icon: Icons.search,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationInputsWithTimeline() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: const BoxDecoration(
                      color: Colors.green, shape: BoxShape.circle)),
              SizedBox(
                height: 68,
                child: Stack(
                    alignment: Alignment.center,
                    children: [Container(width: 2, color: Colors.black)]),
              ),
              Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 16),
                  decoration: const BoxDecoration(
                      color: Colors.redAccent, shape: BoxShape.circle)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 9,
          child: Column(
            children: [
              GestureDetector(
                onTap: () async {
                  final selectedLocation = await Get.to(
                    () => const CarPoolingMapScreen(locationType: "pickup"),
                  );
                  if (selectedLocation != null) {
                    setState(() => pickupLocation = selectedLocation);
                  }
                },
                child: _buildLocationInput(pickupLocation),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    String temp = pickupLocation;
                    pickupLocation = dropLocation;
                    dropLocation = temp;
                  });
                },
                child: Container(
                  width: 30,
                  height: 30,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.swap_vert, color: Colors.blue, size: 20),
                ),
              ),
              GestureDetector(
                onTap: () async {
                  final selectedLocation = await Get.to(
                    () => const CarPoolingMapScreen(locationType: "drop"),
                  );
                  if (selectedLocation != null) {
                    setState(() => dropLocation = selectedLocation);
                  }
                },
                child: _buildLocationInput(dropLocation),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLocationInput(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.close, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildDateField() {
    return TextField(
      controller: dateController,
      readOnly: true,
      decoration: InputDecoration(
        hintText: "Select Date",
        suffixIcon: const Icon(Icons.calendar_today, color: Colors.black),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        fillColor: Colors.grey[200],
      ),
      onTap: () async {
        DateTime? picked = await showDatePicker(
          context: context,
          initialDate: carPoolingSearchController.selectedDate.value,
          firstDate: DateTime.now(),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          dateController.text = _formatDate(picked);
          carPoolingSearchController.selectedDate.value = picked;
        }
      },
    );
  }

  Widget _buildPassengerField() {
    return TextField(
      controller: passengerController,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        hintText: "Enter Passengers capacity",
        suffixIcon: const Icon(Icons.people, color: Colors.black),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        fillColor: Colors.grey[200],
      ),
    );
  }

  Widget _buildVehicleSelection() {
    return SizedBox(
      height: 90,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildVehicleOption('Bike', 'bike', Icons.motorcycle),
          _buildVehicleOption('Car', 'car', Icons.directions_car),
          _buildVehicleOption('Bike', 'bike2', Icons.motorcycle),
          _buildVehicleOption('Car', 'car2', Icons.directions_car),
        ],
      ),
    );
  }

  Widget _buildVehicleOption(String label, String value, IconData icon) {
    bool isSelected = selectedVehicle == value;
    return GestureDetector(
      onTap: () => setState(() => selectedVehicle = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: isSelected ?theamcolor.withOpacity(0.3) : Colors.grey.shade200,
          border: Border.all(
            color: isSelected ? theamcolor : Colors.grey.shade300,
          ),
        ),
        child: Column(
          children: [
            Image.asset(
              "assets/images/bike.png",
              height: 47,
            ),
            const SizedBox(height: 5),
            Text(label, style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.black)),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return "${_getWeekday(date.weekday)}, ${_getMonth(date.month)} ${date.day}, ${date.year}";
  }

  String _getWeekday(int day) {
    const days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    return days[day - 1];
  }

  String _getMonth(int month) {
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec"
    ];
    return months[month - 1];
  }
}
