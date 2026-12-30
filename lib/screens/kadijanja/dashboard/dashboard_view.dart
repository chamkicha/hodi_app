import '../../../core/components/app_notification.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

// --- PRODUCTION LOCATION PATH ROOTS ---
import '../data/mobile_data.dart';
import '../designer/card_studio.dart';
import '../../../providers/auth_provider.dart';
import '../events/event_report_view.dart'; // <--- FIX: Stepped up out of dashboard folder to access events folder

// --- PREMIUM DESIGN SYSTEM ACCENTS ---
const Color kPremiumRed = Color(0xFFD32F2F);
const Color kClassicBlack = Color(0xFF1D1D1F);
const Color kSurfaceWhite = Colors.white;
const Color kPremiumBg = Color(0xFFF5F5F7); // Apple-style very light grey

class DashboardView extends StatefulWidget {
  final int matrimonyId;

  const DashboardView({super.key, required this.matrimonyId});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _apiData;

  @override
  void initState() {
    super.initState();
    _fetchSummaryData();
  }

  // --- LARAVEL API DISPATCH LAYER ---
  Future<void> _fetchSummaryData() async {
    if (widget.matrimonyId == 0) {
      setState(() {
        _errorMessage = "No active event selected.";
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = context.read<AuthProvider>();

      final token=auth.token ?? '';
      final decodedResponse=await MobileData.request(token,'events/${widget.matrimonyId}/summary');
      if(!mounted || auth.token!=token)return;
      setState((){_apiData=decodedResponse;_isLoading=false;});
    } catch (e) {
      debugPrint("Kadijanja summary request failed.");
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Connection error. Please check network connection.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPremiumBg,
      body: RefreshIndicator(
        onRefresh: _fetchSummaryData,
        color: kPremiumRed,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Overview",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: kClassicBlack,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 20),

              if (_isLoading)
                _buildLayoutLoader()
              else if (_errorMessage != null)
                _buildErrorState()
              else ...[
                  _buildPrimaryCard(
                      "Invitation Points",
                      _apiData?['credit_point']?.toString() ?? '—',
                      Icons.stars_rounded
                  ),
                  const SizedBox(height: 16),
                  _buildEventHeaderCard(context),
                  const SizedBox(height: 16),
                  _buildCompactSummarySection(),
                ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLayoutLoader() {
    return Column(
      children: [
        _buildShimmerBlock(height: 140, radius: 24),
        const SizedBox(height: 16),
        _buildShimmerBlock(height: 190, radius: 24),
        const SizedBox(height: 16),
        _buildShimmerBlock(height: 60, radius: 16),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildShimmerBlock(height: 75, radius: 16)),
            const SizedBox(width: 12),
            Expanded(child: _buildShimmerBlock(height: 75, radius: 16)),
            const SizedBox(width: 12),
            Expanded(child: _buildShimmerBlock(height: 75, radius: 16)),
          ],
        )
      ],
    );
  }

  Widget _buildShimmerBlock({required double height, required double radius}) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: kSurfaceWhite,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.black.withOpacity(0.03)),
      ),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(kClassicBlack.withOpacity(0.15)),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceWhite,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, color: kPremiumRed, size: 40),
          const SizedBox(height: 12),
          Text(
            _errorMessage ?? "An error occurred",
            textAlign: TextAlign.center,
            style: const TextStyle(color: kClassicBlack, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 140,
            child: ElevatedButton(
              onPressed: _fetchSummaryData,
              style: ElevatedButton.styleFrom(
                backgroundColor: kClassicBlack,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text("Retry", style: TextStyle(color: kSurfaceWhite)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPrimaryCard(String title, String value, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kClassicBlack,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              Icon(icon, color: kPremiumRed, size: 28),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: kSurfaceWhite,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Number of invitation cards you can send. Points are assigned by the Kadijanja administrator.',
            style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildEventHeaderCard(BuildContext context) {
    final eventName = (_apiData?['event_details']?['event_name'] ?? _apiData?['event_name'] ?? 'No Name').toString();
    final eventDate = (_apiData?['event_details']?['event_date'] ?? _apiData?['event_date'] ?? '---').toString();
    final eventTime = (_apiData?['event_details']?['event_time'] ?? _apiData?['event_time'] ?? '---').toString();
    final venue = (_apiData?['event_details']?['venue'] ?? _apiData?['venue'] ?? '---').toString();
    final eventCode = (_apiData?['event_details']?['event_code'] ?? _apiData?['event_code'] ?? '---').toString();
    final eventLink = (_apiData?['event_details']?['event_link'] ?? _apiData?['event_link'] ?? '').toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kSurfaceWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eventName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: kClassicBlack,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(eventDate, style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(width: 16),
              const Icon(Icons.access_time_rounded, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(eventTime, style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    venue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)
                ),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.tag_rounded, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(eventCode, style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _eventAction(
                  label: 'Copy',
                  tooltip: 'Copy report link',
                  icon: Icons.copy_rounded,
                  onPressed: eventLink.isEmpty ? null : () {
                    Clipboard.setData(ClipboardData(text: eventLink));
                    AppNotification.of(context).showSnackBar(
                      const SnackBar(content: Text('Event link copied!'), duration: Duration(seconds: 2)),
                    );
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _eventAction(
                  label: 'Report',
                  tooltip: 'Event report',
                  icon: Icons.analytics_outlined,
                  primary: true,
                  onPressed: () {
                    final String code = (_apiData?['event_details']?['event_code'] ?? _apiData?['event_code'] ?? eventCode).toString();
                    final int typeId = int.tryParse((_apiData?['event']?['event_type'] ?? _apiData?['event_type'] ?? '1').toString()) ?? 1;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EventReportView(
                          matrimonyId: widget.matrimonyId,
                          eventCode: code,
                          eventTypeId: typeId,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _eventAction(
                  label: 'Design',
                  tooltip: 'Design a card',
                  icon: Icons.credit_card_rounded,
                  onPressed: widget.matrimonyId > 0 && context.watch<AuthProvider>().isAuthenticated
                      ? () => openCardStudio(context, eventId: widget.matrimonyId)
                      : null,
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  // Compact and equal-width actions, with full descriptions for assistive UI.
  Widget _eventAction({
    required String label,
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
    bool primary = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        height: 44,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            minimumSize: const Size(0, 44),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: primary ? kPremiumRed : kSurfaceWhite,
            foregroundColor: primary ? kSurfaceWhite : kClassicBlack,
            disabledForegroundColor: Colors.grey.shade500,
            disabledBackgroundColor: Colors.grey.shade100,
            side: BorderSide(color: primary ? kPremiumRed : const Color(0xFFEAEAEA)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15),
                const SizedBox(width: 4),
                Text(label, maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactSummarySection() {
    final totalGuest = (_apiData?['summary']?['total_guest'] ?? _apiData?['total_guest'] ?? '0').toString();
    final totalPledge = (_apiData?['summary']?['total_pledge_amount'] ?? _apiData?['total_pledge_amount'] ?? '0').toString();
    final totalPaid = (_apiData?['summary']?['total_paid_amount'] ?? _apiData?['total_paid_amount'] ?? '0').toString();
    final totalBalance = (_apiData?['summary']?['total_balance_amount'] ?? _apiData?['total_balance_amount'] ?? '0').toString();
    final currency = (_apiData?['currency'] ?? 'TZS').toString();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: kSurfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withOpacity(0.04)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.people_outline, color: kClassicBlack, size: 22),
                  SizedBox(width: 12),
                  Text(
                    "Total Event Guests",
                    style: TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              Text(
                totalGuest,
                style: const TextStyle(color: kClassicBlack, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMiniFinancialCard(
                title: "Total Pledge",
                value: totalPledge,
                currency: currency,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMiniFinancialCard(
                title: "Total Paid",
                value: totalPaid,
                currency: currency,
                isHighlighted: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMiniFinancialCard(
                title: "Pending",
                value: totalBalance,
                currency: currency,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMiniFinancialCard({
    required String title,
    required String value,
    required String currency,
    bool isHighlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isHighlighted ? kPremiumRed.withOpacity(0.06) : kSurfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted ? kPremiumRed.withOpacity(0.2) : Colors.black.withOpacity(0.04),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: TextStyle(
                      color: isHighlighted ? kPremiumRed : kClassicBlack,
                      fontSize: 16,
                      fontWeight: FontWeight.bold
                  ),
                ),
                const SizedBox(width: 2),
                Text(
                  currency,
                  style: const TextStyle(color: Colors.grey, fontSize: 8, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}