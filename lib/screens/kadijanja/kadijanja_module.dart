import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/api.dart';
import '../super_app_landing_view.dart';
import 'events/my_events_view.dart';
import 'models/event_model.dart';
import '../../providers/auth_provider.dart';

import 'dashboard/dashboard_view.dart';
import 'guests/guests_view.dart';
import 'invitations/invitations_view.dart';
import 'reminders/reminders_view.dart';
import 'recharge/recharge_view.dart';
import 'scan/scan_view.dart';

class KadijanjaModule extends StatefulWidget {
  const KadijanjaModule({super.key});

  @override
  State<KadijanjaModule> createState() => _KadijanjaModuleState();
}

class _KadijanjaModuleState extends State<KadijanjaModule> {
  int selectedIndex = 0;

  final Color primaryRed = const Color(0xFFC62828);
  final Color darkText = const Color(0xFF2D2D2D);
  final Color lightGray = const Color(0xFFF8F9FA);

  List<EventModel> events = [];
  EventModel? selectedEvent;
  bool isLoadingEvents = true;

  // ARRANGEMENT INDEX REFERENCE MAP:
  // 0: Dash, 1: Guests, 2: Invitations, 3: Scan, 4: Reminders, 5: Recharge, 6: My Events
  Widget _getPage(int index) {
    switch (index) {
      case 0:
        return const DashboardView();
      case 1:
        return GuestsView(
          key: ValueKey(selectedEvent?.id),
          eventId: selectedEvent?.id,
        );
      case 2:
        return InvitationsView(
          key: ValueKey(selectedEvent?.id),
          eventId: selectedEvent?.id,
        );
      case 3:
        return const ScanView();
      case 4:
        return const RemindersView();
      case 5:
        return const RechargeView();
      case 6:
        return const MyEventsView();
      default:
        return const DashboardView();
    }
  }

  @override
  void initState() {
    super.initState();
    fetchEvents();
  }

