// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code_goods/notification_service.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/auth_screen/login_screen.dart';
import 'package:poolpal/auth_screen/onbording/onbording_screen.dart';
import '../app_screen/map_screen.dart';
import '../app_screen/permisiion_screen.dart';
import '../common_code/colore_screen.dart';
import 'onbording_screen.dart';
import 'personal_details.dart';

class Splase_Screen extends StatefulWidget {
  const Splase_Screen({super.key});

  @override
  State<Splase_Screen> createState() => _Splase_ScreenState();
}

class _Splase_ScreenState extends State<Splase_Screen>
    with TickerProviderStateMixin {
  bool? isLogin;
  late AnimationController _logoController;
  late AnimationController _pulseController;
  late AnimationController _fadeController;
  late Animation<double> _logoAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Logo scale animation
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // Pulse animation for the glow effect
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    // Fade in animation
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _logoAnimation = CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    );

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );

    // Start animations
    _logoController.forward();
    _fadeController.forward();

    fun();
    // Hard safety net: if fun()'s normal navigation hasn't happened by 6s
    // (e.g. an unexpected plugin/platform error stalled the async flow),
    // force-navigate so the user is never trapped on the splash.
    _safetyNetTimer = Timer(const Duration(seconds: 6), () {
      if (!mounted || _navigated) return;
      debugPrint('⚠️ Splash safety net firing — forcing navigation to login');
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const PoolpalLoginPage()),
          (route) => false);
    });
    // Defer getColor() to the first frame. The `notifier` field used to be
    // a throw-away instance constructed on _MyAppState creation — build()
    // overwrites it with Provider.of, but initState's getColor() ran BEFORE
    // build, writing dark-mode state into the throw-away instance and
    // silently losing it. addPostFrameCallback guarantees build has run.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      getColor();
    });
  }

  Timer? _safetyNetTimer;
  bool _navigated = false;

  void _goTo(Widget screen) {
    if (_navigated || !mounted) return;
    debugPrint('🟢 Splash _goTo(${screen.runtimeType})');
    _navigated = true;
    _safetyNetTimer?.cancel();
    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => screen),
        (route) => false);
  }

  @override
  void dispose() {
    _safetyNetTimer?.cancel();
    _logoController.dispose();
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  getColor() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool? previusstate = prefs.getBool("isDark");
    if (previusstate == null) {
      notifier.isAvailable(false);
    } else {
      notifier.isAvailable(previusstate);
    }
  }

  LocationPermission? permission;
  Future fun() async {
    debugPrint('🟢 Splash fun() start');
    try {
      final prefs = await SharedPreferences.getInstance();
      // Default false: unknown state = not logged in, send to login/onboarding
      final loggedIn = prefs.getBool("UserLogin") ?? false;
      debugPrint('🟢 Splash UserLogin=$loggedIn');
      if (mounted) setState(() => isLogin = loggedIn);

      if (loggedIn) {
        final onboardingSeen = prefs.getBool('onboarding_seen') ?? false;
        final pendingPhone = prefs.getString('pending_details_phone');
        Timer(const Duration(seconds: 3), () {
          if (!mounted) return;
          if (pendingPhone != null && pendingPhone.isNotEmpty) {
            _goTo(PersonalDetailsScreen(phone: pendingPhone));
          } else {
            _goTo(onboardingSeen
                ? const PoolpalLoginPage()
                : const OnboardingNewScreen());
          }
        });
      } else {
        // Geolocator.checkPermission throws on unsupported platforms (e.g.
        // Windows desktop) and when the location service plugin fails to
        // register. Treat any failure as "denied" so we route the user to
        // the permission screen instead of stalling the splash forever.
        try {
          permission = await Geolocator.checkPermission();
          debugPrint('🟢 Splash Geolocator perm=$permission');
        } catch (e) {
          debugPrint('⚠️ Geolocator.checkPermission failed: $e');
          permission = LocationPermission.denied;
        }
        Timer(const Duration(seconds: 3), () async {
          debugPrint('🟢 Splash 3s timer fired, perm=$permission');
          if (!mounted) return;
          if (permission == LocationPermission.denied ||
              permission == LocationPermission.deniedForever ||
              permission == null) {
            _goTo(const Permission_screen());
          } else {
            // Notification init can throw on iOS when APNs registration
            // fails (corrupted entitlements, missing push capability in dev).
            // Don't let that block the user from entering the app.
            try {
              await NotificationService().initNotifications();
            } catch (e) {
              debugPrint('⚠️ initNotifications error: $e');
            }
            _goTo(BottomNavBarScreen());
          }
        });
      }
    } catch (e, s) {
      debugPrint('⚠️ Splash fun() failed, falling back to login: $e\n$s');
      Timer(const Duration(seconds: 3), () {
        _goTo(const PoolpalLoginPage());
      });
    }
  }

  Future getDataFromLocal() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      isLogin = prefs.getBool("UserLogin") ?? false;
    });
  }

  ColorNotifier notifier = ColorNotifier();
  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return Scaffold(
      body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            // gradient: LinearGradient(
            //   begin: Alignment.topLeft,
            //   end: Alignment.bottomRight,
            //   colors: [
            //     splashGradientStart,
            //     splashGradientEnd,
            //   ],
            // ),
          ),
          child: SafeArea(
            child: Center(
              child: Column(
                children: [
                  Image.asset(
                    "assets/images/splash.gif",
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
          )
          // decoration: BoxDecoration(
          //   gradient: LinearGradient(
          //     begin: Alignment.topLeft,
          //     end: Alignment.bottomRight,
          //     colors: [
          //       notifier.background,
          //       notifier.background,
          //       theamcolor.withOpacity(0.05),
          //     ],
          //   ),
          // ),
          // child: Stack(
          //   children: [
          //     //   Animated circular ripples in background
          //     Center(
          //       child: AnimatedBuilder(
          //         animation: _pulseAnimation,
          //         builder: (context, child) {
          //           return Container(
          //             width: 400 * _pulseAnimation.value,
          //             height: 400 * _pulseAnimation.value,
          //             decoration: BoxDecoration(
          //               shape: BoxShape.circle,
          //               gradient: RadialGradient(
          //                 colors: [
          //                   theamcolor.withOpacity(0.1),
          //                   theamcolor.withOpacity(0.03),
          //                   Colors.transparent,
          //                 ],
          //               ),
          //             ),
          //           );
          //         },
          //       ),
          //     ),

          //     // Second ripple layer with different timing
          //     Center(
          //       child: AnimatedBuilder(
          //         animation: _pulseAnimation,
          //         builder: (context, child) {
          //           return Container(
          //             width: 300 * (2 - _pulseAnimation.value),
          //             height: 300 * (2 - _pulseAnimation.value),
          //             decoration: BoxDecoration(
          //               shape: BoxShape.circle,
          //               gradient: RadialGradient(
          //                 colors: [
          //                   theamcolor.withOpacity(0.08),
          //                   theamcolor.withOpacity(0.02),
          //                   Colors.transparent,
          //                 ],
          //               ),
          //             ),
          //           );
          //         },
          //       ),
          //     ),

          //     // Main content
          //     Center(
          //       child: FadeTransition(
          //         opacity: _fadeAnimation,
          //         child: Column(
          //           mainAxisAlignment: MainAxisAlignment.center,
          //           children: [
          //             // Animated logo with scale effect
          //             ScaleTransition(
          //               scale: _logoAnimation,
          //               child: AnimatedBuilder(
          //                 animation: _pulseAnimation,
          //                 builder: (context, child) {
          //                   return Transform.scale(
          //                     scale: _pulseAnimation.value,
          //                     child: Container(
          //                       decoration: BoxDecoration(
          //                         shape: BoxShape.circle,
          //                         color: Colors.white,
          //                         boxShadow: [
          //                           BoxShadow(
          //                             color: theamcolor.withOpacity(
          //                                 0.3 * _pulseAnimation.value),
          //                             spreadRadius: 20 * _pulseAnimation.value,
          //                             blurRadius: 40 * _pulseAnimation.value,
          //                             offset: const Offset(0, 0),
          //                           ),
          //                         ],
          //                       ),
          //                       child: ClipOval(
          //                         child: Container(
          //                           height: 280,
          //                           width: 280,
          //                           color: Colors.white,
          //                           child: Image.asset(
          //                             "assets/images/poolpal_logo.png",
          //                             height: 240,
          //                             width: 240,
          //                           ),
          //                         ),
          //                       ),
          //                     ),
          //                   );
          //                 },
          //               ),
          //             ),

          //             const SizedBox(height: 40),
          //           ],
          //         ),
          //       ),
          //     ),

          //     // Bottom text with fade animation
          //     Positioned(
          //       bottom: 50,
          //       left: 0,
          //       right: 0,
          //       child: FadeTransition(
          //         opacity: _fadeAnimation,
          //         child: Column(
          //           children: [
          //             Text(
          //               'PoolPal',
          //               style: TextStyle(
          //                 color: theamcolor,
          //                 fontSize: 24,
          //                 fontWeight: FontWeight.bold,
          //                 letterSpacing: 1.2,
          //               ),
          //             ),
          //             const SizedBox(height: 8),
          //             Text(
          //               'Your ride, your way',
          //               style: TextStyle(
          //                 color: notifier.textColor.withOpacity(0.6),
          //                 fontSize: 14,
          //                 letterSpacing: 0.5,
          //               ),
          //             ),
          //           ],
          //         ),
          //       ),
          //     ),
          //   ],
          // ),

          ),
    );
  }

  // Future getDataFromLocal() async {
  //   final SharedPreferences prefs = await SharedPreferences.getInstance();
  //   setState(() {
  //     isLogin = prefs.getBool("UserLogin") ?? true;
  //   });
  // }
}
