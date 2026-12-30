import 'dart:async';
import '../data/mobile_data.dart';
import '../../../core/components/app_notification.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart'; // Handles safe parsing and styling layouts
import 'package:provider/provider.dart';
import '../../../core/constants/api.dart';
import '../../../providers/auth_provider.dart';
import '../models/guest_model.dart';
import '../models/event_send_policy.dart';
import 'add_guest_sheet.dart';

// --- DESIGN SYSTEM THEMES ---
const Color kPrimaryRed = Color(0xFFE53935);
const Color kSecondaryBlack = Color(0xFF1A1C1E);
const Color kTertiaryWhite = Colors.white;
const Color kBackground = Color(0xFFF8F9FA);
const Color kTextLight = Color(0xFF757575);

class InvitationsView extends StatefulWidget {
  final int? eventId;

  const InvitationsView({super.key, this.eventId});

  @override
  State<InvitationsView> createState() => _InvitationsViewState();
}

class _InvitationsViewState extends State<InvitationsView> {
  final TextEditingController _searchController = TextEditingController();

  final _scroll=ScrollController();
  Timer? _debounce;
  int _page=1,_generation=0;
  bool _hasMore=true,_pageBusy=false;
  String? _pageError;
  List<GuestData> _filteredGuests = [];
  String _eventName = "Invitations";

  // Dynamic parameters captured from the response payload
  String _eventDate = "";
  String _eventTime = "";

  int? _cardId;
  bool _isCurrentAdmin = false;
  String _rawEventDate = '';
  int? _eventType;
  String? _roleToken;

  String? _sendRestriction() => EventSendPolicy.rejection(
    rawDate: _rawEventDate,
    isAdmin: _isCurrentAdmin && _roleToken == context.read<AuthProvider>().token,
    eventType: _eventType,
  );

  bool _allowCardAction() {
    if (_isLoading || _errorMessage != null) return false;
    final reason = _sendRestriction();
    if (reason == null) return true;
    AppNotification.of(context).showSnackBar(
      SnackBar(content: Text(reason), backgroundColor: kPrimaryRed),
    );
    return false;
  }

  bool _isLoading = true;
  String? _errorMessage;

  // Dashboard state metrics
  int _totalCards = 0;
  int _deliveredCards = 0;
  int _awaitingDeliveryCards = 0;

