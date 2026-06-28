import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/rider_matching_screen.dart';
import 'package:poolpal/app_screen/rider_on_the_way.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';

class GoodsRideOptionsWidget extends StatefulWidget {
  const GoodsRideOptionsWidget({super.key});

  @override
  State<GoodsRideOptionsWidget> createState() => _GoodsRideOptionsWidgetState();
}

class _GoodsRideOptionsWidgetState extends State<GoodsRideOptionsWidget> {
  // Simple state to manage selected ride option (optional, but good practice)
  int? _selectedRideIndex;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // Use SingleChildScrollView to allow content to scroll if it overflows
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min, // Sheet takes minimum vertical space
          crossAxisAlignment:
              CrossAxisAlignment.stretch, // Children stretch horizontally
          children: [
            // Handle/Grabber
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16.0),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            SizedBox(
              height: 8.h,
            ),
            // Ride Options List
            _buildRideOption(
              context,
              index: 0,
              imagePath: 'assets/images/bike.png',
              type: 'Parcel',
              dropTime: '5:30',
              price: '₹45',
              count: 1,
              isSelected: _selectedRideIndex == 0,
              onTap: (index) => setState(() => _selectedRideIndex = index),
            ),
            _buildRideOption(
              context,
              index: 1,
              imagePath: 'assets/images/bike.png',
              type: '2- Wheeler (20 kg)',
              dropTime: '5:30',
              price: '₹45',
              count: 1,
              isSelected: _selectedRideIndex == 1,
              onTap: (index) => setState(() => _selectedRideIndex = index),
            ),
            _buildRideOption(
              context,
              index: 2,
              imagePath: 'assets/images/bike.png',
              type: 'Mini 3W (50 kg)',
              dropTime: '5:30',
              price: '₹45',
              count: 3,
              isSelected: _selectedRideIndex == 2,
              onTap: (index) => setState(() => _selectedRideIndex = index),
            ),
            _buildRideOption(
              context,
              index: 3,
              imagePath: 'assets/images/bike.png',
              type: '8 ft (1200 kg)',
              dropTime: '5:30',
              price: '₹45',
              count: 4,
              isSelected: _selectedRideIndex == 3,
              onTap: (index) => setState(() => _selectedRideIndex = index),
            ),
            _buildRideOption(
              context,
              index: 4,
              imagePath: 'assets/images/bike.png',
              type: '9 ft (1700 kg)',
              dropTime: '5:30',
              price: '₹45',
              count: 4,
              isSelected: _selectedRideIndex == 4,
              onTap: (index) => setState(() => _selectedRideIndex = index),
            ),
            _buildRideOption(
              context,
              index: 5,
              imagePath: 'assets/images/bike.png',
              type: '14 ft (3500 kg)',
              dropTime: '5:30',
              count: 6,
              price: '₹45',
              isSelected: _selectedRideIndex == 5,
              onTap: (index) => setState(() => _selectedRideIndex = index),
            ),
            _buildRideOption(
              context,
              index: 6,
              imagePath: 'assets/images/bike.png',
              type: '17ft (6000 kg)',
              dropTime: '5:30',
              price: '₹45',
              count: 6,
              isSelected: _selectedRideIndex == 6,
              onTap: (index) => setState(() => _selectedRideIndex = index),
            ),

            const SizedBox(height: 20.0),

