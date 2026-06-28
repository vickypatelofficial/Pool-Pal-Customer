import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_code/legal_pages_controller.dart';
import 'package:poolpal/app_screen/legal_page_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  final LegalPagesController _controller = Get.isRegistered<LegalPagesController>()
      ? Get.find<LegalPagesController>()
      : Get.put(LegalPagesController());

  @override
  void initState() {
    super.initState();
    _controller.fetchLegalPages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.grey.shade100,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Privacy & Security',
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        centerTitle: true,
      ),
      body: GetBuilder<LegalPagesController>(
        builder: (ctrl) {
          if (ctrl.isLoading) {
            return Center(
              child: CircularProgressIndicator(color: theamcolor),
            );
          }

          if (ctrl.error != null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, color: Colors.grey, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    ctrl.error!,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: ctrl.fetchLegalPages,
                    child: Text(
                      'Retry',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        color: theamcolor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          if (ctrl.pages.isEmpty) {
            return Center(
              child: Text(
                'No pages available',
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  color: Colors.grey,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            itemCount: ctrl.pages.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final page = ctrl.pages[index];
              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LegalPageScreen(
                        title: page.title,
                        url: page.url,
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      vertical: 18, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _iconForSlug(page.slug),
                        color: theamcolor,
                        size: 22,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          page.title,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  IconData _iconForSlug(String slug) {
    switch (slug) {
      case 'privacy_policy':
        return Icons.lock_outline;
      case 'terms_conditions':
        return Icons.description_outlined;
      case 'about_us':
        return Icons.info_outline;
      case 'contact_us':
        return Icons.support_agent_outlined;
      default:
        return Icons.article_outlined;
    }
  }
}
