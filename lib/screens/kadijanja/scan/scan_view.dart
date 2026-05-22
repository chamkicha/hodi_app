import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:audioplayers/audioplayers.dart'; // Added audio capability

// Import your existing central configuration tokens directly
import '../../../core/constants/api.dart';
import '../../../providers/auth_provider.dart';

// --- STYLES & DESIGN SYSTEM CONFIGURATION ---
const Color kPrimaryRed = Color(0xFFE53935);
const Color kSecondaryBlack = Color(0xFF1A1C1E);
const Color kTertiaryWhite = Colors.white;
const Color kBackground = Color(0xFFF8F9FA);
const Color kTextLight = Color(0xFF757575);
const Color kAccentBlue = Color(0xFF2979FF);
const Color kSuccessGreen = Color(0xFF00E676);

class ScanView extends StatefulWidget {
  const ScanView({super.key});

  @override
  State<ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<ScanView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _eventCodeController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  // Audio playback engine instance
  late final AudioPlayer _audioPlayer;

  // Navigation workflow lifecycle states: 1 = Event Code Lookup, 2 = Select Event list, 3 = Core Dashboard Interface
  int _currentStep = 1;

  // Active runtime dataset properties
  List<dynamic> _fetchedEvents = [];
  int? _selectedEventId;
  String _selectedEventName = "Verification System";

  bool _isActionProcessing = false;
  List<dynamic> _searchResults = [];
  bool _hasSearched = false;

  // Scanner dynamic processing latch configuration
  bool _isScanProcessingGate = false;

