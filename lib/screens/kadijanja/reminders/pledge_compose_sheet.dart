import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/components/app_notification.dart';
import '../../../providers/auth_provider.dart';
import '../data/mobile_data.dart';

class PledgeComposeSheet extends StatefulWidget {
  const PledgeComposeSheet({super.key,required this.eventId,required this.token,
    required this.recipients,required this.initialMessage});
  final int eventId;
  final String token;
  final Map<int,String> recipients;
  final String initialMessage;

  @override
  State<PledgeComposeSheet> createState()=>_PledgeComposeSheetState();
}

class _PledgeComposeSheetState extends State<PledgeComposeSheet> {
  static const _red=Color(0xFFC62828);
  static const _variables={
    'Name':'#jina','Event':'#title','Event type':'#shughuli','Date':'#tarehe',
    'Days left':'#siku','RSVP':'#simu','Link':'#tovuti','Pledge':'#ahadi',
    'Paid':'#malipo','Balance':'#saliolaahadi','Venue':'#venue',
  };
  late final TextEditingController _message;
  List<Map<String,dynamic>> _previewRows=[];
  final Map<int,String> _outcomes={};
  bool _previewing=false,_sending=false,_attempted=false;
  String? _previewTemplate,_error;

  bool get _busy=>_previewing||_sending;
  bool get _ready=>_previewRows.length==widget.recipients.length &&
    _previewRows.isNotEmpty && _previewRows.every((r)=>r['error']==null && r['fingerprint']!=null);
  int get _segments=>_previewRows.fold(0,(total,row)=>total+(int.tryParse(row['segments'].toString())??0));
  String get _path=>'events/${widget.eventId}/pledge';
  bool get _sameSession=>mounted && context.read<AuthProvider>().token==widget.token;

  @override
  void initState(){
    super.initState();
    _message=TextEditingController(text:widget.initialMessage);
    _message.addListener(_changed);
  }

  void _changed(){
    if(!mounted || _busy || _attempted)return;
    setState((){_previewRows=[];_previewTemplate=null;_error=null;});
  }

  @override
  void dispose(){_message.dispose();super.dispose();}

  void _insert(String value){
    if(_busy||_attempted)return;
    final text=_message.text, selection=_message.selection;
    final start=selection.isValid?selection.start:text.length;
    final end=selection.isValid?selection.end:text.length;
    final inserted=' $value ';
    _message.value=TextEditingValue(text:text.replaceRange(start,end,inserted),
      selection:TextSelection.collapsed(offset:start+inserted.length));
  }

  Future<void> _preview() async {
    if(_busy||_attempted||!_sameSession)return;
    final template=_message.text.trim();
    if(template.isEmpty){setState(()=>_error='Enter a message.');return;}
    FocusScope.of(context).unfocus();
    setState((){_previewing=true;_error=null;_previewRows=[];});
    try {
      final data=await MobileData.request(widget.token,'$_path/preview',method:'POST',
        body:{'guest_ids':widget.recipients.keys.toList(),'message':template});
      if(!_sameSession)return;
      setState((){
        _previewRows=(data['data'] as List).map((r)=>Map<String,dynamic>.from(r)).toList();
        _previewTemplate=template;
      });
    }catch(e){
      if(_sameSession)setState(()=>_error=e.toString().replaceFirst('Exception: ',''));
    }finally{if(mounted)setState(()=>_previewing=false);}
  }

