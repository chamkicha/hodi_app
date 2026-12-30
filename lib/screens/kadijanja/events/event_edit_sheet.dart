import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../data/mobile_data.dart';
import 'place_search_field.dart';

class EventEditSheet extends StatefulWidget {
  const EventEditSheet({super.key,required this.event,required this.token});
  final Map<String,dynamic> event;
  final String token;
  @override
  State<EventEditSheet> createState()=>_EventEditSheetState();
}
class _EventEditSheetState extends State<EventEditSheet> {
  final _form=GlobalKey<FormState>();
  late final TextEditingController _name,_venue,_map,_date,_time;
  bool _busy=false,_uncertain=false;
  String? _error;
  String _text(String k)=>widget.event[k]?.toString() ?? '';
  @override
  void initState(){
    super.initState();
    _name=TextEditingController(text:_text('event_name'));
    _venue=TextEditingController(text:_text('venue'));
    _map=TextEditingController(text:_text('event_map_link'));
    final date=DateTime.tryParse(_text('event_date'));
    _date=TextEditingController(text:date==null?'':DateFormat('yyyy-MM-dd').format(date));
    final time=_text('event_time');
    _time=TextEditingController(text:time.length>=5?time.substring(0,5):time);
  }
  @override
  void dispose(){for(final c in [_name,_venue,_map,_date,_time]){c.dispose();}super.dispose();}
  String? _required(String? s)=>(s??'').trim().isEmpty?'Required':null;
  Future<void> _save() async{
    if(_busy || _uncertain || !_form.currentState!.validate())return;
    if (_venue.text.trim().isEmpty) { setState(()=>_error='Venue is required.'); return; }
    if (!PlaceSearchField.validManualLink(_map.text,allowCoordinates:true)) {setState(()=>_error='Enter a valid map link or leave it blank.');return;}
    if(context.read<AuthProvider>().token!=widget.token)return;
    setState((){_busy=true;_error=null;});
    try{
      await MobileData.request(widget.token,"events/${widget.event['id']}",method:'PATCH',body:{
        'event_name':_name.text.trim(),'venue':_venue.text.trim(),'event_map_link':_map.text.trim(),
        'event_date':_date.text,'event_time':_time.text,
      });
      if(mounted){setState(()=>_busy=false);Navigator.pop(context,true);}
    }catch(e){
      if(mounted)setState((){_error=e.toString().replaceFirst('Exception: ','');_uncertain=e is! Exception || e.toString().contains('TimeoutException');});
    }finally{if(mounted)setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context)=>PopScope(canPop:!_busy,child:SafeArea(child:SingleChildScrollView(
    padding:EdgeInsets.fromLTRB(24,20,24,24+MediaQuery.of(context).viewInsets.bottom),
    child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[const Expanded(child:Text('Update event',style:TextStyle(fontSize:22,fontWeight:FontWeight.w700))),
        IconButton(onPressed:_busy?null:()=>Navigator.pop(context,false),icon:const Icon(Icons.close))]),
      TextFormField(controller:_name,enabled:!_busy,validator:_required,maxLength:255,decoration:const InputDecoration(labelText:'Event name')),
      PlaceSearchField(nameController:_venue,mapController:_map,label:'Venue',token:widget.token,enabled:!_busy),
      TextFormField(controller:_date,readOnly:true,enabled:!_busy,validator:_required,decoration:const InputDecoration(labelText:'Date',suffixIcon:Icon(Icons.calendar_today)),onTap:()async{
        final date=await showDatePicker(context:context,initialDate:DateTime.tryParse(_date.text)??DateTime.now(),firstDate:DateTime(1900),lastDate:DateTime(2200));
        if(mounted&&date!=null)_date.text=DateFormat('yyyy-MM-dd').format(date);
      }),
      TextFormField(controller:_time,readOnly:true,enabled:!_busy,validator:_required,decoration:const InputDecoration(labelText:'Time',suffixIcon:Icon(Icons.access_time)),onTap:()async{
        final selected=await showTimePicker(context:context,initialTime:TimeOfDay.now());
        if(mounted&&selected!=null)_time.text='${selected.hour.toString().padLeft(2,'0')}:${selected.minute.toString().padLeft(2,'0')}';
      }),
      if(_error!=null)Padding(padding:const EdgeInsets.all(8),child:Text(_error!,style:const TextStyle(color:Colors.red))),
      const SizedBox(height:16),
      FilledButton(onPressed:_busy||_uncertain?null:_save,child:_busy?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)):const Text('Save changes')),
    ])),
  )));
}