  // FIXED: Modified detection speed to continuously listen but handle lifecycle manually
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    autoStart: false, // Explicit control
  );

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChange);

    // PERSISTENCE FIX: Restore configuration parameters from memory if state engine presents an active event
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndRestoreActiveEvent();
    });
  }

  void _checkAndRestoreActiveEvent() {
    if (_selectedEventId != null) {
      setState(() {
        _currentStep = 3;
      });
      if (_tabController.index == 0) {
        _scannerController.start();
      }
    }
  }

  void _handleTabChange() {
    if (!mounted) return;
    if (_tabController.index == 1) {
      _scannerController.stop();
    } else if (_currentStep == 3 && _tabController.index == 0) {
      _scannerController.start();
    }
  }

  // Helper logic to invoke the classic success tone
  Future<void> _playPremiumSuccessBeep() async {
    try {
      // Uses a crisp, built-in device notification sound standard across platforms
      await _audioPlayer.play(AssetSource('notification.mp3'));
    } catch (_) {
      // Fallback fallback mechanism if local assets aren't bundled yet
      await _audioPlayer.play(UrlSource('https://assets.mixkit.co/active_storage/sfx/911/911-200.wav'));
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    _eventCodeController.dispose();
    _searchController.dispose();
    _scannerController.dispose();
    _audioPlayer.dispose(); // Always clean up audio pipelines
    super.dispose();
  }

  // --- REST CLIENT NETWORK REQUEST HANDLING WORKS ---

  Future<void> _lookupEventByCode() async {
    final String code = _eventCodeController.text.trim();
    if (code.isEmpty) {
      _showCustomBanner("Please enter a valid event code", isError: true);
      return;
    }

    setState(() => _isActionProcessing = true);

    try {
      final auth = context.read<AuthProvider>();

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/event-lookup"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json"
        },
        body: jsonEncode({"event_code": code}),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resData = jsonDecode(response.body);
        if (resData['events'] != null && (resData['events'] as List).isNotEmpty) {
          setState(() {
            _fetchedEvents = resData['events'];
            _currentStep = 2;
          });
        } else {
          _showCustomBanner("No events found matching that code", isError: true);
        }
      } else {
        _showCustomBanner("Lookup failed (${response.statusCode})", isError: true);
      }
    } catch (e) {
      _showCustomBanner("Connection error occurred during event discovery", isError: true);
    } finally {
      setState(() => _isActionProcessing = false);
    }
  }

  Future<void> _executeRemoteQrVerification(String scannedCode) async {
    if (_isScanProcessingGate) return;

    setState(() {
      _isScanProcessingGate = true;
    });

    // Pause scanner engine processing immediately to prevent backing stacked requests
    await _scannerController.stop();

    _showLoadingOverlay("Validating Secure Token...");

    try {
      final auth = context.read<AuthProvider>();

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/qr-detect"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json"
        },
        body: jsonEncode({
          "qr_code": scannedCode,
          "event_id": _selectedEventId,
        }),
      );

      if (mounted) Navigator.of(context).pop(); // Dismiss loading overlay safely

      if (response.statusCode == 200) {
        final Map<String, dynamic> resData = jsonDecode(response.body);
        final int statusCode = resData['statusCode'] ?? 401;
        final String message = resData['message'] ?? "Unknown verification status";
        final dynamic card = resData['card'];

        // Trigger the high-fidelity tone explicitly for dynamic success confirmations
        if (statusCode == 400 || statusCode == 200) {
          _playPremiumSuccessBeep();
        }

        // Core fix: Await execution modal close frame before re-enabling capture logic
        if (statusCode == 400) {
          await _showStatusCardResultModal(
            title: "Verification Successful",
            subtitle: message,
            icon: Icons.check_circle_rounded,
            accentColor: kSuccessGreen,
            cardData: card,
          );
        } else if (statusCode == 402) {
          await _showStatusCardResultModal(
            title: "Already Verified",
            subtitle: "This card was processed previously.",
            icon: Icons.warning_rounded,
            accentColor: Colors.amber,
            cardData: card,
          );
        } else {
          await _showStatusCardResultModal(
            title: "Access Denied",
            subtitle: message,
            icon: Icons.cancel_rounded,
            accentColor: kPrimaryRed,
            cardData: null,
          );
        }
      } else {
        _showCustomBanner("Server failure transmission code: ${response.statusCode}", isError: true);
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showCustomBanner("Network execution thread dropped.", isError: true);
    } finally {
      // Clean restart sequencing sequence block
      if (mounted) {
        setState(() {
          _isScanProcessingGate = false;
        });
        // Restart layer if operator is still on scanner tab module
        if (_tabController.index == 0 && _currentStep == 3) {
          _scannerController.start();
        }
      }
    }
  }

  Future<void> _queryManualCardSearch() async {
    final String term = _searchController.text.trim();
    if (term.isEmpty) {
      _showCustomBanner("Enter card code or guest criteria", isError: true);
      return;
    }

    setState(() {
      _isActionProcessing = true;
      _hasSearched = true;
    });

    try {
      final auth = context.read<AuthProvider>();

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/card-search"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json"
        },
        body: jsonEncode({
          "search_term": term,
          "event_id": _selectedEventId,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resData = jsonDecode(response.body);
        setState(() {
          _searchResults = resData['cards'] ?? [];
        });
      } else {
        setState(() => _searchResults = []);
      }
    } catch (e) {
      _showCustomBanner("Search pipeline transmission execution interrupted", isError: true);
    } finally {
      setState(() => _isActionProcessing = false);
    }
  }

  Future<void> _verifyCardManually(int cardId) async {
    _showLoadingOverlay("Processing verification parameters...");

    try {
      final auth = context.read<AuthProvider>();

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/card-verify-manual"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json"
        },
        body: jsonEncode({
          "card_id": cardId,
          "event_id": _selectedEventId,
        }),
      );

      if (mounted) Navigator.of(context).pop(); // Dismiss loading

      if (response.statusCode == 200) {
        final Map<String, dynamic> resData = jsonDecode(response.body);
        final int statusCode = resData['statusCode'] ?? 404;

        if (statusCode == 200) {
          _playPremiumSuccessBeep(); // Play sound for manual verification confirmations too
          _showCustomBanner("Guest card successfully authorized!", isError: false);
        } else {
          _showCustomBanner(resData['message'] ?? "Authorization error", isError: true);
        }
        _queryManualCardSearch();
      } else {
        _showCustomBanner("Server manual override dropped verification.", isError: true);
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showCustomBanner("Execution network channel failed.", isError: true);
    }
  }

  // --- UI COMPONENT GRAPHICS SPECIFICATIONS ---

  void _showCustomBanner(String text, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: kTertiaryWhite)),
        backgroundColor: isError ? kPrimaryRed : Colors.green[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showLoadingOverlay(String label) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: kSecondaryBlack,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: kTertiaryWhite, strokeWidth: 2.5),
              const SizedBox(height: 20),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showStatusCardResultModal({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required dynamic cardData,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: const BoxDecoration(
          color: kTertiaryWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Icon(icon, size: 64, color: accentColor),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: kSecondaryBlack, letterSpacing: -0.5)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 13, color: kTextLight, fontWeight: FontWeight.w500), textAlign: TextAlign.center),

            if (cardData != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.black.withOpacity(0.04)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: kAccentBlue.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                          child: Text(
                            cardData['card_type']?['name']?.toString().toUpperCase() ?? 'GUEST CARD',
                            style: const TextStyle(color: kAccentBlue, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                          ),
                        ),
                        Text(
                          "#${cardData['card_no'] ?? 'N/A'}",
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kSecondaryBlack),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    _buildModalDetailsRow("Guest Name", cardData['guest']?['name'] ?? 'Unknown Guest'),
                    const SizedBox(height: 8),
                    _buildModalDetailsRow(
                      "Processed At",
                      cardData['verified_at'] != null ? cardData['verified_at'].toString().split('.')[0] : "Just Now",
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kSecondaryBlack,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Text("Done", style: TextStyle(color: kTertiaryWhite, fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildModalDetailsRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: kTextLight, fontWeight: FontWeight.w500)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: kSecondaryBlack)),
      ],
    );
  }

  // --- FRAME WORKFLOW SCREEN ROUTER CONDITIONAL VIEWPORTS ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          children: [
            _buildPremiumHeader(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _renderWorkflowStepContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 56, 24, 20),
      decoration: const BoxDecoration(
        color: kSecondaryBlack,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "KADIJANJA",
                      style: TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedEventName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kTertiaryWhite, letterSpacing: -0.5),
                    ),
                  ],
                ),
              ),
              if (_currentStep == 3) ...[
                IconButton(
                  onPressed: () {
                    _scannerController.stop();
                    setState(() {
                      _selectedEventName = "Verification System";
                      _selectedEventId = null;
                      _currentStep = 1;
                      _searchResults = [];
                      _hasSearched = false;
                      _searchController.clear();
                    });
                  },
                  icon: Icon(Icons.swap_horizontal_circle_rounded, color: Colors.white.withOpacity(0.55), size: 28),
                  tooltip: "Change Event Platform",
                )
              ]
            ],
          ),
          if (_currentStep == 3) ...[
            const SizedBox(height: 16),
            Container(
              height: 44,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(12)),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(color: kTertiaryWhite, borderRadius: BorderRadius.circular(8)),
                labelColor: kSecondaryBlack,
                unselectedLabelColor: Colors.white60,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                tabs: const [Tab(text: "Scan QR"), Tab(text: "Search Card")],
              ),
            )
          ]
        ],
      ),
    );
  }

  Widget _renderWorkflowStepContent() {
    switch (_currentStep) {
      case 1:
        return _buildStep1EventCodeForm();
      case 2:
        return _buildStep2EventPickerList();
      case 3:
        return TabBarView(
          controller: _tabController,
          children: [_buildScanQrTabScreen(), _buildSearchManualTabScreen()],
        );
      default:
        return _buildStep1EventCodeForm();
    }
  }

  // STEP 1 UI: CODE INPUT
  Widget _buildStep1EventCodeForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: kTertiaryWhite,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Step 1: Authorization", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kSecondaryBlack)),
            const SizedBox(height: 6),
            const Text("Provide the event access key code configuration setup.", style: TextStyle(fontSize: 12, color: kTextLight)),
            const SizedBox(height: 24),
            TextField(
              controller: _eventCodeController,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: "Enter Event Access Code...",
                prefixIcon: const Icon(Icons.vpn_key_rounded, size: 20),
                filled: true,
                fillColor: kBackground,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isActionProcessing ? null : _lookupEventByCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kSecondaryBlack,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isActionProcessing
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: kTertiaryWhite, strokeWidth: 2))
                    : const Text("Proceed", style: TextStyle(color: kTertiaryWhite, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  // STEP 2 UI: SELECT EVENT
  Widget _buildStep2EventPickerList() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Step 2: Select Event", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kSecondaryBlack)),
              TextButton.icon(
                onPressed: () => setState(() => _currentStep = 1),
                icon: const Icon(Icons.arrow_back_rounded, size: 16, color: kTextLight),
                label: const Text("Back", style: TextStyle(color: kTextLight, fontSize: 12, fontWeight: FontWeight.bold)),
              )
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: _fetchedEvents.length,
              padding: EdgeInsets.zero,
              itemBuilder: (context, index) {
                final item = _fetchedEvents[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: kTertiaryWhite,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black.withOpacity(0.03)),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: Text(item['event_name'] ?? 'Unnamed Event', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: kSecondaryBlack)),
                    subtitle: Text("Code Identity: ${item['event_code'] ?? 'N/A'}", style: const TextStyle(fontSize: 11, color: kTextLight)),
                    trailing: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _selectedEventId = item['id'];
                          _selectedEventName = item['event_name'] ?? "Verification Screen";
                          _currentStep = 3;
                        });
                        Future.delayed(const Duration(milliseconds: 200), () {
                          if (_tabController.index == 0) _scannerController.start();
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kSecondaryBlack,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                        minimumSize: const Size(64, 32),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text("Select", style: TextStyle(fontSize: 12, color: kTertiaryWhite, fontWeight: FontWeight.bold)),
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  // STEP 3 - TAB 1: SCANNER INTERFACE
  Widget _buildScanQrTabScreen() {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  MobileScanner(
                    controller: _scannerController,
                    onDetect: (capture) {
                      final List<Barcode> barcodes = capture.barcodes;
                      if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                        final String rawValue = barcodes.first.rawValue!;
                        _executeRemoteQrVerification(rawValue);
                      }
                    },
                  ),
                  Container(
                    width: 210,
                    height: 210,
                    decoration: BoxDecoration(
                      border: Border.all(color: kTertiaryWhite, width: 2),
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  Positioned(
                    top: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: kSecondaryBlack.withOpacity(0.75), borderRadius: BorderRadius.circular(20)),
                      child: const Row(
                        children: [
                          Icon(Icons.center_focus_weak_rounded, color: kSuccessGreen, size: 14),
                          SizedBox(width: 6),
                          Text("Align QR within frame matrix", style: TextStyle(color: kTertiaryWhite, fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: kSuccessGreen, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              const Text("Laser Scanning Layer Active", style: TextStyle(fontSize: 12, color: kTextLight, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
            ],
          ),
        )
      ],
    );
  }

  // STEP 3 - TAB 2: MANUAL SEARCH LAYOUT SHEET
  Widget _buildSearchManualTabScreen() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "Search card identity or guest...",
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    filled: true,
                    fillColor: kTertiaryWhite,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.black.withOpacity(0.05)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.black.withOpacity(0.05)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                  onSubmitted: (_) => _queryManualCardSearch(),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _isActionProcessing ? null : _queryManualCardSearch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kSecondaryBlack,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text("Find", style: TextStyle(color: kTertiaryWhite, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isActionProcessing
                ? const Center(child: CircularProgressIndicator(color: kSecondaryBlack, strokeWidth: 2))
                : _buildSearchResultsViewStream(),
          )
        ],
      ),
    );
  }

  Widget _buildSearchResultsViewStream() {
    if (!_hasSearched) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.manage_search_rounded, size: 40, color: Colors.grey[400]),
            const SizedBox(height: 8),
            const Text("Awaiting query execution sequence parameters", style: TextStyle(fontSize: 12, color: kTextLight)),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return const Center(child: Text("No records match search parameters.", style: TextStyle(fontSize: 13, color: kTextLight)));
    }

    return ListView.builder(
      itemCount: _searchResults.length,
      padding: EdgeInsets.zero,
      itemBuilder: (context, index) {
        final card = _searchResults[index];
        final bool isVerified = card['is_verified'] == 1 || card['is_verified'] == "1";

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kTertiaryWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withOpacity(0.03)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: kSecondaryBlack.withOpacity(0.05), borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          card['card_type']?['name']?.toString().toUpperCase() ?? 'CARD',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: kSecondaryBlack),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text("#${card['card_no'] ?? ''}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: kSecondaryBlack)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isVerified ? kSuccessGreen.withOpacity(0.1) : kPrimaryRed.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isVerified ? "VERIFIED" : "NOT VERIFIED",
                      style: TextStyle(color: isVerified ? Colors.green[800] : kPrimaryRed, fontSize: 9, fontWeight: FontWeight.w900),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 10),
              Text("Guest: ${card['guest']?['name'] ?? 'Unknown'}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kSecondaryBlack)),
              if (isVerified && card['verified_at'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  "Timestamp: ${card['verified_at'].toString().split('.')[0]}",
                  style: const TextStyle(fontSize: 11, color: kTextLight, fontWeight: FontWeight.w500),
                )
              ],
              if (!isVerified) ...[
                const Divider(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () => _verifyCardManually(card['id']),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kSuccessGreen,
                      elevation: 0,
                      minimumSize: const Size(100, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("Verify Card", style: TextStyle(color: kSecondaryBlack, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                )
              ]
            ],
          ),
        );
      },
    );
  }
}