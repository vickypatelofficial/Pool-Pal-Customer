class RazorpayOrderResponse {
  final int? responseCode;
  final bool? result;
  final String? message;
  final String? razorpayKeyId;
  final String? razorpayOrderId;
  // Stable Razorpay customer id (cus_XXX) returned by the backend so the
  // mobile Razorpay checkout can pass `customer_id` + `remember_customer`
  // and surface saved cards on subsequent sessions. Null on older backend
  // builds — checkout still works, just without the saved-card UX.
  final String? razorpayCustomerId;
  final dynamic amount;
  final String? currency;
  final OrderDetails? orderDetails;

  RazorpayOrderResponse({
    this.responseCode,
    this.result,
    this.message,
    this.razorpayKeyId,
    this.razorpayOrderId,
    this.razorpayCustomerId,
    this.amount,
    this.currency,
    this.orderDetails,
  });

  factory RazorpayOrderResponse.fromJson(Map<String, dynamic> json) {
    return RazorpayOrderResponse(
      responseCode: json["ResponseCode"],
      result: json["Result"],
      message: json["message"],
      razorpayKeyId: json["razorpay_key_id"],
      razorpayOrderId: json["razorpay_order_id"],
      razorpayCustomerId: json["razorpay_customer_id"],
      amount: json["amount"],
      currency: json["currency"],
      orderDetails: json["order_details"] != null
          ? OrderDetails.fromJson(json["order_details"])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "ResponseCode": responseCode,
      "Result": result,
      "message": message,
      "razorpay_key_id": razorpayKeyId,
      "razorpay_order_id": razorpayOrderId,
      "razorpay_customer_id": razorpayCustomerId,
      "amount": amount,
      "currency": currency,
      "order_details": orderDetails?.toJson(),
    };
  }
}

class OrderDetails {
  final String? orderId;
  final dynamic amount;
  final dynamic walletUsed;
  final dynamic totalBill;
  final String? bookingType;
  final String? driverId;

  OrderDetails({
    this.orderId,
    this.amount,
    this.walletUsed,
    this.totalBill,
    this.bookingType,
    this.driverId,
  });

  factory OrderDetails.fromJson(Map<String, dynamic> json) {
    return OrderDetails(
      orderId: json["order_id"],
      amount: json["amount"],
      walletUsed: json["wallet_used"],
      totalBill: json["total_bill"],
      bookingType: json["booking_type"],
      driverId: json["driver_id"],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "order_id": orderId,
      "amount": amount,
      "wallet_used": walletUsed,
      "total_bill": totalBill,
      "booking_type": bookingType,
      "driver_id": driverId,
    };
  }
}
