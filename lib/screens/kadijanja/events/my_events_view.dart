import '../../../core/components/app_notification.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/mobile_data.dart';
import 'event_edit_sheet.dart';
import '../../../providers/auth_provider.dart';
import '../models/event_model.dart';
import 'create_event_sheet.dart';

const Color kPrimaryRed = Color(0xFFC62828);
const Color kSecondaryBlack = Color(0xFF1A1C1E);
const Color kBackground = Color(0xFFF8F9FA);
const Color kWhite = Colors.white;

class MyEventsView extends StatefulWidget {
  final bool autoOpenCreateModal;
  final VoidCallback? onEventCreated;
  final ValueChanged<EventModel>? onEventSelected;

  const MyEventsView({
    super.key,
    this.autoOpenCreateModal = false,
    this.onEventCreated,
    this.onEventSelected,
  });

  @override
  State<MyEventsView> createState() => _MyEventsViewState();
}

class _MyEventsViewState extends State<MyEventsView> {
  List<EventModel> events = [];
  bool isLoading = true;
  bool _hasAutoOpened = false;
  final _search = TextEditingController();
  String? _loadError;
  bool _actionBusy = false;
  int _requestId=0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _term => _search.text.trim().toLowerCase();
  List<EventModel> get _filtered => events.where((e) =>
    e.matches(_term)).toList();


  List<dynamic> eventTypes = [];
  List<dynamic> regions = [];
  bool isLoadingMetadata = true;

  @override
  void initState() {
    super.initState();
    fetchEvents();
    fetchMetadata();
    _checkAndShowModal();
  }

  @override
  void didUpdateWidget(covariant MyEventsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _checkAndShowModal();
  }

