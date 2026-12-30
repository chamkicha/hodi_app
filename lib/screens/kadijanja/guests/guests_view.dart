import 'dart:async';
import '../data/mobile_data.dart';
import '../../../core/components/app_notification.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/api.dart';
import '../../../providers/auth_provider.dart';

// --- DATA MODELS WITH CREATED_AT PARSING ---
class GuestData {
  final int id;
  final String name;
  final String phoneNo;
  final GuestCard? card;
  final DateTime createdAt; // Captured creation date timestamp

  GuestData({
    required this.id,
    required this.name,
    required this.phoneNo,
    this.card,
    required this.createdAt,
  });

  factory GuestData.fromJson(Map<String, dynamic> json) {
    return GuestData(
      id: json['id'] ?? 0,
      name: json['name'] ?? 'Unknown Guest',
      phoneNo: json['phoneNo'] ?? '',
      card: json['card'] != null ? GuestCard.fromJson(json['card']) : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class GuestCard {
  final int id;
  final String cardNo;
  final int statusId;
  final int isAttendee;
  final String? whatsappStatus;
  final String? cardTypeName;
  final String fallbackStatusName;

  GuestCard({
    required this.id,
    required this.cardNo,
    required this.statusId,
    required this.isAttendee,
    this.whatsappStatus,
    this.cardTypeName,
    required this.fallbackStatusName,
  });

  factory GuestCard.fromJson(Map<String, dynamic> json) {
    return GuestCard(
      id: json['id'] ?? 0,
      cardNo: json['card_no'] ?? '',
      statusId: int.tryParse(json['status_id']?.toString() ?? '1') ?? 1,
      isAttendee: int.tryParse(json['is_attendee']?.toString() ?? '0') ?? 0,
      whatsappStatus: json['whatsapp_status'],
      cardTypeName: json['card_type']?['name'],
      fallbackStatusName: json['participation_statuses']?['name'] ?? 'Pending',
    );
  }
}

// --- THEME COLORS ---
const Color kPrimaryRed = Color(0xFFE53935);
const Color kSecondaryBlack = Color(0xFF1A1C1E);
const Color kTertiaryWhite = Colors.white;
const Color kBackground = Color(0xFFF8F9FA);
const Color kTextLight = Color(0xFF757575);

class GuestsView extends StatefulWidget {
  final int? eventId; // Exposed context identification variable parameter

  const GuestsView({
    super.key,
    this.eventId,
  });

  @override
  State<GuestsView> createState() => _GuestsViewState();
}

class _GuestsViewState extends State<GuestsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<String> _alphabet = List.generate(26, (index) => String.fromCharCode(65 + index));

  List<dynamic> _filteredGuests = [];
  bool _isLoading = true;
  int _totalGuests=0;
  int _page=1,_generation=0;
  bool _pageBusy=false,_hasMore=true;
  String? _pageError;
  String _letter='';
  Timer? _debounce;


  // 🔥 DEFAULT SORT SETTING: true = Newest First (Created Date)
  bool _sortByCreatedDate = true;

  // Financial tracking aggregators for the Premium summary card metric layer
  double _totalPledgedAmount = 0.0;
  double _totalPaidAmount = 0.0;

  // Track rendering keys map dynamically to calculate layout items safely on matching letter requests


  @override
  void initState() {
    super.initState();
    _fetchGuests();
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll(){
    if(_scrollController.hasClients && _scrollController.position.extentAfter<400
        && !_pageBusy && _hasMore && _pageError==null && !(_debounce?.isActive ?? false)){
      _loadPage();
    }
  }

  Future<void> _fetchGuests() async {
    if (!mounted) return;
    _debounce?.cancel();
    _generation++;
    setState((){
      _page=1;_filteredGuests=[];_hasMore=true;_pageBusy=false;_isLoading=true;_pageError=null;
    });
    await _loadPage();
  }

  Future<void> _loadPage() async {
    if(!mounted || _pageBusy || !_hasMore)return;
    final generation=_generation;
    final auth=context.read<AuthProvider>();
    final token=auth.token ?? '';
    final currentPage=_page;
    setState((){_pageBusy=true;_pageError=null;});
    try {
      final result=await MobileData.request(token,'events/${widget.eventId}/guests',query:{
        'page':'$currentPage','per_page':'50','q':_searchController.text.trim(),
        'sort':_sortByCreatedDate?'newest':'name','letter':_letter,
      });
      if(!mounted || generation!=_generation || auth.token!=token)return;
      final rows=List<dynamic>.from(result['data'] as List);
      final seen=_filteredGuests.map((e)=>e['id'].toString()).toSet();
      final summary=result['summary'];
      setState((){
        _filteredGuests.addAll(rows.where((r)=>seen.add(r['id'].toString())));
        if(summary is Map){
          _totalGuests=int.tryParse(summary['guests'].toString()) ?? 0;
          _totalPledgedAmount=double.tryParse(summary['pledged'].toString()) ?? 0;
          _totalPaidAmount=double.tryParse(summary['paid'].toString()) ?? 0;
        }
        _page=currentPage+1;_hasMore=result['has_more']==true;
      });
    }catch(e){
      if(mounted && generation==_generation && auth.token==token)setState(()=>_pageError='Unable to load guests. Tap to retry.');
    }finally{
      if(mounted && generation==_generation && auth.token==token)setState((){_pageBusy=false;_isLoading=false;});
    }
  }

  Widget _pageFooter(){
    if(_pageBusy || _isLoading)return const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator(strokeWidth:2)));
    if(_pageError!=null)return TextButton(onPressed:_loadPage,child:Text(_pageError!));
    if(_hasMore)return TextButton(onPressed:_loadPage,child:const Text('Load more'));
    if(_filteredGuests.isEmpty)return const Padding(padding:EdgeInsets.all(24),child:Center(child:Text('No guests found')));
    return const SizedBox(height:12);
  }

  // ACTION SUBMISSION SPINNER HANDLER LOADER OVERLAY
  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: kPrimaryRed)),
    );
  }

  // 1. CREATE GUEST METHOD (POST -> /people/add)
  Future<void> _createNewGuest({
    required String name,
    required String phoneNo,
    required String pledgeAmount,
    required String paidAmount,
  }) async {
    try {
      _showLoadingDialog();
      final auth = context.read<AuthProvider>();

      final Map<String, dynamic> bodyPayload = {
        "name": name.trim(),
        "phoneNo": phoneNo.trim(),
        "matrimony_id": widget.eventId?.toString() ?? "",
        "pledgeAmount": pledgeAmount.isEmpty ? "0" : pledgeAmount.trim(),
        "paidAmount": paidAmount.isEmpty ? "0" : paidAmount.trim(),
        "people_type_id": "1",
      };

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/people/add"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(bodyPayload),
      );

      final data = jsonDecode(response.body);
      if (!mounted) return;
      Navigator.pop(context); // Dismiss loading screen

      if (response.statusCode == 200 || data['statusCode'] == 400 || data['error'] != true) {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Successful Add Guest"), backgroundColor: Colors.green),
        );
        Navigator.pop(context); // Close sheet modal
        _fetchGuests();
      } else {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Validation failure detected."), backgroundColor: kPrimaryRed),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      AppNotification.of(context).showSnackBar(
        const SnackBar(content: Text("Network submission anomaly encountered."), backgroundColor: kPrimaryRed),
      );
    }
  }

  // 2. UPDATE GUEST DATA METHOD (POST -> /people/update)
  Future<void> _updateGuest({
    required int peopleId,
    required String name,
    required String phoneNo,
    required String pledgeAmount,
  }) async {
    try {
      _showLoadingDialog();
      final auth = context.read<AuthProvider>();

      final Map<String, dynamic> bodyPayload = {
        "people_id": peopleId,
        "name": name.trim(),
        "phoneNo": phoneNo.trim(),
        "pledgeAmount": pledgeAmount.isEmpty ? "0" : pledgeAmount.trim(),
      };

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/people/update"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(bodyPayload),
      );

      final data = jsonDecode(response.body);
      if (!mounted) return;
      Navigator.pop(context);

      if (response.statusCode == 200 || data['statusCode'] == 400) {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Successful Update"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
        _fetchGuests();
      } else {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Update failure detected."), backgroundColor: kPrimaryRed),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      AppNotification.of(context).showSnackBar(
        const SnackBar(content: Text("Network update exception encountered."), backgroundColor: kPrimaryRed),
      );
    }
  }

  // 3. ADD PLEDGE EXCLUSIVELY METHOD (POST -> /people/pledgeAdd)
  Future<void> _addPledgeAmount({required int peopleId, required String amount}) async {
    try {
      _showLoadingDialog();
      final auth = context.read<AuthProvider>();

      final Map<String, dynamic> bodyPayload = {
        "people_id": peopleId,
        "pledge_amount": amount.trim(),
      };

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/people/pledgeAdd"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(bodyPayload),
      );

      final data = jsonDecode(response.body);
      if (!mounted) return;
      Navigator.pop(context);

      if (response.statusCode == 200 || data['statusCode'] == 400) {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Successful add Pledged"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
        _fetchGuests();
      } else {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Pledge addition failed."), backgroundColor: kPrimaryRed),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      AppNotification.of(context).showSnackBar(
        const SnackBar(content: Text("Network error processing your pledge details."), backgroundColor: kPrimaryRed),
      );
    }
  }

  // 4. SUBMIT PLEDGE PAYMENT TRANSFERS (POST -> /people/pledgePayment)
  Future<void> _submitPledgePayment({required int peopleId, required String amount}) async {
    try {
      _showLoadingDialog();
      final auth = context.read<AuthProvider>();

      final Map<String, dynamic> bodyPayload = {
        "matrimony_id": widget.eventId?.toString() ?? "",
        "people_id": peopleId,
        "amount": amount.trim(),
      };

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/people/pledgePayment"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(bodyPayload),
      );

      final data = jsonDecode(response.body);
      if (!mounted) return;
      Navigator.pop(context);

      if (response.statusCode == 200 || data['statusCode'] == 400) {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Successful Paid"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
        _fetchGuests();
      } else {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Payment processing failed."), backgroundColor: kPrimaryRed),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      AppNotification.of(context).showSnackBar(
        const SnackBar(content: Text("Network failure submitting card payment data."), backgroundColor: kPrimaryRed),
      );
    }
  }

  // 5. DELETE GUEST METHOD (GET -> /people/delete/{id})
  Future<void> _deleteGuest(int id) async {
    try {
      _showLoadingDialog();
      final auth = context.read<AuthProvider>();

      final response = await http.get(
        Uri.parse("${Api.baseUrl}/people/delete/$id"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
        },
      );

      final data = jsonDecode(response.body);
      if (!mounted) return;
      Navigator.pop(context);

      if (response.statusCode == 200 || data['statusCode'] == 400) {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Person deleted successfully"), backgroundColor: Colors.green),
        );
        _fetchGuests();
      } else {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Deletion failure."), backgroundColor: kPrimaryRed),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      AppNotification.of(context).showSnackBar(
        const SnackBar(content: Text("Network deletion exception encountered."), backgroundColor: kPrimaryRed),
      );
    }
  }

  // FILTER BOTTOM DIALOG MODAL PRESENTATION
  void _showSortOptionsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: kTertiaryWhite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Sort Registry By",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kSecondaryBlack),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                    Icons.schedule_rounded,
                    color: _sortByCreatedDate ? kPrimaryRed : Colors.grey
                ),
                title: Text(
                  "Created Date (Newest First)",
                  style: TextStyle(
                    fontWeight: _sortByCreatedDate ? FontWeight.bold : FontWeight.normal,
                    color: _sortByCreatedDate ? kPrimaryRed : kSecondaryBlack,
                  ),
                ),
                trailing: _sortByCreatedDate
                    ? const Icon(Icons.check_circle_rounded, color: kPrimaryRed)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  if (!_sortByCreatedDate) {
                    setState(() { _sortByCreatedDate=true;_letter=''; });
                    _fetchGuests();
                  }
                },
              ),
              // Corrected dynamically handled opacity divider asset line
              Divider(height: 1, color: Colors.black.withOpacity(0.15)),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                    Icons.sort_by_alpha_rounded,
                    color: !_sortByCreatedDate ? kPrimaryRed : Colors.grey
                ),
                title: Text(
                  "Alphabetical Order (A - Z)",
                  style: TextStyle(
                    fontWeight: !_sortByCreatedDate ? FontWeight.bold : FontWeight.normal,
                    color: !_sortByCreatedDate ? kPrimaryRed : kSecondaryBlack,
                  ),
                ),
                trailing: !_sortByCreatedDate
                    ? const Icon(Icons.check_circle_rounded, color: kPrimaryRed)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  if (_sortByCreatedDate) {
                    setState(()=>_sortByCreatedDate=false);
                    _fetchGuests();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // MODAL PRESENTATION: ADD NEW GUEST
  void _showAddGuestModal() {
    final nameCont = TextEditingController();
    final phoneCont = TextEditingController();
    final pledgeCont = TextEditingController();
    final paidCont = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: MediaQuery.of(context).viewInsets,
          child: Container(
            decoration: const BoxDecoration(
              color: kTertiaryWhite,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Add New Guest", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kSecondaryBlack)),
                      IconButton(icon: const Icon(Icons.close_rounded, color: Colors.grey), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: nameCont,
                    keyboardType: TextInputType.name,
                    decoration: InputDecoration(
                      labelText: "Guest Full Name *",
                      filled: true,
                      fillColor: kBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty) ? "Name property field is mandatory." : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: phoneCont,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Phone Number *",
                      hintText: "e.g., 255712000000",
                      filled: true,
                      fillColor: kBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty) ? "Phone connection key field is mandatory." : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: pledgeCont,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: "Pledge Amount",
                            filled: true,
                            fillColor: kBackground,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: paidCont,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: "Paid Amount",
                            filled: true,
                            fillColor: kBackground,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kSecondaryBlack,
                        foregroundColor: kTertiaryWhite,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          _createNewGuest(
                            name: nameCont.text,
                            phoneNo: phoneCont.text,
                            pledgeAmount: pledgeCont.text,
                            paidAmount: paidCont.text,
                          );
                        }
                      },
                      child: const Text("SAVE GUEST", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // MODAL PRESENTATION: EDIT EXISTING GUEST
  void _showEditGuestModal(Map<String, dynamic> guest) {
    final nameCont = TextEditingController(text: guest["name"]?.toString() ?? "");
    final phoneCont = TextEditingController(text: guest["phoneNo"]?.toString() ?? "");
    final pledgeCont = TextEditingController(text: guest["pledgeAmount"]?.toString() ?? "0");
    final formKey = GlobalKey<FormState>();
    final int peopleId = int.tryParse(guest["id"]?.toString() ?? "0") ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: MediaQuery.of(context).viewInsets,
          child: Container(
            decoration: const BoxDecoration(
              color: kTertiaryWhite,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Update Guest Info", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kSecondaryBlack)),
                      IconButton(icon: const Icon(Icons.close_rounded, color: Colors.grey), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: nameCont,
                    keyboardType: TextInputType.name,
                    decoration: InputDecoration(
                      labelText: "Guest Full Name *",
                      filled: true,
                      fillColor: kBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty) ? "Name property field is mandatory." : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: phoneCont,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Phone Number *",
                      filled: true,
                      fillColor: kBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty) ? "Phone field is mandatory." : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: pledgeCont,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: "Pledge Amount",
                      filled: true,
                      fillColor: kBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryRed,
                        foregroundColor: kTertiaryWhite,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          _updateGuest(
                            peopleId: peopleId,
                            name: nameCont.text,
                            phoneNo: phoneCont.text,
                            pledgeAmount: pledgeCont.text,
                          );
                        }
                      },
                      child: const Text("UPDATE GUEST", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // MODAL PRESENTATION: SINGLE INPUT PANEL FOR ADD PLEDGE OR MAKE PAYMENT
  void _showSingleInputSheet({
    required Map<String, dynamic> guest,
    required String title,
    required String labelText,
    required Color buttonColor,
    required Function(int id, String amount) onSubmitted,
  }) {
    final amountCont = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final int peopleId = int.tryParse(guest["id"]?.toString() ?? "0") ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: MediaQuery.of(context).viewInsets,
          child: Container(
            decoration: const BoxDecoration(
              color: kTertiaryWhite,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: kSecondaryBlack)),
                      IconButton(icon: const Icon(Icons.close_rounded, color: Colors.grey), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text("Guest: ${guest['name'] ?? 'Unknown'}", style: const TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: amountCont,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: labelText,
                      filled: true,
                      fillColor: kBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty || double.tryParse(val) == null) ? "Please type a valid dynamic numerical amount." : null,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: buttonColor,
                        foregroundColor: kTertiaryWhite,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          onSubmitted(peopleId, amountCont.text);
                        }
                      },
                      child: const Text("SUBMIT TRANSACTION", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // CONFIRM DELETION ALERT DIALOG
  void _showDeleteConfirmation(Map<String, dynamic> guest) {
    final int peopleId = int.tryParse(guest["id"]?.toString() ?? "0") ?? 0;
    final String guestName = guest["name"] ?? "this guest";

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Delete Guest?", style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text("Are you completely sure you want to remove $guestName from this event? This will drop their associated card records too."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteGuest(peopleId);
              },
              child: const Text("DELETE", style: TextStyle(color: kPrimaryRed, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _onSearchChanged(){
    _debounce?.cancel();
    _generation++;
    setState((){_letter='';_pageBusy=false;_hasMore=false;_filteredGuests=[];_isLoading=true;});
    _debounce=Timer(const Duration(milliseconds:350),(){if(mounted)_fetchGuests();});
  }

  void _scrollToLetter(String letter){
    setState(()=>_letter=letter==_letter?'':letter);
    _fetchGuests();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      floatingActionButton: FloatingActionButton(
        backgroundColor: kSecondaryBlack,
        onPressed: _showAddGuestModal,
        elevation: 4,
        child: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
      ),
      body: Stack(
        children: [
          WidgetLifecycleObserver(
            child: Column(
              children: [
                _buildHeader(),
                _buildSummaryDashboard(),
                _buildSearchBar(),
                if(_letter.isNotEmpty) TextButton.icon(onPressed:(){setState(()=>_letter='');_fetchGuests();},
                  icon:const Icon(Icons.close,size:16),label:Text('Names starting with $_letter')),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchGuests,
                    color: kPrimaryRed,
                    child: ListView.builder(
                      physics:const AlwaysScrollableScrollPhysics(),
                      controller: _scrollController,
                      padding: EdgeInsets.fromLTRB(16, 0, _sortByCreatedDate ? 16 : 45, 100), // Dynamic side layout padding matching wheel visibility
                      itemCount: _filteredGuests.length+1,
                      itemBuilder: (context, index) {
                        if(index==_filteredGuests.length)return _pageFooter();
                        final guest = _filteredGuests[index];

                        double pledge = double.tryParse(guest["pledgeAmount"]?.toString() ?? "0") ?? 0.0;
                        double balance = double.tryParse(guest["balance"]?.toString() ?? "0") ?? 0.0;
                        double paid = pledge - balance;

                        return GuestListItem(
                          key: ValueKey(guest['id']),
                          index: index + 1,
                          name: guest["name"] ?? "Unknown",
                          phone: guest["phoneNo"] ?? "No Phone",
                          pledge: pledge,
                          paid: paid,
                          onActionSelected: (action) {
                            if (action == "edit") {
                              _showEditGuestModal(guest);
                            } else if (action == "pay") {
                              _showSingleInputSheet(
                                guest: guest,
                                title: "Record Payment",
                                labelText: "Payment Amount (TZS) *",
                                buttonColor: Colors.green,
                                onSubmitted: (id, amt) => _submitPledgePayment(peopleId: id, amount: amt),
                              );
                            } else if (action == "pledge") {
                              _showSingleInputSheet(
                                guest: guest,
                                title: "Update Pledge Total",
                                labelText: "Target Pledge Value (TZS) *",
                                buttonColor: kSecondaryBlack,
                                onSubmitted: (id, amt) => _addPledgeAmount(peopleId: id, amount: amt),
                              );
                            } else if (action == "delete") {
                              _showDeleteConfirmation(guest);
                            }
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Scroll index wheel only shows up if the custom view state matches alpha configuration sorting
          if (!_sortByCreatedDate) _buildSideIndexer(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
      color: kSecondaryBlack,
      child: SafeArea(
        bottom: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Guest Registry", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kTertiaryWhite, letterSpacing: -0.5)),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.filter_list_rounded, color: kTertiaryWhite),
              onPressed: _showSortOptionsModal,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryDashboard() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: kSecondaryBlack,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            Expanded(
              child: _dashboardMetricItem(
                label: "GUESTS",
                value: _totalGuests.toString(),
                icon: Icons.people_alt_rounded,
                iconColor: Colors.blueAccent,
              ),
            ),
            Container(width: 1, height: 32, color: Colors.white10),
            Expanded(
              child: _dashboardMetricItem(
                label: "PLEDGED",
                value: _formatSummaryValue(_totalPledgedAmount),
                icon: Icons.analytics_rounded,
                iconColor: Colors.amber,
              ),
            ),
            Container(width: 1, height: 32, color: Colors.white10),
            Expanded(
              child: _dashboardMetricItem(
                label: "COLLECTED",
                value: _formatSummaryValue(_totalPaidAmount),
                icon: Icons.check_circle_rounded,
                iconColor: Colors.greenAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardMetricItem({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 12, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white38, letterSpacing: 0.5),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kTertiaryWhite, letterSpacing: -0.5),
        ),
      ],
    );
  }

  String _formatSummaryValue(double value) {
    if (value >= 1000000) {
      return "${(value / 1000000).toStringAsFixed(1).replaceAll('.0', '')}M";
    } else if (value >= 1000) {
      return "${(value / 1000).toStringAsFixed(0)}k";
    }
    return value.toStringAsFixed(0);
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: "Search guest name or number...",
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          filled: true,
          fillColor: kTertiaryWhite,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildSideIndexer() {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        width: 35,
        margin: const EdgeInsets.only(top: 220, bottom: 40),
        child: ListView.builder(
          itemCount: _alphabet.length,
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () => _scrollToLetter(_alphabet[index]),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.5),
                child: Text(
                  _alphabet[index],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class GuestListItem extends StatelessWidget {
  final int index;
  final String name;
  final String phone;
  final double pledge;
  final double paid;
  final ValueChanged<String> onActionSelected;

  const GuestListItem({
    super.key,
    required this.index,
    required this.name,
    required this.phone,
    required this.pledge,
    required this.paid,
    required this.onActionSelected,
  });

  @override
  Widget build(BuildContext context) {
    double balance = pledge - paid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: kTertiaryWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.015), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          ListTile(
            leading: Text("#$index", style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: kSecondaryBlack)),
            subtitle: Text(phone, style: const TextStyle(fontSize: 12, color: kTextLight)),
            trailing: _buildActionMenu(context),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kBackground, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _col("Pledge", pledge, kSecondaryBlack),
                  _col("Paid", paid, Colors.green),
                  _col("Balance", balance, balance > 0 ? kPrimaryRed : Colors.grey),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _col(String label, double val, Color color) {
    String displayValue = val >= 1000000
        ? "${(val / 1000000).toStringAsFixed(1).replaceAll('.0', '')}M"
        : (val >= 1000 ? "${(val / 1000).toStringAsFixed(0)}k" : val.toStringAsFixed(0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: kTextLight, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(displayValue, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: color)),
      ],
    );
  }

  Widget _buildActionMenu(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: Colors.grey),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: onActionSelected,
      itemBuilder: (context) => [
        const PopupMenuItem(value: "edit", child: Text("Edit Info")),
        const PopupMenuItem(value: "pay", child: Text("Make Payment")),
        const PopupMenuItem(value: "pledge", child: Text("Add Pledge")),
        const PopupMenuItem(value: "delete", child: Text("Delete", style: TextStyle(color: kPrimaryRed))),
      ],
    );
  }
}

class WidgetLifecycleObserver extends StatelessWidget {
  final Widget child;
  const WidgetLifecycleObserver({super.key, required this.child});
  @override
  Widget build(BuildContext context) => child;
}