  @override
  void initState() {
    super.initState();
    _fetchInvitationsList();
    _searchController.addListener(_onSearchChanged);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll(){
    if(_scroll.hasClients && _scroll.position.extentAfter<400 &&
       !_pageBusy && _hasMore && _pageError==null && !(_debounce?.isActive ?? false)) {
      _loadPage();
    }
  }

  Future<void> _fetchInvitationsList() async {
    if (!mounted) return;
    _debounce?.cancel();
    _generation++;
    setState((){
      _page=1;_hasMore=true;_pageBusy=false;_filteredGuests=[];
      _isLoading=true;_errorMessage=null;_pageError=null;
      _isCurrentAdmin=false;_roleToken=null;_rawEventDate='';_eventType=null;
    });
    await _loadPage();
  }

  Future<void> _loadPage() async {
    if(!mounted || _pageBusy || !_hasMore)return;
    final generation=_generation;
    final currentPage=_page;
    final auth=context.read<AuthProvider>();
    final token=auth.token ?? '';
    setState((){_pageBusy=true;_pageError=null;_errorMessage=null;});
    try{
      if(widget.eventId==null)throw StateError('No active event selected.');
      final data=await MobileData.request(token,'events/${widget.eventId}/invitations',query:{
        'page':'$currentPage','per_page':'50','q':_searchController.text.trim(),
      });
      if(!mounted || auth.token!=token || generation!=_generation)return;
      final rows=(data['data'] as List).map((e)=>GuestData.fromJson(Map<String,dynamic>.from(e))).toList();
      final seen=_filteredGuests.map((e)=>e.id).toSet();
      final event=data['event'] as Map;
      final summary=data['summary'];
      setState((){
        _filteredGuests.addAll(rows.where((r)=>seen.add(r.id)));
        _eventName=event['event_name']?.toString() ?? 'Invitations';
        _cardId=int.tryParse(event['card_id'].toString());
        _rawEventDate=event['event_date']?.toString() ?? '';
        _eventType=int.tryParse((event['card_event_type_id'] ?? event['event_type']).toString());
        _isCurrentAdmin=EventSendPolicy.flag(data['is_admin']);
        _roleToken=token;
        final date=DateTime.tryParse(_rawEventDate);
        _eventDate=date==null?_rawEventDate:DateFormat.yMMMMd().format(date);
        final time=event['event_time']?.toString() ?? '';
        try{_eventTime=DateFormat('h:mm a').format(DateFormat('HH:mm').parse(time));}
        catch(_){_eventTime=time;}
        if(summary is Map){
          _totalCards=int.tryParse(summary['total'].toString())??0;
          _deliveredCards=int.tryParse(summary['sent'].toString())??0;
          _awaitingDeliveryCards=int.tryParse(summary['waiting'].toString())??0;
        }
        _page=currentPage+1;_hasMore=data['has_more']==true;
      });
    }catch(e){
      if(mounted && auth.token==token && generation==_generation) {
        setState((){
        _pageError='Unable to load cards. Tap to retry.';
        if(currentPage==1)_errorMessage=_pageError;
      });
      }
    }finally{
      if(mounted && auth.token==token && generation==_generation)setState((){_isLoading=false;_pageBusy=false;});
    }
  }

  void _onSearchChanged(){
    _debounce?.cancel();
    _generation++;
    setState((){_filteredGuests=[];_isLoading=true;_hasMore=false;_pageBusy=false;});
    _debounce=Timer(const Duration(milliseconds:350),(){if(mounted)_fetchInvitationsList();});
  }

  Widget _pageFooter(){
    if(_pageBusy || _isLoading)return const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator(strokeWidth:2)));
    if(_pageError!=null)return TextButton(onPressed:_loadPage,child:Text(_pageError!));
    if(_hasMore)return TextButton(onPressed:_loadPage,child:const Text('Load more'));
    if(_filteredGuests.isEmpty)return const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('No invitations found')));
    return const SizedBox(height:12);
  }

  Future<void> _openAddGuest() async {
    final eventId = widget.eventId;
    if (eventId == null || _isLoading) return;
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => AddInvitationGuestSheet(eventId: eventId),
    );
    if (!mounted) return;
    if (result != null) {
      AppNotification.of(context).showSnackBar(
        SnackBar(content: Text(result), backgroundColor: Colors.green),
      );
    }
    // Refresh on close even if a network timeout left the result uncertain.
    await _fetchInvitationsList();
  }

  void _openGenerateCardModal(GuestData guest) {
    if (!_allowCardAction() || widget.eventId == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return GenerateCardModal(
          eventId: widget.eventId!,
          cardId: _cardId,
          peopleId: guest.id,
          isAdmin: _isCurrentAdmin && _roleToken == this.context.read<AuthProvider>().token,
          onSuccess: () {
            _fetchInvitationsList();
          },
          onFailure: () {
            _fetchInvitationsList();
          },
        );
      },
    );
  }

  void _openEditCardModal(GuestData guest) {
    if (guest.card == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return EditCardModal(
          eventId: widget.eventId!,
          guestCard: guest.card!,
          onSuccess: () {
            _fetchInvitationsList();
          },
        );
      },
    );
  }

  Future<void> _handleDeleteCard(GuestCard card) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Card?", style: TextStyle(fontWeight: FontWeight.bold, color: kSecondaryBlack)),
        content: Text("Are you sure you want to permanently delete card ${card.cardNo}? This will notify the guest."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel", style: TextStyle(color: kTextLight)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: kPrimaryRed, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (!mounted) return;
    AppNotification.of(context).showSnackBar(
      const SnackBar(content: Text("Processing removal request..."), duration: Duration(days: 1)),
    );

    try {
      final auth = context.read<AuthProvider>();
      final response = await http.post(
        Uri.parse("${Api.baseUrl}/invitation_cards/deleteCard"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"card_no": card.cardNo}),
      );

      if (!mounted) return;
      AppNotification.of(context).clearSnackBars();
      final resData = jsonDecode(response.body);

      if (response.statusCode == 200 && resData['success'] == true) {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(resData['message'] ?? "Card deleted."), backgroundColor: Colors.green),
        );
        _fetchInvitationsList();
      } else {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(resData['message'] ?? "Failed to drop card configuration parameter setup."), backgroundColor: kPrimaryRed),
        );
      }
    } catch (e) {
      AppNotification.of(context).clearSnackBars();
      AppNotification.of(context).showSnackBar(
        const SnackBar(content: Text("An unexpected connection error occurred."), backgroundColor: kPrimaryRed),
      );
    }
  }

  Future<void> _handleSendOrResendCard(GuestCard card) async {
    if (!mounted || !_allowCardAction()) return;
    AppNotification.of(context).showSnackBar(
      const SnackBar(content: Text("Dispatching card transmission request..."), duration: Duration(days: 1)),
    );

    try {
      final auth = context.read<AuthProvider>();

      final response = await http.get(
        Uri.parse("${Api.baseUrl}/people/sendCard/${card.cardNo}"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
        },
      );

      if (!mounted) return;
      AppNotification.of(context).clearSnackBars();
      final resData = jsonDecode(response.body);

      if (response.statusCode == 200 && (resData['statusCode'] == 400 || resData['statusCode'] == 200)) {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(resData['message'] ?? "Card dispatched successfully!"), backgroundColor: Colors.green),
        );
        _fetchInvitationsList();
      } else {
        AppNotification.of(context).showSnackBar(
          SnackBar(content: Text(resData['message'] ?? "Failed to complete message dispatch."), backgroundColor: kPrimaryRed),
        );
      }
    } catch (e) {
      AppNotification.of(context).clearSnackBars();
      AppNotification.of(context).showSnackBar(
        const SnackBar(content: Text("An unexpected network transmission error occurred."), backgroundColor: kPrimaryRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: widget.eventId == null || _isLoading ? null :
        FloatingActionButton.extended(
          heroTag: 'kj_invitation_add_guest',
          onPressed: _openAddGuest,
          backgroundColor: kSecondaryBlack,
          foregroundColor: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
          label: const Text('Add guest', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      body: Column(
        children: [
          _buildHeader(),
          if (!_isLoading && _errorMessage == null && _sendRestriction() != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(_sendRestriction()!, style: const TextStyle(
                fontSize: 12, color: kPrimaryRed, fontWeight: FontWeight.w500)),
            ),
          _buildSummaryDashboard(),
          _buildSearchBar(),
          Expanded(
            child: RefreshIndicator(
              color: kSecondaryBlack,
              backgroundColor: kTertiaryWhite,
              onRefresh: _fetchInvitationsList,
              child: _buildBodyContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyContent() {
    return ListView.builder(
      controller:_scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      itemCount: _filteredGuests.length+1,
      itemBuilder: (context, index) {
        if(index==_filteredGuests.length)return _pageFooter();
        return InvitationListItem(
          index: index + 1,
          guest: _filteredGuests[index],
          onGenerateTap: () => _openGenerateCardModal(_filteredGuests[index]),
          onEditTap: () => _openEditCardModal(_filteredGuests[index]),
          onDeleteTap: () => _handleDeleteCard(_filteredGuests[index].card!),
          onResendTap: () => _handleSendOrResendCard(_filteredGuests[index].card!),
        );
      },
    );
  }

  Widget _buildHeader() {
    String subTitleText = "Date/Time Unknown";
    if (_eventDate.isNotEmpty && _eventTime.isNotEmpty) {
      subTitleText = "$_eventDate ($_eventTime)";
    } else if (_eventDate.isNotEmpty) {
      subTitleText = _eventDate;
    } else if (_eventTime.isNotEmpty) {
      subTitleText = _eventTime;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 12),
      color: kSecondaryBlack,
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
                    Text(
                      _eventName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: kTertiaryWhite,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subTitleText,
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),

            ],
          ),
        ],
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
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            Expanded(
              child: _dashboardMetricItem(
                label: "TOTAL CARDS",
                value: _totalCards.toString(),
                icon: Icons.card_membership_rounded,
                iconColor: Colors.blueAccent,
              ),
            ),
            Container(width: 1, height: 32, color: Colors.white10),
            Expanded(
              child: _dashboardMetricItem(
                label: "DELIVERED",
                value: _deliveredCards.toString(),
                icon: Icons.done_all_rounded,
                iconColor: Colors.greenAccent,
              ),
            ),
            Container(width: 1, height: 32, color: Colors.white10),
            Expanded(
              child: _dashboardMetricItem(
                label: "AWAITING DELIVERY",
                value: _awaitingDeliveryCards.toString(),
                icon: Icons.hourglass_empty_rounded,
                iconColor: Colors.amberAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryDashboardItem({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return _dashboardMetricItem(label: label, value: value, icon: icon, iconColor: iconColor);
  }

  Widget _dashboardMetricItem({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 11, color: iconColor),
            const SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white38, letterSpacing: 0.3),
                ),
              ),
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

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: kSecondaryBlack, fontSize: 14),
        decoration: InputDecoration(
          hintText: "Search invitation...",
          hintStyle: const TextStyle(color: Colors.grey),
          prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
          filled: true,
          fillColor: kTertiaryWhite,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class InvitationListItem extends StatelessWidget {
  final int index;
  final GuestData guest;
  final VoidCallback onGenerateTap;
  final VoidCallback onEditTap;
  final VoidCallback onDeleteTap;
  final VoidCallback onResendTap;

  const InvitationListItem({
    super.key,
    required this.index,
    required this.guest,
    required this.onGenerateTap,
    required this.onEditTap,
    required this.onDeleteTap,
    required this.onResendTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasCard = guest.card != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: kTertiaryWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.03)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.015),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              "$index.",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: kSecondaryBlack.withOpacity(0.4),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    guest.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: kSecondaryBlack,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    guest.phoneNo.isNotEmpty ? guest.phoneNo : "No Phone Linked",
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: kTextLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 6.0,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (hasCard) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "${guest.card!.cardTypeName ?? 'CARD'}(${guest.card!.cardNo})",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: guest.card!.cardTypeName?.toUpperCase() == "SINGLE"
                                  ? Colors.blueGrey[700]
                                  : Colors.deepPurple[600],
                            ),
                          ),
                        ),
                        _buildAttendanceInlineLabel(guest.card!),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: kPrimaryRed.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            "No Card Assigned",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: kPrimaryRed,
                            ),
                          ),
                        ),
                      ]
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (hasCard) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildWhatsAppStatusChip(guest.card!),
                  const SizedBox(width: 4),
                  _buildActionMenu(context, guest.card!),
                ],
              ),
            ] else ...[
              ElevatedButton.icon(
                onPressed: onGenerateTap,
                icon: const Icon(Icons.add_card_rounded, size: 14, color: kTertiaryWhite),
                label: const Text("Generate", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kTertiaryWhite)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kSecondaryBlack,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceInlineLabel(GuestCard card) {
    String label = "Pending";
    Color labelColor = Colors.orange[700]!;

    if (card.isAttendee == 1) {
      label = "Attending";
      labelColor = Colors.green[700]!;
    } else if (card.isAttendee == 2) {
      label = "Not Attending";
      labelColor = kPrimaryRed;
    } else if (card.isAttendee == 3) {
      label = "Not Sure";
      labelColor = Colors.grey[700]!;
    } else if (card.fallbackStatusName.isNotEmpty) {
      label = card.fallbackStatusName;
      labelColor = Colors.blue[700]!;
    }

    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 11, color: kTextLight),
        children: [
          const TextSpan(
            text: "RSVP: ",
            style: TextStyle(fontWeight: FontWeight.bold, color: kSecondaryBlack),
          ),
          TextSpan(
            text: label,
            style: TextStyle(fontWeight: FontWeight.bold, color: labelColor),
          ),
        ],
      ),
    );
  }

  Widget _buildWhatsAppStatusChip(GuestCard card) {
    String badgeText = "GENERATED";
    Color chipColor = Colors.grey;

    if (card.statusId == 1) {
      badgeText = "GENERATED";
      chipColor = Colors.blueGrey;
    } else if (card.statusId == 3) {
      badgeText = "FAILED";
      chipColor = kPrimaryRed;
    } else if (card.statusId == 2) {
      final String wStatus = card.whatsappStatus?.toLowerCase() ?? '';

      switch (wStatus) {
        case 'accepted':
          badgeText = "ACCEPTED";
          chipColor = Colors.blue;
          break;
        case 'sent':
          badgeText = "SENT";
          chipColor = Colors.orange;
          break;
        case 'read':
          badgeText = "READ";
          chipColor = Colors.green;
          break;
        case 'delivered':
          badgeText = "DELIVERED";
          chipColor = Colors.teal;
          break;
        case 'undelivered':
          badgeText = "DELIVERED(SMS)";
          chipColor = Colors.indigo;
          break;
        default:
          badgeText = wStatus.toUpperCase();
          chipColor = Colors.blue;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        badgeText,
        style: TextStyle(
          color: chipColor,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildActionMenu(BuildContext context, GuestCard card) {
    String triggerActionLabel = "Send Card";
    if (card.statusId == 2) triggerActionLabel = "Resend Card";
    if (card.statusId == 3) triggerActionLabel = "Retry Send";

    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert_rounded, color: Colors.grey, size: 20),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (value) {
        if (value == "Edit Card") {
          onEditTap();
        } else if (value == "Delete") {
          onDeleteTap();
        } else if (value == "Send Card" || value == "Resend Card" || value == "Retry Send") {
          onResendTap();
        }
      },
      itemBuilder: (context) => [
        _popupItem(triggerActionLabel, Icons.send_rounded, kSecondaryBlack),
        _popupItem("Edit Card", Icons.edit_note_rounded, kSecondaryBlack),
        const PopupMenuDivider(),
        _popupItem("Delete", Icons.delete_outline_rounded, kPrimaryRed),
      ],
    );
  }

  PopupMenuItem<String> _popupItem(String text, IconData icon, Color color) {
    return PopupMenuItem(
      value: text,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 12),
          Text(text, style: TextStyle(color: color, fontSize: 14)),
        ],
      ),
    );
  }
}

