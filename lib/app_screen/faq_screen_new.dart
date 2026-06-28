import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/common_code/common_button.dart';
class FAQsScreen extends StatefulWidget {
  const FAQsScreen({super.key});

  @override
  State<FAQsScreen> createState() => _FAQsScreenState();
}

class _FAQsScreenState extends State<FAQsScreen> {
  final TextEditingController searchController = TextEditingController();

  final List<FAQItem> faqList = [
    FAQItem(
      "How do I schedule a ride?",
      "To schedule a ride, tap the “Where to?” field and enter your destination. Then tap the clock icon to select pickup date and time.",
    ),
    FAQItem(
      "What payment methods are accepted?",
      "We accept UPI, debit cards, credit cards, wallets and cash.",
    ),
    FAQItem(
      "Can I cancel a ride?",
      "Yes, you can cancel a ride before pickup. Cancellation charges may apply.",
    ),
    FAQItem(
      "How do I add a stop to my ride?",
      "Tap on ‘Add Stop’ while booking and enter the additional location.",
    ),
    FAQItem(
      "What if I left something in the car?",
      "Please contact support from the Help section to report lost items.",
    ),
    FAQItem(
      "How do I rate my driver?",
      "After completing the ride, the rating screen appears automatically.",
    ),
    FAQItem(
      "Are rides available 24/7?",
      "Yes, rides are available 24/7 based on driver availability.",
    ),
    FAQItem(
      "How do I report a safety issue?",
      "Use the Help & Support section to report any safety concerns.",
    ),
  ];

  late List<FAQItem> filteredFaqList;

  @override
  void initState() {
    super.initState();
    filteredFaqList = List.from(faqList);
  }

  void _filterFAQs(String query) {
    if (query.isEmpty) {
      filteredFaqList = List.from(faqList);
    } else {
      filteredFaqList = faqList.where((faq) {
        return faq.question.toLowerCase().contains(query.toLowerCase()) ||
            faq.answer.toLowerCase().contains(query.toLowerCase());
      }).toList();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: notifier.background,

      /// APP BAR
      appBar: AppBar(
        backgroundColor: notifier.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 24, color: Colors.black),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "FAQs",
          style: TextStyle(
            fontFamily: AppFonts.medium,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        centerTitle: true,
      ),

      /// BODY
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// SEARCH BAR
            ///  /// 🔍 SEARCH
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: CommonTextfiled400(
              controller: searchController,
              txt: 'Search for help...',
              context: context,
              borderRadius: 15,
              onChanged: _filterFAQs,
              prefixWidget: const Padding(
                padding: EdgeInsets.only(left: 10),
                child: Icon(Icons.search, color: Color(0xffE5E7EB)),
              ),
              keyboardType: null,
              validator: (String? p1) {},
            ),
          ),
           
            const SizedBox(height: 16),

            /// FAQ LIST
            Expanded(
              child: filteredFaqList.isEmpty
                  ? const Center(
                      child: Text(
                        "No results found",
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filteredFaqList.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        return _faqTile(filteredFaqList[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// FAQ TILE
  Widget _faqTile(FAQItem item) {
    return Theme(
      data: ThemeData().copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white,
          border: Border.all(color: Colors.black.withOpacity(.2)),
          // boxShadow: const [
          //   BoxShadow(color: Color(0xffE5E7EB))
          // ],
        ),
        child: ExpansionTile(
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          childrenPadding:
              const EdgeInsets.fromLTRB(14, 0, 14, 14),
          trailing: const Icon(
            Icons.keyboard_arrow_down,
            color: Colors.black54,
          ),
          title: Text(
            item.question,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          children: [
            Text(
              item.answer,
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// MODEL
class FAQItem {
  final String question;
  final String answer;

  FAQItem(this.question, this.answer);
}
