// ignore_for_file: avoid_print

import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class RazorPayClass {
  late Razorpay _razorpay;

  openCheckout(
      {required String key,
      required String amount,
      required String number,
      required String razorOrderId,
      required String name,
      String? customerId}) async {
    try {
      // Razorpay iOS requires amount as int (in paise), not String
      final int amountInPaise = (double.parse(amount) * 100).round();
      var options = <String, dynamic>{
        'key': key,
        'amount': amountInPaise,
        'name': name,
        'description': '',
        'timeout': 300,
        'retry': {'enabled': true, 'max_count': 1},
        'prefill': {'contact': number, 'name': name},
      };
      // send_sms_hash is Android-only — causes issues on iOS
      if (Platform.isAndroid) {
        options['send_sms_hash'] = true;
      }
      // Only include order_id when provided — omitting it allows Razorpay
      // to work without a backend-created order (e.g. wallet top-up)
      if (razorOrderId.isNotEmpty) {
        options['order_id'] = razorOrderId;
      }
      // Stable Razorpay customer id (cus_XXX) so saved-card tokens
      // surface on subsequent sessions. Required for "Save this card as
      // per RBI guidelines" to actually work — without it Razorpay
      // treats each session as anonymous.
      if (customerId != null && customerId.isNotEmpty) {
        options['customer_id'] = customerId;
        options['remember_customer'] = true;
      }

      debugPrint('--- Razorpay openCheckout ---');
      debugPrint('Key: $key');
      debugPrint('Amount (paise): $amountInPaise');
      debugPrint('Order ID: $razorOrderId');
      debugPrint('Options: $options');

      _razorpay.open(options);
      debugPrint('--- Razorpay open() called successfully ---');
    } on PlatformException catch (e) {
      debugPrint('Razorpay PlatformException: ${e.code} - ${e.message}');
      debugPrint('Details: ${e.details}');
    } catch (e, s) {
      debugPrint('Razorpay openCheckout error: $e');
      debugPrint('Razorpay openCheckout stacktrace: $s');
    }
  }

  initiateRazorPay(
      {required Function handlePaymentSuccess,
      required Function handlePaymentError,
      required Function handleExternalWallet}) {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, handleExternalWallet);
  }

  desposRazorPay() {
    _razorpay.clear();
  }
}
