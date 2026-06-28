import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code/previous_history_controller.dart';
import 'package:poolpal/api_model/previous_history_model.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';

class LocationTile extends StatelessWidget {
  final PreviousHistoryModel data;

  const LocationTile({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.history,
            color: Colors.grey,
            size: 24,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontWeight: FontWeight.bold,
                    color: notifier.textColor,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.dropAddress,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 14,
                    color: notifier.isDark ? Colors.white : notifier.textColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          InkWell(
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(30),
                  ),
                ),
                builder: (BuildContext context) {
                  return AddFavoritePlaceBottomSheet(
                    data: data,
                  );
                },
              );
            },
            child: data.type.toLowerCase() == "home"
                ? const Icon(
                    Icons.home,
                    color: Colors.grey,
                  )
                : data.type.toLowerCase() == "office"
                    ? const Icon(
                        Icons.business,
                        color: Colors.grey,
                      )
                    : const Icon(
                        Icons.bookmark_border,
                        color: Colors.grey,
                      ),
          ),
        ],
      ),
    );
  }
}

class AddFavoritePlaceBottomSheet extends StatefulWidget {
  final PreviousHistoryModel data;
  const AddFavoritePlaceBottomSheet({super.key, required this.data});

  @override
  _AddFavoritePlaceBottomSheetState createState() =>
      _AddFavoritePlaceBottomSheetState();
}

class _AddFavoritePlaceBottomSheetState
    extends State<AddFavoritePlaceBottomSheet> {
  String? _selectedLocationType;
  final TextEditingController _placeNameController = TextEditingController();
  var decodeUid;
  var userid;

  final previousHistoryController = Get.find<PreviousHistoryController>();

  // Track if Home/Office already exist (excluding current item)
  bool _homeExists = false;
  bool _officeExists = false;

  @override
  initState() {
    super.initState();
    _selectedLocationType = widget.data.type;
    _checkExistingTypes();
    getdata();
  }

  void _checkExistingTypes() {
    // Check if Home or Office already exist in the history list
    // Exclude the current item from the check
    for (var item in previousHistoryController.historyList) {
      if (item.id != widget.data.id) {
        if (item.type.toLowerCase() == 'home') {
          _homeExists = true;
        } else if (item.type.toLowerCase() == 'office') {
          _officeExists = true;
        }
      }
    }

    // If current selection is Home/Office but it already exists elsewhere,
    // default to 'other'
    if (_selectedLocationType?.toLowerCase() == 'home' && _homeExists) {
      _selectedLocationType = 'other';
    } else if (_selectedLocationType?.toLowerCase() == 'office' && _officeExists) {
      _selectedLocationType = 'other';
    }
  }

  @override
  void dispose() {
    _placeNameController.dispose();
    super.dispose();
  }

  getdata() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");

    decodeUid = jsonDecode(uid!);

    userid = decodeUid['id'];
    print("****CounterBottomSheet*****:--- ($userid)");
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add Favorite Place',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              height: 1.02,
              letterSpacing: -0.55,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.data.subtitle,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: notifier.textColor,
                    height: 1.02,
                    letterSpacing: -0.55,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.data.dropAddress,
                  style: const TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 14,
                    color: Colors.black54,
                    height: 1.02,
                    letterSpacing: -0.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Store location as',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: notifier.textColor,
              height: 1.02,
              letterSpacing: -0.55,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Show Home only if it doesn't already exist OR if current item is Home
              if (!_homeExists || widget.data.type.toLowerCase() == 'home')
                _buildLocationTypeButton('Home', Icons.home),
              // Show Office only if it doesn't already exist OR if current item is Office
              if (!_officeExists || widget.data.type.toLowerCase() == 'office')
                _buildLocationTypeButton('Office', Icons.business),
              // Always show Other option
              _buildLocationTypeButton('other', null),
            ],
          ),
          // Custom place name field for "Other" type
          if (_selectedLocationType?.toLowerCase() == 'other') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _placeNameController,
              decoration: InputDecoration(
                hintText: 'Enter place name (e.g., Gym, School)',
                hintStyle: const TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  color: Colors.grey,
                  fontSize: 14,
                ),
                prefixIcon: const Icon(Icons.edit_location_alt, color: Colors.grey),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: GradientButton(
                onPressed: () async {
                  bool success =
                      await previousHistoryController.updateLocationType(
                    locationId: widget.data.id,
                    newType: _selectedLocationType ?? 'other',
                    placeName: _selectedLocationType?.toLowerCase() == 'other'
                        ? _placeNameController.text.trim()
                        : null,
                  );
                  if (success) {
                    previousHistoryController.getPreviousHistory(
                        uid: userid.toString());
                    Get.back();
                  }
                },
                text: 'Save',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationTypeButton(String type, IconData? icon) {
    final isSelected =
        _selectedLocationType!.toLowerCase() == type.toLowerCase();
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: OutlinedButton(
          onPressed: () {
            setState(() {
              _selectedLocationType = type;
              print('Selected Location Type: $_selectedLocationType');
            });
          },
          style: OutlinedButton.styleFrom(
            backgroundColor: isSelected ? Colors.red.shade50 : Colors.white,
            foregroundColor: isSelected ? Colors.red : Colors.grey,
            side: BorderSide(
              color: isSelected ? Colors.red : Colors.grey.shade300,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null)
                Icon(
                  icon,
                  size: 22,
                ),
              if (icon != null) const SizedBox(width: 8),
              Text(
                type,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: notifier.textColor,
                  height: 1.02,
                  letterSpacing: -0.55,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
