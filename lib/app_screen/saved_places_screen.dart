// ignore_for_file: prefer_const_constructors, file_names

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/app_screen/search_location_screen.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_code/previous_history_controller.dart';
import 'package:poolpal/api_model/previous_history_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedPlacesScreen extends StatefulWidget {
  const SavedPlacesScreen({super.key});

  @override
  State<SavedPlacesScreen> createState() => _SavedPlacesScreenState();
}

class _SavedPlacesScreenState extends State<SavedPlacesScreen> {
  late ColorNotifier notifier;
  final PreviousHistoryController _controller =
      Get.put(PreviousHistoryController());
  var userid;
  var decodeUid;

  @override
  void initState() {
    super.initState();
    _getUserData();
  }

  _getUserData() async {
    try {
      SharedPreferences preferences = await SharedPreferences.getInstance();
      var uid = preferences.getString("userLogin");
      if (uid != null && uid.isNotEmpty) {
        decodeUid = jsonDecode(uid);
        userid = decodeUid["id"];
        if (mounted) {
          await _controller.getPreviousHistory(uid: userid.toString());
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint("Error loading user data: $e");
    }
  }

  Future<void> _refreshPlaces() async {
    if (userid != null) {
      await _controller.getPreviousHistory(uid: userid.toString());
    }
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case "home":
        return Icons.home_rounded;
      case "office":
        return Icons.business_center_rounded;
      default:
        return Icons.location_on_rounded;
    }
  }

  Color _getIconBgForType(String type) {
    switch (type.toLowerCase()) {
      case "home":
        return const Color(0xff3B82F6);
      case "office":
        return const Color(0xff8B5CF6);
      default:
        return theamcolor;
    }
  }

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    final isDark = notifier.isDark;
    final bg = isDark ? const Color(0xff111827) : Colors.white;
    final cardBg = isDark ? const Color(0xff1E2533) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xff111827);
    final textSecondary = isDark ? const Color(0xff9CA3AF) : const Color(0xff6B7280);
    final divider = isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: cardBg,
        surfaceTintColor: cardBg,
        centerTitle: true,
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Icon(Icons.arrow_back_ios_new_rounded, color: textPrimary, size: 20),
          ),
        ),
        title: Text(
          "Saved Places",
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: divider),
        ),
      ),
      body: RefreshIndicator(
        color: theamcolor,
        onRefresh: _refreshPlaces,
        child: Obx(() {
          if (_controller.isLoading.value) {
            return _buildShimmer(isDark, cardBg);
          }

          if (_controller.historyList.isEmpty) {
            return _buildEmptyState(textPrimary, textSecondary);
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            itemCount: _controller.historyList.length + 1,
            itemBuilder: (context, index) {
              if (index == _controller.historyList.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _addPlaceTile(cardBg, textPrimary, textSecondary, divider),
                );
              }
              final place = _controller.historyList[index];
              final locationName = place.subtitle.isNotEmpty ? place.subtitle : place.dropAddress;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _placeTile(
                  type: place.type,
                  locationName: locationName,
                  address: place.dropAddress,
                  place: place,
                  cardBg: cardBg,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  divider: divider,
                ),
              );
            },
          );
        }),
      ),
    );
  }

  void _navigateToSearchLocation() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SearchLocationScreen()),
    ).then((_) => _refreshPlaces());
  }

  void _confirmDeletePlace(PreviousHistoryModel place) {
    if (userid == null || userid.toString().isEmpty) return;
    final isDark = notifier.isDark;
    final dialogBg = isDark ? const Color(0xff1E2533) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xff111827);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: dialogBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Remove place?",
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: textPrimary,
          ),
        ),
        content: Text(
          "\"${place.subtitle.isNotEmpty ? place.subtitle : place.dropAddress}\" will be removed from your saved places.",
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 14,
            color: isDark ? const Color(0xff9CA3AF) : const Color(0xff6B7280),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "Cancel",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                color: isDark ? const Color(0xff9CA3AF) : const Color(0xff6B7280),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await _controller.deleteCustomerLocation(
                locationId: place.id,
                uid: userid.toString(),
              );
              if (success && mounted) setState(() {});
            },
            child: Text(
              "Remove",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                color: const Color(0xffEF4444),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Place tile ───────────────────────────────────────────────────────────
  Widget _placeTile({
    required String type,
    required String locationName,
    required String address,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color divider,
    PreviousHistoryModel? place,
  }) {
    final iconData = _getIconForType(type);
    final iconBg = _getIconBgForType(type);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: notifier.isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
        border: notifier.isDark ? Border.all(color: divider) : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Icon container
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconData, color: iconBg, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locationName,
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        address,
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 12,
                          color: textSecondary,
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Delete button
                GestureDetector(
                  onTap: place != null ? () => _confirmDeletePlace(place) : null,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xffEF4444).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xffEF4444),
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Add place tile ───────────────────────────────────────────────────────
  Widget _addPlaceTile(Color cardBg, Color textPrimary, Color textSecondary, Color divider) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _navigateToSearchLocation,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: theamcolor.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theamcolor.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theamcolor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.add_location_alt_rounded, color: theamcolor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Add New Place",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Save a favourite location for quick access",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: theamcolor, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Empty state ──────────────────────────────────────────────────────────
  Widget _buildEmptyState(Color textPrimary, Color textSecondary) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: theamcolor.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.location_on_outlined, size: 38, color: theamcolor),
            ),
            const SizedBox(height: 20),
            Text(
              "No saved places yet",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Save your home, office or favourite\nspots for faster booking.",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 13,
                color: textSecondary,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            _addPlaceTile(
              notifier.isDark ? const Color(0xff1E2533) : Colors.white,
              textPrimary,
              textSecondary,
              notifier.isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Shimmer ──────────────────────────────────────────────────────────────
  Widget _buildShimmer(bool isDark, Color cardBg) {
    final shimmerBase = isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);
    final shimmerHigh = isDark ? const Color(0xff374151) : const Color(0xffFAFAFA);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        children: List.generate(4, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _shimmerTile(cardBg, shimmerBase, shimmerHigh, isDark),
          );
        }),
      ),
    );
  }

  Widget _shimmerTile(Color cardBg, Color base, Color highlight, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: base) : null,
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(12)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 13, width: 100, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 8),
                Container(height: 11, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 4),
                Container(height: 11, width: 160, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(6))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 34, height: 34, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(10))),
        ],
      ),
    );
  }
}
