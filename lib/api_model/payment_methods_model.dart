// To parse this JSON data, do
//
//     final paymentMethodsModel = paymentMethodsModelFromJson(jsonString);

import 'dart:convert';

PaymentMethodsModel paymentMethodsModelFromJson(String str) =>
    PaymentMethodsModel.fromJson(json.decode(str));

String paymentMethodsModelToJson(PaymentMethodsModel data) =>
    json.encode(data.toJson());

class PaymentMethodsModel {
  int? responseCode;
  bool? result;
  String? message;
  String? currentPaymentId;
  String? defaultPayment;
  int? walletBalance;
  List<PaymentMethodItem>? paymentList;

  PaymentMethodsModel({
    this.responseCode,
    this.result,
    this.message,
    this.currentPaymentId,
    this.defaultPayment,
    this.walletBalance,
    this.paymentList,
  });

  factory PaymentMethodsModel.fromJson(Map<String, dynamic> json) =>
      PaymentMethodsModel(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        message: json["message"],
        currentPaymentId: json["current_payment_id"]?.toString(),
        defaultPayment: json["default_payment"]?.toString(),
        walletBalance: json["wallet_balance"],
        paymentList: json["payment_list"] == null
            ? []
            : List<PaymentMethodItem>.from(
                json["payment_list"]!.map((x) => PaymentMethodItem.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "current_payment_id": currentPaymentId,
        "default_payment": defaultPayment,
        "wallet_balance": walletBalance,
        "payment_list": paymentList == null
            ? []
            : List<dynamic>.from(paymentList!.map((x) => x.toJson())),
      };
}

class PaymentMethodItem {
  int? id;
  String? name;
  String? image;

  PaymentMethodItem({
    this.id,
    this.name,
    this.image,
  });

  factory PaymentMethodItem.fromJson(Map<String, dynamic> json) =>
      PaymentMethodItem(
        id: json["id"],
        name: json["name"],
        image: json["image"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "image": image,
      };
}