            // Apply Coupon and Cash buttons
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    context,
                    label: 'Apply Coupon',
                    iconPath: 'assets/images/SealPercent.png',
                    onTap: () {
                      _showApplyCouponBottomSheet(context);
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
            const SizedBox(height: 20.0),

            // Book a ride button
            GradientButton(
              text: 'Book a ride',
              onPressed: () {
                // showModalBottomSheet(
                //   context: context,
                //   showDragHandle: false,
                //   isScrollControlled: true,
                //   shape: const RoundedRectangleBorder(
                //     borderRadius:
                //         BorderRadius.vertical(top: Radius.circular(30.0)),
                //   ),
                //   builder: (BuildContext context) {
                //     return DraggableScrollableSheet(
                //       initialChildSize: 0.5, // 75% of the screen height
                //       minChildSize: 0.4,
                //       maxChildSize: 0.85,
                //       expand: false,
                //       builder: (_, scrollController) {
                //         return const AddReceiverDetailsBottomSheet();
                //       },
                //     );
                //   },
                // );

                // showModalBottomSheet(
                //   context: context,
                //   isScrollControlled:
                //       true,
                //   shape: const RoundedRectangleBorder(
                //     borderRadius:
                //         BorderRadius.vertical(top: Radius.circular(30.0)),
                //   ),
                //   builder: (BuildContext context) {
                //     return const RiderMatchingScreen();
                //   },
                // );
              },
              height: 50,
            ),

            const SizedBox(height: 20.0), // Padding at the bottom of the sheet
          ],
        ),
      ),
    );
  }

  // Helper method to build each ride option row
  Widget _buildRideOption(
    BuildContext context, {
    required int index,
    required int count,
    required String imagePath,
    required String type,
    required String dropTime,
    required String price,
    required bool isSelected,
    required ValueChanged<int> onTap,
  }) {
    return GestureDetector(
      onTap: () => onTap(index),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 0.0),
        padding: isSelected
            ? const EdgeInsets.all(16)
            : const EdgeInsets.only(bottom: 16.0),
        decoration: BoxDecoration(
          color: isSelected ? theamcolor.withAlpha(50) : Colors.transparent,
          borderRadius: BorderRadius.circular(10.0),
          border:
              isSelected ? Border.all(color: theamcolor, width: 1.5) : null,
        ),
        child: Row(
          children: [
            // Arrival time text
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Arrival in 2mins',
                  style: GoogleFonts.inter(
                    fontSize: 12.sp,
                    color: Colors.green[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    Image.asset(
                      imagePath,
                      height: 42,
                      width: 49,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          type,
                          style: GoogleFonts.inter(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              'Drop at $dropTime',
                              style: GoogleFonts.inter(
                                fontSize: 14.0,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                // color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(), // Pushes price to the right
            Text(
              price,
              style: GoogleFonts.inter(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method for "Apply Coupon" and "Cash" buttons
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
                  style: GoogleFonts.roboto(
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

  // Function to show the Apply Coupon bottom sheet
  // The corrected function to show the bottom sheet.
  void _showApplyCouponBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      // isScrollControlled is important for the keyboard to push the sheet up.
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (BuildContext context) {
        // Use a SafeArea to ensure the content is not obscured by system UI.
        return SafeArea(
          // Padding to handle the keyboard pushing the sheet up.
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: SingleChildScrollView(
                // Added SingleChildScrollView to prevent overflow
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min, // Sheet takes minimum vertical space.
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Handle/Grabber
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16.0),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Title
                    Text(
                      'Apply Coupons',
                      style: GoogleFonts.roboto(
                        fontSize: 20.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 25.0),

                    // Coupon Code Input Field with an 'Apply' button inside.
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Enter Coupons code',
                        hintStyle: GoogleFonts.roboto(color: Colors.grey[500]),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide:
                              BorderSide(color: Colors.grey[300]!, width: 1.0),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide:
                              BorderSide(color: Colors.grey[300]!, width: 1.0),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide: BorderSide(
                              color: Colors.blue.shade700, width: 2.0),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 14.0, horizontal: 16.0),
                        // This adds the "Apply" button inside the text field.
                        suffixIcon: Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: TextButton(
                            onPressed: () {
                              // Action for applying the code.
                              Navigator.pop(context); // Close the sheet.
                            },
                            child: Text(
                              'Apply',
                              style: GoogleFonts.roboto(
                                  color: theamcolor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                      keyboardType: TextInputType.text,
                      style: GoogleFonts.roboto(
                          fontSize: 16.0, color: Colors.black),
                    ),

                    const SizedBox(height: 30.0),

                    // Offers section
                    Text(
                      'Offers',
                      style: GoogleFonts.roboto(
                        fontSize: 20.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 16.0),

                    // List of offer cards
                    _buildCouponCard(context),
                    const SizedBox(height: 16.0),
                    _buildCouponCard(context),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // A helper function to build a single coupon card widget.
  Widget _buildCouponCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '20% OFF',
                style: GoogleFonts.roboto(
                  fontSize: 20.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                'On First Ride Booking',
                style: GoogleFonts.roboto(
                  fontSize: 20.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16.0),
              Text(
                'Available until 22 MARCH 2025',
                style: GoogleFonts.roboto(
                  fontSize: 12.0,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          // Apply button for the offer card.
          TextButton(
            onPressed: () {
              // Action for applying the offer.
              Navigator.pop(context); // Close the sheet.
            },
            child: Text(
              'Apply',
              style: GoogleFonts.roboto(
                  color: theamcolor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

enum PaymentMethod { cash, payAtDrop, wallet }

// Widget to hold the content of your bottom sheet for payment selection
class PaymentSelectionContent extends StatefulWidget {
  const PaymentSelectionContent({super.key});

  @override
  State<PaymentSelectionContent> createState() =>
      _PaymentSelectionContentState();
}

class _PaymentSelectionContentState extends State<PaymentSelectionContent> {
  PaymentMethod? _selectedPaymentMethod =
      PaymentMethod.cash; // Default selected

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min, // Sheet takes minimum vertical space
        crossAxisAlignment:
            CrossAxisAlignment.stretch, // Children stretch horizontally
        children: [
          // Handle/Grabber
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16.0),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Title
          Text(
            'Select your Payment',
            style: GoogleFonts.roboto(
              fontSize: 20.0,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 25.0),

          // Payment Options
          _buildPaymentOption(
            PaymentMethod.cash,
            'Cash',
            'Pay with cash',
            'assets/images/cash_hand.png',
          ),
          _buildPaymentOption(
            PaymentMethod.payAtDrop,
            'Pay at drop',
            'Pay using QR Code',
            'assets/images/qrcode.png',
          ),
          _buildPaymentOption(
            PaymentMethod.wallet,
            'Wallet',
            'Balance ₹500',
            'assets/images/qrcode.png',
          ),

          const SizedBox(height: 30.0),

          // Done Button
          GradientButton(
            text: 'Done',
            onPressed: () {
              Get.back();
            },
            height: 50,
          ),
          const SizedBox(height: 20.0), // Padding at the bottom
        ],
      ),
    );
  }

  // Helper method to build each payment option row
  Widget _buildPaymentOption(
    PaymentMethod method,
    String title,
    String subtitle,
    String iconPath,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedPaymentMethod = method;
          });
        },
        child: Row(
          children: [
            Image.asset(
              iconPath,
              height: 28, // Adjust icon size
              width: 28,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 15.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.roboto(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.roboto(
                      fontSize: 14.0,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Radio<PaymentMethod>(
              value: method,
              groupValue: _selectedPaymentMethod,
              onChanged: (PaymentMethod? newValue) {
                setState(() {
                  _selectedPaymentMethod = newValue;
                });
              },
              activeColor: theamcolor,
            ),
          ],
        ),
      ),
    );
  }
}

// class AddReceiverDetailsBottomSheet extends StatefulWidget {
//   const AddReceiverDetailsBottomSheet({super.key});

//   @override
//   _AddReceiverDetailsBottomSheetState createState() =>
//       _AddReceiverDetailsBottomSheetState();
// }

// class _AddReceiverDetailsBottomSheetState
//     extends State<AddReceiverDetailsBottomSheet> {
//   bool _saveInformation = false;

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: EdgeInsets.only(
//         left: 20,
//         right: 20,
//         top: 20,
//         bottom: MediaQuery.of(context).viewInsets.bottom + 20,
//       ),
//       child: SingleChildScrollView(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'Add Details',
//               style: GoogleFonts.roboto(
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const SizedBox(height: 24),
//             Text(
//               'Receiver\'s Name',
//               style: GoogleFonts.roboto(
//                 fontSize: 16,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//             const SizedBox(height: 8),
//             TextFormField(
//               decoration: InputDecoration(
//                 hintText: 'Enter Receiver\'s Name',
//                 filled: true,
//                 fillColor: Colors.grey[200],
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(10),
//                   borderSide: BorderSide.none,
//                 ),
//               ),
//             ),
//             const SizedBox(height: 16),
//             Text(
//               'Mobile number',
//               style: GoogleFonts.roboto(
//                 fontSize: 16,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//             const SizedBox(height: 8),
//             TextFormField(
//               keyboardType: TextInputType.phone,
//               decoration: InputDecoration(
//                 hintText: 'Enter Mobile number',
//                 filled: true,
//                 fillColor: Colors.grey[200],
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(10),
//                   borderSide: BorderSide.none,
//                 ),
//               ),
//             ),
//             const SizedBox(height: 16),
//             Row(
//               children: [
//                 Checkbox(
//                   value: _saveInformation,
//                   onChanged: (bool? newValue) {
//                     setState(() {
//                       _saveInformation = newValue ?? false;
//                     });
//                   },
//                   activeColor: Colors.red,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(4),
//                   ),
//                 ),
//                 Text(
//                   'Save this information',
//                   style: GoogleFonts.roboto(fontSize: 16),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 24),
//             SizedBox(
//               width: double.infinity,
//               child: GradientButton(
//                 onPressed: () {
//                   // showModalBottomSheet(
//                   //   context: context,
//                   //   isScrollControlled: true,
//                   //   shape: const RoundedRectangleBorder(
//                   //     borderRadius:
//                   //         BorderRadius.vertical(top: Radius.circular(30.0)),
//                   //   ),
//                   //   builder: (BuildContext context) {
//                   //     // After 5 seconds, pop this and show next bottom sheet
//                   //     // Future.delayed(const Duration(seconds: 5), () {
//                   //     //   Navigator.of(context).pop();

//                   //     //   // Then show the second bottom sheet
//                   //     //   showModalBottomSheet(
//                   //     //     context: context,
//                   //     //     isScrollControlled: true,
//                   //     //     showDragHandle: true,
//                   //     //     shape: const RoundedRectangleBorder(
//                   //     //       borderRadius:
//                   //     //           BorderRadius.vertical(top: Radius.circular(30.0)),
//                   //     //     ),
//                   //     //     builder: (BuildContext context) {
//                   //     //       return DraggableScrollableSheet(
//                   //     //         initialChildSize: 0.75,
//                   //     //         minChildSize: 0.4,
//                   //     //         maxChildSize: 0.85,
//                   //     //         expand: false,
//                   //     //         builder: (_, scrollController) {
//                   //     //           return CaptainOnTheWayScreen(
//                   //     //             scrollController: scrollController,
//                   //     //           );
//                   //     //         },
//                   //     //       );
//                   //     //     },
//                   //     //   );
//                   //     // });

//                   //     return const RiderMatchingScreen();
//                   //   },
//                   // );
//                 },
//                 text: 'Confirm',
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
