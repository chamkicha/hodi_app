
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/auth_provider.dart';
import '../core/constants/api.dart';
import '../core/config/release_features.dart';
import '../core/components/locked_feature_badge.dart';
import 'mwenyenyumba/landing.dart';
import 'mwenyenyumba/property_module.dart';
import 'kadijanja/kadijanja_landing.dart';
import 'kadijanja/kadijanja_module.dart';
import 'kadijanja/scan/scan_view.dart';
import 'login/login_view.dart';
import 'profile/profile_view.dart';

// ============================================================
// HODI COLORS
// ============================================================

const Color kPrimaryRed = Color(0xFFED1924);
const Color kSecondaryBlack = Color(0xFF17191C);
const Color kTertiaryWhite = Colors.white;
const Color kBackground = Color(0xFFF3F4F6);
const Color kAccentOrange = Color(0xFFFFAA20);
const Color kMutedText = Color(0xFF81858C);
const Color kSearchBackground = Color(0xFFE5E9F1);

const Color _kGraphite = Color(0xFF283039);
const Color _kSoftBorder = Color(0xFFE5E8EC);

// ============================================================
// MAIN WIDGET
// ============================================================

class SuperAppLandingView extends StatefulWidget {
  final Function(ServiceType)? onServiceTap;

  const SuperAppLandingView({
    super.key,
    this.onServiceTap,
  });

  @override
  State<SuperAppLandingView> createState() =>
      _SuperAppLandingViewState();
}

// ============================================================
// ORIGINAL FLOATING NAVIGATION NOTCH
// Restored from the previous design.
// Only the navigation colors have been changed.
// ============================================================

class _CenterNotchClipper extends CustomClipper<Path> {
  const _CenterNotchClipper();

  @override
  Path getClip(Size size) {
    final cx = size.width / 2;

    const r = 40.0;
    const corner = 25.0;

    final p = Path()
      ..moveTo(corner, 0)
      ..lineTo(cx - r - 14, 0)
      ..cubicTo(
        cx - r - 6,
        0,
        cx - r,
        5,
        cx - r,
        13,
      )
      ..arcToPoint(
        Offset(cx + r, 13),
        radius: const Radius.circular(r),
        clockwise: false,
      )
      ..cubicTo(
        cx + r,
        5,
        cx + r + 6,
        0,
        cx + r + 14,
        0,
      )
      ..lineTo(size.width - corner, 0)
      ..quadraticBezierTo(
        size.width,
        0,
        size.width,
        corner,
      )
      ..lineTo(size.width, size.height - corner)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width - corner,
        size.height,
      )
      ..lineTo(corner, size.height)
      ..quadraticBezierTo(
        0,
        size.height,
        0,
        size.height - corner,
      )
      ..lineTo(0, corner)
      ..quadraticBezierTo(0, 0, corner, 0)
      ..close();

    return p;
  }

  @override
  bool shouldReclip(
      covariant CustomClipper<Path> oldClipper,
      ) => false;
}

// ============================================================
// ANIMATED PREMIUM BACKGROUND
// ============================================================

class _PremiumBackgroundPainter extends CustomPainter {
  const _PremiumBackgroundPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final movement = math.sin(
      progress * 2 * math.pi,
    );

    final center = Offset(
      size.width * (0.83 + 0.04 * movement),
      size.height * 0.17,
    );

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          kPrimaryRed.withValues(alpha: 0.060),
          kPrimaryRed.withValues(alpha: 0.025),
          Colors.transparent,
        ],
        stops: const [0.0, 0.46, 1.0],
      ).createShader(
        Rect.fromCircle(
          center: center,
          radius: size.width * 0.78,
        ),
      );

    canvas.drawCircle(
      center,
      size.width * 0.78,
      glow,
    );

    final lowerCenter = Offset(
      size.width * 0.03,
      size.height * 0.70,
    );

    final lowerGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          _kGraphite.withValues(alpha: 0.032),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: lowerCenter,
          radius: size.width * 0.95,
        ),
      );

    canvas.drawCircle(
      lowerCenter,
      size.width * 0.95,
      lowerGlow,
    );

    // Barely visible diagonal accents.
    final linePaint = Paint()
      ..color = const Color(
        0xFF88919B,
      ).withValues(alpha: 0.045)
      ..strokeWidth = 0.7
      ..style = PaintingStyle.stroke;

    final shift = movement * 7;

    for (
    double x = -size.height;
    x < size.width + size.height;
    x += 115
    ) {
      canvas.drawLine(
        Offset(x + shift, 0),
        Offset(
          x + size.height * 0.28 + shift,
          size.height,
        ),
        linePaint,
      );
    }

    final ringPaint = Paint()
      ..color = kPrimaryRed.withValues(alpha: 0.035)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final ringCenter = Offset(
      size.width * 1.03,
      size.height * 0.11,
    );

    for (final radius in [105.0, 143.0, 181.0]) {
      canvas.drawCircle(
        ringCenter,
        radius,
        ringPaint,
      );
    }
  }

  @override
  bool shouldRepaint(
      covariant _PremiumBackgroundPainter oldDelegate,
      ) {
    return oldDelegate.progress != progress;
  }
}

