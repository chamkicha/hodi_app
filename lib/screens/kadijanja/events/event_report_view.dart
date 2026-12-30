import '../../../core/components/app_notification.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

// --- INDUSTRIAL STRENGTH PDF EXPORT PACKAGES ---
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/constants/api.dart';
import '../../../providers/auth_provider.dart';

// --- PREMIUM EVENT REPORT DESIGN ACCENTS ---
const Color kReportRed = Color(0xFFC62828);
const Color kReportDark = Color(0xFF1A1C1E);
const Color kReportBg = Color(0xFFF8F9FA);
const Color kReportSurface = Colors.white;
const Color kReportGrey = Color(0xFF757575);

class EventReportView extends StatefulWidget {
  final int matrimonyId;
  final String eventCode;
  final int eventTypeId;

  const EventReportView({
    super.key,
    required this.matrimonyId,
    required this.eventCode,
    required this.eventTypeId,
  });

  @override
  State<EventReportView> createState() => _EventReportViewState();
}

class _EventReportViewState extends State<EventReportView> {
  bool _isLoading = true;
  bool _isGeneratingPdf = false;
  String? _errorMessage;
  Map<String, dynamic>? _reportData;

  @override
  void initState() {
    super.initState();
    _fetchLiveReport();
  }

  Future<void> _fetchLiveReport() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = context.read<AuthProvider>();

      final String eventUrlParameter =
          "${widget.eventTypeId}${widget.eventCode}";

