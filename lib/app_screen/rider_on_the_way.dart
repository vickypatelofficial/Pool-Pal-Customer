import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/app_screen/chat_screen.dart';
import 'package:poolpal/app_screen/ride_completion_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';

class CaptainOnTheWayScreen extends StatefulWidget {
  final ScrollController scrollController;
  const CaptainOnTheWayScreen({super.key, required this.scrollController});

  @override
  State<CaptainOnTheWayScreen> createState() => _CaptainOnTheWayScreenState();
}

class _CaptainOnTheWayScreenState extends State<CaptainOnTheWayScreen> {
  bool _isTripDetailsExpanded = true;
  int? _selectedTipAmount; // For the tip selection buttons

  @override
  void initState() {
    super.initState();

    Future.delayed(Duration(seconds: 10), () {
      Get.to(() => const RideCompletionScreen());
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: widget.scrollController,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Center(
          //   child: Container(
          //     width: 40,
          //     height: 4,
          //     margin: const EdgeInsets.only(bottom: 16.0),
          //     decoration: BoxDecoration(
          //       color: Colors.grey[300],
          //       borderRadius: BorderRadius.circular(2),
          //     ),
          //   ),
          // ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () {
                      Get.to(() => const RideCompletionScreen());
                    },
                    child: Text(
                      'Partner on the way'.tr,
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 20.sp, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    '00:01:34',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                ],
              ),
              SizedBox(height: 10.h),
              Text(
                'Nearby 500 m',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16.sp, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Start your order with PIN'.tr,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Row(
                    children: [
                      _buildPinDigitBox('4'),
                      _buildPinDigitBox('7'),
                      _buildPinDigitBox('9'),
                      _buildPinDigitBox('7'),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              // Captain details card
              _buildCaptainDetailsCard(),
            ],
          ),
          SizedBox(height: 16.h),

          // Trip Details Section (Expandable)
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Column(
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isTripDetailsExpanded = !_isTripDetailsExpanded;
                    });
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Trip Details'.tr,
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Icon(
                        _isTripDetailsExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
                if (_isTripDetailsExpanded) ...[
                  const SizedBox(height: 15.0),
                  _buildLocationRow(
                    dotColor: Colors.green,
                    label: 'Pickup from'.tr,
                    address:
                        'Shri Peddamma talli Devalayam, Hyderabad, Telangana',
                  ),
                  const SizedBox(height: 15.0),
                  _buildLocationRow(
                    dotColor: Colors.red,
                    label: 'Drop to'.tr,
                    address: 'Madhapur metro station, madhapur, Telangana',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16.0),

          // Payment Section
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Payment'.tr,
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 15.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Price'.tr,
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 16.0, fontWeight: FontWeight.w400),
                    ),
                    Text(
                      '₹45',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                        fontSize: 15.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10.0), // Spacing below price
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/cash_hand.png',
                          height: 24,
                          width: 24,
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(width: 8.0),
                        Text(
                          'Cash',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                          color: theamcolor.withOpacity(0.1),
                          // gradient: const LinearGradient(
                          //   colors: [
                          //     Color(0xFF2A59FF),
                          //     Color(
                          //         0xFF94A6E6), // lighter shade for nice gradient
                          //   ],
                          //   begin: Alignment.topCenter,
                          //   end: Alignment.bottomCenter,
                          // ),
                          borderRadius: BorderRadius.circular(8.0),
                          border: Border.all(color: theamcolor)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: GestureDetector(
                        onTap: () {
                          print('Change mode tapped!');
                          // Logic to change payment mode
                        },
                        child: Text(
                          'Change mode'.tr,
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            color: theamcolor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // const SizedBox(height: 16.0),

          // Add Tip Section
          // Container(
          //   padding: const EdgeInsets.all(16.0),
          //   decoration: BoxDecoration(
          //     color: Colors.white,
          //     borderRadius: BorderRadius.circular(12.0),
          //   ),
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       Row(
          //         children: [
          //           Image.asset(
          //             "assets/images/tip_image.png",
          //             width: 52,
          //             height: 52,
          //           ),
          //           const SizedBox(width: 10.0),
          //           Expanded(
          //             child: Column(
          //               crossAxisAlignment: CrossAxisAlignment.start,
          //               children: [
          //                 Text(
          //                   'Add tip',
          //                   style: TextStyle(
                      // fontFamily: AppFonts.fontFamily,
          //                     fontSize: 16.0,
          //                     fontWeight: FontWeight.bold,
          //                     color: Colors.black,
          //                   ),
          //                 ),
          //                 const SizedBox(height: 8.0),
          //                 Text(
          //                   'Every tip helps! 100% goes to your ride partner.',
          //                   style: TextStyle(
                      // fontFamily: AppFonts.fontFamily,
          //                     fontSize: 12.sp,
          //                   ),
          //                 ),
          //               ],
          //             ),
          //           ),
          //         ],
          //       ),
          //       const SizedBox(height: 15.0),
          //       Row(
          //         mainAxisAlignment: MainAxisAlignment.start,
          //         children: [
          //           _buildTipButton(context, 10),
          //           SizedBox(
          //             width: 16.w,
          //           ),
          //           _buildTipButton(context, 20),
          //           SizedBox(
          //             width: 16.w,
          //           ),
          //           _buildTipButton(context, 30),
          //           SizedBox(
          //             width: 16.w,
          //           ),
          //           _buildTipButton(context, 40),
          //         ],
          //       ),
          //     ],
          //   ),
          // ),
          const SizedBox(height: 16.0),

          // Partner Details Section
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    ClipOval(
                      child: Image.network(
                        'https://tse2.mm.bing.net/th/id/OIP.0w9Ot94P5KyfeNvkvkUEjwHaE8?r=0&rs=1&pid=ImgDetMain&o=7&rm=3', // Reusing captain image from above
                        height: 52,
                        width: 52,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 15.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Partner Suresh kumar',
                            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Our partner will speak in Telegu, English',
                            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 18.h),
                Row(
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/Star.png',
                          height: 24,
                          width: 24,
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '2.5 Rating',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 14.sp,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/Motorcycle.png',
                          height: 24,
                          width: 24,
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '5 trips',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 14.sp,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),

          // Cancel ride button
          InkWell(
            onTap: () {
              _showCancelReasonBottomSheet(context);
            },
            child: Container(
              width: double.infinity,
              height: 50.0,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10.0),
                  color: theamcolor.withOpacity(0.1),
                  border: Border.all(color: theamcolor)),
              child: Center(
                child: Text(
                  'Cancel ride'.tr,
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 18.0,
                      fontWeight: FontWeight.w700,
                      color: theamcolor),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20.0), // Padding at the very bottom
        ],
      ),
    );
  }

  // Function to show the cancellation reason bottom sheet
  void _showCancelReasonBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled:
          false, // Set to true if content might overflow and needs scrolling
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30.0)),
      ),
      builder: (BuildContext context) {
        return const CancelReasonContent(); // The widget containing the cancellation reasons UI
      },
    );
  }

  // Helper method for PIN digit boxes
  Widget _buildPinDigitBox(String digit) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4.0),
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Text(
        digit,
        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
          fontSize: 16.0,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
    );
  }

  // Helper method for captain details card
  Widget _buildCaptainDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TS26QR8833',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    'Bike',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16.sp,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    'Suresh Kumar',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16.sp,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(8.0),
                child: Image.network(
                  'https://tse2.mm.bing.net/th/id/OIP.0w9Ot94P5KyfeNvkvkUEjwHaE8?r=0&rs=1&pid=ImgDetMain&o=7&rm=3',
                  height: 72.h,
                  width: 100.w,
                  fit: BoxFit.cover,
                ),
              )
            ],
          ),
          SizedBox(height: 19.h),
          Row(
            children: [
              _buildContactButton(
                  Icons.call, () => _makePhoneCall('8977778784')),
              const SizedBox(width: 10.0),
              Expanded(
                  child: InkWell(
                onTap: () {
                  Get.to(() => const ChatScreen());
                },
                child:
                    _buildMessageButton(Icons.message, 'Message suresh Kumar'),
              )),
            ],
          ),
        ],
      ),
    );
  }

  void _makePhoneCall(String phoneNumber) async {
    final Uri callUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(callUri)) {
      await launchUrl(callUri);
    } else {
      // Handle the error, maybe show a snackbar
      print('Could not launch $phoneNumber');
    }
  }

  // Helper method for Call/Message buttons
  Widget _buildContactButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
        decoration:
            BoxDecoration(color: Colors.grey[100], shape: BoxShape.circle),
        child: Row(
          children: [
            Icon(icon, size: 24, color: Colors.grey[700]),
          ],
        ),
      ),
    );
  }

  // Helper method for Call/Message buttons
  Widget _buildMessageButton(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Row(
        children: [
          Image.asset(
            "assets/images/message_image.png",
            height: 24,
            width: 24,
          ),
          const SizedBox(width: 6.0),
          Text(
            text,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontSize: 14.sp,
            ),
          ),
        ],
      ),
    );
  }

  // Helper method for location rows (Pickup/Drop-off)
  Widget _buildLocationRow({
    required Color dotColor,
    required String label,
    required String address,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4.0, right: 10.0),
          child: Icon(
            Icons.circle,
            color: dotColor,
            size: 20,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                address,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 15.0,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Helper method for tip buttons
  Widget _buildTipButton(BuildContext context, int amount) {
    bool isSelected = _selectedTipAmount == amount;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTipAmount = amount;
        });
      },
      child: Container(
        width: 44,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue[100]
              : Color(0xFF2A59FF).withOpacity(0.2),
          borderRadius: BorderRadius.circular(8.0),
          border: isSelected
              ? Border.all(color: Colors.blue[700]!, width: 1.5)
              : null,
        ),
        child: Text(
          '₹$amount',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
            fontSize: 15.0,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.blue[700] : Colors.grey[700],
          ),
        ),
      ),
    );
  }
}

