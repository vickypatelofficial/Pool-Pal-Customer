import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/my_ride_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/common_button.dart';

class LocationWidget extends StatefulWidget {
  const LocationWidget({super.key});

  @override
  State<LocationWidget> createState() => _LocationWidgetState();
}

class _LocationWidgetState extends State<LocationWidget> {
  bool isExpanded = true; // Toggle variable

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header with toggle
        InkWell(
          onTap: () {
            setState(() {
              isExpanded = !isExpanded;
            });
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Location Details",
                style: GoogleFonts.roboto(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: notifier.textColor),
              ),
              // const SizedBox(width: 8),
              Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                color: notifier.textColor,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Expandable content
        if (isExpanded) ...[
          Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Timeline
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 20),
                      child: Column(
                        children: _buildTimeline(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Right Address Details
                  Expanded(
                    flex: 12,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10, top: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildPickupTile(),
                          const SizedBox(height: 32),
                          _buildDropTile(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // const SizedBox(height: 20),

              // Dynamic drop points list
              if (textfieldlist.isNotEmpty) _buildDropPointsList(),
              if (driveridloader) _buildDriverList(),

              // Tip and Total Fare
              // if (tipPrice != 0.0) const SizedBox(height: 8),
              // if (tipPrice != 0.0) _buildTipRow(),
              // _buildTotalFareRow(),
            ],
          ),
        ],
      ],
    );
  }

  List<Widget> _buildTimeline() {
    return [
      _circle(Colors.green),
      const SizedBox(height: 4),
      _line(),
      const SizedBox(height: 4),
      _line(),
      const SizedBox(height: 4),
      _line(),
      const SizedBox(height: 4),
      _line(),
      if (textfieldlist.isEmpty) _line(),
      const SizedBox(height: 4),
      _circle(Colors.red),
      const SizedBox(height: 4),
      if (textfieldlist.isNotEmpty) _line(),
    ];
  }

  Widget _circle(Color color) {
    return Container(
      height: 15,
      width: 15,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 4),
      ),
    );
  }

  Widget _line() {
    return Container(
      height: 10,
      width: 3,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.4),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Widget _buildPickupTile() {
    return Transform.translate(
      offset: picktitle == "" ? const Offset(0, 0) : const Offset(0, -10),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          picktitle == "" ? addresspickup : picktitle,
          style: GoogleFonts.roboto(color: notifier.textColor),
        ),
        subtitle: Text(
          picksubtitle,
          style: GoogleFonts.roboto(color: Colors.grey),
          maxLines: 2,
        ),
      ),
    );
  }

  Widget _buildDropTile() {
    return Transform.translate(
      offset: const Offset(0, -30),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          droptitle,
          style: GoogleFonts.roboto(color: notifier.textColor),
        ),
        subtitle: Text(
          dropsubtitle,
          style: GoogleFonts.roboto(color: Colors.grey),
          maxLines: 2,
        ),
      ),
    );
  }

  Widget _buildDropPointsList() {
    return Transform.translate(
      offset: const Offset(0, -40),
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        itemCount: textfieldlist.length,
        itemBuilder: (context, index) {
          return Row(
            children: [
              Expanded(
                  flex: 1,
                  child: Column(children: [
                    _line(),
                    _line(),
                    _circle(Colors.red),
                    _line()
                  ])),
              Expanded(
                flex: 9,
                child: Transform.translate(
                  offset: const Offset(0, -15),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(droptitlelist[index]["title"],
                        style: GoogleFonts.roboto(color: notifier.textColor)),
                    subtitle: Text(droptitlelist[index]["subt"],
                        style: GoogleFonts.roboto(color: Colors.grey)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDriverList() {
    return _buildDropPointsList(); // Reuse same structure
  }

  // Widget _buildTipRow() {
  //   return Row(
  //     children: [
  //       Text("Tip",
  //           style: GoogleFonts.roboto(
  //               color: notifier.textColor,
  //               fontWeight: FontWeight.w600,
  //               fontSize: 16)),
  //       const Spacer(),
  //       Text("$globalcurrency $tipPrice",
  //           style: GoogleFonts.roboto(
  //               color: Colors.green,
  //               fontWeight: FontWeight.bold,
  //               fontSize: 16)),
  //     ],
  //   );
  // }
}
