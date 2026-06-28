class ProfileUpdateModel {
  int? responseCode;
  bool? result;
  String? message;
  CustomerData? customerData;

  ProfileUpdateModel({
    this.responseCode,
    this.result,
    this.message,
    this.customerData,
  });

  factory ProfileUpdateModel.fromJson(Map<String, dynamic> json) {
    return ProfileUpdateModel(
      responseCode: json['ResponseCode'],
      result: json['Result'],
      message: json['message'],
      customerData: json['customer_data'] != null
          ? CustomerData.fromJson(json['customer_data'])
          : null,
    );
  }
}

class CustomerData {
  int? id;
  String? profileImage;
  String? name;
  String? email;
  String? countryCode;
  String? phone;
  String? password;
  String? status;
  String? referralCode;
  String? wallet;
  String? date;
  String? oneSignalId;
  String? fcmToken;
  String? platform;
  String? tokenUpdatedAt;

  CustomerData({
    this.id,
    this.profileImage,
    this.name,
    this.email,
    this.countryCode,
    this.phone,
    this.password,
    this.status,
    this.referralCode,
    this.wallet,
    this.date,
    this.oneSignalId,
    this.fcmToken,
    this.platform,
    this.tokenUpdatedAt,
  });

  factory CustomerData.fromJson(Map<String, dynamic> json) {
    return CustomerData(
      id: json['id'],
      profileImage: json['profile_image'],
      name: json['name'],
      email: json['email'],
      countryCode: json['country_code'],
      phone: json['phone'],
      password: json['password'],
      status: json['status'],
      referralCode: json['referral_code'],
      wallet: json['wallet'],
      date: json['date'],
      oneSignalId: json['one_signal_id'],
      fcmToken: json['fcm_token'],
      platform: json['platform'],
      tokenUpdatedAt: json['token_updated_at'],
    );
  }
}
