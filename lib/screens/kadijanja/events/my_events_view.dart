import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/api.dart';
import '../../../providers/auth_provider.dart';
import '../models/event_model.dart';

// THEME
const Color kPrimaryRed = Color(0xFFE53935);
const Color kSecondaryBlack = Color(0xFF1A1C1E);
const Color kBackground = Color(0xFFF8F9FA);
const Color kWhite = Colors.white;

class MyEventsView extends StatefulWidget {
  const MyEventsView({super.key});

  @override
  State<MyEventsView> createState() => _MyEventsViewState();
}

class _MyEventsViewState extends State<MyEventsView> {
  List<EventModel> events = [];
  EventModel? selectedEvent;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchEvents();
  }

  // 🔥 FETCH EVENTS (NOW INSIDE THIS SCREEN)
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
        setState(() => isLoading = false);
        return;
      }

      final List list = data['data'];
      final loadedEvents =
      list.map((e) => EventModel.fromJson(e)).toList();

      // 🔥 ACTIVE EVENT LOGIC
      EventModel? initialEvent;

      if (auth.activeEventCode != null) {
        initialEvent = loadedEvents.firstWhere(
              (e) => e.code == auth.activeEventCode,
          orElse: () => loadedEvents.first,
        );
      } else {
        initialEvent =
        loadedEvents.isNotEmpty ? loadedEvents.first : null;

        if (initialEvent != null) {
          await auth.setActiveEvent(initialEvent.code);
        }
      }

      setState(() {
        events = loadedEvents;
        selectedEvent = initialEvent;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildEventList()),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: kPrimaryRed,
        onPressed: _showCreateEventModal,
        child: const Icon(Icons.add),
      ),
    );
  }

  // 🔴 HEADER
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
      decoration: const BoxDecoration(
        color: kSecondaryBlack,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const Text(
            "My Events",
            style: TextStyle(color: Colors.white60, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            "${events.length} Events",
            style: const TextStyle(
              color: kWhite,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // 📋 EVENT LIST
  Widget _buildEventList() {
    if (events.isEmpty) {
      return const Center(child: Text("No events found"));
    }

    return RefreshIndicator(
      onRefresh: fetchEvents,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: events.length,
        itemBuilder: (context, index) {
          final event = events[index];
          final isActive = selectedEvent?.code == event.code;

          return GestureDetector(
            onTap: () => _setActiveEvent(event),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isActive ? kPrimaryRed : kWhite,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                    isActive ? Colors.white : kPrimaryRed,
                    child: Icon(Icons.event,
                        color:
                        isActive ? kPrimaryRed : Colors.white),
                  ),
                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isActive
                                ? Colors.white
                                : kSecondaryBlack,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          event.date ?? "",
                          style: TextStyle(
                            fontSize: 12,
                            color: isActive
                                ? Colors.white70
                                : Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          event.venue ?? "",
                          style: TextStyle(
                            fontSize: 11,
                            color: isActive
                                ? Colors.white60
                                : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (isActive)
                    const Icon(Icons.check_circle,
                        color: Colors.white),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 🔥 SET ACTIVE EVENT
  Future<void> _setActiveEvent(EventModel event) async {
    final auth = context.read<AuthProvider>();

    await auth.setActiveEvent(event.code);

    setState(() {
      selectedEvent = event;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Active event: ${event.name}")),
    );
  }

  // ➕ CREATE EVENT (UI ONLY)
  void _showCreateEventModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        final nameController = TextEditingController();
        final venueController = TextEditingController();

        return Padding(
          padding: MediaQuery.of(context).viewInsets,
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Create Event",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),

                const SizedBox(height: 16),

                TextField(
                  controller: nameController,
                  decoration:
                  const InputDecoration(labelText: "Event Name"),
                ),

                TextField(
                  controller: venueController,
                  decoration:
                  const InputDecoration(labelText: "Venue"),
                ),

                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: () {
                    // 🔥 CONNECT CREATE API HERE NEXT
                    Navigator.pop(context);
                  },
                  child: const Text("CREATE EVENT"),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}