  Future<void> _send() async {
    if(!_ready||_busy||_attempted||!_sameSession||_previewTemplate!=_message.text.trim())return;
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Confirm SMS reminders'),
      content:Text('Submit ${_previewRows.length} personalized messages (estimated $_segments SMS segments)? Existing SMS delivery and charges apply.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Send'))],
    ));
    if(confirmed!=true||!_sameSession||_busy||_attempted)return;
    setState((){_sending=true;_attempted=true;_error=null;});
    try {
      // Serial submission with no automatic retry: avoid bursts and duplicate charges.
      for(final row in _previewRows){
        if(!_sameSession)break;
        final id=row['id'] as int;
        setState(()=>_outcomes[id]='Submitting…');
        try {
          final result=await MobileData.request(widget.token,'$_path/send-sms',method:'POST',
            body:{'guest_id':id,'message':_previewTemplate,'fingerprint':row['fingerprint']},
            timeout:const Duration(seconds:55));
          if(!_sameSession)break;
          final outcome=result['outcome']?.toString()??'unknown';
          setState(()=>_outcomes[id]=switch(outcome){
            'submitted'=>'Accepted · delivery pending',
            'delivered'=>'Delivered',
            'failed'=>'Rejected / blocked',
            _=>'Unconfirmed · check logs',
          });
          if(outcome=='unknown'){
            setState(()=>_error='Sending stopped after an unconfirmed response. Check SMS logs before retrying.');
            break;
          }
        }catch(e){
          if(_sameSession) {
            setState((){
            _outcomes[id]='Request not confirmed';
            _error='Sending stopped. ${e.toString().replaceFirst('Exception: ','')} Check SMS logs before retrying.';
          });
          }
          break;
        }
      }
      if(_sameSession){
        final pending=_outcomes.values.where((s)=>s.startsWith('Accepted')||s=='Delivered').length;
        AppNotification.show(context,message:'$pending of ${widget.recipients.length} accepted or delivered.',
          type:pending==widget.recipients.length?AppNotificationType.success:AppNotificationType.warning);
      }
    }finally {if(mounted)setState(()=>_sending=false);}
  }

  Widget _row(Map<String,dynamic> row) {
    final outcome=_outcomes[row['id']];
    final error=row['error']?.toString();
    return Container(padding:const EdgeInsets.all(12),margin:const EdgeInsets.only(bottom:8),
      decoration:BoxDecoration(color:const Color(0xFFF7F7F8),borderRadius:BorderRadius.circular(12)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Expanded(child:Text(row['name'].toString(),style:const TextStyle(fontWeight:FontWeight.w700))),
          if(error==null)Text('${row['segments']} SMS',style:const TextStyle(fontSize:11,color:Colors.black54))]),
        if(error!=null)Text(error,style:const TextStyle(color:_red,fontSize:12))
        else ...[
          Text(row['phone'].toString(),style:const TextStyle(fontSize:11,color:Colors.black54)),
          const SizedBox(height:6),Text(row['text'].toString(),style:const TextStyle(fontSize:13)),
        ],
        if(_attempted) Padding(padding:const EdgeInsets.only(top:7),
          child:Text(outcome??'Not attempted',style:TextStyle(fontWeight:FontWeight.w600,fontSize:12,
            color:(outcome??'').startsWith('Accepted')||outcome=='Delivered'?Colors.green.shade700:Colors.blueGrey))),
      ]));
  }

  @override
  Widget build(BuildContext context)=>PopScope(
    canPop:!_busy&&!_attempted,
    child:SafeArea(child:FractionallySizedBox(heightFactor:.91,child:Padding(
      padding:EdgeInsets.only(bottom:MediaQuery.of(context).viewInsets.bottom),
      child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(20,12,12,6),child:Row(children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const Text('Contribution reminder',style:TextStyle(fontSize:21,fontWeight:FontWeight.w700)),
            Text('${widget.recipients.length} selected recipients',style:const TextStyle(fontSize:12,color:Colors.black54)),
          ])),
          IconButton(tooltip:'Close',onPressed:_busy?null:()=>Navigator.pop(context,_attempted),icon:const Icon(Icons.close)),
        ])),
        const Divider(height:1),
        Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(20,16,20,12),children:[
          if(!_attempted)...[
            Wrap(spacing:6,children:[
              ActionChip(label:const Text('Michango'),onPressed:_busy?null:()=>_message.text=widget.initialMessage),
              ActionChip(label:const Text('Taarifa'),onPressed:_busy?null:()=>_message.text=
                'Habari #jina, tunakutaarifu kuhusu #title itakayofanyika #tarehe, #venue. Mawasiliano: #simu. #tovuti'),
              ActionChip(label:const Text('Mialiko'),onPressed:_busy?null:()=>_message.text=
                'Habari #jina, unakaribishwa kwenye #title, #tarehe, #venue. Mawasiliano: #simu. #tovuti'),
            ]),
            const SizedBox(height:8),
            TextField(controller:_message,enabled:!_busy,maxLines:5,maxLength:800,
              decoration:InputDecoration(labelText:'SMS message',alignLabelWithHint:true,
                border:OutlineInputBorder(borderRadius:BorderRadius.circular(13)))),
            const Text('Insert a variable',style:TextStyle(fontSize:12,fontWeight:FontWeight.w600)),
            const SizedBox(height:6),
            Wrap(spacing:5,runSpacing:3,children:[
              for(final e in _variables.entries) ActionChip(label:Text(e.key,style:const TextStyle(fontSize:11)),
                onPressed:_busy?null:()=>_insert(e.value),visualDensity:VisualDensity.compact),
            ]),
            const SizedBox(height:12),
            const Text('Max 5 SMS segments per recipient. Check the personalized preview before sending.',
              style:TextStyle(fontSize:12,color:Colors.black54)),
            const SizedBox(height:9),
            OutlinedButton.icon(onPressed:_busy?null:_preview,icon:_previewing?
              const SizedBox(height:16,width:16,child:CircularProgressIndicator(strokeWidth:2)):
              const Icon(Icons.visibility_outlined),
              label:const Text('Preview messages')),
          ],
          if(_error!=null)Padding(padding:const EdgeInsets.symmetric(vertical:8),
            child:Text(_error!,style:const TextStyle(color:_red,fontSize:12))),
          if(_previewRows.isNotEmpty)...[
            const SizedBox(height:8),
            Text(_attempted?'Submission results':'Preview · $_segments estimated segments',
              style:const TextStyle(fontWeight:FontWeight.w700,fontSize:14)),
            const SizedBox(height:8),
            for(final row in _previewRows)_row(row),
          ],
        ])),
        Padding(padding:const EdgeInsets.fromLTRB(20,8,20,12),child:SizedBox(width:double.infinity,
          child:FilledButton(
            style:FilledButton.styleFrom(backgroundColor:_red),
            onPressed:_sending?null:_attempted?()=>Navigator.pop(context,true):
              _ready&&!_busy?_send:null,
            child:_sending?Row(mainAxisAlignment:MainAxisAlignment.center,children:[
              const SizedBox(height:16,width:16,child:CircularProgressIndicator(strokeWidth:2)),
              const SizedBox(width:10),Text('Submitting ${_outcomes.length}/${_previewRows.length}'),
            ]):Text(_attempted?'Done':'Send ${widget.recipients.length} messages'),
          ))),
      ]),
    ))));
}
