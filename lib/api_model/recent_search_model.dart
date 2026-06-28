class RecentSearchModel {
  int? responseCode;
  bool? result;
  String? message;
  List<RecentSearch>? recentSearches;

  RecentSearchModel({
    this.responseCode,
    this.result,
    this.message,
    this.recentSearches,
  });

  RecentSearchModel.fromJson(Map<String, dynamic> json) {
    responseCode = json['ResponseCode'];
    result = json['Result'];
    message = json['message'];
    if (json['recent_searches'] != null) {
      recentSearches = <RecentSearch>[];
      json['recent_searches'].forEach((v) {
        recentSearches!.add(RecentSearch.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['ResponseCode'] = responseCode;
    data['Result'] = result;
    data['message'] = message;
    if (recentSearches != null) {
      data['recent_searches'] = recentSearches!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class RecentSearch {
  String? title;
  String? subtitle;
  double? latitude;
  double? longitude;
  String? type;

  RecentSearch({
    this.title,
    this.subtitle,
    this.latitude,
    this.longitude,
    this.type,
  });

  RecentSearch.fromJson(Map<String, dynamic> json) {
    title = json['title'];
    subtitle = json['subtitle'];
    latitude = json['latitude'];
    longitude = json['longitude'];
    type = json['type'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['title'] = title;
    data['subtitle'] = subtitle;
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['type'] = type;
    return data;
  }
}
