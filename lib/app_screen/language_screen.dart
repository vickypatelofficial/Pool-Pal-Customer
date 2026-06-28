// ignore_for_file: prefer_const_constructors, file_names

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/languge_controller.dart';
import 'package:poolpal/common_code/locale_controller.dart';
import 'package:poolpal/utills/app_fonts.dart';

bool rtl = false;

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late ColorNotifier notifier;
  int selectedIndex = 0;
  LanguageModel? selectedLang;

  final TextEditingController searchController = TextEditingController();
  late List<LanguageModel> languageList;
  late List<LanguageModel> filteredList;

  final language1 language11 = Get.put(language1());

  @override
  void initState() {
    super.initState();
    languageList = [
      LanguageModel(
        image: 'assets/L-English.png',
        displayText: 'English',
        originalText: 'Default',
        localeKey: 'en_English',
        locale: const Locale('en', 'English'),
      ),
      LanguageModel(
        image: 'assets/L-Hindi-Gujarati.png',
        displayText: 'हिन्दी',
        originalText: 'Hindi',
        localeKey: 'en_Hindi',
        locale: const Locale('en', 'Hindi'),
      ),
      LanguageModel(
        image: 'assets/L-Hindi-Gujarati.png',
        displayText: 'తెలుగు',
        originalText: 'Telugu',
        localeKey: 'en_Telugu',
        locale: const Locale('en', 'Telugu'),
        isRtl: true,
      ),
    ];
    filteredList = List.from(languageList);
    _setInitialSelected();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _setInitialSelected() {
    for (int i = 0; i < languageList.length; i++) {
      if (languageList[i].locale.toString() == Get.locale.toString()) {
        selectedIndex = i;
        selectedLang = languageList[i];
        rtl = languageList[i].isRtl;
        break;
      }
    }
  }

  void _filterLanguage(String query) {
    setState(() {
      filteredList = query.isEmpty
          ? List.from(languageList)
          : languageList.where((lang) {
              return lang.displayText
                      .toLowerCase()
                      .contains(query.toLowerCase()) ||
                  lang.originalText.toLowerCase().contains(query.toLowerCase());
            }).toList();
    });
  }

  Future<void> _onLanguageSelect(LanguageModel lang, int index) async {
    final LocaleController localeController = Get.find<LocaleController>();
    await localeController.changeLocale(lang.locale);

    pickupcontroller.clear();
    dropcontroller.clear();
    latitudepick = longitudepick = 0.0;
    latitudedrop = longitudedrop = 0.0;
    picktitle = droptitle = "";
    picksubtitle = dropsubtitle = "";
    droptitlelist = [];

    Get.offAll(() => BottomNavBarScreen());
  }

  Future<void> _saveChanges() async {
    final lang = selectedLang ?? languageList[selectedIndex];
    final currentLocale = Get.locale.toString();
    if (lang.locale.toString() == currentLocale) {
      Navigator.pop(context);
      return;
    }
    await _onLanguageSelect(lang, languageList.indexOf(lang));
  }

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    final isDark = notifier.isDark;
    final bg = isDark ? const Color(0xff111827) : Colors.white;
    final cardBg = isDark ? const Color(0xff1E2533) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xff111827);
    final textSecondary =
        isDark ? const Color(0xff9CA3AF) : const Color(0xff6B7280);
    final divider = isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);
    final searchBg = isDark ? const Color(0xff1E2533) : const Color(0xffF9FAFB);
    final searchBorder =
        isDark ? const Color(0xff2D3748) : const Color(0xffE5E7EB);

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
            child: Icon(Icons.arrow_back_ios_new_rounded,
                color: textPrimary, size: 20),
          ),
        ),
        title: Text(
          'Language'.tr,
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
      body: Column(
        children: [
          // Subtitle
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Text(
              'Select your preferred language for the best experience',
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 13,
                color: textSecondary,
                height: 1.5,
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: searchBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: searchBorder),
              ),
              child: TextField(
                controller: searchController,
                onChanged: _filterLanguage,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                  color: textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Search languages...',
                  hintStyle: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 14,
                    color: textSecondary,
                  ),
                  prefixIcon: Icon(Icons.search_rounded,
                      color: textSecondary, size: 20),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Language list
          Expanded(
            child: filteredList.isEmpty
                ? Center(
                    child: Text(
                      'No languages found',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        color: textSecondary,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredList.length,
                    itemBuilder: (context, index) {
                      final lang = filteredList[index];
                      final realIndex = languageList.indexOf(lang);
                      final isSelected = selectedIndex == realIndex;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _languageTile(
                          lang: lang,
                          isSelected: isSelected,
                          realIndex: realIndex,
                          isDark: isDark,
                          cardBg: cardBg,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          divider: divider,
                        ),
                      );
                    },
                  ),
          ),

          // Save button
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                onPressed: _saveChanges,
                child: Text(
                  'Save Changes'.tr,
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
      ),
    );
  }

  Widget _languageTile({
    required LanguageModel lang,
    required bool isSelected,
    required int realIndex,
    required bool isDark,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color divider,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: isSelected
            ? Border.all(color: theamcolor, width: 2)
            : isDark
                ? Border.all(color: divider)
                : Border.all(color: const Color(0xffF3F4F6)),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color:
                      Colors.black.withValues(alpha: isSelected ? 0.08 : 0.05),
                  blurRadius: isSelected ? 12 : 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() {
              selectedIndex = realIndex;
              selectedLang = lang;
              rtl = lang.isRtl;
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Flag image
                // Container(
                //   width: 46,
                //   height: 46,
                //   decoration: BoxDecoration(
                //     shape: BoxShape.circle,
                //     image: DecorationImage(
                //       image: AssetImage(lang.image),
                //       fit: BoxFit.cover,
                //     ),
                //     border: Border.all(
                //       color: isSelected
                //           ? theamcolor.withValues(alpha: 0.3)
                //           : Colors.transparent,
                //       width: 2,
                //     ),
                //   ),
                // ),
                // const SizedBox(width: 14),
                // Text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.displayText,
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lang.originalText,
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 12,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Custom radio
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? theamcolor : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? theamcolor
                          : textSecondary.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check_rounded,
                          color: Colors.white, size: 13)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LanguageModel {
  final String image;
  final String displayText;
  final String originalText;
  final String localeKey;
  final Locale locale;
  final bool isRtl;

  LanguageModel({
    required this.image,
    required this.displayText,
    required this.originalText,
    required this.localeKey,
    required this.locale,
    this.isRtl = false,
  });
}
