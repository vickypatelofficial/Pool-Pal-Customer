// ignore_for_file: avoid_print, deprecated_member_use

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:poolpal/app_screen/account_screen.dart';
import 'package:poolpal/common_code/bottom_nav_provider.dart';
import 'package:poolpal/app_screen/banners_home.dart';
import 'package:poolpal/app_screen/dosti/dosti_search_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Services data
// ---------------------------------------------------------------------------
const List<Map<String, dynamic>> _kServices = [
  {
    "key": "Taxi Booking",
    "title": "Taxi Booking",
    "image": "assets/images/taxi.png",
    "color": Color(0xffEDCE0F),
    "gradient": [Color(0xffEDCE0F), Color(0xffD3A61D)],
    "active": true,
  },
  {
    "key": "Goods & Transport",
    "title": "Goods & Transport",
    "image": "assets/images/goods.png",
    "color": Color(0xff0088FF),
    "gradient": [Color(0xff0088FF), Color(0xff757599)],
    "active": false,
  },
  {
    "key": "Poolpal Dosti",
    "title": "Poolpal Dosti",
    "image": "assets/images/car_pooling.png",
    "color": Color(0xFFF47024),
    "gradient": [Color(0xFFF47024), Color(0xFFD4581A)],
    "active": true,
  },
  {
    "key": "Bus Ticket Booking",
    "title": "Bus Ticket Booking",
    "image": "assets/images/yatra.png",
    "color": Color(0xffFD8D91),
    "gradient": [Color(0xffD5545D), Color(0xffEA2635)],
    "active": false,
  },
  {
    "key": "Pool Yatra",
    "title": "Pool Yatra",
    "image": "assets/images/bus.png",
    "color": Color(0xff7AD290),
    "gradient": [Color(0xff5EEE83), Color(0xff1B8F38)],
    "active": false,
  },
  {
    "key": "Hotel Booking",
    "title": "Hotel Booking",
    "image": "assets/images/hotel.png",
    "color": Color(0xffA575E9),
    "gradient": [Color(0xffA575E9), Color(0xff5D4283)],
    "active": false,
  },
];

// ---------------------------------------------------------------------------
// Banner assets (replaced by network URLs when API is ready)
// ---------------------------------------------------------------------------
const List<String> _kBannerAssets = [
  "assets/images/refer_illustration.png",
  "assets/images/taxi.png",
  "assets/images/splash_image.png",
];

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------
class ServicesHomeScreen extends StatefulWidget {
  const ServicesHomeScreen({super.key});

  @override
  State<ServicesHomeScreen> createState() => _ServicesHomeScreenState();
}

