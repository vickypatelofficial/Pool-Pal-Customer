import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/wallete_api_model.dart';
import '../app_screen/top_up_screen.dart';
import '../common_code/colore_screen.dart';

class WalletApiController extends GetxController implements GetxService {
  WalletAddApiModel? walletAddApiModel;
  bool isLoading = true;

  /// [amount] is what the user actually paid via Razorpay.
  /// [bonusAmount] is the extra amount credited due to a promotion (0 if no offer).
  /// The backend receives [amount] + [bonusAmount] as the total credit.
  Future walletaddapi({
    required String amount,
    required String uid,
    required String payment_id,
    double bonusAmount = 0,
    context,
  }) async {
    final double paid = double.tryParse(amount) ?? 0;
    final double total = paid + bonusAmount;

    final body = {
      "amount": total.toStringAsFixed(0),
      "paid_amount": paid.toStringAsFixed(0),
      "bonus_amount": bonusAmount.toStringAsFixed(0),
      "uid": uid,
      "payment_id": payment_id,
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.walletupapi,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (!response.success || response.data == null) {
      Fluttertoast.showToast(msg: "Something went Wrong....!!!");
      return null;
    }

    final data = response.data;

    if (data["Result"] == true) {
      walletAddApiModel = walletAddApiModelFromJson(response.rawBody ?? '');
      Fluttertoast.showToast(msg: walletAddApiModel!.message.toString());
      _showSuccessSheet(context, paid, bonusAmount, total);
      isLoading = false;
      update();
      return data;
    } else {
      Fluttertoast.showToast(msg: "${data["message"]}");
      return data;
    }
  }

  void _showSuccessSheet(
      BuildContext context, double paid, double bonus, double total) {
    final cur = currencybol.isEmpty ? '₹' : currencybol;
    showModalBottomSheet(
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20), topRight: Radius.circular(20)),
      ),
      context: context,
      builder: (BuildContext ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF6EE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF2E7D32), size: 48),
              ),
              const SizedBox(height: 16),
              Text(
                'Wallet Topped Up!',
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              if (bonus > 0) ...[
                // Paid row
                _summaryRow(
                    'Amount Paid', '$cur${paid.toStringAsFixed(0)}',
                    Colors.black54),
                const SizedBox(height: 4),
                // Bonus row
                _summaryRow(
                    'Bonus Credit 🎁', '+$cur${bonus.toStringAsFixed(0)}',
                    const Color(0xFF388E3C)),
                const Divider(height: 20),
                _summaryRow(
                    'Total Added to Wallet',
                    '$cur${total.toStringAsFixed(0)}',
                    theamcolor,
                    bold: true),
              ] else
                Text(
                  '$cur${paid.toStringAsFixed(0)} has been added to your wallet',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                      height: 1.5),
                ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30)),
                        side: const BorderSide(color: Colors.black26),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Done',
                          style: TextStyle(color: Colors.black87)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        backgroundColor: theamcolor,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30)),
                        elevation: 0,
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Add More',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryRow(String label, String value, Color valueColor,
      {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                color: Colors.black54)),
        Text(value,
            style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: bold ? 16 : 14,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: valueColor)),
      ],
    );
  }
}
