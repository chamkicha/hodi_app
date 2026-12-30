import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/api.dart';
import '../../../providers/auth_provider.dart';
import 'place_search_field.dart';

class CreateEventSheet extends StatefulWidget {
  final List<dynamic> eventTypes;
  final List<dynamic> regions;
  final bool firstEvent;

  const CreateEventSheet({
    super.key, required this.eventTypes, required this.regions, required this.firstEvent,
  });

  @override
  State<CreateEventSheet> createState() => _CreateEventSheetState();
}

class _CreateEventSheetState extends State<CreateEventSheet> {
  final _forms = List.generate(3, (_) => GlobalKey<FormState>());
  int _step = 0;
  static const _stepTitles = ['Event details', 'Schedule', 'RSVP contacts'];

  void _next() {
    if (!_forms[_step].currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() { _step++; _error = null; });
  }

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() { _step--; _error = null; });
  }
  final _name = TextEditingController();
  final _venue = TextEditingController();
  final _map = TextEditingController();
  final _date = TextEditingController();
  final _time = TextEditingController();
  final _rsvp = TextEditingController();
  final _rsvpName = TextEditingController();
  final _rsvp2 = TextEditingController();
  final _rsvpName2 = TextEditingController();
  final _church = TextEditingController();
  final _churchMap = TextEditingController();
  final _churchDate = TextEditingController();
  final _churchTime = TextEditingController();
  String? _type;
  String? _region;
  String _language = 'sw';
  bool _second = false;
  bool _hasChurch = false;
  bool _customChurchDate = false;
  bool _busy = false;
  bool _uncertain = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_name, _venue, _map, _date, _time, _rsvp, _rsvpName, _rsvp2, _rsvpName2, _church, _churchMap, _churchDate, _churchTime]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller, {bool church = false}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
      firstDate: DateTime(2020), lastDate: DateTime(2101),
    );
    if (!mounted || selected == null) return;
    setState(() {
      controller.text = DateFormat('yyyy-MM-dd').format(selected);
      if (church) {
        _customChurchDate = controller.text != _date.text;
      } else if (!_customChurchDate) {
        _churchDate.text = controller.text;
      }
    });
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final parts = controller.text.split(':');
    final initial = parts.length == 2
        ? TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]))
        : TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (!mounted || picked == null) return;
    controller.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
  }

  String? _required(String? s) => s == null || s.trim().isEmpty ? 'Required' : null;

  String? _phone(String? s, {bool required = false}) {
    final value = (s ?? '').trim();
    if (value.isEmpty) return required ? 'Phone number required' : null;
    return RegExp(r'^\+?[0-9\s]{9,20}$').hasMatch(value) ? null : 'Enter a valid phone number';
  }

  String _errorText(dynamic data, int status) {
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (data['message'] is String) return data['message'];
    }
    return 'Unable to create event (HTTP $status).';
  }

  Future<void> _submit() async {
    if (_busy || _uncertain || !_forms[_step].currentState!.validate()) return;
    if (!PlaceSearchField.validManualLink(_map.text, allowCoordinates: true) ||
        (_hasChurch && !PlaceSearchField.validManualLink(_churchMap.text, allowCoordinates: false))) {
      setState(() { _step = !PlaceSearchField.validManualLink(_map.text, allowCoordinates: true) ? 0 : 1; _error = 'Check the optional map links.'; });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() { _busy = true; _error = null; });
    final token = context.read<AuthProvider>().token;
    try {
      final response = await http.post(
        Uri.parse('${Api.baseUrl}/events/store'),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'event_name': _name.text.trim(), 'event_type': _type, 'region_id': _region,
          'venue_name': _venue.text.trim(), 'event_map_link': _map.text.trim(),
          'event_date': _date.text, 'event_time': _time.text, 'language': _language,
          'rsvp_phone': _rsvp.text.trim(), 'rsvp_name': _rsvpName.text.trim(),
          'rsvp_phone2': _second ? _rsvp2.text.trim() : '',
          'rsvp_name2': _second ? _rsvpName2.text.trim() : '',
          'has_church': _hasChurch ? 1 : 0,
          if (_hasChurch) ...{
            'church_name': _church.text.trim(), 'church_date': _churchDate.text,
            'church_time': _churchTime.text, 'church_map_link': _churchMap.text.trim(),
          },
        }),
      ).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300 && data is Map && data['success'] == true) {
        setState(() => _busy = false);
        final code = data['data'] is Map ? data['data']['event_code']?.toString() : null;
        Navigator.of(context).pop(code != null && code.isNotEmpty ? code : '');
        return;
      }
      setState(() {
        _error = _errorText(data, response.statusCode);
        _uncertain = response.statusCode >= 500;
        if (_uncertain) _error = '$_error Refresh events before attempting again.';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
        _uncertain = true;
        _error = 'Creation could not be confirmed. Close and refresh events before trying again.';
      });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController controller, String label, {bool required = false, int max = 255}) => TextFormField(
    controller: controller, enabled: !_busy, maxLength: max,
    decoration: InputDecoration(labelText: label, counterText: ''),
    validator: required ? _required : null,
  );

  Widget _dateTime(TextEditingController date, TextEditingController time, {bool church = false}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: TextFormField(
        controller: date, enabled: !_busy, readOnly: true,
        decoration: InputDecoration(labelText: church ? 'Church date *' : 'Event date *', suffixIcon: const Icon(Icons.calendar_today_outlined, size: 17)),
        onTap: () => _pickDate(date, church: church), validator: _required,
      )),
      const SizedBox(width: 12),
      Expanded(child: TextFormField(
        controller: time, enabled: !_busy, readOnly: true,
        decoration: InputDecoration(labelText: church ? 'Church time *' : 'Event time *', suffixIcon: const Icon(Icons.access_time, size: 17)),
        onTap: () => _pickTime(time), validator: _required,
      )),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final token = context.read<AuthProvider>().token;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_busy,
      child: Theme(
        data: theme.copyWith(inputDecorationTheme: InputDecorationThemeData(
          isDense: true, filled: true, fillColor: const Color(0xFFF8F9FA),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFC62828))),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        )),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    Expanded(child: Text(widget.firstEvent ? 'Create your first event' : 'Create event',
                      style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700))),
                    IconButton(tooltip: 'Close', onPressed: _busy ? null : () => Navigator.pop(context), icon: const Icon(Icons.close, size: 20)),
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: Text(_stepTitles[_step], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                    Text('${_step + 1} / 3', style: const TextStyle(color: Color(0xFF777777), fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 9),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: (_step + 1) / 3),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    builder: (_, progress, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(value: progress, minHeight: 5,
                        color: const Color(0xFFC62828), backgroundColor: const Color(0xFFECEDEF)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(_step),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(12 * (1 - t), 0), child: child)),
                    child: Form(
                      key: _forms[_step],
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_step == 0) ...[
                  _field(_name, 'Event name *', required: true),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _type, isExpanded: true, decoration: const InputDecoration(labelText: 'Event type *'),
                    items: widget.eventTypes.map((e) => DropdownMenuItem<String>(value: e['id'].toString(), child: Text(e['name'].toString(), overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: _busy ? null : (v) => setState(() { _type = v; if (v == '7') _hasChurch = false; }),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  PlaceSearchField(nameController: _venue, mapController: _map, label: 'Venue', token: token, enabled: !_busy),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _region, isExpanded: true, decoration: const InputDecoration(labelText: 'Region *'),
                    items: widget.regions.map((e) => DropdownMenuItem<String>(value: e['id'].toString(), child: Text(e['name'].toString().trim(), overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: _busy ? null : (v) => setState(() => _region = v), validator: _required,
                  ),
                  const SizedBox(height: 12),
                          ] else if (_step == 1) ...[
                  _dateTime(_date, _time),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _language, decoration: const InputDecoration(labelText: 'Invitation language'),
                    items: const [DropdownMenuItem(value: 'sw', child: Text('Swahili')), DropdownMenuItem(value: 'en', child: Text('English'))],
                    onChanged: _busy ? null : (v) => setState(() => _language = v ?? 'sw'),
                  ),
                  const SizedBox(height: 16),
                  if (_type != '7') ...[
                    const Divider(),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Has church ceremony?', style: TextStyle(fontWeight: FontWeight.w600)),
                      value: _hasChurch,
                      onChanged: _busy ? null : (v) => setState(() {
                        _hasChurch = v;
                        if (v && !_customChurchDate) _churchDate.text = _date.text;
                      }),
                    ),
                    if (_hasChurch) ...[
                      PlaceSearchField(nameController: _church, mapController: _churchMap,
                        label: 'Church name', token: token, enabled: !_busy, allowCoordinates: false),
                      const SizedBox(height: 8),
                      _dateTime(_churchDate, _churchTime, church: true),
                      if (_customChurchDate)
                        Align(alignment: Alignment.centerLeft, child: TextButton(
                          onPressed: _busy ? null : () => setState(() { _customChurchDate = false; _churchDate.text = _date.text; }),
                          child: const Text('Use event date'),
                        )),
                    ],
                  ],
                          ] else ...[
                  const Text('RSVP contacts', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextFormField(controller: _rsvp, enabled: !_busy, keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone number *'), validator: (v) => _phone(v, required: true)),
                  const SizedBox(height: 8),
                  _field(_rsvpName, 'Contact name (optional)', max: 80),
                  if (_second) ...[
                    const SizedBox(height: 8),
                    TextFormField(controller: _rsvp2, enabled: !_busy, keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Second phone number'),
                      validator: (v) => _phone(v, required: _rsvpName2.text.trim().isNotEmpty)),
                    const SizedBox(height: 8),
                    _field(_rsvpName2, 'Second contact name (optional)', max: 80),
                  ],
                  Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                    onPressed: _busy ? null : () => setState(() => _second = !_second),
                    icon: Icon(_second ? Icons.remove : Icons.add, size: 17),
                    label: Text(_second ? 'Remove contact' : 'Add another contact'),
                  )),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Color(0xFFC62828), fontSize: 13))),
                  const SizedBox(height: 18),
                  Row(children: [
                    if (_step > 0) ...[
                      OutlinedButton(onPressed: _busy || _uncertain ? null : _back, child: const Text('Back')),
                      const SizedBox(width: 12),
                    ],
                    Expanded(child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC62828), minimumSize: const Size.fromHeight(48)),
                      onPressed: _busy || _uncertain ? null : (_step < 2 ? _next : _submit),
                      child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(_step < 2 ? 'Continue' : 'Create event'),
                    )),
                  ]),
                ],
              ),
          ),
        ),
      ),
    );
  }
}