      final url = Uri.parse(
        "${Api.baseUrl}/kadijanja/$eventUrlParameter",
      );

      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${auth.token}',
        },
      );

      debugPrint("========================================================");
      debugPrint("🔊 KADIJANJA REPORT API DEBUG LOGGER");
      debugPrint("Target URL: $url");
      debugPrint("HTTP Status Code: ${response.statusCode}");
      debugPrint("========================================================");

      final decodedResponse = jsonDecode(response.body);

      if (response.statusCode == 200 &&
          decodedResponse['statusCode'] == 200) {
        setState(() {
          _reportData = decodedResponse;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage =
              decodedResponse['message'] ??
                  'Ripoti imeshindwa kupatikana.';
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      debugPrint("❌ CRITICAL ERROR IN LIVE REPORT FETCH: $e");
      debugPrint(stackTrace.toString());

      setState(() {
        _errorMessage =
        'Mawasiliano yamefeli. Tafadhali angalia mtandao wako.';
        _isLoading = false;
      });
    }
  }

  // --- INDUSTRIAL VECTOR PDF GENERATOR AND NATIVE SYSTEM DIALOG HANDLER ---
  Future<void> _downloadAndExportPDFReport() async {
    if (_reportData == null) return;

    setState(() => _isGeneratingPdf = true);

    try {
      final details = _reportData?['event_details'] ?? {};
      final summary = _reportData?['summary'] ?? {};
      final eventPayload = _reportData?['event'] ?? {};

      final String eventName = (details['event_name'] ?? 'RIPOTI').toString().toUpperCase();
      final String venue = details['venue'] ?? '---';
      final String dateStr = details['event_date'] ?? '---';
      final String timeStr = details['event_time'] ?? '---';

      final List guestsList = eventPayload['guest'] ?? [];
      final List categoriesList = eventPayload['event_category'] ?? [];
      final List cardsList = eventPayload['matrimony_card'] ?? [];

      final int sentCards = cardsList.where((c) => c['status'] != 1).length;
      final int confirmedCards = cardsList.where((c) => c['is_attendee'] == 1 || c['is_attendee'] == 12).length;
      final int notAttending = cardsList.where((c) => c['is_attendee'] == 2).length;
      final int scannedCards = cardsList.where((c) => c['verified_at'] != null).length;
      final int unconfirmed = cardsList.where((c) => c['is_attendee'] == 0).length;

      final doc = pw.Document();

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (pw.Context context) {
            return [
              // Corporate Header Block Element
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 16),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.red800, width: 2)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      "RIPOTI YA KADIJANJA",
                      style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.red800),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      "MUKHTASARI WA TUKIO MAALUM: $eventName",
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Event Meta Parameter Specification Rows
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start, // ✅ FIX: Corrected from cross
                    children: [
                      pw.Text("Tarehe: $dateStr", style: const pw.TextStyle(fontSize: 11)),
                      pw.Text("Muda: $timeStr", style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end, // ✅ FIX: Corrected from cross
                    children: [
                      pw.Text("Ukumbi: $venue", style: const pw.TextStyle(fontSize: 11)),
                      pw.Text("Code: ${widget.eventCode}", style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 24),

              pw.Text("1. MUHTASARI WA TUKIO", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),

              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                children: [
                  _pdfDataTableRow("WAALIKWA JUMLA", (summary['total_guest'] ?? '0').toString(), PdfColors.blue100),
                  _pdfDataTableRow("KADI ZILIZOTUMWA", sentCards.toString(), PdfColors.purple100),
                  if (widget.eventTypeId == 4) ...[
                    _pdfDataTableRow("WALIOAHIDI TZS 100,000", cardsList.where((c) => c['is_attendee'] == 4).length.toString(), PdfColors.amber100),
                    _pdfDataTableRow("WALIOAHIDI TZS 200,000", cardsList.where((c) => c['is_attendee'] == 5).length.toString(), PdfColors.teal100),
                    _pdfDataTableRow("WALIOAHIDI ZAIDI YA 200K", cardsList.where((c) => c['is_attendee'] == 6).length.toString(), PdfColors.green100),
                  ] else ...[
                    _pdfDataTableRow("WALIOHAKIKISHA KUJA", confirmedCards.toString(), PdfColors.green100),
                    _pdfDataTableRow("WASIOKUJA", notAttending.toString(), PdfColors.red100),
                    _pdfDataTableRow("KADI ZILIZO SCANNED", scannedCards.toString(), PdfColors.teal100),
                  ],
                  _pdfDataTableRow("WASIOHAKIKI", unconfirmed.toString(), PdfColors.grey100),
                ],
              ),
              pw.SizedBox(height: 24),

              pw.Text("2. USAMBAMBAJI WA AINA YA KADI", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              if (categoriesList.isEmpty)
                pw.Text("Hakuna data ya aina ya kadi.", style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600))
              else
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text("AINA YA KADI", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text("IDADI YA WATU", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                      ],
                    ),
                    ...categoriesList.map((cat) {
                      final List cList = cat['cards'] ?? [];
                      return pw.TableRow(
                        children: [
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text((cat['name'] ?? 'Haijulikani').toString(), style: const pw.TextStyle(fontSize: 10))),
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(cList.length.toString(), style: const pw.TextStyle(fontSize: 10))),
                        ],
                      );
                    }),
                  ],
                ),
              pw.SizedBox(height: 24),

              pw.Text("3. OROHA KAMILI YA WAALIKWA ALL GUESTS SHEET", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),

              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey800),
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text("#", style: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold))),
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text("JINA LA MWALIKWA", style: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold))),
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text("NAMBA YA SIMU", style: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold))),
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text("HALI YA RSVP", style: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold))),
                      pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text("DELIVERY", style: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold))),
                    ],
                  ),
                  ...List.generate(guestsList.length, (index) {
                    final guest = guestsList[index];
                    final card = guest['card'] ?? {};
                    final dynamic rawStatus =
                    card['is_attendee'];

                    final int statusInt =
                    rawStatus is int
                        ? rawStatus
                        : int.tryParse(
                      rawStatus.toString(),
                    ) ??
                        0;
                    final String whasapp = card['whatsapp_status'] ?? '-';

                    final Map<int, String> attendeeStatus = {
                      1: 'Nitahudhuria',
                      12: 'Nitahudhuria',
                      2: 'Sitahudhuria',
                      3: 'Sina uhakika',
                      4: 'Ahadi TZS 100k',
                      5: 'Ahadi TZS 200k',
                      6: 'Ahadi zaidi 200k',
                      0: 'Hajahakiki',
                    };

                    return pw.TableRow(
                      decoration: pw.BoxDecoration(
                        color: index % 2 == 0 ? PdfColors.white : PdfColors.grey50,
                      ),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text("${index + 1}", style: const pw.TextStyle(fontSize: 8))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text((guest['name'] ?? 'Mwalikwa').toString(), style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text((guest['phoneNo'] ?? '-').toString(), style: const pw.TextStyle(fontSize: 8))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(attendeeStatus[statusInt] ?? '-', style: const pw.TextStyle(fontSize: 8))),
                        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(whasapp == 'undelivered' ? 'Delivered(SMS)' : whasapp, style: const pw.TextStyle(fontSize: 8))),
                      ],
                    );
                  }),
                ],
              ),
            ];
          },
        ),
      );

      final String filename = "ripoti_${widget.eventCode.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}.pdf";
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => doc.save(),
        name: filename,
      );

      setState(() => _isGeneratingPdf = false);
    } catch (e) {
      debugPrint("❌ CRITICAL ERROR IN EXPORT LAYOUT DRIVER ENGINE: $e");
      setState(() => _isGeneratingPdf = false);
      if (mounted) {
        AppNotification.of(context).showSnackBar(
          const SnackBar(content: Text("Uwasilishaji wa PDF umeshindwa. Jaribu tena."), backgroundColor: kReportRed),
        );
      }
    }
  }

  pw.TableRow _pdfDataTableRow(String labels, String values, PdfColor backgroundColors) {
    return pw.TableRow(
      decoration: pw.BoxDecoration(color: backgroundColors),
      children: [
        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(labels, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))),
        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(values, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kReportBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "RIPOTI YA TUKIO",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: kReportSurface,
        foregroundColor: kReportDark,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: kReportRed,
            ),
            onPressed: _fetchLiveReport,
          ),
        ],
      ),
      floatingActionButton: _reportData == null
          ? null
          : FloatingActionButton.extended(
        onPressed: _isGeneratingPdf ? null : _downloadAndExportPDFReport,
        backgroundColor: kReportRed,
        elevation: 4,
        icon: _isGeneratingPdf
            ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
        )
            : const Icon(Icons.picture_as_pdf_rounded, color: Colors.white),
        label: Text(
          _isGeneratingPdf ? "Inatengeneza..." : "Pakua Ripoti (PDF)",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
            color: Colors.white,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchLiveReport,
        color: kReportRed,
        child: _isLoading
            ? _buildLoader()
            : _errorMessage != null
            ? _buildErrorPlaceholder()
            : _buildReportContentFrame(),
      ),
    );
  }

  Widget _buildLoader() {
    return const Center(
      child: CircularProgressIndicator(
        color: kReportRed,
        strokeWidth: 2.5,
      ),
    );
  }

  Widget _buildErrorPlaceholder() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.analytics_outlined,
              size: 48,
              color: kReportRed,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? "Hitilafu imetokea.",
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: kReportDark,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchLiveReport,
              style: ElevatedButton.styleFrom(
                backgroundColor: kReportDark,
              ),
              child: const Text(
                "Jaribu Tena",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportContentFrame() {
    final details = _reportData?['event_details'] ?? {};
    final summary = _reportData?['summary'] ?? {};
    final eventPayload = _reportData?['event'] ?? {};

    final String eventName = details['event_name'] ?? 'RIPOTI';
    final String venue = details['venue'] ?? '---';
    final String dateStr = details['event_date'] ?? '---';
    final String timeStr = details['event_time'] ?? '---';

    final List guestsList = eventPayload['guest'] ?? [];
    final List categoriesList =
        eventPayload['event_category'] ?? [];

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: kReportSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.black.withOpacity(0.04),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "RIPOTI YA ${eventName.toUpperCase()}",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: kReportRed,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: kReportRed.withOpacity(0.08),
                        borderRadius:
                        BorderRadius.circular(6),
                      ),
                      child: const Text(
                        "LIVE DATA",
                        style: TextStyle(
                          fontSize: 9,
                          color: kReportRed,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildHeaderMetaRow(
                  Icons.calendar_today_rounded,
                  "Tarehe ya tukio:",
                  dateStr,
                ),
                _buildHeaderMetaRow(
                  Icons.access_time_rounded,
                  "Muda wa Tukio:",
                  timeStr,
                ),
                _buildHeaderMetaRow(
                  Icons.location_on_outlined,
                  "Ukumbi:",
                  venue,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            "MUHTASARI WA TUKIO",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: kReportDark,
              letterSpacing: 0.3,
            ),
          ),

          const SizedBox(height: 10),

          _buildSummaryMatrixRows(summary, eventPayload),

          const SizedBox(height: 24),

          const Text(
            "AINA YA KADI",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: kReportDark,
            ),
          ),

          const SizedBox(height: 10),

          _buildCardCategoriesBlock(categoriesList),

          const SizedBox(height: 24),

          Text(
            "ORODHA YA WAALIKWA (${guestsList.length})",
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: kReportDark,
            ),
          ),

          const SizedBox(height: 10),

          _buildGuestsSpreadsheetList(guestsList),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildHeaderMetaRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color: kReportGrey,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: kReportGrey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: kReportDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMatrixRows(
      Map<String, dynamic> summary,
      Map<String, dynamic> event,
      ) {
    final totalGuests = summary['total_guest'] ?? '0';

    final List cardsList =
        event['matrimony_card'] ?? [];

    final int sentCards =
        cardsList.where((c) => c['status'] != 1).length;

    final int confirmedCards = cardsList
        .where(
          (c) =>
      c['is_attendee'] == 1 ||
          c['is_attendee'] == 12,
    )
        .length;

    final int notAttending = cardsList
        .where((c) => c['is_attendee'] == 2)
        .length;

    final int scannedCards = cardsList
        .where((c) => c['verified_at'] != null).length;

    final int unconfirmed = cardsList
        .where((c) => c['is_attendee'] == 0)
        .length;

    return Column(
      children: [
        _buildSummaryRowNode(
          "WAALIKWA",
          totalGuests,
          const Color(0xFFEFF6FF),
          const Color(0xFF1E3A8A),
        ),

        const SizedBox(height: 8),

        _buildSummaryRowNode(
          "KADI ZILIZOTUMWA",
          sentCards.toString(),
          const Color(0xFFF3E8FF),
          const Color(0xFF581C87),
        ),

        const SizedBox(height: 8),

        if (widget.eventTypeId == 4) ...[
          _buildSummaryRowNode(
            "WALIOAHIDI TZS 100,000",
            cardsList
                .where((c) => c['is_attendee'] == 4)
                .length
                .toString(),
            const Color(0xFFFFFBEB),
            const Color(0xFF78350F),
          ),

          const SizedBox(height: 8),

          _buildSummaryRowNode(
            "WALIOAHIDI TZS 200,000",
            cardsList
                .where((c) => c['is_attendee'] == 5)
                .length
                .toString(),
            const Color(0xFFF0FDFA),
            const Color(0xFF115E59),
          ),

          const SizedBox(height: 8),

          _buildSummaryRowNode(
            "WALIOAHIDI ZAIDI YA 200K",
            cardsList
                .where((c) => c['is_attendee'] == 6)
                .length
                .toString(),
            const Color(0xFFECFDF5),
            const Color(0xFF065F46),
          ),
        ] else ...[
          _buildSummaryRowNode(
            "WALIOHAKIKISHA KUJA",
            confirmedCards.toString(),
            const Color(0xFFECFDF5),
            const Color(0xFF065F46),
          ),

          const SizedBox(height: 8),

          _buildSummaryRowNode(
            "WASIOKUJA",
            notAttending.toString(),
            const Color(0xFFFEF2F2),
            const Color(0xFF991B1B),
          ),

          const SizedBox(height: 8),

          _buildSummaryRowNode(
            "KADI ZILIZO SCANNED",
            scannedCards.toString(),
            const Color(0xFFF0FDFA),
            const Color(0xFF115E59),
          ),
        ],

        const SizedBox(height: 8),

        _buildSummaryRowNode(
          "WASIOHAKIKI",
          unconfirmed.toString(),
          const Color(0xFFF9FAF8),
          const Color(0xFF374151),
        ),
      ],
    );
  }

  Widget _buildSummaryRowNode(
      String title,
      String value,
      Color bg,
      Color textCol,
      ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment:
        MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: textCol,
              letterSpacing: 0.2,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: textCol,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardCategoriesBlock(List categories) {
    if (categories.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kReportSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          "Hakuna data ya aina ya kadi.",
          style: TextStyle(
            fontSize: 12,
            color: kReportGrey,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: kReportSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.black.withOpacity(0.04),
        ),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics:
        const NeverScrollableScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, _) =>
        const Divider(height: 1, thickness: 0.5),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final List cards = cat['cards'] ?? [];

          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            child: Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  cat['name'] ?? 'Aina Haijulikani',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kReportDark,
                  ),
                ),
                Text(
                  cards.length.toString(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: kReportGrey,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGuestsSpreadsheetList(List guests) {
    if (guests.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            "Hakuna waalikwa waliopatikana.",
          ),
        ),
      );
    }

    final Map<int, String> attendeeStatus = {
      1: 'Nitahudhuria',
      12: 'Nitahudhuria',
      2: 'Sitahudhuria',
      3: 'Sina uhakika',
      4: 'Ahadi TZS 100,000',
      5: 'Ahadi TZS 200,000',
      6: 'Ahadi zaidi ya TZS 200,000',
      0: 'Hajahakiki',
    };

    return ListView.builder(
      shrinkWrap: true,
      physics:
      const NeverScrollableScrollPhysics(),
      itemCount: guests.length,
      itemBuilder: (context, index) {
        final guest = guests[index];
        final card = guest['card'] ?? {};

        final dynamic rawStatus =
        card['is_attendee'];

        final int status =
        rawStatus is int
            ? rawStatus
            : int.tryParse(
          rawStatus.toString(),
        ) ??
            0;

        final String whatsappStatus =
            card['whatsapp_status'] ?? '-';

        final String rsvpMessage =
            card['rsvp_message'] ?? '';

        final String cardType =
            card['card_type']?['name'] ?? '-';

        final String cardNo =
            card['card_no'] ?? '-';

        return Container(
          margin: const EdgeInsets.only(
            bottom: 10,
          ),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kReportSurface,
            borderRadius:
            BorderRadius.circular(12),
            border: Border.all(
              color: Colors.black.withOpacity(0.04),
            ),
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    "${index + 1}.",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: kReportGrey,
                    ),
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          guest['name'] ??
                              'Mwalikwa',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight:
                            FontWeight.bold,
                            color: kReportDark,
                          ),
                        ),

                        if (guest['phoneNo'] != null)
                          ...[
                            const SizedBox(
                              height: 2,
                            ),
                            Text(
                              guest['phoneNo'],
                              style:
                              const TextStyle(
                                fontSize: 12,
                                color:
                                kReportGrey,
                              ),
                            ),
                          ],
                      ],
                    ),
                  ),

                  Container(
                    padding:
                    const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                      Colors.grey.shade100,
                      borderRadius:
                      BorderRadius.circular(
                        6,
                      ),
                    ),
                    child: Text(
                      attendeeStatus[status] ??
                          '-',
                      // ✅ FIX: Removed compile-breaking 'const' keyword block rule for dynamic shades
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                        FontWeight.bold,
                        color: status == 1 ||
                            status == 12
                            ? Colors.green.shade700
                            : kReportDark,
                      ),
                    ),
                  ),
                ],
              ),

              if (rsvpMessage.isNotEmpty) ...[
                const SizedBox(height: 8),

                Container(
                  width: double.infinity,
                  padding:
                  const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.teal
                        .withOpacity(0.04),
                    borderRadius:
                    BorderRadius.circular(6),
                    border: Border.all(
                      color: Colors.teal
                          .withOpacity(0.1),
                    ),
                  ),
                  child: Text(
                    "💬 $rsvpMessage",
                    // ✅ FIX: Removed compile-breaking 'const' keyword block rule for dynamic shades
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.teal.shade800,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 10),

              const Divider(height: 1),

              const SizedBox(height: 8),

              Row(
                mainAxisAlignment:
                MainAxisAlignment
                    .spaceBetween,
                children: [
                  Text(
                    "Uwasilishaji: ${whatsappStatus == 'undelivered' ? 'Delivered(SMS)' : whatsappStatus}",
                    style: const TextStyle(
                      fontSize: 11,
                      color: kReportGrey,
                      fontWeight:
                      FontWeight.w500,
                    ),
                  ),

                  if (widget.eventTypeId != 4)
                    Text(
                      "Kadi: $cardNo ($cardType)",
                      style: const TextStyle(
                        fontSize: 11,
                        color: kReportGrey,
                        fontWeight:
                        FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}