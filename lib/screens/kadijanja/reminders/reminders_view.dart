import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/components/app_notification.dart';
import '../../../providers/auth_provider.dart';
import '../data/mobile_data.dart';
import 'pledge_compose_sheet.dart';

const _red = Color(0xFFC62828);
const _ink = Color(0xFF1D1D1F);
const _bg = Color(0xFFF6F7F9);
final _money = NumberFormat('#,##0.##');
String pledgeMoney(dynamic value) => _money.format(num.tryParse(value.toString()) ?? 0);

class RemindersView extends StatefulWidget {
  const RemindersView({super.key,required this.eventId,required this.eventName});
  final int eventId;
  final String eventName;

  @override
  State<RemindersView> createState() => _RemindersViewState();
}

class _RemindersViewState extends State<RemindersView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _selected = <int,String>{};
  final _rows = <Map<String,dynamic>>[];
  Map<String,dynamic> _summary = {};
  bool _cards = true, _loading = false, _hasMore = true, _canSend = false;
  bool _cardBusy = false, _composeOpen = false;
  int _page = 1, _generation = 0;
  String _filter = 'outstanding';
  String? _error, _link, _template;
  Timer? _debounce;

  String get _path => 'events/${widget.eventId}/pledge';
  String get _token => context.read<AuthProvider>().token ?? '';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 350 &&
        !_loading && _hasMore && _error == null && !(_debounce?.isActive ?? false)) {
      unawaited(_load());
    }
  }

  Future<void> _reset({bool clearSelection=false}) async {
    if (!mounted) return;
    _debounce?.cancel();
    _generation++;
    setState(() {
      _rows.clear(); _page=1; _hasMore=true; _loading=false; _error=null;
      _canSend=false;
      if (clearSelection) _selected.clear();
    });
    await _load();
  }

  Future<void> _load() async {
    if (!mounted || _loading || !_hasMore) return;
    final generation=_generation, page=_page;
    final auth=context.read<AuthProvider>(), token=_token;
    setState(() { _loading=true; _error=null; });
    try {
      final result=await MobileData.request(token, '$_path/${_cards?'cards':'recipients'}',
        query: {'page':'$page','q':_search.text.trim(),if(!_cards)'filter':_filter});
      if (!mounted || generation!=_generation || auth.token!=token) return;
      final rows=(result['data'] as List).map((r)=>Map<String,dynamic>.from(r));
      final seen=_rows.map((r)=>r['id']).toSet();
      setState(() {
        _rows.addAll(rows.where((r)=>seen.add(r['id'])));
        if (result['summary'] is Map) _summary=Map<String,dynamic>.from(result['summary']);
        if (page==1) _link=result['link']?.toString();
        if (!_cards) _template=result['template']?.toString();
        _canSend=result['can_send']==true;
        _page=page+1; _hasMore=result['has_more']==true;
      });
    } catch (_) {
      if (mounted && generation==_generation && auth.token==token) {
        setState(()=>_error='Unable to load pledge records. Tap to retry.');
      }
    } finally {
      if (mounted && generation==_generation && auth.token==token) setState(()=>_loading=false);
    }
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _generation++;
    setState(() { _rows.clear(); _hasMore=false; _loading=false; _error=null; });
    _debounce=Timer(const Duration(milliseconds:350),()=>unawaited(_reset()));
  }

  void _switchMode(bool cards) {
    if (_cards==cards || _cardBusy || _composeOpen) return;
    setState(() { _cards=cards; _search.clear(); });
    unawaited(_reset(clearSelection:true));
  }

  void _notify(String text,AppNotificationType type) =>
      AppNotification.show(context,message:text,type:type);

  void _toggle(Map<String,dynamic> row) {
    if (!_canSend || row['valid_phone']!=true) return;
    final id=row['id'] as int;
    if (_selected.containsKey(id)) {setState(()=>_selected.remove(id));return;}
    if (_selected.length>=20) {
      _notify('Select up to 20 recipients per batch.',AppNotificationType.warning);return;
    }
    setState(()=>_selected[id]=row['name'].toString());
  }

  Future<void> _compose() async {
    if (!_canSend || _selected.isEmpty || _composeOpen || _template==null) return;
    final auth=context.read<AuthProvider>(), token=_token;
    setState(()=>_composeOpen=true);
    try {
      final attempted=await showModalBottomSheet<bool>(
        context:context,isScrollControlled:true,isDismissible:false,enableDrag:false,
        backgroundColor:Colors.white,
        shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(24))),
        builder:(_)=>PledgeComposeSheet(eventId:widget.eventId,token:token,
          recipients:Map.of(_selected),initialMessage:_template!));
      if(mounted && auth.token==token && attempted==true) await _reset(clearSelection:true);
    } finally { if(mounted)setState(()=>_composeOpen=false); }
  }

  Future<void> _sendCard(Map<String,dynamic> row) async {
    if (!_canSend || _cardBusy || row['payment_status']!=2 || row['image_only']==true) return;
    final auth=context.read<AuthProvider>(), token=_token;
    setState(()=>_cardBusy=true);
    try {
      final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Send contribution card?'),
        content:Text('Send ${row['card_no']} to ${row['name']}? Existing delivery channels and bundle charges apply.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Confirm'))],
      ));
      if(yes!=true || !mounted || auth.token!=token)return;
      final result=await MobileData.request(token,'$_path/cards/${row['id']}/send',
        method:'POST',body:{},timeout:const Duration(seconds:75));
      if (!mounted || auth.token!=token)return;
      _notify(result['message'].toString(),AppNotificationType.info);
      await _reset();
    } catch (e) {
      if (mounted && auth.token==token) {
        _notify(e is TimeoutException?'Card request unconfirmed. Refresh before retrying.':
          e.toString().replaceFirst('Exception: ',''),AppNotificationType.warning);
        await _reset();
      }
    } finally {if(mounted)setState(()=>_cardBusy=false);}
  }

  Future<void> _copyCard(String value) async {
    try {
      await Clipboard.setData(ClipboardData(text:value));
      if(mounted)_notify('Card number copied.',AppNotificationType.success);
    } catch (_) {
      if(mounted)_notify('Unable to copy card number.',AppNotificationType.error);
    }
  }

  Widget _metric(String title,dynamic value,Color color) => Expanded(
    child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontSize:11,color:Colors.white70)),
      const SizedBox(height:6),
      FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,
        child:Text(pledgeMoney(value),style:TextStyle(fontSize:19,fontWeight:FontWeight.w700,color:color))),
    ]));

  Widget _header() => Container(
    width:double.infinity,padding:const EdgeInsets.fromLTRB(20,16,20,19),
    decoration:const BoxDecoration(color:_ink,borderRadius:BorderRadius.vertical(bottom:Radius.circular(24))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        const Expanded(child:Text('Pledge & reminders',style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w700))),
        if(_link!=null) IconButton(tooltip:'Copy contribution link',color:Colors.white,
          onPressed:()async{await Clipboard.setData(ClipboardData(text:_link!));
            if(mounted)_notify('Contribution link copied.',AppNotificationType.success);},
          icon:const Icon(Icons.link_rounded)),
      ]),
      Text(widget.eventName,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white70,fontSize:13)),
      const SizedBox(height:16),
      if (_summary.isNotEmpty) ...[
        const Text('CONTRIBUTIONS · TSh',style:TextStyle(fontSize:10,color:Colors.white54,letterSpacing:1)),
        const SizedBox(height:9),
        Row(children:[
          _metric('Pledged',_summary['pledged'],Colors.white),const SizedBox(width:8),
          _metric('Received',_summary['paid'],const Color(0xFF8DE0AC)),const SizedBox(width:8),
          _metric('Balance',_summary['balance'],const Color(0xFFFFCD99)),
        ]),
      ] else const Text('Loading contribution summary…',style:TextStyle(color:Colors.white54,fontSize:12)),
    ]));

  Widget _pill(String label,Color color) => Container(
    padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),
    decoration:BoxDecoration(color:color.withOpacity(.09),borderRadius:BorderRadius.circular(20)),
    child:Text(label,style:TextStyle(color:color,fontSize:11,fontWeight:FontWeight.w600)));

  Widget _row(Map<String,dynamic> row) {
    final paid=num.tryParse(row['paid'].toString())??0;
    final pledge=num.tryParse(row['pledged'].toString())??0;
    final balance=num.tryParse(row['balance'].toString())??0;
    final valid=row['valid_phone']==true;
    final paymentStatus=row['payment_status'];
    final wa=row['whatsapp_status']?.toString()??'';
    final status=paymentStatus!=2?'Payment required':wa.isNotEmpty?wa:
      row['status_id']==2?'Sent':row['status_id']==3?'Failed':'Generated';
    final cardColor=paymentStatus!=2 || status=='Failed' || ['failed','undelivered'].contains(wa)
      ?_red: ['read','delivered'].contains(wa)?Colors.green.shade700:Colors.blueGrey;
    return Card(
      elevation:0,margin:const EdgeInsets.only(bottom:9),color:Colors.white,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15)),
      child:Padding(padding:const EdgeInsets.fromLTRB(12,12,10,12),child:Column(children:[
        Row(children:[
          if(!_cards && _canSend) Checkbox(
            value:_selected.containsKey(row['id']),onChanged:valid?(_)=>_toggle(row):null,
            visualDensity:VisualDensity.compact,activeColor:_red)
          else CircleAvatar(radius:17,backgroundColor:const Color(0xFFF4E9E9),
            child:Icon(_cards?Icons.credit_card:Icons.person_outline,color:_red,size:18)),
          const SizedBox(width:8),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(row['name'].toString(),maxLines:2,overflow:TextOverflow.ellipsis,
              style:const TextStyle(fontWeight:FontWeight.w700,fontSize:14,color:_ink)),
            const SizedBox(height:3),
            Text(row['phone']?.toString()??'',style:const TextStyle(fontSize:12,color:Colors.black54)),
            if(_cards)Text(row['card_no'].toString(),style:const TextStyle(fontSize:11,color:Colors.black54)),
          ])),
          if(_cards) PopupMenuButton<String>(tooltip:'Card actions',enabled:!_cardBusy,
            icon:const Icon(Icons.more_horiz_rounded),onSelected:(action) {
              if(action=='send') unawaited(_sendCard(row));
              if(action=='copy') unawaited(_copyCard(row['card_no'].toString()));
            },itemBuilder:(_)=>[
              const PopupMenuItem(value:'copy',child:Text('Copy card number')),
              PopupMenuItem(value:'send',enabled:_canSend && paymentStatus==2 && row['image_only']!=true,
                child:Text(row['status_id']==1?'Check sending queue':'Send / Resend card')),
            ])
          else if(!valid) _pill('Invalid phone',_red),
        ]),
        const SizedBox(height:10),
        Row(children:[
          Expanded(child:Text('Ahadi  ${pledgeMoney(pledge)}',style:const TextStyle(fontSize:11,color:Colors.black54))),
          if (_cards) _pill(status,cardColor)
          else _pill(pledge<=0?'No pledge':balance>0?'Outstanding':'Paid',
            balance>0?_red:pledge>0?Colors.green.shade700:Colors.blueGrey),
        ]),
        const SizedBox(height:5),
        Row(children:[
          Expanded(child:Text('Paid  ${pledgeMoney(paid)}',style:TextStyle(color:Colors.green.shade700,fontSize:12))),
          Text('Balance  ${pledgeMoney(balance)}',style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
        ]),
        if(_cards && row['participation']!=null) Align(alignment:Alignment.centerLeft,
          child:Padding(padding:const EdgeInsets.only(top:7),
            child:Text('Response: ${row['participation']}${row['custom_pledge']!=null?' · ${row['custom_pledge']}':''}',
              style:const TextStyle(fontSize:11,color:Colors.blueGrey)))),
      ])));
  }

  Widget _footer() {
    if (_loading || (_debounce?.isActive??false)) {
      return const Padding(padding:EdgeInsets.all(22),
      child:Center(child:CircularProgressIndicator(strokeWidth:2,color:_red)));
    }
    if (_error!=null) return TextButton(onPressed:_load,child:Text(_error!));
    if (_hasMore) return TextButton(onPressed:_load,child:const Text('Load more'));
    if (_rows.isEmpty) {
      return Padding(padding:const EdgeInsets.all(25),child:Center(
      child:Text(_cards?'No contribution cards found. Set up or generate cards in KadiJanja web.':'No matching guests.',
        textAlign:TextAlign.center,style:const TextStyle(color:Colors.black54))));
    }
    return const SizedBox(height:12);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor:_bg,
    body:Column(children:[
      _header(),
      Padding(padding:const EdgeInsets.fromLTRB(16,12,16,8),child:SizedBox(width:double.infinity,
        child:SegmentedButton<bool>(segments:const [
          ButtonSegment(value:true,label:Text('Cards'),icon:Icon(Icons.credit_card,size:17)),
          ButtonSegment(value:false,label:Text('SMS reminders'),icon:Icon(Icons.sms_outlined,size:17)),
        ],selected:{_cards},onSelectionChanged:(_cardBusy||_composeOpen)?null:(value)=>_switchMode(value.first),
          showSelectedIcon:false))),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:5),child:TextField(
        controller:_search,onChanged:_onSearch,
        decoration:InputDecoration(hintText:_cards?'Search name, phone or card':'Search guests',
          prefixIcon:const Icon(Icons.search),suffixIcon:_search.text.isEmpty?null:IconButton(
            onPressed:(){_search.clear();_onSearch('');},icon:const Icon(Icons.close)),
          filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:BorderSide.none)))),
      if(!_cards) Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
        Expanded(child:DropdownButton<String>(isExpanded:true,value:_filter,
          items:const [
            DropdownMenuItem(value:'outstanding',child:Text('Outstanding')),
            DropdownMenuItem(value:'all',child:Text('All guests')),
            DropdownMenuItem(value:'paid',child:Text('Paid in full')),
            DropdownMenuItem(value:'no_pledge',child:Text('No pledge')),
            DropdownMenuItem(value:'not_reminded',child:Text('Not reminded')),
          ],onChanged:(value){if(value==null)return;setState(()=>_filter=value);
            unawaited(_reset(clearSelection:true));})),
        if(_selected.isNotEmpty) TextButton(onPressed:()=>setState(_selected.clear),
          child:Text('Clear ${_selected.length}')),
      ])),
      if(!_cards && !_canSend && !_loading && _error==null)
        const Padding(padding:EdgeInsets.all(8),child:Text('Sending is restricted to the event owner or admin.',style:TextStyle(fontSize:12,color:Colors.black54))),
      if(!_cards && _selected.isNotEmpty && _canSend)
        Padding(padding:const EdgeInsets.fromLTRB(16,2,16,8),child:SizedBox(width:double.infinity,
          child:FilledButton.icon(onPressed:_composeOpen?null:_compose,style:FilledButton.styleFrom(backgroundColor:_red),
            icon:const Icon(Icons.sms_outlined),label:Text('Compose SMS · ${_selected.length} selected')))),
      Expanded(child:RefreshIndicator(onRefresh:()=>_reset(),child:ListView.builder(
        controller:_scroll,physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(16,8,16,105),
        itemCount:_rows.length+1,itemBuilder:(_,index)=>index==_rows.length?_footer():_row(_rows[index]),
      ))),
    ]),
  );
}