  void _checkAndShowModal() {
    if (widget.autoOpenCreateModal && !_hasAutoOpened && !isLoadingMetadata) {
      _hasAutoOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCreateEventModal();
      });
    }
  }

  Future<void> fetchMetadata() async {
    try {
      final auth=context.read<AuthProvider>();
      final token=auth.token ?? '';
      final metadata=await MobileData.metadata(token);
      if(!mounted || auth.token!=token) return;
      setState(() {
        eventTypes=metadata[0].where((type)=>[1,2,3].contains(int.tryParse(type['id'].toString()))).toList();
        regions=metadata[1];
        isLoadingMetadata=false;
      });
      if(eventTypes.isNotEmpty && regions.isNotEmpty) _checkAndShowModal();
    } catch (_) {
      if(mounted) setState(()=>isLoadingMetadata=false);
    }
  }

  Future<void> fetchEvents({bool force=false}) async {
    final id=++_requestId;
    final auth=context.read<AuthProvider>();
    final token=auth.token ?? '';
    setState(() { isLoading=events.isEmpty; _loadError=null; });
    try {
      final loaded=await MobileData.events(token,force:force);
      if(!mounted || id!=_requestId || auth.token!=token) return;
      setState(() { events=loaded; isLoading=false; });
    } catch (_) {
      if(mounted && id==_requestId && auth.token==token) {
        setState(() {
        isLoading=false; _loadError='Unable to load events. Pull to refresh.';
      });
      }
    }
  }

  Future<void> _refreshEvents() async {
    await fetchEvents(force:true);
    if(mounted) widget.onEventCreated?.call();
  }

  Future<void> _eventAction(EventModel event,String action) async {
    if(_actionBusy) return;
    if(action=='delete') {
      final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Delete event?'),content:Text('Delete ${event.name}? Existing server safeguards apply.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
          TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete',style:TextStyle(color:kPrimaryRed)))],
      ));
      if(confirmed!=true || !mounted) return;
    }
    final auth=context.read<AuthProvider>();
    final token=auth.token ?? '';
    setState(()=>_actionBusy=true);
    try {
      if(action=='delete') {
        await MobileData.request(token,'events/${event.id}',method:'DELETE');
        if(!mounted || auth.token!=token) return;
        AppNotification.show(context,message:'Event deleted.',type:AppNotificationType.success);
        await _refreshEvents();
      } else {
        final result=await MobileData.request(token,'events/${event.id}');
        if(!mounted || auth.token!=token) return;
        final data=Map<String,dynamic>.from(result['data']);
        if(action=='view') {
          await showModalBottomSheet<void>(context:context,isScrollControlled:true,builder:(_)=>SafeArea(
            child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(
              mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(event.name,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:22)),
                const SizedBox(height:16),
                for(final entry in {'Event code':'event_code','Venue':'venue','Date':'event_date','Time':'event_time',
                  'Map':'event_map_link','RSVP phone':'phoneNo','RSVP name':'rsvp_name','Church':'church_name',
                  'Church date':'church_date','Church time':'church_time'}.entries)
                  if((data[entry.value]?.toString() ?? '').isNotEmpty)
                    ListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(entry.key),subtitle:Text(data[entry.value].toString())),
              ])),
          ));
        } else if(action=='update' && data['can_manage']==true) {
          final changed=await showModalBottomSheet<bool>(context:context,isScrollControlled:true,
            isDismissible:false,enableDrag:false,builder:(_)=>EventEditSheet(event:data,token:token));
          if(mounted && auth.token==token) {
            if(changed==true) AppNotification.show(context,message:'Event updated.',type:AppNotificationType.success);
            await _refreshEvents();
          }
        }
      }
    } catch(e) {
      if(mounted && auth.token==token) {
        AppNotification.show(context,message:e.toString().replaceFirst('Exception: ',''),type:AppNotificationType.error);
        if(action=='delete') await _refreshEvents();
      }
    } finally {
      if(mounted) setState(()=>_actionBusy=false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimaryRed))
          : Column(
        children: [
          _buildHeader(),
          Padding(padding:const EdgeInsets.fromLTRB(16,14,16,4),child:TextField(
            controller:_search,onChanged:(_)=>setState((){}),
            decoration:InputDecoration(hintText:'Search name, code or venue',prefixIcon:const Icon(Icons.search_rounded),
              suffixIcon:_term.isEmpty?null:IconButton(icon:const Icon(Icons.close_rounded),onPressed:()=>setState(_search.clear)),
              filled:true,fillColor:Colors.white,
              border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)),
          )),
          if(_loadError!=null) Padding(padding:const EdgeInsets.all(8),child:TextButton(onPressed:_refreshEvents,child:Text(_loadError!))),
          Expanded(child: _buildEventList()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kPrimaryRed,
        onPressed: isLoadingMetadata ? null : _showCreateEventModal,
        child: isLoadingMetadata
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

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
          Text(
            "My Events",
            style: GoogleFonts.poppins(color: Colors.white60, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            "${events.length} Events",
            style: GoogleFonts.poppins(
              color: kWhite,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventList() {
    final visible=_filtered;
    final activeCode=context.watch<AuthProvider>().activeEventCode;
    if (visible.isEmpty) {
      return RefreshIndicator(onRefresh:_refreshEvents,child:ListView(
        physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(32),children:[
          Text(_term.isEmpty ? 'No events found. Press + to create your first event.' : 'No matching events.',
            textAlign:TextAlign.center,style:GoogleFonts.poppins(color:Colors.grey.shade600,fontSize:13))
        ]));
    }

    return RefreshIndicator(
      onRefresh: _refreshEvents,
      color: kPrimaryRed,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16,12,16,100),
        physics:const AlwaysScrollableScrollPhysics(),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final event = visible[index];
          final isActive = activeCode == event.code;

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
                    backgroundColor: isActive ? Colors.white : kPrimaryRed,
                    child: Icon(Icons.event, color: isActive ? kPrimaryRed : Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.name,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            color: isActive ? Colors.white : kSecondaryBlack,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          event.date ?? "",
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: isActive ? Colors.white70 : Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          event.venue ?? "",
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: isActive ? Colors.white60 : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isActive) const Icon(Icons.check_circle, color: Colors.white,size:18),
                  PopupMenuButton<String>(
                    tooltip:'Event actions',enabled:!_actionBusy,
                    icon:Icon(Icons.more_horiz_rounded,color:isActive?Colors.white:kSecondaryBlack),
                    shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),
                    onSelected:(action)=>_eventAction(event,action),
                    itemBuilder:(_)=>[
                      const PopupMenuItem(value:'view',child:ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:Icon(Icons.visibility_outlined),title:Text('View'))),
                      PopupMenuItem(value:'update',enabled:event.canManage,child:const ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:Icon(Icons.edit_outlined),title:Text('Update'))),
                      PopupMenuItem(value:'delete',enabled:event.canManage,child:const ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:Icon(Icons.delete_outline,color:kPrimaryRed),title:Text('Delete'))),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _setActiveEvent(EventModel event) async {
    final auth = context.read<AuthProvider>();
    await auth.setActiveEvent(event.code);
    if(!mounted) return;
    setState(() {});
    widget.onEventSelected?.call(event);
    AppNotification.of(context).showSnackBar(
      SnackBar(content: Text("Active event: ${event.name}")),
    );
  }

  Future<void> _showCreateEventModal() async {
    if (!mounted || isLoadingMetadata) return;
    _hasAutoOpened = true;
    if (eventTypes.isEmpty || regions.isEmpty) {
      setState(() => isLoadingMetadata = true);
      await fetchMetadata();
      if (!mounted || eventTypes.isEmpty || regions.isEmpty) {
        if (mounted) {
          AppNotification.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to load event options. Please retry.')));
        }
        return;
      }
    }
    final beforeIds = events.map((event) => event.id).toSet();
    final created = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CreateEventSheet(
        eventTypes: eventTypes, regions: regions, firstEvent: events.isEmpty,
      ),
    );
    if (!mounted) return;
    if (created != null) {
      if (created.isNotEmpty) {
        await context.read<AuthProvider>().setActiveEvent(created);
        if (!mounted) return;
      }
      AppNotification.show(context, message: created.isEmpty
        ? 'Event created. Refreshing your events.'
        : 'Event created and set as active.', type: AppNotificationType.success);
      await _refreshEvents();
      return;
    }
    // Refresh even after a timeout: the server may already have committed.
    await fetchEvents(force:true);
    if (mounted && events.any((event) => !beforeIds.contains(event.id))) {
      widget.onEventCreated?.call();
    }
  }
}