// Enum to represent different cancellation reasons
enum CancelReason {
  tooFarAway,
  rainingHeavily,
  waitedTooLong,
  emergencyAtHome,
  planChanged,
}

// Widget to hold the content of your bottom sheet for cancellation reasons
class CancelReasonContent extends StatefulWidget {
  const CancelReasonContent({super.key});

  @override
  State<CancelReasonContent> createState() => _CancelReasonContentState();
}

class _CancelReasonContentState extends State<CancelReasonContent> {
  CancelReason?
      _selectedReason; // State to keep track of the selected radio button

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
            'Why do you cancel a ride'.tr,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontSize: 20.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 24.h),

          // Cancellation Options
          _buildReasonOption(
            CancelReason.tooFarAway,
            'The ride partner is too far away,\ntaking too long'.tr,
          ),
          _buildReasonOption(
            CancelReason.rainingHeavily,
            'It\'s raining heavily, I\'ll go later'.tr,
          ),
          _buildReasonOption(
            CancelReason.waitedTooLong,
            'I waited too long.'.tr,
          ),
          _buildReasonOption(
            CancelReason.emergencyAtHome,
            'I have an emergency at home.'.tr,
          ),
          _buildReasonOption(
            CancelReason.planChanged,
            'My plan has changed.'.tr,
          ),

          const SizedBox(height: 20.0), // Padding at the bottom

          GradientButton(
            text: 'Okay'.tr,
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

  // Helper method to build each cancellation reason row with a radio button
  Widget _buildReasonOption(
    CancelReason reason,
    String text,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedReason = reason;
          });
          // Optionally, you can automatically dismiss the sheet here
          // Navigator.of(context).pop(_selectedReason);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(
              height: 32,
              child: Transform.scale(
                scale: 1.4,
                child: Radio<CancelReason>(
                  value: reason,
                  groupValue: _selectedReason,
                  onChanged: (CancelReason? newValue) {
                    setState(() {
                      _selectedReason = newValue;
                    });
                  },
                  activeColor: theamcolor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
