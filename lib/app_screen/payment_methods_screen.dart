// ignore_for_file: prefer_const_constructors, file_names

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_code/payment_methods_controller.dart';
import 'package:poolpal/api_model/payment_methods_model.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PaymentMethodsScreen extends StatefulWidget {
  final String? requestId;

  const PaymentMethodsScreen({super.key, this.requestId});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  late ColorNotifier notifier;
  var decodeUid;
  var userid;
  String? selectedPaymentId;

  PaymentMethodsController paymentMethodsController =
      Get.put(PaymentMethodsController());

  List<PaymentMethodItem> getDefaultPaymentMethods() {
    return [
      PaymentMethodItem(id: 1, name: "Cash", image: null),
      PaymentMethodItem(id: 3, name: "Pay by UPI", image: null),
      PaymentMethodItem(id: 4, name: "Wallet", image: null),
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      getDecodeId();
    });
  }

  getDecodeId() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    if (uid == null) return;
    decodeUid = jsonDecode(uid);
    userid = decodeUid["id"];

    await paymentMethodsController.getRidePaymentMethods(
      uid: userid.toString(),
      requestId: widget.requestId,
    );

    if (paymentMethodsController.paymentMethodsModel != null) {
      final model = paymentMethodsController.paymentMethodsModel!;
      selectedPaymentId = model.currentPaymentId ?? model.defaultPayment;

      if ((selectedPaymentId == null || selectedPaymentId!.isEmpty) &&
          model.paymentList != null &&
          model.paymentList!.isNotEmpty) {
        final cash = model.paymentList!.firstWhere(
          (p) => p.name?.toLowerCase().contains("cash") ?? false,
          orElse: () => model.paymentList!.first,
        );
        selectedPaymentId = cash.id.toString();
      }

      if ((selectedPaymentId == null || selectedPaymentId!.isEmpty) &&
          model.paymentList != null &&
          model.paymentList!.isNotEmpty) {
        selectedPaymentId = model.paymentList!.first.id.toString();
      }
    } else {
      selectedPaymentId = "1";
    }

    if (mounted) setState(() {});
  }

  IconData _getPaymentIcon(String paymentName) {
    final name = paymentName.toLowerCase();
    if (name.contains("cash")) return Icons.payments_rounded;
    if (name.contains("wallet")) return Icons.account_balance_wallet_rounded;
    if (name.contains("upi")) return Icons.qr_code_rounded;
    if (name.contains("drop")) return Icons.pin_drop_rounded;
    if (name.contains("online") || name.contains("pay")) return Icons.payment_rounded;
    return Icons.credit_card_rounded;
  }

  String _getPaymentDescription(String paymentName) {
    final name = paymentName.toLowerCase();
    if (name.contains("cash")) return "Pay with cash on ride";
    if (name.contains("wallet")) return "Pay using your wallet balance";
    if (name.contains("upi")) return "Pay using PhonePe, GPay & more";
    if (name.contains("drop")) return "Pay via QR code at drop";
    if (name.contains("online") || name.contains("pay")) return "Pay online";
    return "Select payment method";
  }

  Color _getPaymentColor(String paymentName) {
    final name = paymentName.toLowerCase();
    if (name.contains("cash")) return const Color(0xff22C55E);
    if (name.contains("wallet")) return const Color(0xff8B5CF6);
    if (name.contains("upi")) return const Color(0xff3B82F6);
    if (name.contains("drop")) return const Color(0xffF59E0B);
    return theamcolor;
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
          "Payment Methods",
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
      body: GetBuilder<PaymentMethodsController>(
        builder: (controller) {
          if (controller.isLoading) {
            return _buildShimmer(isDark, cardBg, divider);
          }

          final rawList =
              controller.paymentMethodsModel?.paymentList ?? getDefaultPaymentMethods();
          // Remove "Pay at drop" / QR code option
          final paymentList = rawList
              .where((p) => !(p.name?.toLowerCase().contains("drop") ?? false))
              .toList();

          if (paymentList.isEmpty) {
            return _buildEmptyState(textPrimary, textSecondary);
          }

          final walletBalance =
              controller.paymentMethodsModel?.walletBalance?.toString();

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    // Section header
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 14),
                      child: Text(
                        "Select a payment method",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    ...paymentList.map((payment) {
                      final nameL = payment.name?.toLowerCase() ?? '';
                      final isSelected =
                          selectedPaymentId == payment.id.toString();
                      final isWallet = nameL.contains("wallet") ||
                          payment.id.toString() == '12';
                      final color = _getPaymentColor(payment.name ?? "");
                      final isEnabled = nameL.contains("cash") || isWallet;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _paymentTile(
                          payment: payment,
                          isSelected: isSelected,
                          isWallet: isWallet,
                          walletBalance: walletBalance,
                          color: color,
                          cardBg: cardBg,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          divider: divider,
                          isDark: isDark,
                          isEnabled: isEnabled,
                        ),
                      );
                    }),
                  ],
                ),
              ),
              // Confirm button
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  12 + MediaQuery.of(context).padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  border: Border(top: BorderSide(color: divider)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theamcolor,
                      disabledBackgroundColor: theamcolor.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    onPressed: selectedPaymentId != null
                        ? () {
                            Get.back(result: selectedPaymentId);
                            Get.snackbar(
                              "Success",
                              "Payment method selected",
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: toastSnackbarBackgroundColor,
                              colorText: toastSnackbarTextColor,
                            );
                          }
                        : null,
                    child: Text(
                      "Confirm Payment",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _paymentTile({
    required PaymentMethodItem payment,
    required bool isSelected,
    required bool isWallet,
    required String? walletBalance,
    required Color color,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color divider,
    required bool isDark,
    required bool isEnabled,
  }) {
    final effectiveTextPrimary = isEnabled ? textPrimary : textSecondary.withValues(alpha: 0.6);
    final effectiveColor = isEnabled ? color : color.withValues(alpha: 0.4);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isEnabled ? cardBg : cardBg.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: isSelected && isEnabled
            ? Border.all(color: theamcolor, width: 2)
            : isDark
                ? Border.all(color: divider)
                : null,
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isSelected && isEnabled ? 0.10 : 0.06),
                  blurRadius: isSelected && isEnabled ? 14 : 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isEnabled
              ? () => setState(() => selectedPaymentId = payment.id.toString())
              : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Icon container
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: effectiveColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: payment.image != null && payment.image!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Image.network(
                            Config.fullImageUrl(payment.image),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              _getPaymentIcon(payment.name ?? ""),
                              color: effectiveColor,
                              size: 22,
                            ),
                          ),
                        )
                      : Icon(
                          _getPaymentIcon(payment.name ?? ""),
                          color: effectiveColor,
                          size: 22,
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        payment.name ?? "",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: effectiveTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isEnabled
                            ? _getPaymentDescription(payment.name ?? "")
                            : "Coming Soon",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 12,
                          color: isEnabled ? textSecondary : textSecondary.withValues(alpha: 0.5),
                          height: 1.4,
                          fontStyle: isEnabled ? FontStyle.normal : FontStyle.italic,
                        ),
                      ),
                      if (isWallet && walletBalance != null && isEnabled) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xff8B5CF6).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "Balance: ₹$walletBalance",
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xff8B5CF6),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Coming Soon badge or radio button
                if (!isEnabled)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: textSecondary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      "Soon",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: textSecondary.withValues(alpha: 0.6),
                      ),
                    ),
                  )
                else
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? theamcolor : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? theamcolor : textSecondary.withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 13)
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ),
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
              child: Icon(Icons.payment_rounded, size: 38, color: theamcolor),
            ),
            const SizedBox(height: 20),
            Text(
              "No payment methods",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "No payment methods available\nat the moment.",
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

  Widget _buildShimmer(bool isDark, Color cardBg, Color divider) {
    final base = isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        children: List.generate(4, (i) {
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
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(13)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(height: 13, width: 110, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(6))),
                        const SizedBox(height: 8),
                        Container(height: 11, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(6))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(width: 22, height: 22, decoration: BoxDecoration(color: base, shape: BoxShape.circle)),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