// ============================================================
// DATA MODELS
// ============================================================

class _ServiceShortcut {
  const _ServiceShortcut(
      this.label,
      this.asset,
      this.fallback, {
        this.service,
        this.keySuffix = '',
      });

  final String label;
  final String asset;
  final IconData fallback;
  final ServiceType? service;
  final String keySuffix;
  bool get enabled => service?.isAvailable ?? false;
}

class _DiscoverListing {
  const _DiscoverListing({
    required this.title,
    required this.image,
    required this.action,
    required this.details,
    required this.category,
  });

  final String title;
  final String image;
  final String action;
  final String details;
  final String category;
}

// ============================================================
// STATE
// ============================================================

class _SuperAppLandingViewState
    extends State<SuperAppLandingView>
    with TickerProviderStateMixin {
  bool appeared = false;

  bool _openingProfile = false;
  bool _openingService = false;
  bool _openingScanner = false;
  bool _searchExpanded = false;

  final FocusNode _searchFocus = FocusNode();

  final TextEditingController _searchController =
  TextEditingController();

  late final PageController _pageController;

  late final AnimationController _backgroundController;
  late final AnimationController _entranceController;

  Timer? _sliderTimer;

  int _currentSliderIndex = 1;
  String _searchQuery = '';

  // ==========================================================
  // BANNER SLIDER
  // ==========================================================

  static const List<Map<String, dynamic>> _allSliderItems = [
    {
      'type': ServiceType.hodi,
      'title': 'HODI MWENYENYUMBA',
      'desc': 'Property and tenant management.',
      'image': 'assets/images/hodimwenyenyumba.png',
      'fallbackIcon': Icons.apartment_rounded,
      'buttonText': 'Manage',
    },
    {
      'type': ServiceType.kadijanja,
      'title': 'KADIJANJA',
      'desc': 'Digital invitations with WhatsApp RSVP.',
      'image': 'assets/images/kadijanja.png',
      'fallbackIcon': Icons.card_giftcard_rounded,
      'buttonText': 'Invite',
    },
    {
      'type': ServiceType.hamanamimi,
      'title': 'HAMANAMIMI',
      'desc': 'Home and office moving services.',
      'image': 'assets/images/hamanamimi.png',
      'fallbackIcon': Icons.local_shipping_rounded,
      'buttonText': 'Book',
    },
    {
      'type': ServiceType.marketplace,
      'title': 'HODI JIKONI',
      'desc': 'Food ordering and delivery.',
      'image': 'assets/images/hodi_jikoni.png',
      'fallbackIcon': Icons.fastfood_rounded,
      'buttonText': 'Order',
    },
  ];

  late final List<Map<String, dynamic>> _sliderItems = _allSliderItems
      .where((item) => (item['type'] as ServiceType).isAvailable || ReleaseFeatures.showPlanned)
      .toList(growable: false);

  // ==========================================================
  // SERVICE ICONS
  // Exact paths from your Android Studio screenshot.
  // ==========================================================

  static const List<_ServiceShortcut> _shortcuts = [
    _ServiceShortcut(
      'Mwenye Nyumba',
      'assets/icon/services/mwenye_nyumba.png',
      Icons.house_rounded,
      service: ServiceType.hodi,
    ),
    _ServiceShortcut(
      'Kadijanja',
      'assets/icon/services/kadijanja.png',
      Icons.card_giftcard_rounded,
      service: ServiceType.kadijanja,
    ),
    _ServiceShortcut(
      'Tickets',
      'assets/icon/services/tickets.png',
      Icons.confirmation_number_rounded,
    ),
    _ServiceShortcut(
      'Jikoni',
      'assets/icon/services/jikoni.png',
      Icons.restaurant_rounded,
      service: ServiceType.marketplace,
    ),
    _ServiceShortcut(
      'Vitu Used',
      'assets/icon/services/vitu_used.png',
      Icons.shopping_bag_rounded,
    ),
    _ServiceShortcut(
      'Dalali',
      'assets/icon/services/dalali.png',
      Icons.real_estate_agent_rounded,
    ),
    _ServiceShortcut(
      'Hamanamimi',
      'assets/icon/services/hamanamimi.png',
      Icons.local_shipping_rounded,
      service: ServiceType.hamanamimi,
    ),
    _ServiceShortcut(
      'Jikoni',
      'assets/icon/services/jikoni.png',
      Icons.restaurant_rounded,
      service: ServiceType.marketplace,
      keySuffix: '-2',
    ),
  ];

  // ==========================================================
  // DISCOVER CONTENT
  // ==========================================================

  static const List<_DiscoverListing> _listings = [
    _DiscoverListing(
      title: 'Events',
      image: 'assets/images/discover/moro_fest.png',
      category: 'Events',
      details: 'Event tickets',
      action: 'Buy Ticket',
    ),
    _DiscoverListing(
      title: 'Property',
      image: 'assets/images/discover/house_sale.png',
      category: 'Property',
      details: 'Property listings',
      action: 'View More',
    ),
    _DiscoverListing(
      title: 'Food',
      image: 'assets/images/discover/food.png',
      category: 'Food',
      details: 'Food ordering',
      action: 'Place Order',
    ),
  ];

  // ==========================================================
  // INITIALIZATION
  // ==========================================================

  @override
  void initState() {
    super.initState();

    final preferred = _sliderItems.indexWhere(
      (item) => item['type'] == ServiceType.kadijanja,
    );
    _currentSliderIndex = math.max(0, preferred);
    _pageController = PageController(initialPage: _currentSliderIndex);

    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat(reverse: true);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..forward();

    _searchController.addListener(_onSearchChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _startAutoSlider();
      }
    });

    Future.delayed(
      const Duration(milliseconds: 180),
          () {
        if (mounted) {
          setState(() => appeared = true);
        }
      },
    );
  }

  void _startAutoSlider() {
    _sliderTimer?.cancel();
    if (_sliderItems.length < 2) return;

    _sliderTimer = Timer.periodic(
      const Duration(seconds: 5),
          (timer) {
        if (!mounted ||
            !_pageController.hasClients ||
            _sliderItems.isEmpty) {
          return;
        }

        final current =
            _pageController.page?.round() ??
                _currentSliderIndex;

        _pageController.animateToPage(
          (current + 1) % _sliderItems.length,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOutCubic,
        );
      },
    );
  }

  void _onSearchChanged() {
    if (!mounted) return;

    setState(() {
      _searchQuery =
          _searchController.text.trim().toLowerCase();
    });
  }

  void _toggleSearch() {
    if (_searchExpanded) {
      _searchFocus.unfocus();
      _searchController.clear();

      setState(() => _searchExpanded = false);
    } else {
      setState(() => _searchExpanded = true);

      Future.delayed(
        const Duration(milliseconds: 280),
            () {
          if (mounted && _searchExpanded) {
            _searchFocus.requestFocus();
          }
        },
      );
    }
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
    _pageController.dispose();

    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocus.dispose();

    _backgroundController.dispose();
    _entranceController.dispose();

    super.dispose();
  }

  // ==========================================================
  // AUTHENTICATION
  // ==========================================================

  Future<bool> _hasToken() async {
    final authToken = context.read<AuthProvider>().token;

    if (authToken != null && authToken.trim().isNotEmpty) {
      return true;
    }

    final prefs = await SharedPreferences.getInstance();

    final storedToken =
        prefs.getString(Api.sessionKey('token')) ??
            prefs.getString(Api.sessionKey('access_token'));

    return storedToken != null &&
        storedToken.trim().isNotEmpty;
  }

  Future<void> _openProfile() async {
    if (_openingProfile || !mounted) return;

    _openingProfile = true;

    try {
      final hasToken = await _hasToken();

      if (!mounted) return;

      if (hasToken) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (routeContext) => const ProfileView(),
          ),
        );
      } else {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (routeContext) => const LoginView(),
          ),
        );
      }
    } catch (e) {
      debugPrint('PROFILE NAVIGATION ERROR: $e');
    } finally {
      _openingProfile = false;
    }
  }

  Future<void> handleHodiNavigation(BuildContext context) async {
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => context.read<AuthProvider>().isAuthenticated
          ? const HodiPropertyModule()
          : const HodiLandingPage(),
    ));
  }

  Future<void> handleKadijanjaNavigation(BuildContext context) async {
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => context.read<AuthProvider>().isAuthenticated
          ? const KadijanjaModule()
          : const KadijanjaLandingPage(),
    ));
  }

  // ==========================================================
  // SERVICE HANDLING
  // ==========================================================

  Future<void> _onServiceSelected(
      ServiceType service,
      ) async {
    if (!service.isAvailable) return;

    if (_openingService || !mounted) return;

    _openingService = true;

    try {
      widget.onServiceTap?.call(service);

      switch (service) {
        case ServiceType.hodi:
          await handleHodiNavigation(context);
          break;

        case ServiceType.kadijanja:
          await handleKadijanjaNavigation(context);
          break;

        case ServiceType.hamanamimi:
        case ServiceType.marketplace:
          break;
      }
    } catch (e) {
      debugPrint('SERVICE NAVIGATION ERROR: $e');
    } finally {
      _openingService = false;
    }
  }

  void _onShortcutTap(_ServiceShortcut shortcut) {
    final service = shortcut.service;
    if (service != null && service.isAvailable) {
      _onServiceSelected(service);
    }
  }

  Future<void> _handleBottomNavigation(
      int index,
      ) async {
    switch (index) {
      case 0:
        break;

      case 1:
        if (!ReleaseFeatures.scanner || _openingScanner) return;

        _openingScanner = true;

        try {
          // All scanner endpoints use the shared Bearer session. Do not send
          // an unauthenticated user directly to an event lookup request.
          final auth = context.read<AuthProvider>();
          if (!auth.isAuthenticated) {
            await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
              builder: (_) => const LoginView(),
            ));
          }
          if (!mounted || !auth.isAuthenticated) return;
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (routeContext) => const ScanView(),
            ),
          );
        } finally {
          _openingScanner = false;
        }

        break;

      case 2:
        await _openProfile();
        break;
    }
  }

  // ==========================================================
  // MAIN SCREEN
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
    MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: kBackground,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Soft premium background.
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFDFDFE),
                    Color(0xFFF3F5F7),
                    Color(0xFFEAEEF2),
                  ],
                  stops: [0.0, 0.54, 1.0],
                ),
              ),
            ),
          ),

          // Animated decorative background.
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _backgroundController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _PremiumBackgroundPainter(
                        reduceMotion
                            ? 0.0
                            : _backgroundController.value,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontal =
                constraints.maxWidth < 360
                    ? 17.0
                    : 24.0;

                return SingleChildScrollView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior
                      .onDrag,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    14,
                    horizontal,
                    140,
                  ),
                  child: AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, child) {
                      final t =
                      Curves.easeOutCubic.transform(
                        _entranceController.value,
                      );

                      return Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(
                            0,
                            14 * (1 - t),
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        _buildTopNav(),

                        const SizedBox(height: 20),

                        _buildServiceSlider(),

                        const SizedBox(height: 22),

                        // Minimal title.
                        _buildSectionTitle(
                          title: 'Explore Services',
                          icon: Icons.grid_view_rounded,
                        ),

                        const SizedBox(height: 12),

                        _buildServiceGrid(),

                        // Only natural spacing.
                        // No ornamental separator.
                        if (ReleaseFeatures.discover || ReleaseFeatures.showPlanned) ...[
                          const SizedBox(height: 22),

                          _buildSectionTitle(
                            title: 'Discover',
                            icon: Icons.explore_outlined,
                          ),

                          const SizedBox(height: 12),

                          _buildDiscoverSection(),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          if (MediaQuery.viewInsetsOf(context).bottom == 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildFloatingBottomBar(),
            ),
        ],
      ),
    );
  }

  // ==========================================================
  // MINIMAL SECTION TITLE
  // No numbers, subtitle, or decorative separator.
  // ==========================================================

  Widget _buildSectionTitle({
    required String title,
    required IconData icon,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 15,
          color: kPrimaryRed,
        ),

        const SizedBox(width: 7),

        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: kSecondaryBlack,
            letterSpacing: -0.15,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // TOP HEADER
  // ==========================================================

  Widget _buildTopNav() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 2,
                    child: ColoredBox(
                      color: kPrimaryRed,
                    ),
                  ),

                  SizedBox(width: 6),

                  Flexible(
                    child: Text(
                      'WELCOME TO',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF737C87),
                        fontSize: 9,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 1),

              const Text(
                'HODI',
                style: TextStyle(
                  color: kSecondaryBlack,
                  fontSize: 28,
                  height: 1.04,
                  letterSpacing: -1.1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),

        AnimatedSize(
          duration: const Duration(
            milliseconds: 320,
          ),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.centerRight,
          child: _searchExpanded
              ? SizedBox(
            width: math.min(
              195.0,
              math.max(
                120.0,
                MediaQuery.sizeOf(context).width -
                    185,
              ),
            ),
            height: 46,
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                fontSize: 13,
                color: kSecondaryBlack,
              ),
              decoration: InputDecoration(
                hintText: 'Search...',
                hintStyle: const TextStyle(
                  fontSize: 12,
                  color: kMutedText,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 19,
                ),
                suffixIcon: IconButton(
                  tooltip: 'Close search',
                  onPressed: _toggleSearch,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                  ),
                ),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding:
                const EdgeInsets.symmetric(
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(25),
                  borderSide: const BorderSide(
                    color: _kSoftBorder,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(25),
                  borderSide: const BorderSide(
                    color: _kSoftBorder,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(25),
                  borderSide: const BorderSide(
                    color: kPrimaryRed,
                    width: 1.2,
                  ),
                ),
              ),
            ),
          )
              : _headerButton(
            Icons.search_rounded,
            'Search',
            _toggleSearch,
          ),
        ),

        if (ReleaseFeatures.homeNotifications || ReleaseFeatures.showPlanned) ...[
          const SizedBox(width: 8),
          _headerButton(Icons.notifications_none_rounded, 'Notifications', null),
        ],
      ],
    );
  }

  Widget _headerButton(
      IconData icon,
      String tooltip,
      VoidCallback? onTap,
      ) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        border: Border.all(
          color: _kSoftBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(alignment: Alignment.center, children: [
        Semantics(
          enabled: onTap != null,
          label: onTap == null ? '$tooltip, locked' : tooltip,
          child: IconButton(
            tooltip: tooltip,
            onPressed: onTap,
            icon: Icon(icon, size: 23, color: kSecondaryBlack),
            padding: EdgeInsets.zero,
          ),
        ),
        if (onTap == null)
          const Positioned(top: 1, right: 1, child: LockedFeatureBadge(size: 15)),
      ]),
    );
  }

  // ==========================================================
  // SERVICE SLIDER
  // ==========================================================

  Widget _buildServiceSlider() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bannerHeight =
        (constraints.maxWidth * 0.47)
            .clamp(175.0, 215.0)
            .toDouble();

        return Container(
          height: bannerHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: _kGraphite.withValues(alpha: 0.13),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: _sliderItems.length,
                  onPageChanged: (index) {
                    if (mounted) {
                      setState(
                            () => _currentSliderIndex = index,
                      );
                    }
                  },
                  itemBuilder: (context, index) {
                    final item = _sliderItems[index];
                    final service =
                    item['type'] as ServiceType;

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: _kGraphite,
                          child: Image.asset(
                            item['image'] as String,
                            fit: BoxFit.cover,
                            errorBuilder:
                                (context, error, stackTrace) {
                              debugPrint(
                                'BANNER ASSET ERROR: $error',
                              );

                              return Center(
                                child: Icon(
                                  item['fallbackIcon']
                                  as IconData,
                                  color: Colors.white38,
                                  size: 60,
                                ),
                              );
                            },
                          ),
                        ),

                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(
                                  alpha: 0.12,
                                ),
                                Colors.black.withValues(
                                  alpha: 0.80,
                                ),
                              ],
                              stops: const [
                                0.0,
                                0.40,
                                1.0,
                              ],
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            20,
                            15,
                            20,
                            31,
                          ),
                          child: Row(
                            crossAxisAlignment:
                            CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisSize:
                                  MainAxisSize.min,
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['title'] as String,
                                      maxLines: 1,
                                      overflow:
                                      TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: kAccentOrange,
                                        fontSize: 10,
                                        fontWeight:
                                        FontWeight.w900,
                                        letterSpacing: 1.5,
                                      ),
                                    ),

                                    const SizedBox(height: 7),

                                    Text(
                                      item['desc'] as String,
                                      maxLines: 2,
                                      overflow:
                                      TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                        height: 1.30,
                                        fontWeight:
                                        FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 9),

                              SizedBox(
                                height: 40,
                                child: ElevatedButton(
                                  key: ValueKey('service-banner-${service.name}'),
                                  onPressed: service.isAvailable ? () =>
                                      _onServiceSelected(service) : null,
                                  style:
                                  ElevatedButton.styleFrom(
                                    backgroundColor:
                                    service.isAvailable
                                        ? kAccentOrange
                                        : const Color(
                                      0xFF56595D,
                                    ),
                                    disabledBackgroundColor: const Color(0xFF56595D),
                                    disabledForegroundColor: Colors.white,
                                    foregroundColor:
                                    service.isAvailable
                                        ? kSecondaryBlack
                                        : Colors.white,
                                    elevation: 0,
                                    padding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    shape:
                                    RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(
                                        13,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize:
                                    MainAxisSize.min,
                                    children: [
                                      Text(
                                        item['buttonText'] as String,
                                        style:
                                        const TextStyle(
                                          fontSize: 12,
                                          fontWeight:
                                          FontWeight.w800,
                                        ),
                                      ),

                                      if (service
                                          .isAvailable) ...[
                                        const SizedBox(
                                          width: 4,
                                        ),
                                        const Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 15,
                                        ),
                                      ] else ...[
                                        const SizedBox(width: 4),
                                        const LockedFeatureBadge(size: 15),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),

                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 12,
                  child: IgnorePointer(
                    child: Row(
                      mainAxisAlignment:
                      MainAxisAlignment.center,
                      children: List.generate(
                        _sliderItems.length,
                            (index) {
                          final selected =
                              index == _currentSliderIndex;

                          return AnimatedContainer(
                            duration: const Duration(
                              milliseconds: 280,
                            ),
                            width: selected ? 20 : 5,
                            height: 5,
                            margin:
                            const EdgeInsets.symmetric(
                              horizontal: 3,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? kAccentOrange
                                  : Colors.white70,
                              borderRadius:
                              BorderRadius.circular(8),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================================
  // SERVICE GRID
  // ==========================================================

  Widget _buildServiceGrid() {
    final visible = _shortcuts.where((shortcut) =>
      (shortcut.enabled || ReleaseFeatures.showPlanned) &&
      (_searchQuery.isEmpty || shortcut.label.toLowerCase().contains(_searchQuery) ||
        (shortcut.service?.name.toLowerCase().contains(_searchQuery) ?? false))
    ).toList(growable: false);
    if (visible.isEmpty) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('No matching services found.')));
    }
    final rows = (visible.length + 3) ~/ 4;
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = constraints.maxWidth / 4;

        final iconSize = math.min(
          67.0,
          math.max(
            46.0,
            itemWidth - 13,
          ),
        );

        return AnimatedOpacity(
          duration: const Duration(
            milliseconds: 550,
          ),
          opacity: appeared ? 1 : 0,
          child: Container(
            padding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 4,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: 0.95,
                ),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(
                    0xFF536071,
                  ).withValues(alpha: 0.045),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                for (int row = 0; row < rows; row++) ...[
                  Row(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      for (int col = 0; col < 4; col++)
                        Expanded(
                          child: row * 4 + col < visible.length
                            ? _buildShortcut(visible[row * 4 + col], iconSize)
                            : const SizedBox.shrink(),
                        ),
                    ],
                  ),

                  if (row < rows - 1)
                    const SizedBox(height: 21),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildShortcut(
      _ServiceShortcut shortcut,
      double iconSize,
      ) {
    return Semantics(
      key: ValueKey('service-shortcut-${shortcut.label}${shortcut.keySuffix}'),
      button: true,
      enabled: shortcut.enabled,
      label: shortcut.enabled ? shortcut.label : '${shortcut.label}, locked',
      child: InkWell(
        onTap: shortcut.enabled ? () => _onShortcutTap(shortcut) : null,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 2,
            horizontal: 1,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: iconSize,
                height: iconSize,
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset(
                  shortcut.asset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder:
                      (context, error, stackTrace) {
                    debugPrint(
                      'ICON ASSET ERROR: '
                          '${shortcut.asset}: $error',
                    );

                    return _shortcutFallback(
                      shortcut,
                      iconSize,
                    );
                  },
                  ),
                  if (!shortcut.enabled)
                    const Positioned(top: 0, right: 0, child: LockedFeatureBadge()),
                ]),
              ),

              const SizedBox(height: 8),

              Text(
                shortcut.label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: kSecondaryBlack,
                  fontWeight: FontWeight.w700,
                  height: 1.16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _shortcutFallback(
      _ServiceShortcut shortcut,
      double iconSize,
      ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _kGraphite,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Icon(
        shortcut.fallback,
        color: Colors.white,
        size: iconSize * 0.42,
      ),
    );
  }

  // ==========================================================
  // DISCOVER SECTION
  // ==========================================================

  Widget _buildDiscoverSection() {
    final visible = _listings.where((item) {
      if (_searchQuery.isEmpty) return true;

      final searchable =
      '${item.title} ${item.details} ${item.category}'
          .toLowerCase();

      return searchable.contains(_searchQuery);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (visible.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 29,
                  color: kMutedText,
                ),
                SizedBox(height: 8),
                Text(
                  'No matching listings found.',
                  style: TextStyle(
                    fontSize: 12,
                    color: kMutedText,
                  ),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;

              final cardWidth = math.max(
                106.0,
                (constraints.maxWidth - 2 * gap) / 3,
              );

              return SizedBox(
                height: 178,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics:
                  const BouncingScrollPhysics(),
                  itemCount: visible.length,
                  separatorBuilder:
                      (context, index) =>
                  const SizedBox(width: gap),
                  itemBuilder: (context, index) {
                    return SizedBox(
                      width: cardWidth,
                      child: _buildDiscoverCard(
                        visible[index],
                      ),
                    );
                  },
                ),
              );
            },
          ),

        const SizedBox(height: 7),

        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: null,
            style: TextButton.styleFrom(
              foregroundColor: kSecondaryBlack,
              padding: const EdgeInsets.symmetric(
                horizontal: 3,
                vertical: 5,
              ),
              minimumSize: const Size(0, 30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Explore more',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 5),
                LockedFeatureBadge(size: 15),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDiscoverCard(
      _DiscoverListing item,
      ) {
    return Semantics(
      enabled: false,
      label: '${item.category}, locked',
      child: Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _kSoftBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: _kGraphite.withValues(alpha: 0.055),
            blurRadius: 13,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 10,
              child: Stack(fit: StackFit.expand, children: [
                Image.asset(
                item.image,
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) {
                  debugPrint(
                    'DISCOVER ASSET ERROR: '
                        '${item.image}: $error',
                  );

                  return ColoredBox(
                    color: const Color(0xFFE2E5E8),
                    child: Center(
                      child: Icon(
                        item.category == 'Property'
                            ? Icons.home_work_rounded
                            : item.category == 'Events'
                            ? Icons.event_rounded
                            : Icons.restaurant_rounded,
                        color: kMutedText,
                        size: 28,
                      ),
                    ),
                  );
                },
                ),
                const Positioned(top: 5, right: 5, child: LockedFeatureBadge()),
              ]),
            ),

            Expanded(
              flex: 8,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  7,
                  7,
                  7,
                  7,
                ),
                child: Column(
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9.5,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: kSecondaryBlack,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      item.details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 8,
                        color: kMutedText,
                      ),
                    ),

                    const Spacer(),

                    SizedBox(
                      width: double.infinity,
                      height: 25,
                      child: ElevatedButton(
                        onPressed: null,
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          elevation: 0,
                          backgroundColor: kPrimaryRed,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: kPrimaryRed,
                          disabledForegroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(7),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.action,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  // ==========================================================
  // FLOATING BOTTOM NAVIGATION BAR
  //
  // Original notch shape and proportions restored.
  // Only colors changed to a premium graphite theme.
  // ==========================================================

  Widget _buildFloatingBottomBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          18,
          0,
          18,
          12,
        ),
        child: SizedBox(
          height: 86,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: PhysicalShape(
                  clipper: ReleaseFeatures.scanner
                      ? const _CenterNotchClipper()
                      : const ShapeBorderClipper(shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(25)),
                        )),
                  color: _kGraphite,
                  elevation: 12,
                  shadowColor:
                  Colors.black.withValues(alpha: 0.25),
                  child: SizedBox(
                    height: 68,
                    child: Row(
                      children: [
                        Expanded(
                          child: _navItem(
                            Icons.home_rounded,
                            0,
                            'Home',
                          ),
                        ),

                        if (ReleaseFeatures.scanner) const SizedBox(width: 98),

                        Expanded(
                          child: _navItem(
                            Icons.person_outline_rounded,
                            2,
                            'Profile',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (ReleaseFeatures.scanner) Positioned(
                top: 0,
                child: Semantics(
                  key: const Key('home-kadijanja-scanner'),
                  label: 'Scan QR Code',
                  button: true,
                  child: Material(
                    color: kPrimaryRed,
                    elevation: 5,
                    shadowColor: kPrimaryRed.withValues(
                      alpha: 0.25,
                    ),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () =>
                          _handleBottomNavigation(1),
                      child: const SizedBox(
                        width: 68,
                        height: 68,
                        child: Icon(
                          Icons.qr_code_scanner_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(
      IconData icon,
      int index,
      String label,
      ) {
    final selected = index == 0;

    return Semantics(
      label: label,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () => _handleBottomNavigation(index),
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: 62,
          child: Column(
            mainAxisAlignment:
            MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected
                    ? const Color(0xFFFF5962)
                    : const Color(0xFFDADEE4),
                size: 26,
              ),

              const SizedBox(height: 3),

              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : const Color(0xFFC2C8D0),
                  fontSize: 11,
                  fontWeight: selected
                      ? FontWeight.w800
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LEGACY SERVICE CARD
// ============================================================

class ServiceCard extends StatelessWidget {
  final ServiceType service;
  final int index;

  const ServiceCard({
    super.key,
    required this.service,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          service.icon,
          color: kSecondaryBlack,
          size: 28,
        ),

        const SizedBox(height: 7),

        Text(
          service.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SERVICE TYPE
// ============================================================

enum ServiceType {
  hodi,
  kadijanja,
  hamanamimi,
  marketplace,
}

extension ServiceTypeExt on ServiceType {
  bool get isAvailable {
    switch (this) {
      case ServiceType.hodi:
        return ReleaseFeatures.mwenyenyumba;
      case ServiceType.kadijanja:
        return ReleaseFeatures.kadijanja;
      case ServiceType.hamanamimi:
        return ReleaseFeatures.hamanamimi;
      case ServiceType.marketplace:
        return ReleaseFeatures.jikoni;
    }
  }

  String get name {
    switch (this) {
      case ServiceType.hodi:
        return 'Hodi Mwenyenyumba';

      case ServiceType.kadijanja:
        return 'Kadijanja';

      case ServiceType.hamanamimi:
        return 'Hamanamimi';

      case ServiceType.marketplace:
        return 'Hodi Jikoni';
    }
  }

  String get subtitle {
    switch (this) {
      case ServiceType.hodi:
        return 'PROPERTY & RENTAL';

      case ServiceType.kadijanja:
        return 'EVENT CARDS';

      case ServiceType.hamanamimi:
      case ServiceType.marketplace:
        return 'COMING SOON';
    }
  }

  IconData get icon {
    switch (this) {
      case ServiceType.hodi:
        return Icons.apartment_rounded;

      case ServiceType.kadijanja:
        return Icons.qr_code_scanner_rounded;

      case ServiceType.hamanamimi:
        return Icons.local_shipping_rounded;

      case ServiceType.marketplace:
        return Icons.fastfood_rounded;
    }
  }
}
