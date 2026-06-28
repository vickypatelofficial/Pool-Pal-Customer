// ignore_for_file: prefer_const_constructors, file_names

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:poolpal/api_code/notification_api_controller.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/app_fonts.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  late ColorNotifier notifier;
  final NotificationApiController notificationApiController =
      Get.put(NotificationApiController());

  @override
  void initState() {
    super.initState();
    notificationApiController.notificationApi(uid: useridgloable.toString());
  }

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    final isDark = notifier.isDark;
    final bg = isDark ? const Color(0xff111827) : Colors.white;
    final cardBg = isDark ? const Color(0xff1E2533) : const Color(0xffF9FAFB);
    final textPrimary = isDark ? Colors.white : const Color(0xff111827);
    final textSecondary =
        isDark ? const Color(0xff9CA3AF) : const Color(0xff6B7280);
    final divider = isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: isDark ? const Color(0xff1E2533) : Colors.white,
        surfaceTintColor: isDark ? const Color(0xff1E2533) : Colors.white,
        centerTitle: true,
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                color: textPrimary, size: 20),
          ),
        ),
        title: Text(
          'Notifications',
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
      body: GetBuilder<NotificationApiController>(
        builder: (controller) {
          if (controller.isLoading) {
            return _buildShimmer(isDark, cardBg);
          }

          final notifications = controller.notiFicationApiModel?.ndata ?? [];

          if (notifications.isEmpty) {
            return _buildEmptyState(textPrimary, textSecondary);
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics()),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final item = notifications[index];
              final hasImage = item.image != null && item.image!.isNotEmpty;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _notificationTile(
                  item: item,
                  hasImage: hasImage,
                  isDark: isDark,
                  cardBg: cardBg,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  divider: divider,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _notificationTile({
    required dynamic item,
    required bool hasImage,
    required bool isDark,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color divider,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: divider) : null,
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: hasImage
              ? () => _showNotificationDetail(item, isDark, textPrimary)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon / image
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theamcolor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: hasImage
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            Config.fullImageUrl(item.image),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.notifications_rounded,
                              color: theamcolor,
                              size: 22,
                            ),
                          ),
                        )
                      : Icon(Icons.notifications_rounded,
                          color: theamcolor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.title?.toString() ?? "",
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                                height: 1.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            item.date?.toString() ?? "",
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 11,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.description?.toString() ?? "",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          color: textSecondary,
                          height: 1.5,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (hasImage) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_ios_rounded,
                      color: textSecondary, size: 14),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showNotificationDetail(dynamic item, bool isDark, Color textPrimary) {
    final sheetBg = isDark ? const Color(0xff1E2533) : Colors.white;
    final textSecondary =
        isDark ? const Color(0xff9CA3AF) : const Color(0xff6B7280);
    final dividerColor =
        isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);

    Get.bottomSheet(
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xff374151)
                        : const Color(0xffE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            // Header row
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theamcolor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.notifications_rounded,
                        color: theamcolor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.title?.toString() ?? "",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xff374151)
                            : const Color(0xffF3F4F6),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.close_rounded,
                          size: 16, color: textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: dividerColor),
            // Scrollable content
            ConstrainedBox(
              constraints: const BoxConstraints(
                  maxHeight: 460, maxWidth: double.infinity),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    // Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        Config.fullImageUrl(item.image),
                        height: 190,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 190,
                          decoration: BoxDecoration(
                            color: theamcolor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.image_rounded,
                              color: theamcolor, size: 40),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Description
                    Text(
                      item.description?.toString() ?? "",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        color: textSecondary,
                        height: 1.65,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Date chip
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded,
                            size: 13, color: textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          item.date?.toString() ?? "",
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 12,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Bottom padding
            SizedBox(height: 16 + MediaQuery.of(Get.context!).padding.bottom),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildEmptyState(Color textPrimary, Color textSecondary) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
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
              child: Icon(Icons.notifications_none_rounded,
                  size: 38, color: theamcolor),
            ),
            const SizedBox(height: 20),
            Text(
              "No notifications yet",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "You're all caught up!\nWe'll notify you when something arrives.",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 13,
                color: textSecondary,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer(bool isDark, Color cardBg) {
    final base = isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        children: List.generate(5, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: isDark ? Border.all(color: base) : null,
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
              ),
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: base,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 13,
                                width: 120,
                                decoration: BoxDecoration(
                                  color: base,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              height: 11,
                              width: 50,
                              decoration: BoxDecoration(
                                color: base,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 11,
                          decoration: BoxDecoration(
                            color: base,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 11,
                          width: 160,
                          decoration: BoxDecoration(
                            color: base,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
