import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:shimmer/shimmer.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart'
    show picktitle, droptitle, pickupcontroller, dropcontroller;

class RiderMatchingScreen extends StatefulWidget {
  const RiderMatchingScreen({super.key});

  @override
  State<RiderMatchingScreen> createState() => _RiderMatchingScreenState();
}

class _RiderMatchingScreenState extends State<RiderMatchingScreen>
    with TickerProviderStateMixin {
  bool _isTripDetailsExpanded = true;

  // int _currentVisibleIndex = 0;
  // late final Timer _timer;

  // @override
  // void initState() {
  //   super.initState();
  //   _timer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
  //     setState(() {
  //       _currentVisibleIndex = (_currentVisibleIndex + 1) % 4;
  //     });
  //   });
  // }

  // @override
  // void dispose() {
  //   _timer.cancel();
  //   super.dispose();
  // }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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

            Text(
              'Matching with your rider... don\'t go\nanywhere...'.tr,
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: Colors.black,
                height: 1.4,
              ),
              textAlign: TextAlign.left,
            ),
            SizedBox(height: 25.h),

            const ShimmerLoadingCard(),

            // Animated Loading Squares
            // Row(
            //   mainAxisAlignment: MainAxisAlignment.spaceAround,
            //   children: List.generate(4, (index) {
            //     final colors = [
            //       theamcolore,
            //       theamcolore.withOpacity(0.8),
            //       theamcolore.withOpacity(0.6),
            //       theamcolore.withOpacity(0.4),
            //     ];
            //     return AnimatedOpacity(
            //       duration: const Duration(milliseconds: 300),
            //       opacity: _currentVisibleIndex == index ? 1.0 : 0.3,
            //       child: _buildLoadingSquare(colors[index]),
            //     );
            //   }),
            // ),

            SizedBox(height: 25.h),

            // Trip Details Header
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
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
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
              SizedBox(height: 15.h),
              _buildLocationRow(
                dotColor: Colors.green,
                label: 'Pickup from'.tr,
                address: picktitle.isNotEmpty
                    ? picktitle
                    : pickupcontroller.text,
              ),
              SizedBox(height: 15.h),
              _buildLocationRow(
                dotColor: Colors.red,
                label: 'Drop to'.tr,
                address: droptitle.isNotEmpty
                    ? droptitle
                    : dropcontroller.text,
              ),
            ],

            const SizedBox(
              height: 24,
            ),

            InkWell(
              onTap: () {
                // _showCancelReasonBottomSheet(context);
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
            )
          ],
        ),
      ),
    );
  }

  // Widget _buildLoadingSquare(Color color) {
  //   return Container(
  //     width: 60.h,
  //     height: 60.h,
  //     decoration: BoxDecoration(
  //       color: color,
  //       borderRadius: BorderRadius.circular(8.0),
  //     ),
  //   );
  // }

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
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF000000),
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                address,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF000000),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ShimmerLoadingCard extends StatelessWidget {
  const ShimmerLoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    const shimmerBaseColor = Color(0xFFE0E0E0);
    const shimmerHighlightColor = Color(0xFFF5F5F5);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Shimmer.fromColors(
        baseColor: shimmerBaseColor,
        highlightColor: shimmerHighlightColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 21,
                        width: 120,
                        decoration: BoxDecoration(
                          color: shimmerBaseColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 21,
                        width: 120,
                        decoration: BoxDecoration(
                          color: shimmerBaseColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 21,
                        width: 120,
                        decoration: BoxDecoration(
                          color: shimmerBaseColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  height: 85,
                  width: 115,
                  decoration: BoxDecoration(
                    color: shimmerBaseColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  height: 38,
                  width: 38,
                  decoration: const BoxDecoration(
                    color: shimmerBaseColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: shimmerBaseColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