class _ServicesHomeScreenState extends State<ServicesHomeScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  Timer? _loadTimer;
  String? _profileImageUrl;
  String _locality = '';
  String _addressDetail = '';

  // Track the nav index so we only refresh on tab-switch *to* home, not every
  // ChangeNotifier tick that happens to fire while we're already on home.
  int _lastNavIndex = 0;
  BottomNavProvider? _navProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _isLoading = false);
    });
    _loadProfileImage();
    _loadLocality();
    // Register the BottomNavProvider listener after the first frame so the
    // Provider tree is fully set up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _navProvider = context.read<BottomNavProvider>();
      _navProvider!.addListener(_onTabChanged);
    });
  }

  void _onTabChanged() {
    if (!mounted) return;
    final idx = _navProvider?.currentIndex ?? 0;
    // Refresh only when switching back to the Home tab (not on every tick)
    if (_lastNavIndex != 0 && idx == 0) {
      _refreshOnReturn();
    }
    _lastNavIndex = idx;
  }

  Future<void> _loadLocality() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return;
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low);
      final placemarks =
          await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (placemarks.isNotEmpty && mounted) {
        final p = placemarks.first;
        final locality = (p.subLocality != null && p.subLocality!.isNotEmpty)
            ? p.subLocality!
            : (p.locality ?? '');
        // Build a richer address detail: street + locality + city
        final parts = <String>[
          if (p.thoroughfare != null && p.thoroughfare!.isNotEmpty)
            p.thoroughfare!,
          if (p.subLocality != null &&
              p.subLocality!.isNotEmpty &&
              p.subLocality != locality)
            p.subLocality!,
          if (p.locality != null &&
              p.locality!.isNotEmpty &&
              p.locality != locality)
            p.locality!,
          if (p.administrativeArea != null && p.administrativeArea!.isNotEmpty)
            p.administrativeArea!,
        ];
        final detail = parts.isNotEmpty ? parts.join(', ') : '';
        setState(() {
          _locality = locality;
          _addressDetail = detail;
        });
      }
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshOnReturn();
    }
  }

  void _refreshOnReturn() {
    _loadProfileImage();
    _loadLocality();
    setState(() {});
  }

  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString("userLogin");
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      final img = decoded["profile_image"]?.toString().trim() ?? '';
      if (img.isNotEmpty && mounted) {
        setState(() => _profileImageUrl = Config.fullImageUrl(img));
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _navProvider?.removeListener(_onTabChanged);
    WidgetsBinding.instance.removeObserver(this);
    _loadTimer?.cancel();
    super.dispose();
  }

  void _onServiceTap(Map<String, dynamic> service) {
    HapticFeedback.lightImpact();
    if (service['key'] == "Taxi Booking") {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PickupDropPoint(pagestate: false, bidding: "0"),
        ),
      ).then((_) { if (mounted) _refreshOnReturn(); });
    } else if (service['key'] == "Poolpal Dosti") {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DostiSearchScreen()),
      ).then((_) { if (mounted) _refreshOnReturn(); });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Coming Soon',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: const Color(0xffE7C334),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 1),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<ColorNotifier>(context);

    return Scaffold(
      backgroundColor: notifier.background,
      body: SafeArea(
        child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics()),
            slivers: [
              // ── App bar ────────────────────────────────────────────────
              SliverToBoxAdapter(child: _buildHeader(notifier)),

              // ── Banner carousel ────────────────────────────────────────
              SliverToBoxAdapter(
                child: _isLoading
                    ? _buildBannerSkeleton()
                    : Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 4),
                        child: BannerCarousel(
                          mediaUrls: _kBannerAssets,
                          interval: const Duration(seconds: 4),
                        ),
                      ),
              ),

              // ── Section title ──────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    'Our Services'.tr,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 20,
                      color: notifier.textColor,
                      fontWeight: FontWeight.w800,
                      height: 1.02,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),

              // ── Services grid ──────────────────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: _isLoading
                      ? _buildServicesSkeleton()
                      : _buildServicesGrid(notifier),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Header
  // ---------------------------------------------------------------------------
  Widget _buildHeader(ColorNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _locality.isNotEmpty ? _locality : 'Your location',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 22,
                    color: notifier.textColor,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    letterSpacing: -0.5,
                  ),
                ),
                if (_addressDetail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    _addressDetail,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13,
                      color: notifier.textColor.withOpacity(0.55),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AccountScreen()),
            ).then((_) { if (mounted) _refreshOnReturn(); }),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xffEDCE0F),
              backgroundImage: _profileImageUrl != null
                  ? CachedNetworkImageProvider(_profileImageUrl!)
                  : null,
              child: _profileImageUrl == null
                  ? Text(
                      'P',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Services grid
  // ---------------------------------------------------------------------------
  Widget _buildServicesGrid(ColorNotifier notifier) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1 / 0.73,
      padding: EdgeInsets.zero,
      children: _kServices.map((service) {
        final bool isActive = service['active'] == true;
        final Color cardColor = service['color'] as Color;

        return InkWell(
          onTap: () => _onServiceTap(service),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white,
              border: Border.all(
                color: cardColor.withOpacity(0.4),
                width: 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image area
                Expanded(
                  child: ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                    child: Image.asset(
                      service['image'] as String,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                ),
                // Label bar
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: (service['gradient'] as List).cast<Color>(),
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16)),
                  ),
                  child: Center(
                    child: isActive
                        ? Text(
                            (service['title'] as String).tr,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              height: 1.1,
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                (service['title'] as String).tr,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                'Coming Soon',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  color: Colors.white.withOpacity(0.85),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Skeletons
  // ---------------------------------------------------------------------------
  Widget _buildBannerSkeleton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: AspectRatio(
        aspectRatio: 1.99,
        child: _shimmerBox(radius: 16),
      ),
    );
  }

  Widget _buildServicesSkeleton() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1 / 0.73,
      padding: EdgeInsets.zero,
      children: List.generate(6, (_) => _shimmerBox(radius: 20)),
    );
  }

  Widget _shimmerBox({double radius = 12}) {
    return _ShimmerBox(radius: radius);
  }
}

// ---------------------------------------------------------------------------
// Simple shimmer box
// ---------------------------------------------------------------------------
class _ShimmerBox extends StatefulWidget {
  final double radius;
  const _ShimmerBox({required this.radius});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          color: Colors.grey.shade200.withOpacity(_anim.value + 0.3),
        ),
      ),
    );
  }
}