class GenerateCardModal extends StatefulWidget {
  final int eventId;
  final int? cardId;
  final int peopleId;
  final bool isAdmin;
  final VoidCallback onSuccess;
  final VoidCallback onFailure;

  const GenerateCardModal({
    super.key,
    required this.eventId,
    this.cardId,
    required this.peopleId,
    required this.isAdmin,
    required this.onSuccess,
    required this.onFailure,
  });

  @override
  State<GenerateCardModal> createState() => _GenerateCardModalState();
}

class _GenerateCardModalState extends State<GenerateCardModal> {
  List<dynamic> _categories = [];
  int? _selectedCategoryId;
  bool _imageOnly = false;

  bool _isLoadingCategories = true;
  bool _isSubmitting = false;
  String? _modalError;

  @override
  void initState() {
    super.initState();
    _fetchCardCategories();
  }

  Future<void> _fetchCardCategories() async {
    try {
      final auth = context.read<AuthProvider>();

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/event/categories"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "matrimony_id": widget.eventId,
        }),
      );

      if (response.statusCode == 200) {
        final resData = jsonDecode(response.body);
        if (resData['data'] != null && resData['data'] is List) {
          setState(() {
            _categories = resData['data'];
            if (_categories.isNotEmpty) {
              _selectedCategoryId = _categories.first['id'];
            }
            _isLoadingCategories = false;
          });
        }
      } else {
        setState(() {
          _modalError = "Failed to load categories.";
          _isLoadingCategories = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _modalError = "Error loading card options.";
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _submitGenerateCardRequest() async {
    if (widget.cardId == null) {
      setState(() => _modalError = "Please Select Card First on E-Card Section");
      return;
    }
    if (_selectedCategoryId == null) {
      setState(() => _modalError = "Please choose a card type.");
      return;
    }

    setState(() {
      _isSubmitting = true;
      _modalError = null;
    });

    final Map<String, dynamic> requestPayload = {
      "matrimony_id": widget.eventId,
      "card_id": widget.cardId,
      "people_id": widget.peopleId,
      "card_type": _selectedCategoryId,
      "image_only": _imageOnly ? 1 : 0,
    };

    try {
      final auth = context.read<AuthProvider>();

      final response = await http.post(
        Uri.parse("${Api.baseUrl}/people/generateCard"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(requestPayload),
      );

      final resData = jsonDecode(response.body);

      if (response.statusCode == 200 && resData['statusCode'].toString() == '200') {
        if (!mounted) return;
        widget.onSuccess();
        AppNotification.of(context).showSnackBar(
          const SnackBar(
            content: Text("Invitation card generated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        if (!mounted) return;
        final String remoteErrorMessage = resData['message'] ?? "Something went wrong during generation execution.";
        setState(() {
          _modalError = remoteErrorMessage;
          _isSubmitting = false;
        });
        widget.onFailure();
      }
    } catch (e) {
      setState(() {
        _modalError = "An unexpected error occurred.";
        _isSubmitting = false;
      });
      widget.onFailure();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      decoration: const BoxDecoration(
        color: kTertiaryWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Text(
            "Choose Card Type",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kSecondaryBlack),
          ),
          const SizedBox(height: 16),

          if (_modalError != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: kPrimaryRed.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _modalError!,
                style: const TextStyle(color: kPrimaryRed, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
          ],

          if (_isLoadingCategories)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: CircularProgressIndicator(color: kSecondaryBlack, strokeWidth: 2),
              ),
            )
          else ...[
            ..._categories.map((row) {
              final int id = row['id'];
              final String name = row['name'] ?? '';

              return RadioListTile<int>(
                value: id,
                groupValue: _selectedCategoryId,
                title: Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                activeColor: kSecondaryBlack,
                contentPadding: EdgeInsets.zero,
                onChanged: (val) {
                  setState(() => _selectedCategoryId = val);
                },
              );
            }),

            const SizedBox(height: 12),

            if (widget.isAdmin) ...[
              Divider(color: Colors.grey[200]),
              CheckboxListTile(
                value: _imageOnly,
                title: const Text(
                  "Generate Image Only (No Sending card)",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: kSecondaryBlack),
                ),
                activeColor: kSecondaryBlack,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (val) {
                  setState(() => _imageOnly = val ?? false);
                },
              ),
            ],

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitGenerateCardRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kSecondaryBlack,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: kTertiaryWhite, strokeWidth: 2))
                    : const Text(
                  "Submit",
                  style: TextStyle(color: kTertiaryWhite, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class EditCardModal extends StatefulWidget {
  final int eventId;
  final GuestCard guestCard;
  final VoidCallback onSuccess;

  const EditCardModal({
    super.key,
    required this.eventId,
    required this.guestCard,
    required this.onSuccess,
  });

  @override
  State<EditCardModal> createState() => _EditCardModalState();
}

class _EditCardModalState extends State<EditCardModal> {
  List<dynamic> _categories = [];
  int? _selectedCategoryId;
  bool _isLoadingCategories = true;
  bool _isSubmitting = false;
  String? _modalError;

  @override
  void initState() {
    super.initState();
    _fetchCardCategories();
  }

  Future<void> _fetchCardCategories() async {
    try {
      final auth = context.read<AuthProvider>();
      final response = await http.post(
        Uri.parse("${Api.baseUrl}/event/categories"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "matrimony_id": widget.eventId,
        }),
      );

      if (response.statusCode == 200) {
        final resData = jsonDecode(response.body);
        if (resData['data'] != null && resData['data'] is List) {
          setState(() {
            _categories = resData['data'];

            final String currentTypeName = widget.guestCard.cardTypeName?.toLowerCase() ?? '';
            for (var category in _categories) {
              final String categoryName = (category['name'] ?? '').toString().toLowerCase();
              if (categoryName == currentTypeName) {
                _selectedCategoryId = category['id'];
                break;
              }
            }

            if (_selectedCategoryId == null && _categories.isNotEmpty) {
              _selectedCategoryId = _categories.first['id'];
            }

            _isLoadingCategories = false;
          });
        }
      } else {
        setState(() {
          _modalError = "Failed to load categories.";
          _isLoadingCategories = false;
        });
      }
    } catch (e) {
      setState(() {
        _modalError = "Error loading card options.";
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _submitEditCardRequest() async {
    if (_selectedCategoryId == null) {
      setState(() => _modalError = "Please choose a card type.");
      return;
    }

    setState(() {
      _isSubmitting = true;
      _modalError = null;
    });

    final Map<String, dynamic> requestPayload = {
      "card_no": widget.guestCard.cardNo,
      "card_type": _selectedCategoryId,
    };

    try {
      final auth = context.read<AuthProvider>();
      final response = await http.post(
        Uri.parse("${Api.baseUrl}/cards/updateCardType"),
        headers: {
          "Authorization": "Bearer ${auth.token}",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(requestPayload),
      );

      final resData = jsonDecode(response.body);

      if (response.statusCode == 200 || (resData != null && resData['statusCode'] == 400)) {
        widget.onSuccess();
        if (mounted) Navigator.pop(context);

        AppNotification.of(context).showSnackBar(
          SnackBar(
            content: Text(resData['message'] ?? "Card updated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        setState(() {
          _modalError = resData['message'] ?? "Failed to update card details.";
          _isSubmitting = false;
        });
      }
    } catch (e) {
      setState(() {
        _modalError = "An unexpected connection error occurred.";
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      decoration: const BoxDecoration(
        color: kTertiaryWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(
            "Edit Card (${widget.guestCard.cardNo})",
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kSecondaryBlack),
          ),
          const SizedBox(height: 16),

          if (_modalError != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: kPrimaryRed.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _modalError!,
                style: const TextStyle(color: kPrimaryRed, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
          ],

          if (_isLoadingCategories)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: CircularProgressIndicator(color: kSecondaryBlack, strokeWidth: 2),
              ),
            )
          else ...[
            ..._categories.map((row) {
              final int id = row['id'];
              final String name = row['name'] ?? '';

              return RadioListTile<int>(
                value: id,
                groupValue: _selectedCategoryId,
                title: Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                activeColor: kSecondaryBlack,
                contentPadding: EdgeInsets.zero,
                onChanged: (val) {
                  setState(() => _selectedCategoryId = val);
                },
              );
            }),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitEditCardRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kSecondaryBlack,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: kTertiaryWhite, strokeWidth: 2))
                    : const Text(
                  "Update Card Type",
                  style: TextStyle(color: kTertiaryWhite, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}