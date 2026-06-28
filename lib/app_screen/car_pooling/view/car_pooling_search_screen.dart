import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/car_pooling/controller/car_pooling_search_controller.dart';
import 'package:poolpal/app_screen/car_pooling/view/driver_details_screen.dart';
import 'package:poolpal/app_screen/car_pooling/view/final_check_screen.dart';
import 'package:poolpal/app_screen/car_pooling/widget/dashed_widget.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';

class CarPoolingSearchScreen extends StatelessWidget {
  const CarPoolingSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        body: Column(
          children: [
            CustomDateHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(15.0),
                children: [
                  _buildRideCard(context, 'Book now'),
                  const SizedBox(height: 20),
                  _buildRideCard(context, 'Sent booking request'),
                  const SizedBox(height: 20),
                  _buildRideCard(context, 'Book now'),
                  const SizedBox(height: 20),
                  _buildRideCard(context, 'Sent booking request'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRideCard(BuildContext context, String buttonText) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(
                  "assets/images/bike.png",
                  height: 32,
                ),
                const SizedBox(width: 10),
                Text(
                  'Mahindra thar',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  '₹350.00',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.bold, color: theamcolor),
                ),
              ],
            ),
            DashedDivider(),
            _buildRouteDetails(),
            DashedDivider(),
            // const Divider(),
            _buildDriverDetails(context),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: GradientButton(
                onPressed: () {
                  Get.to(()=>const FinalCheckScreen());
                },
                text: buttonText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteDetails() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timestamps column
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('15:30',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold)),
              Text('17:30',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold)),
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
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Shri Peddamma talli Devalayam,\nHyderabad, Telangana',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 24,),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Madhapur Bus stand',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Madhapur metro station, madhapur,\nTelangana',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverDetails(BuildContext context) {
    return Row(
      children: [
        const CircleAvatar(
          backgroundImage:
              NetworkImage('https://i.pravatar.cc/150?img=3'), // Example image
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Suresh Kumar',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
            ),
            const Row(
              children: [
                Icon(Icons.star, color: Colors.yellow, size: 16),
                Text('4.5/5'),
              ],
            ),
          ],
        ),
        const Spacer(),
        InkWell(
          onTap: () {
            Get.to(()=>const DriverDetailsScreen());
          },
          child:  Text('View Details >',style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: theamcolor),),
        ),
      ],
    );
  }
}

class CustomDateHeader extends StatelessWidget {
  final CarPoolingSearchController controller = Get.find();

  CustomDateHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back button
          Container(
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
              icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 16),

          // Date and Edit button
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 20),
                  const SizedBox(width: 10),

                  // Reactive Date
                  Obx(() {
                    return Text(
                      _formatDate(controller.selectedDate.value),
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16),
                    );
                  }),

                  const Spacer(),
                  SizedBox(
                    height: 35,
                    width: 80,
                    child: GradientButton(
                      onPressed: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: controller.selectedDate.value,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          controller.updateDate(picked);
                        }
                      },
                      icon: Icons.edit,
                      text: 'Edit',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return "${_getWeekday(date.weekday)}, "
        "${_getMonth(date.month)} ${date.day}, ${date.year}";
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
