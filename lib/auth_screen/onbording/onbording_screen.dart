import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/auth_screen/login_screen.dart';
import 'package:poolpal/common_code/custom_scaffold.dart';

class OnboardingNewScreen extends StatefulWidget {
  const OnboardingNewScreen({super.key});

  @override
  State<OnboardingNewScreen> createState() => _OnboardingNewScreenState();
}

class _OnboardingNewScreenState extends State<OnboardingNewScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  static const double _swipeThreshold = 80;

  final List<Map<String, dynamic>> pages = [
    {
      "image": "assets/images/onboarding1.png",
      "title": "Your Everyday Rides,\n Made Easy.",
      "subtitle": "Get quick & affordable rides anytime",
      "color": const Color(0xFFF5B000),
    },
    {
      "image": "assets/images/onboarding2.png",
      "title": "We Move For You",
      "subtitle": "When trust is must, choose us.",
      "color": const Color(0xFF0B4DB6),
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.position.addListener(_onScroll);
      }
    });
  }

  @override
  void dispose() {
    if (_pageController.hasClients) {
      _pageController.position.removeListener(_onScroll);
    }
    _pageController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!mounted) return;
    final pos = _pageController.position;
    final isLastPage = _currentIndex == pages.length - 1;
    final overscrolledRight =
        pos.pixels > pos.maxScrollExtent + _swipeThreshold;
    if (isLastPage && overscrolledRight) {
      if (_pageController.hasClients) {
        _pageController.position.removeListener(_onScroll);
      }
      _navigateToLogin();
    }
  }

  Future<void> _markOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
  }

  void _navigateToLogin() {
    _markOnboardingSeen();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const PoolpalLoginPage()),
      (route) => false,
    );
  }

  void _nextPage() {
    if (_currentIndex < pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    } else {
      _navigateToLogin();
    }
  }

  void _previousPage() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          /// PAGE VIEW
          PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: pages.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final page = pages[index];
              final isActive = _currentIndex == index;

              return Container(
                color: page["color"],
                child: Column(
                  children: [
                    /// IMAGE AREA
                    Stack(
                      children: [
                        Column(
                          children: [
                            SizedBox(
                              height: size.height * 0.64,
                              child: AnimatedScale(
                                scale: isActive ? 1 : 0.9,
                                duration: const Duration(milliseconds: 500),
                                curve: Curves.easeOut,
                                child: AnimatedOpacity(
                                  opacity: isActive ? 1 : 0,
                                  duration: const Duration(milliseconds: 500),
                                  child: Image.asset(
                                    page["image"],
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                  ),
                                ),
                              ),
                            ),
                           const SizedBox(
                              height: 10,
                            )
                          ],
                        ),
                        Positioned(
                          bottom: 0,
                          child: Container(
                            height: 20,
                            width: MediaQuery.of(context).size.width,
                            decoration: const BoxDecoration(
                                borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(32),
                                    topRight: Radius.circular(32)),
                                color: Colors.white),
                          ),
                        )
                      ],
                    ),

                    Expanded(
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: size.width * 0.08,
                          vertical: size.height * 0.025,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                              // top: Radius.circular(32),
                              ),
                        ),
                        child: Column(
                          children: [
                            /// TITLE
                            AnimatedSlide(
                              duration: const Duration(milliseconds: 400),
                              offset:
                                  isActive ? Offset.zero : const Offset(0, 0.2),
                              child: Text(
                                (page["title"] as String).tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontFamily: 'GoogleSans',
                                    fontSize: size.width * 0.065,
                                    fontWeight: FontWeight.w600,
                                    height: 1.25),
                              ),
                            ),
                            const SizedBox(height: 7),

                            /// SUBTITLE
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 500),
                              opacity: isActive ? 1 : 0,
                              child: Text(
                                (page["subtitle"] as String).tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'GoogleSans',
                                  fontSize: size.width * 0.04,
                                  color: const Color(0xff6B7280),
                                  height: 1.5,
                                ),
                              ),
                            ),

                            const Spacer(),

                            /// BOTTOM CONTROLS (COLUMN AS YOU ASKED)
                            Column(
                              children: [
                                /// DOTS
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                    pages.length,
                                    (dotIndex) => AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 300),
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      height: 8,
                                      width: _currentIndex == dotIndex ? 22 : 8,
                                      decoration: BoxDecoration(
                                        color: _currentIndex == dotIndex
                                            ? Colors.black
                                            : Colors.grey.shade400,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 16),

                                /// ARROWS + SKIP
                                SafeArea(
                                  top: false,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      /// SKIP BUTTON (outlined)
                                      OutlinedButton(
                                        onPressed: _navigateToLogin,
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.black,
                                          side: const BorderSide(
                                            color:
                                                Colors.black, // light grey border
                                            width: 1,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(15),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 10,
                                          ),
                                        ),
                                        child: Text(
                                          "Skip".tr,
                                          style: TextStyle(
                                            fontFamily: 'GoogleSans',
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  
                                      /// ARROW BUTTONS
                                      Row(
                                        children: [
                                          /// BACK
                                          InkWell(
                                            borderRadius:
                                                BorderRadius.circular(22),
                                            onTap: _previousPage,
                                            child: Container(
                                              height: 40,
                                              width: 40,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: _currentIndex == 0
                                                      ? Colors.grey
                                                      : Colors.black,
                                                  width: 1,
                                                ),
                                              ),
                                              child: Icon(
                                                Icons.arrow_back_ios_new,
                                                size: 18,
                                                color: _currentIndex == 0
                                                    ? Colors.grey
                                                    : Colors.black,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                  
                                          /// NEXT
                                          InkWell(
                                            borderRadius:
                                                BorderRadius.circular(22),
                                            onTap: _nextPage,
                                            child: Container(
                                              height: 40,
                                              width: 40,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color:
                                                      // _currentIndex == 1
                                                      //     ? Colors.grey
                                                      //     :
                                                      Colors.black,
                                                  width: 1,
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.arrow_forward_ios,
                                                size: 18,
                                                color:
                                                    //  _currentIndex == 1
                                                    //     ? Colors.grey
                                                    //     :
                                                    Colors.black,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
