import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/ride_option_content.dart';
import 'package:poolpal/app_screen/rider_matching_screen.dart';
import 'package:poolpal/app_screen/rider_on_the_way.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';

  class PriceSetterBottomSheet extends StatefulWidget {
  const PriceSetterBottomSheet({super.key});

  @override
  _PriceSetterBottomSheetState createState() => _PriceSetterBottomSheetState();
}

class _PriceSetterBottomSheetState extends State<PriceSetterBottomSheet> {
  int _selectedPrice = 50; // Initial selected price

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child:
      Container(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min, // Make column take minimum space
          children: [
            // Handle (Optional, for visual cue)
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
              margin: const EdgeInsets.only(bottom: 16.0),
            ),
            Text(
              'Set your Price',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.0),
            Text(
              'Raise the fare, income your chances',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 24.0),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildPriceChip(-20),
                  _buildPriceChip(-10),
                  _buildPriceChip(50, isDefault: true),
                  _buildPriceChip(10),
                  _buildPriceChip(20),
                ],
              ),
            ),
            SizedBox(height: 32.0),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    context,
                    label: 'Apply Coupon',
                    iconPath: 'assets/images/SealPercent.png',
                    onTap: () {
                      // _showApplyCouponBottomSheet(context);
                    },
                  ),
                ),
                const SizedBox(width: 15.0),
                Expanded(
                  child: _buildActionButton(
                    context,
                    label: 'Cash',
                    iconPath: 'assets/images/MoneyWavy.png',
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: false,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(20.0)),
                        ),
                        builder: (BuildContext context) {
                          return PaymentSelectionContent();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),

            Spacer(),
            GradientButton(
              text: 'Confirm',
              onPressed: () async {
                // Show first bottom sheet
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(30.0)),
                  ),
                  builder: (BuildContext context) {
                    // After 5 seconds, pop this and show next bottom sheet
                    Future.delayed(const Duration(seconds: 5), () {
                      Navigator.of(context).pop();

                      // Then show the second bottom sheet
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(30.0)),
                        ),
                        builder: (BuildContext context) {
                          return DraggableScrollableSheet(
                            initialChildSize: 0.75,
                            minChildSize: 0.4,
                            maxChildSize: 0.85,
                            expand: false,
                            builder: (_, scrollController) {
                              return CaptainOnTheWayScreen(
                                scrollController: scrollController,
                              );
                            },
                          );
                        },
                      );
                    });

                    return const RiderMatchingScreen();
                  },
                );
              },
              height: 50,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context,
      {required String label,
      required String iconPath,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 10.0),
        decoration: BoxDecoration(
          color: Colors.grey[200], // Light grey background
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Image.asset(
                  iconPath, // Your icon asset
                  height: 20,
                  width: 20,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 8.0),
                Text(
                  label,
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceChip(int price, {bool isDefault = false}) {
    bool isSelected = _selectedPrice == price;
    Color backgroundColor =
        isSelected ? theamcolor : theamcolor.withOpacity(0.1);
    Color textColor = isSelected ? Colors.black : Colors.black;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPrice = price;
        });
      },
      child: Container(
        margin: EdgeInsets.only(right: 8),
        // padding: EdgeInsets.all(8),
        width: 60, // You can adjust size
        height: 60,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          price > 0
              ? '+₹$price'
              : (price == 0 ? '₹$price' : '-₹${price.abs()}'),
          textAlign: TextAlign.center,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
