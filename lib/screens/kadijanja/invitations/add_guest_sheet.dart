import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../../core/constants/api.dart';
import '../../../providers/auth_provider.dart';

/// Quick Add Guest uses the same atomic Laravel workflow as Invitation Cards
/// on the web; there is no separate client-side payment or send request.
class AddInvitationGuestSheet extends StatefulWidget {
  final int eventId;

  const AddInvitationGuestSheet({super.key, required this.eventId});

  @override
  State<AddInvitationGuestSheet> createState() => _AddInvitationGuestSheetState();
}

class _AddInvitationGuestSheetState extends State<AddInvitationGuestSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _createCard = true;
  bool _loadingOptions = false;
  bool _optionsLoaded = false;
  bool _canGenerate = false;
  bool _busy = false;
  bool _uncertain = false;
  String? _optionMessage;
  String? _error;
  int? _category;
  List<Map<String, dynamic>> _categories = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _createCard) _loadOptions();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  int? _int(dynamic value) => int.tryParse(value?.toString() ?? '');

  Future<void> _loadOptions() async {
    if (_loadingOptions) return;
    setState(() { _loadingOptions = true; _optionMessage = null; });
    try {
      final token = context.read<AuthProvider>().token;
      final response = await http.get(
        Uri.parse('${Api.baseUrl}/invitation_cards/guest-options').replace(queryParameters: {'matrimony_id': widget.eventId.toString()}),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      final data = jsonDecode(response.body);
      if (response.statusCode != 200 || data is! Map || data['categories'] is! List) {
        throw StateError('Options unavailable');
      }
      final list = (data['categories'] as List).whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((item) => _int(item['id']) != null).toList();
      setState(() {
        _optionsLoaded = true;
        _categories = list;
        _canGenerate = data['can_generate'] == true && list.isNotEmpty;
        _optionMessage = _canGenerate ? null : (data['reason']?.toString() ?? 'No available card types.');
        if (!_categories.any((item) => _int(item['id']) == _category)) {
          _category = list.length == 1 ? _int(list.first['id']) : null;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
        _canGenerate = false;
        _optionsLoaded = false;
        _optionMessage = 'Card options unavailable. Retry or add guest only.';
      });
      }
    } finally {
      if (mounted) setState(() => _loadingOptions = false);
    }
  }

  String _message(dynamic data, int status) {
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (data['message'] is String) return data['message'];
    }
    return 'Could not add guest (HTTP $status).';
  }

  Future<void> _submit() async {
    if (_busy || _uncertain || !_form.currentState!.validate()) return;
    if (_createCard && (!_canGenerate || _category == null)) {
      setState(() => _error = 'Select an available card type or turn off card creation.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() { _busy = true; _error = null; });
    final token = context.read<AuthProvider>().token;
    try {
      final response = await http.post(
        Uri.parse('${Api.baseUrl}/invitation_cards/guests'),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'matrimony_id': widget.eventId,
          'name': _name.text.trim(),
          'phoneNo': _phone.text.trim(),
          'create_card': _createCard ? 1 : 0,
          if (_createCard) 'card_type': _category,
        }),
      ).timeout(const Duration(seconds: 35));
      if (!mounted) return;
      final data = jsonDecode(response.body);
      // Existing web quick-create uses HTTP 200 with an added/cards count.
      // Do not interpret its legacy embedded statusCode=400 as HTTP failure.
      if (response.statusCode == 200 && data is Map &&
          _int(data['added']) == 1 && _int(data['cards']) == (_createCard ? 1 : 0)) {
        setState(() => _busy = false);
        Navigator.of(context).pop(_createCard
            ? 'Guest added and card generated.' : 'Guest added successfully.');
        return;
      }
      setState(() {
        _uncertain = response.statusCode >= 500 || response.statusCode == 200;
        _error = _uncertain
            ? 'Result not confirmed. Close and refresh the list before trying again.'
            : _message(data, response.statusCode);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
        _uncertain = true;
        _error = 'Result not confirmed. Close and refresh the list before trying again.';
      });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label, counterText: '', prefixIcon: Icon(icon, size: 19),
    filled: true, fillColor: const Color(0xFFF8F9FA),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFC62828))),
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  const Expanded(child: Text('Add guest', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
                  IconButton(tooltip: 'Close', onPressed: _busy ? null : () => Navigator.pop(context), icon: const Icon(Icons.close, size: 20)),
                ]),
                const SizedBox(height: 14),
                TextFormField(controller: _name, enabled: !_busy, maxLength: 255,
                  textCapitalization: TextCapitalization.words,
                  decoration: _decoration('Guest name *', Icons.person_outline),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter guest name' : null),
                const SizedBox(height: 10),
                TextFormField(controller: _phone, enabled: !_busy, maxLength: 40, keyboardType: TextInputType.phone,
                  decoration: _decoration('Phone number *', Icons.phone_outlined),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter phone number' : null),
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE4E4E7)), borderRadius: BorderRadius.circular(12)),
                  child: SwitchListTile.adaptive(
                    dense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    title: const Text('Create invitation card', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    value: _createCard,
                    onChanged: _busy ? null : (value) {
                      setState(() { _createCard = value; _error = null; });
                      if (value && !_optionsLoaded) _loadOptions();
                    },
                  ),
                ),
                if (_createCard) ...[
                  const SizedBox(height: 12),
                  if (_loadingOptions)
                    const LinearProgressIndicator()
                  else if (!_canGenerate) ...[
                    Text(_optionMessage ?? 'Card options unavailable.', style: const TextStyle(fontSize: 12, color: Color(0xFF9C3434))),
                    Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: _busy ? null : _loadOptions, child: const Text('Refresh card options'))),
                  ] else ...[
                    const Text('Card type *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8, runSpacing: 4,
                      children: [
                        for (final item in _categories)
                          ChoiceChip(
                            label: Text(item['name']?.toString().trim() ?? 'Card'),
                            selected: _category == _int(item['id']),
                            onSelected: _busy ? null : (_) => setState(() { _category = _int(item['id']); _error = null; }),
                          ),
                      ],
                    ),
                  ],
                ],
                if (_error != null)
                  Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Color(0xFFC62828), fontSize: 13))),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC62828), minimumSize: const Size.fromHeight(46)),
                  onPressed: _busy || _uncertain || (_createCard && (_loadingOptions || !_canGenerate || _category == null)) ? null : _submit,
                  child: _busy ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(_createCard ? 'Add guest & generate card' : 'Add guest'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
