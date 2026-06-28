import 'dart:convert';

WalletBannersApiModel walletBannersApiModelFromJson(String str) =>
    WalletBannersApiModel.fromJson(json.decode(str));

class WalletBannersApiModel {
  int? responseCode;
  bool? result;
  String? message;
  List<WalletBanner>? banners;

  WalletBannersApiModel({
    this.responseCode,
    this.result,
    this.message,
    this.banners,
  });

  factory WalletBannersApiModel.fromJson(Map<String, dynamic> json) =>
      WalletBannersApiModel(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        message: json["message"],
        banners: json["banners"] == null
            ? []
            : List<WalletBanner>.from(
                json["banners"]!.map((x) => WalletBanner.fromJson(x))),
      );
}

class WalletBanner {
  int? id;
  String? imageUrl;
  String? title;
  String? subtitle;
  // rechargeAmount: the amount user needs to pay (e.g. 1000)
  double? rechargeAmount;
  // bonusAmount: extra amount added to wallet (e.g. 200)
  double? bonusAmount;
  bool? isActive;

  WalletBanner({
    this.id,
    this.imageUrl,
    this.title,
    this.subtitle,
    this.rechargeAmount,
    this.bonusAmount,
    this.isActive,
  });

  factory WalletBanner.fromJson(Map<String, dynamic> json) => WalletBanner(
        id: json["id"],
        imageUrl: json["image_url"],
        title: json["title"],
        subtitle: json["subtitle"],
        rechargeAmount: json["recharge_amount"] != null
            ? double.tryParse(json["recharge_amount"].toString())
            : null,
        bonusAmount: json["bonus_amount"] != null
            ? double.tryParse(json["bonus_amount"].toString())
            : null,
        isActive: json["is_active"] == 1 || json["is_active"] == true,
      );

  /// Total amount credited to wallet = recharge + bonus
  double get totalCredit => (rechargeAmount ?? 0) + (bonusAmount ?? 0);

  bool get hasOffer => (bonusAmount ?? 0) > 0 && (rechargeAmount ?? 0) > 0;
}
