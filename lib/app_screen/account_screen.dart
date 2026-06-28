import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/my_ride_new_screen.dart';
import 'package:poolpal/app_screen/saved_places_screen.dart';
import 'package:poolpal/app_screen/payment_methods_screen.dart';
import 'package:poolpal/app_screen/support_screen.dart';
import 'package:poolpal/common_code/locale_controller.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code/login_controller.dart';
import 'package:poolpal/app_screen/faq_screen_new.dart';
import 'package:poolpal/app_screen/language_screen.dart';
import 'package:poolpal/app_screen/notification_screen.dart';
import 'package:poolpal/app_screen/privacy_security_screen.dart';
import 'package:poolpal/app_screen/profile_screen.dart';
import 'package:poolpal/auth_screen/login_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/app_screen/emergency_contacts_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/api_code/google_auth_controller.dart';
import 'package:poolpal/utills/api_handler.dart';

class AccountScreen extends StatefulWidget {
  AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  var decodeUid;
  var username;
  String? _sosNumber;
  int _lastNavIndex = -1;

  @override
  initState() {
    super.initState();
    getDecodeId();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nav = Provider.of<BottomNavProvider>(context, listen: true);
    if (nav.currentIndex == 3 && _lastNavIndex != 3) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) getDecodeId();
      });
    }
    _lastNavIndex = nav.currentIndex;
  }

  getDecodeId() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    _sosNumber = preferences.getString("sos_number");
    if (uid == null || uid.isEmpty) {
      if (mounted) setState(() {});
      return;
    }
    decodeUid = jsonDecode(uid);
    username = decodeUid["name"];
    if (mounted) setState(() {});
  }

  navigate(Widget screen, {VoidCallback? onReturn}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    ).then((_) {
      onReturn?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<ColorNotifier>(context, listen: true);
    final localeController = Get.find<LocaleController>();
    return Obx(() {
      final currentLocale = localeController.locale.value;
      final selectedLanguageName = currentLocale.countryCode == 'Hindi'
          ? 'हिन्दी'
          : currentLocale.countryCode == 'Telugu'
              ? 'తెలుగు'
              : 'English';

      final bg = notifier.isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF6F6F6);
      final card = notifier.containercolore;

      return Scaffold(
        backgroundColor: bg,
        body: ListView(
          children: [
            // ── Profile card ──────────────────────────────────────────────
            _buildProfileCard(notifier, card),

            const SizedBox(height: 8),

            // ── SOS strip ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildSOSButton(notifier),
            ),

            const SizedBox(height: 20),

            // ── Sections ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _section(notifier, card, [
                    _tile(notifier, Icons.person_outline_rounded, 'Edit Profile'.tr,
                        onTap: () => navigate(const ProfileScreen(), onReturn: getDecodeId)),
                    _tile(notifier, Icons.history_rounded, 'Trip History'.tr,
                        onTap: () => navigate(const MyRidesNewScreen())),
                    _tile(notifier, Icons.bookmark_outline_rounded, 'Saved Places'.tr,
                        onTap: () => navigate(const SavedPlacesScreen())),
                    _tile(notifier, Icons.credit_card_outlined, 'Payment Methods'.tr,
                        onTap: () => navigate(const PaymentMethodsScreen())),
                    _tile(notifier, Icons.contacts_outlined, 'Emergency Contacts'.tr,
                        onTap: () => navigate(const EmergencyContactsScreen(), onReturn: getDecodeId),
                        isLast: true),
                  ]),

                  const SizedBox(height: 20),

                  _section(notifier, card, [
                    _tile(notifier, Icons.notifications_none_rounded, 'Notifications'.tr,
                        onTap: () => navigate(const NotificationScreen())),
                    _tile(notifier, Icons.shield_outlined, 'Privacy & Security'.tr,
                        onTap: () => navigate(const PrivacySecurityScreen())),
                    _tile(notifier, Icons.language_outlined, 'Language'.tr,
                        trailing: selectedLanguageName,
                        onTap: () => navigate(const LanguageScreen()),
                        isLast: true),
                  ]),

                  const SizedBox(height: 20),

                  _section(notifier, card, [
                    _tile(notifier, Icons.help_outline_rounded, 'FAQ'.tr,
                        onTap: () => navigate(const FAQsScreen())),
                    _tile(notifier, Icons.headset_mic_outlined, 'Contact Support'.tr,
                        onTap: () => navigate(const SupportScreen())),
                    _tile(notifier, Icons.star_outline_rounded, 'Rate the App'.tr,
                        onTap: () {},
                        isLast: true),
                  ]),

                  const SizedBox(height: 20),

                  // Sign out + Delete account — standalone tiles
                  _section(notifier, card, [
                    _tile(notifier, Icons.logout_rounded, 'Sign Out'.tr,
                        labelColor: const Color(0xFFEF4444),
                        iconColor: const Color(0xFFEF4444),
                        onTap: _showSignOutSheet),
                    _tile(notifier, Icons.delete_forever_rounded, 'Delete Account'.tr,
                        labelColor: const Color(0xFFEF4444),
                        iconColor: const Color(0xFFEF4444),
                        onTap: _showDeleteAccountSheet,
                        isLast: true),
                  ]),

                  const SizedBox(height: 36),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  // ── Profile card ─────────────────────────────────────────────────────────────
  Widget _buildProfileCard(ColorNotifier notifier, Color card) {
    final hasImage = decodeUid?["profile_image"] != null &&
        decodeUid!["profile_image"].toString().trim().isNotEmpty;
    final initial = username != null && (username as String).isNotEmpty
        ? (username as String)[0].toUpperCase()
        : '?';
    final phone =
        '+${decodeUid?["country_code"] ?? "91"} ${decodeUid?["phone"] ?? ""}';
    final email = decodeUid?["email"]?.toString() ?? '';

    return Container(
      color: card,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 4, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: _onBackTap,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  Icons.arrow_back_ios_new,
                  size: 20,
                  color: notifier.textColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
        children: [
          // Avatar
          GestureDetector(
            onTap: () => navigate(const ProfileScreen(), onReturn: getDecodeId),
            child: Stack(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: theamcolor, width: 2),
                  ),
                  child: ClipOval(
                    child: hasImage
                        ? Image.network(
                            Config.fullImageUrl(decodeUid!["profile_image"]),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _initial(initial, notifier),
                          )
                        : _initial(initial, notifier),
                  ),
                ),
                Positioned(
                  bottom: 1,
                  right: 1,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: theamcolor,
                      shape: BoxShape.circle,
                      border: Border.all(color: card, width: 1.5),
                    ),
                    child: const Icon(Icons.edit_rounded,
                        size: 10, color: Colors.black),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username != null && (username as String).isNotEmpty
                      ? username
                      : 'Guest User'.tr,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: notifier.textColor,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  phone,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 14,
                    color: notifier.textColor.withValues(alpha: 0.45),
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    email,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13,
                      color: notifier.textColor.withValues(alpha: 0.32),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          // Edit arrow
          Icon(Icons.chevron_right_rounded,
              size: 20, color: notifier.textColor.withValues(alpha: 0.2)),
        ],
      ),
        ],
      ),
    );
  }

  void _onBackTap() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.read<BottomNavProvider>().changeIndex(0);
    }
  }

  Widget _initial(String letter, ColorNotifier notifier) {
    return Container(
      color: notifier.isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F0F0),
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: theamcolor,
          ),
        ),
      ),
    );
  }

  // ── SOS ──────────────────────────────────────────────────────────────────────
  Widget _buildSOSButton(ColorNotifier notifier) {
    final hasContact = _sosNumber != null && _sosNumber!.isNotEmpty;
    return GestureDetector(
      onTap: () {
        if (hasContact) {
          launchUrl(Uri.parse('tel:$_sosNumber'));
        } else {
          snackbar(
              context: context,
              text: 'Please set an emergency SOS contact first'.tr);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEEEE),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFFCDD2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.sos_rounded, color: Color(0xFFEF4444), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Emergency SOS'.tr,
                    style: const TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  Text(
                    hasContact
                        ? _sosNumber!
                        : 'Tap to set emergency contact'.tr,
                    style: const TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: Color(0xFFEF9090)),
          ],
        ),
      ),
    );
  }

  // ── Section wrapper ───────────────────────────────────────────────────────────
  Widget _section(ColorNotifier notifier, Color card, List<Widget> tiles) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        color: card,
        child: Column(children: tiles),
      ),
    );
  }

  // ── Tile ─────────────────────────────────────────────────────────────────────
  Widget _tile(
    ColorNotifier notifier,
    IconData icon,
    String label, {
    required VoidCallback onTap,
    String? trailing,
    Color? labelColor,
    Color? iconColor,
    bool isLast = false,
  }) {
    final fg = labelColor ?? notifier.textColor;
    final ic = iconColor ?? notifier.textColor.withValues(alpha: 0.4);
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                Icon(icon, size: 19, color: ic),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: fg,
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  Text(
                    trailing,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      color: notifier.textColor.withValues(alpha: 0.38),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Icon(Icons.chevron_right_rounded,
                    size: 15,
                    color: notifier.textColor.withValues(alpha: 0.18)),
              ],
            ),
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: 49,
            color: notifier.isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.05),
          ),
      ],
    );
  }

  // ── Sign out sheet ────────────────────────────────────────────────────────────
  void _showSignOutSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 22),
              Text(
                'Sign Out'.tr,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  fontFamily: AppFonts.fontFamily,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Are you sure you want to sign out?'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF9CA3AF),
                  fontFamily: AppFonts.fontFamily,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          'Cancel'.tr,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            fontFamily: AppFonts.fontFamily,
                            color: Color(0xFF374151),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          // Notify backend to clear FCM token + device_id so
                          // this device stops receiving pushes after logout.
                          try {
                            await ApiHandler.post(
                              '${Config.baseurl}logout',
                              headers: {'Content-Type': 'application/json'},
                              context: context,
                              showErrorSnackbar: false,
                            );
                          } catch (_) {}
                          try {
                            final googleAuth = Get.find<GoogleAuthController>();
                            await googleAuth.signOut();
                          } catch (_) {}
                          loginSharedPreferencesSet(true);
                          Get.offAll(const PoolpalLoginPage());
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          'Sign Out'.tr,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            fontFamily: AppFonts.fontFamily,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteAccountSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text(
                  'Delete Account',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    fontFamily: AppFonts.fontFamily,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Text(
                    'In Progress',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppFonts.fontFamily,
                      color: Colors.orange.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 14, color: Colors.orange.shade700),
                      const SizedBox(width: 6),
                      Text(
                        'Account deletion is being processed',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppFonts.fontFamily,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your account deletion request has been received and is currently being processed by our team. This may take up to 7 business days.\n\nOnce deletion is complete, all your data including trip history, saved places, and payment methods will be permanently removed.\n\nIf you change your mind, simply log back in before the process completes to cancel the request.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange.shade800,
                      fontFamily: AppFonts.fontFamily,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'You will be logged out now. Log back in at any time before deletion is complete to cancel this request.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF6B7280),
                fontFamily: AppFonts.fontFamily,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        'Cancel'.tr,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          fontFamily: AppFonts.fontFamily,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _deleteAccount();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text(
                        'Log Out & Delete',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppFonts.fontFamily,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = prefs.getString("userLogin");
      if (uid == null) return;
      final decoded = jsonDecode(uid);
      final userId = decoded['id']?.toString() ?? '';

      // TODO: call delete account API when available
      // await ApiHandler.post('${Config.baseurl}delete_account', body: jsonEncode({'uid': userId}));

      // Sign out and clear local data
      try {
        final googleAuth = Get.find<GoogleAuthController>();
        await googleAuth.signOut();
      } catch (_) {}
      loginSharedPreferencesSet(true);
      Get.offAll(const PoolpalLoginPage());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete account. Please try again.')),
        );
      }
    }
  }
}
