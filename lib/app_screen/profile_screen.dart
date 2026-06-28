// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code/profile_edit_api_controller.dart';
import 'package:poolpal/api_code/wallet_report_controller.dart';
import 'package:poolpal/api_model/profile_update_model.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/config.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  var decodeUid;
  bool loading = true;

  final TextEditingController namecontroller = TextEditingController();
  final TextEditingController emailcontroller = TextEditingController();
  final TextEditingController phonecontroller = TextEditingController();
  final TextEditingController passwordcontroller =
      TextEditingController(text: '123456');

  ProfileeditApiController profileeditApiController =
      Get.put(ProfileeditApiController());

  WalletReportApiController walletReportApiController =
      Get.isRegistered<WalletReportApiController>()
          ? Get.find<WalletReportApiController>()
          : Get.put(WalletReportApiController());

  @override
  void initState() {
    super.initState();
    dataget();
    _fetchWalletBalance();
  }

  _fetchWalletBalance() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    if (uid != null) {
      final decoded = jsonDecode(uid);
      final userId = decoded["id"]?.toString();
      if (userId != null) {
        walletReportApiController.walletreportApi(uid: userId);
      }
    }
  }

  dataget() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    if (uid != null) {
      decodeUid = jsonDecode(uid);
      namecontroller.text = decodeUid["name"] ?? '';
      emailcontroller.text = decodeUid["email"] ?? '';
      phonecontroller.text = decodeUid["phone"] ?? '';
    }
    setState(() => loading = false);
  }

  Future<void> pickImage() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      profileeditApiController.profileImage = File(pickedFile.path);
      profileeditApiController.xFileImageProfile = pickedFile;
      setState(() {});
    }
  }

  Future saveLocalData(CustomerData data) async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    preferences.setString(
        "userLogin",
        jsonEncode({
          "id": data.id,
          "name": data.name,
          "email": data.email,
          "phone": data.phone,
          "country_code": data.countryCode,
          "profile_image": data.profileImage,
        }));
    await dataget();
  }

  @override
  void dispose() {
    profileeditApiController.xFileImageProfile = null;
    profileeditApiController.profileImage = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<ColorNotifier>(context, listen: true);
    final bg = notifier.isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF6F6F6);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: notifier.containercolore,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              size: 18, color: notifier.textColor),
        ),
        title: Text(
          'Edit Profile'.tr,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: notifier.textColor,
          ),
        ),
        centerTitle: true,
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: theamcolor))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
              child: Column(
                children: [
                  // ── Avatar ─────────────────────────────────────────────
                  Center(
                    child: GestureDetector(
                      onTap: pickImage,
                      child: Stack(
                        children: [
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: theamcolor, width: 2.5),
                            ),
                            child: ClipOval(
                              child: profileeditApiController.profileImage != null
                                  ? Image.file(
                                      profileeditApiController.profileImage!,
                                      fit: BoxFit.cover)
                                  : Image.network(
                                      Config.fullImageUrl(
                                          decodeUid["profile_image"] ?? ''),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: notifier.isDark
                                            ? const Color(0xFF2A2A2A)
                                            : const Color(0xFFF0F0F0),
                                        child: Icon(Icons.person_rounded,
                                            size: 44, color: theamcolor),
                                      ),
                                    ),
                            ),
                          ),
                          Positioned(
                            bottom: 2,
                            right: 2,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: theamcolor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: notifier.containercolore, width: 2),
                              ),
                              child: const Icon(Icons.camera_alt_rounded,
                                  size: 13, color: Colors.black),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Name display
                  Text(
                    namecontroller.text.isNotEmpty
                        ? namecontroller.text
                        : 'Your Name',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: notifier.textColor,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Wallet balance ──────────────────────────────────────
                  GetBuilder<WalletReportApiController>(
                    builder: (walletCtrl) {
                      final balance =
                          walletCtrl.walletReportApiModel?.walletAmount ?? '0';
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: notifier.containercolore,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theamcolor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                  Icons.account_balance_wallet_outlined,
                                  color: theamcolor,
                                  size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Wallet Balance'.tr,
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 14,
                                  color: notifier.textColor.withValues(alpha: 0.6),
                                ),
                              ),
                            ),
                            Text(
                              '₹$balance',
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: notifier.textColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // ── Form fields ─────────────────────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: notifier.containercolore,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        _field(
                          notifier: notifier,
                          label: 'Full Name'.tr,
                          controller: namecontroller,
                          icon: Icons.person_outline_rounded,
                          keyboardType: TextInputType.name,
                        ),
                        _divider(notifier),
                        _field(
                          notifier: notifier,
                          label: 'Email Address'.tr,
                          controller: emailcontroller,
                          icon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        _divider(notifier),
                        _field(
                          notifier: notifier,
                          label: 'Phone Number'.tr,
                          controller: phonecontroller,
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          readOnly: true,
                          trailing: const Icon(Icons.lock_outline_rounded,
                              size: 15, color: Color(0xFFBBBBBB)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ── Save button ─────────────────────────────────────────
                  GetBuilder<ProfileeditApiController>(builder: (_) {
                    return SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: profileeditApiController.isLoading
                          ? ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theamcolor,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                              onPressed: null,
                              child: const PleaseWaitWidget(
                                  textColor: Colors.black87),
                            )
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theamcolor,
                                foregroundColor: Colors.black,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: () async {
                                if (namecontroller.text.trim().isEmpty) {
                                  snackbar(
                                      context: context,
                                      text: 'Please enter valid name'.tr);
                                  return;
                                }
                                ProfileUpdateModel? result =
                                    await profileeditApiController
                                        .prifileediteApi(
                                  id: decodeUid["id"].toString(),
                                  name: namecontroller.text,
                                  email: emailcontroller.text,
                                  password: passwordcontroller.text,
                                  profile_img:
                                      profileeditApiController.profileImage ==
                                              null
                                          ? ''
                                          : profileeditApiController
                                              .profileImage!.path,
                                );
                                if (result != null && result.result == true) {
                                  await saveLocalData(result.customerData!);
                                  if (!mounted) return;
                                  snackbar(
                                      context: context,
                                      text: 'Profile updated successfully!'.tr);
                                  Navigator.pop(context);
                                }
                              },
                              child: Text(
                                'Save Changes'.tr,
                                style: const TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _field({
    required ColorNotifier notifier,
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: notifier.textColor.withValues(alpha: 0.35)),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: controller,
              readOnly: readOnly,
              keyboardType: keyboardType,
              onTap: readOnly
                  ? () => snackbar(
                      context: context,
                      text: 'You cannot change this number'.tr)
                  : null,
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                color: readOnly
                    ? notifier.textColor.withValues(alpha: 0.4)
                    : notifier.textColor,
              ),
              decoration: InputDecoration(
                labelText: label,
                labelStyle: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 12,
                  color: notifier.textColor.withValues(alpha: 0.4),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                suffixIcon: trailing,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(ColorNotifier notifier) {
    return Divider(
      height: 1,
      indent: 46,
      color: notifier.isDark
          ? Colors.white.withValues(alpha: 0.05)
          : Colors.black.withValues(alpha: 0.05),
    );
  }
}
