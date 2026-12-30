import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/api.dart';

/// Uses the same server-side Places budget and API key as the web app.
/// Venue text is independent of the optional navigation URL.
class PlaceSearchField extends StatefulWidget {
  final TextEditingController nameController;
  final TextEditingController mapController;
  final String label;
  final String? token;
  final bool enabled;
  final bool allowCoordinates;

  const PlaceSearchField({
    super.key,
    required this.nameController,
    required this.mapController,
    required this.label,
    required this.token,
    required this.enabled,
    this.allowCoordinates = true,
  });

  static String? mapsUrl(String placeId, String query) {
    if (placeId.isEmpty) return null;
    String make(String text) => Uri.https('www.google.com', '/maps/search/', {
      'api': '1', 'query': text, 'query_place_id': placeId,
    }).toString();
    final full = make(query);
    if (full.length <= 255) return full;
    final short = make('location');
    return short.length <= 255 ? short : null;
  }

  static bool validManualLink(String value, {required bool allowCoordinates}) {
    final text = value.trim();
    if (text.isEmpty) return true;
    if (text.length > 255) return false;
    final uri = Uri.tryParse(text);
    if (uri != null && uri.host.isNotEmpty && uri.userInfo.isEmpty &&
        (uri.scheme == 'https' || (allowCoordinates && uri.scheme == 'http'))) {
      return true;
    }
    if (!allowCoordinates) return false;
    final coordinate = RegExp(r'^[-+]?\d+(?:\.\d+)?\s*,\s*[-+]?\d+(?:\.\d+)?$');
    if (!coordinate.hasMatch(text)) return false;
    final parts = text.split(',');
    final lat = double.tryParse(parts[0].trim());
    final lng = double.tryParse(parts[1].trim());
    return lat != null && lng != null && lat.abs() <= 90 && lng.abs() <= 180;
  }

  @override
  State<PlaceSearchField> createState() => _PlaceSearchFieldState();
}

class _PlaceSearchFieldState extends State<PlaceSearchField> {
  Timer? _debounce;
  int _request = 0;
  bool _loading = false;
  bool _manual = false;
  String? _message;
  String? _selectedName;
  List<Map<String, dynamic>> _suggestions = [];

  void _changed(String value) {
    _debounce?.cancel();
    final request = ++_request;
    final text = value.trim();
    widget.mapController.clear();
    setState(() {
      _selectedName = null;
      _suggestions = [];
      _message = null;
      _loading = text.length >= 3 && text.length <= 120;
    });
    if (_loading && widget.enabled) {
      _debounce = Timer(const Duration(milliseconds: 600), () => _search(text, request));
    }
  }

  void _searchNow() {
    if (!widget.enabled) return;
    final text = widget.nameController.text.trim();
    if (text.length < 3 || text.length > 120) {
      setState(() => _message = 'Enter 3–120 characters to search, or keep the venue name.');
      return;
    }
    _debounce?.cancel();
    setState(() {
      _loading = true;
      _suggestions = [];
      _message = null;
    });
    _search(text, ++_request);
  }

  Future<void> _search(String query, int request) async {
    if (!mounted || request != _request || !widget.enabled) return;
    try {
      final response = await http.post(
        Uri.parse('${Api.baseUrl}/events/place-suggestions'),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'q': query}),
      ).timeout(const Duration(seconds: 12));
      if (!mounted || request != _request || !widget.enabled) return;
      if (response.statusCode != 200) {
        setState(() {
          _loading = false;
          _message = response.statusCode == 429
              ? 'Search limit reached. You can enter the name manually.'
              : 'Maps search unavailable. You can enter the name manually.';
        });
        return;
      }
      final body = jsonDecode(response.body);
      final results = ((body['suggestions'] ?? []) as List)
          .whereType<Map>().map((item) => Map<String, dynamic>.from(item))
          .where((item) => item['id'] is String && item['text'] is String).take(5).toList();
      setState(() {
        _loading = false;
        _suggestions = results;
        _message = results.isEmpty ? 'No locations found. Keep your typed name; map link is optional.' : null;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _message = 'Maps search unavailable. Keep your typed name or paste a link.';
      });
    }
  }

  void _select(Map<String, dynamic> suggestion) {
    final name = String.fromCharCodes((suggestion['text'] as String).runes.take(255));
    final link = PlaceSearchField.mapsUrl(suggestion['id'] as String, name);
    _debounce?.cancel();
    ++_request;
    widget.nameController.text = name;
    widget.mapController.text = link ?? '';
    FocusScope.of(context).unfocus();
    setState(() {
      _suggestions = [];
      _loading = false;
      _selectedName = link != null ? name : null;
      _message = link == null ? 'Location name selected. Map link is optional.' : null;
    });
  }

  @override
  void didUpdateWidget(covariant PlaceSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && oldWidget.enabled) {
      _debounce?.cancel();
      ++_request;
      _loading = false;
      _suggestions = [];
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    ++_request;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.nameController,
          enabled: widget.enabled,
          maxLength: 255,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: '${widget.label} *',
            hintText: 'Search Google Maps or enter a name',
            counterText: '',
            prefixIcon: const Icon(Icons.place_outlined, size: 20),
            suffixIcon: _loading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : IconButton(
                    tooltip: 'Search Google Maps',
                    onPressed: widget.enabled ? _searchNow : null,
                    icon: const Icon(Icons.search_rounded, size: 20),
                  ),
          ),
          validator: (v) => v == null || v.trim().isEmpty ? 'Enter ${widget.label.toLowerCase()}' : null,
          onChanged: _changed,
          onFieldSubmitted: (_) => _searchNow(),
        ),
        if (_suggestions.isNotEmpty) ...[
          const SizedBox(height: 6),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE4E4E7)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                for (final item in _suggestions)
                  ListTile(
                    dense: true,
                    enabled: widget.enabled,
                    leading: const Icon(Icons.location_on_outlined, size: 18),
                    title: Text(item['text'], style: const TextStyle(fontSize: 13)),
                    trailing: const Icon(Icons.north_west, size: 15),
                    onTap: () => _select(item),
                  ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 3, 12, 9),
                  child: Align(alignment: Alignment.centerRight, child: Text('Google Maps', style: TextStyle(fontSize: 11))),
                ),
              ],
            ),
          ),
        ],
        if (_message != null)
          Padding(padding: const EdgeInsets.only(top: 5), child: Text(_message!, style: const TextStyle(fontSize: 12, color: Colors.black54))),
        if (_selectedName != null)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('✓ Google Maps location selected', style: TextStyle(fontSize: 12, color: Color(0xFF237A48))),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.enabled ? () => setState(() => _manual = !_manual) : null,
            icon: Icon(_manual ? Icons.expand_less : Icons.link, size: 16),
            label: Text(_manual ? 'Hide map link' : 'Map link (optional)', style: const TextStyle(fontSize: 12)),
          ),
        ),
        if (_manual)
          TextFormField(
            controller: widget.mapController,
            enabled: widget.enabled,
            maxLength: 255,
            decoration: InputDecoration(labelText: widget.allowCoordinates ? 'URL or coordinates' : 'HTTPS map URL', counterText: ''),
            validator: (v) => PlaceSearchField.validManualLink(v ?? '', allowCoordinates: widget.allowCoordinates)
                ? null : 'Enter a valid map link or leave empty',
            onChanged: (_) => setState(() => _selectedName = null),
          ),
      ],
    );
  }
}