  Future<void> fetchEvents() async {
    try {
      final auth = context.read<AuthProvider>();
      final response = await http.post(
        Uri.parse(Api.eventsList),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
        },
      );

      final data = jsonDecode(response.body);
      if (response.statusCode != 200 || data['data'] == null) {
        setState(() => isLoadingEvents = false);
        return;
      }

      final List list = data['data'];
      final loadedEvents = list.map((e) => EventModel.fromJson(e)).toList();

      EventModel? initialEvent;
      if (auth.activeEventCode != null) {
        initialEvent = loadedEvents.cast<EventModel?>().firstWhere(
              (e) => e?.code == auth.activeEventCode,
          orElse: () => loadedEvents.isNotEmpty ? loadedEvents.first : null,
        );
      } else {
        initialEvent = loadedEvents.isNotEmpty ? loadedEvents.first : null;
        if (initialEvent != null) {
          await auth.setActiveEvent(initialEvent.code);
        }
      }

      setState(() {
        events = loadedEvents;
        selectedEvent = initialEvent;
        isLoadingEvents = false;
      });
    } catch (e) {
      if (mounted) setState(() => isLoadingEvents = false);
    }
  }

  // Modern Searchable Bottom Sheet Selector
  void _showEventSelector() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _EventSearchSelectorModal(
          events: events,
          selectedEvent: selectedEvent,
          primaryRed: primaryRed,
          darkText: darkText,
          onEventSelected: (newEvent) async {
            setState(() => selectedEvent = newEvent);
            await context.read<AuthProvider>().setActiveEvent(newEvent.code);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightGray,
      extendBody: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leadingWidth: 48, // Reduced to allow more horizontal room for the title card
        leading: IconButton(
          icon: Icon(Icons.home_rounded, color: primaryRed, size: 22),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const SuperAppLandingView()),
                  (route) => false,
            );
          },
        ),
        title: isLoadingEvents
            ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : GestureDetector(
          onTap: events.isEmpty ? null : _showEventSelector,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300, width: 0.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    selectedEvent != null
                        ? "${selectedEvent!.code} - ${selectedEvent!.name}"
                        : "Select Event",
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: GoogleFonts.poppins(
                      fontSize: 12, // Compact size for clean system header rendering
                      fontWeight: FontWeight.w600,
                      color: darkText,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.keyboard_arrow_down_rounded, color: primaryRed, size: 16),
              ],
            ),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.logout_rounded, color: primaryRed, size: 20),
            onPressed: () async {
              final auth = context.read<AuthProvider>();
              await auth.logout();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SuperAppLandingView()),
                    (route) => false,
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.only(bottom: 100),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _getPage(selectedIndex),
        ),
      ),
      bottomNavigationBar: _buildFloatingNavBar(),
    );
  }

  Widget _buildFloatingNavBar() {
    return Container(
      height: 80,
      margin: const EdgeInsets.only(left: 10, right: 10, bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _navItem(Icons.dashboard_rounded, 0, "Home"),
          _navItem(Icons.people_alt_rounded, 1, "Guests"),
          _navItem(Icons.card_membership_rounded, 2, "Cards"),
          GestureDetector(
            onTap: () => setState(() => selectedIndex = 3),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: primaryRed,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: primaryRed.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))
                  ]
              ),
              child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 24),
            ),
          ),
          _navItem(Icons.notifications_active_rounded, 4, "Remind"),
          _navItem(Icons.account_balance_wallet_rounded, 5, "Wallet"),
          _navItem(Icons.event_available_rounded, 6, "Events"),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, int index, String label) {
    final isActive = selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => selectedIndex = index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 45,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? primaryRed : Colors.grey.shade400,
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? primaryRed : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Dedicated Modal Widget to encapsulate search state cleanly
class _EventSearchSelectorModal extends StatefulWidget {
  final List<EventModel> events;
  final EventModel? selectedEvent;
  final Color primaryRed;
  final Color darkText;
  final ValueChanged<EventModel> onEventSelected;

  const _EventSearchSelectorModal({
    required this.events,
    required this.selectedEvent,
    required this.primaryRed,
    required this.darkText,
    required this.onEventSelected,
  });

  @override
  State<_EventSearchSelectorModal> createState() => _EventSearchSelectorModalState();
}

class _EventSearchSelectorModalState extends State<_EventSearchSelectorModal> {
  late List<EventModel> filteredEvents;
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    filteredEvents = widget.events;
  }

  void filterSearching(String query) {
    setState(() {
      filteredEvents = widget.events.where((event) {
        final nameMatch = event.name.toLowerCase().contains(query.toLowerCase());
        final codeMatch = event.code.toLowerCase().contains(query.toLowerCase());
        final venueMatch = event.venue?.toLowerCase().contains(query.toLowerCase()) ?? false;
        final dateMatch = event.formattedDate.toLowerCase().contains(query.toLowerCase());
        return nameMatch || codeMatch || venueMatch || dateMatch;
      }).toList();
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);

    return Container(
      constraints: BoxConstraints(
        maxHeight: mediaQuery.size.height * 0.75,
      ),
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle Bar indicator
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // Header Title
            Text(
              'Switch Event',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: widget.darkText,
              ),
            ),
            const SizedBox(height: 12),

            // Inline Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: searchController,
                onChanged: filterSearching,
                style: GoogleFonts.poppins(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search by name, code, date, or venue...',
                  hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 13),
                  prefixIcon: Icon(Icons.search_rounded, color: Colors.grey.shade400, size: 20),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                    icon: Icon(Icons.clear_rounded, color: Colors.grey.shade600, size: 18),
                    onPressed: () {
                      searchController.clear();
                      filterSearching('');
                    },
                  )
                      : null,
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: widget.primaryRed.withOpacity(0.5)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // List Frame
            Flexible(
              child: filteredEvents.isEmpty
                  ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  'No events matched your search.',
                  style: GoogleFonts.poppins(color: Colors.grey, fontSize: 13),
                ),
              )
                  : ListView.separated(
                shrinkWrap: true,
                itemCount: filteredEvents.length,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                separatorBuilder: (_, __) => const Divider(height: 1, thickness: 0.5),
                itemBuilder: (context, index) {
                  final event = filteredEvents[index];
                  final isSelected = widget.selectedEvent?.id == event.id;

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    selected: isSelected,
                    selectedTileColor: widget.primaryRed.withOpacity(0.05),
                    title: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isSelected ? widget.primaryRed.withOpacity(0.12) : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            event.code,
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isSelected ? widget.primaryRed : Colors.grey.shade700
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            event.name,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              color: isSelected ? widget.primaryRed : widget.darkText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4, left: 2),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            if (event.formattedDate.isNotEmpty) ...[
                              Icon(Icons.calendar_month_rounded, size: 12, color: Colors.grey.shade500),
                              const SizedBox(width: 2),
                              Text(
                                event.formattedDate,
                                style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ],
                            if (event.formattedTime.isNotEmpty) ...[
                              const SizedBox(width: 12),
                              Icon(Icons.access_time_rounded, size: 12, color: Colors.grey.shade500),
                              const SizedBox(width: 2),
                              Text(
                                event.formattedTime,
                                style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ]
                          ],
                        ),
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle_rounded, color: widget.primaryRed, size: 20)
                        : null,
                    onTap: () {
                      widget.onEventSelected(event);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EventModel {
  final int id;
  final String code;
  final String name;
  final String? date;
  final String? eventTime;
  final String? venue;

  EventModel({
    required this.id,
    required this.code,
    required this.name,
    this.date,
    this.eventTime,
    this.venue,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] ?? 0,
      code: json['event_code'] ?? '',
      name: json['event_name'] ?? '',
      date: json['event_date'],
      eventTime: json['event_time'],
      venue: json['venue'],
    );
  }

  String get formattedDate {
    if (date == null || date!.isEmpty) return '';
    try {
      final parsedDate = DateTime.parse(date!);
      return DateFormat.yMMMd().format(parsedDate);
    } catch (_) {
      return date!;
    }
  }

  String get formattedTime {
    if (eventTime == null || eventTime!.isEmpty) return '';
    try {
      final cleanTimeStr = eventTime!.contains('-') ? eventTime! : "2026-01-01 ${eventTime!}";
      final parsedTime = DateTime.parse(cleanTimeStr);
      return DateFormat('hh:mm a').format(parsedTime);
    } catch (_) {
      return eventTime!;
    }
  }

  String get display {
    final timeStr = formattedTime;
    if (timeStr.isNotEmpty) {
      return "$code - $name ($timeStr)";
    }
    return "$code - $name";
  }
}