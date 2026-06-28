import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

class LegalPage {
  final int id;
  final String title;
  final String slug;
  final String url;

  LegalPage({
    required this.id,
    required this.title,
    required this.slug,
    required this.url,
  });

  factory LegalPage.fromJson(Map<String, dynamic> json) => LegalPage(
        id: json['id'] ?? 0,
        title: json['title'] ?? '',
        slug: json['slug'] ?? '',
        url: json['url'] ?? '',
      );
}

class LegalPagesController extends GetxController implements GetxService {
  List<LegalPage> pages = [];
  bool isLoading = true;
  String? error;

  Future<void> fetchLegalPages() async {
    isLoading = true;
    error = null;
    update();

    final response = await ApiHandler.get(
      Config.baseurl + Config.legalPagesUrls,
      context: null,
      headers: {
        'Content-type': 'application/json',
        'Accept': 'application/json',
      },
      showErrorSnackbar: false,
    );

    isLoading = false;

    if (response.success && response.data != null) {
      final data = response.data;
      if (data['Result'] == true && data['pages'] is List) {
        pages = (data['pages'] as List)
            .map((e) => LegalPage.fromJson(e))
            .toList();
      } else {
        error = data['message']?.toString() ?? 'Failed to load pages';
      }
    } else {
      error = 'Failed to load pages';
    }

    update();
  }
}
