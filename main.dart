import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

void main() => runApp(const TeamCerraoApp());

class TeamCerraoApp extends StatelessWidget {
  const TeamCerraoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TEAM CERRAO',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB58A36), brightness: Brightness.light),
      scaffoldBackgroundColor: const Color(0xFFF3F5F7),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF17212B), foregroundColor: Colors.white),
      useMaterial3: true,
    ),
    home: const HomePage(),
  );
}

class LocalData {
  static const _key = 'team_cerrao_data_v1';
  static Future<Map<String, dynamic>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return {'birds': [], 'captures': [], 'pairs': [], 'health': []};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      for (final k in ['birds','captures','pairs','health']) { m.putIfAbsent(k, () => []); }
      return m;
    } catch (_) {
      return {'birds': [], 'captures': [], 'pairs': [], 'health': []};
    }
  }
  static Future<void> save(Map<String, dynamic> data) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(data));
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  Map<String,dynamic> data = {'birds': [], 'captures': [], 'pairs': [], 'health': []};
  int tab = 0;
  bool loading = true;
  final picker = ImagePicker();

  List<Map<String,dynamic>> get birds => List<Map<String,dynamic>>.from(data['birds']);
  List<Map<String,dynamic>> get captures => List<Map<String,dynamic>>.from(data['captures']);
  List<Map<String,dynamic>> get pairs => List<Map<String,dynamic>>.from(data['pairs']);
  List<Map<String,dynamic>> get health => List<Map<String,dynamic>>.from(data['health']);

  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async { data = await LocalData.load(); if(mounted) setState(()=>loading=false); }
  Future<void> _save() async { await LocalData.save(data); if(mounted) setState((){}); }
  String id() => DateTime.now().microsecondsSinceEpoch.toString();
  String birdLabel(Map b) => '${b['name']?.toString().isNotEmpty == true ? b['name'] : 'Sin nombre'} · ${b['ring'] ?? ''}';
  Map<String,dynamic>? birdById(String? value) {
    for(final b in birds) { if(b['id']==value) return b; } return null;
  }
  Future<String?> choosePhoto({bool video=false}) async {
    final XFile? f = video ? await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds:30)) : await picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1600);
    return f?.path;
  }
  void snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  @override Widget build(BuildContext context) {
    final pages = [_birdsPage(), _capturesPage(), _breedingPage(), _treePage(), _healthPage(), _backupPage()];
    return Scaffold(
      appBar: AppBar(title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        Text('TEAM CERRAO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        Text('Control de palomas · Encierre', style: TextStyle(fontSize: 11, color: Colors.white70))
      ])),
      body: loading ? const Center(child:CircularProgressIndicator()) : IndexedStack(index:tab,children:pages),
      bottomNavigationBar: NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),
        destinations: const [
          NavigationDestination(icon:Icon(Icons.pets_outlined),label:'Palomas'),
          NavigationDestination(icon:Icon(Icons.camera_alt_outlined),label:'Capturas'),
          NavigationDestination(icon:Icon(Icons.favorite_outline),label:'Parejas'),
          NavigationDestination(icon:Icon(Icons.account_tree_outlined),label:'Árbol'),
          NavigationDestination(icon:Icon(Icons.medical_services_outlined),label:'Salud'),
          NavigationDestination(icon:Icon(Icons.backup_outlined),label:'Respaldo'),
        ]),
    );
  }

  Widget _birdsPage() => ListView(padding:const EdgeInsets.all(14),children:[
    _heading('Mis palomas', 'Registrar y consultar cada ejemplar', Icons.add, _addBird),
    if(birds.isEmpty) const _Empty('Todavía no hay palomas. Pulsa Registrar para comenzar.'),
    for(final sex in ['Macho','Hembra','Sin especificar']) ...[
      if(birds.any((b)=>(b['sex']??'Sin especificar')==sex))
        Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('$sex (${birds.where((b)=>(b['sex']??'Sin especificar')==sex).length})',style:Theme.of(context).textTheme.titleMedium),
          for(final b in birds.where((b)=>(b['sex']??'Sin especificar')==sex))
            ListTile(contentPadding:EdgeInsets.zero,leading:_photo(b['photo']),title:Text(birdLabel(b)),subtitle:Text('Color: ${b['color']??'—'}  ·  Nacimiento: ${b['birth']??'—'}'),onTap:()=>_birdDetail(b))
        ])))
    ]
  ]);

  Widget _heading(String title,String subtitle,IconData icon,VoidCallback action)=>Padding(padding:const EdgeInsets.only(bottom:10),child:Row(children:[
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),Text(subtitle,style:const TextStyle(color:Colors.black54,fontSize:12))])),
    FilledButton.icon(onPressed:action,icon:Icon(icon),label:const Text('Añadir'))
  ]));
  Widget _photo(String? path)=>CircleAvatar(radius:25,backgroundColor:Colors.black12,backgroundImage:path!=null&&path.isNotEmpty?Image.file(File(path)).image:null,child:path==null||path.isEmpty?const Icon(Icons.pets):null);

  Future<void> _addBird() async {
    final ring=TextEditingController(),name=TextEditingController(),color=TextEditingController(),birth=TextEditingController(),origin=TextEditingController(),notes=TextEditingController();
    String sex='Sin especificar', father='',mother='',photo='';
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
      title:const Text('Registrar paloma'),content:SizedBox(width:380,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        OutlinedButton.icon(onPressed:()async{final p=await choosePhoto();if(p!=null)setD(()=>photo=p);},icon:const Icon(Icons.photo),label:Text(photo.isEmpty?'Añadir foto':'Foto seleccionada')),
        _field(ring,'Anilla *'),_field(name,'Nombre'),DropdownButtonFormField<String>(value:sex,decoration:const InputDecoration(labelText:'Sexo'),items:['Macho','Hembra','Sin especificar'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setD(()=>sex=v!)),
        _field(color,'Color / variedad'),_field(birth,'Fecha de nacimiento (AAAA-MM-DD)'),_field(origin,'Procedencia'),
        DropdownButtonFormField<String>(value:father,decoration:const InputDecoration(labelText:'Padre'),items:[const DropdownMenuItem(value:'',child:Text('No especificado')),...birds.map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b))))],onChanged:(v)=>setD(()=>father=v??'')),
        DropdownButtonFormField<String>(value:mother,decoration:const InputDecoration(labelText:'Madre'),items:[const DropdownMenuItem(value:'',child:Text('No especificado')),...birds.map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b))))],onChanged:(v)=>setD(()=>mother=v??'')),
        _field(notes,'Observaciones',max:2)
      ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),FilledButton(onPressed:()async{
        if(ring.text.trim().isEmpty){snack('La anilla es obligatoria');return;}
        if(birds.any((b)=>b['ring']==ring.text.trim())){snack('Esa anilla ya está registrada');return;}
        data['birds'].add({'id':id(),'ring':ring.text.trim(),'name':name.text.trim(),'sex':sex,'color':color.text,'birth':birth.text,'origin':origin.text,'notes':notes.text,'father':father,'mother':mother,'photo':photo});
        await _save();if(ctx.mounted)Navigator.pop(ctx);
      },child:const Text('Guardar'))]
    )));
  }
  void _birdDetail(Map<String,dynamic> b) {
    final own=captures.where((c)=>c['bird']==b['id']).toList();
    showModalBottomSheet(context:context,isScrollControlled:true,builder:(ctx)=>Padding(padding:const EdgeInsets.all(18),child:Wrap(children:[
      Row(children:[_photo(b['photo']),const SizedBox(width:12),Expanded(child:Text(birdLabel(b),style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)))]),
      const SizedBox(height:12),Text('Sexo: ${b['sex']}\nColor: ${b['color']}\nNacimiento: ${b['birth']}\nProcedencia: ${b['origin']}\nPadre: ${birdLabel(birdById(b['father'])??{})}\nMadre: ${birdLabel(birdById(b['mother'])??{})}\n\n${b['notes']}'),
      const SizedBox(height:12),Text('Capturas realizadas: ${own.length}',style:const TextStyle(fontWeight:FontWeight.bold)),
      for(final c in own) ListTile(leading:_photo(c['photo']),title:Text('Anilla capturada: ${c['ring']}'),subtitle:Text(c['date']??'')),
      Wrap(spacing:8,children:[
        FilledButton(onPressed:(){Navigator.pop(ctx);setState(()=>tab=1);_addCapture(preselected:b['id']);},child:const Text('Registrar captura')),
        TextButton(onPressed:()async{Navigator.pop(ctx);data['birds'].removeWhere((x)=>x['id']==b['id']);await _save();},child:const Text('Eliminar ficha'))
      ])
    ])));
  }

  Widget _capturesPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _heading('Capturas del año','Registra el encierre de cada paloma',Icons.add_a_photo,()=>_addCapture()),
    Card(child:Padding(padding:const EdgeInsets.all(12),child:Text('Total de capturas registradas: ${captures.length}',style:const TextStyle(fontWeight:FontWeight.bold)))),
    if(captures.isEmpty) const _Empty('Todavía no hay capturas registradas.'),
    for(final c in captures.reversed) Card(child:ListTile(leading:_photo(c['photo']),title:Text('Anilla capturada: ${c['ring']}'),subtitle:Text('${c['date']} · ${birdLabel(birdById(c['bird'])??{})}'),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()async{data['captures'].removeWhere((x)=>x['id']==c['id']);await _save();})))
  ]);
  Future<void> _addCapture({String? preselected}) async {
    final ring=TextEditingController(),date=TextEditingController(text:DateTime.now().toIso8601String().substring(0,10));
    String bird=preselected??(birds.isNotEmpty?birds.first['id'].toString():'');String photo='',video='';
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('Registrar captura'),content:SizedBox(width:380,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      if(birds.isEmpty) const Text('Primero registra una paloma en Mis palomas.'),
      DropdownButtonFormField<String>(value:bird.isEmpty?null:bird,decoration:const InputDecoration(labelText:'Paloma que hizo el encierre'),items:birds.map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b)))).toList(),onChanged:(v)=>setD(()=>bird=v??'')),
      _field(ring,'Anilla de la paloma capturada *'),_field(date,'Fecha (AAAA-MM-DD)'),
      OutlinedButton.icon(onPressed:()async{final p=await choosePhoto();if(p!=null)setD(()=>photo=p);},icon:const Icon(Icons.photo),label:Text(photo.isEmpty?'Foto de la paloma capturada':'Foto seleccionada')),
      OutlinedButton.icon(onPressed:()async{final p=await choosePhoto(video:true);if(p!=null)setD(()=>video=p);},icon:const Icon(Icons.videocam),label:Text(video.isEmpty?'Video del encierre (máx. 30 s)':'Video seleccionado')),
    ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),FilledButton(onPressed:()async{if(bird.isEmpty||ring.text.trim().isEmpty||photo.isEmpty){snack('Selecciona la paloma y añade foto y anilla');return;}data['captures'].add({'id':id(),'bird':bird,'ring':ring.text.trim(),'date':date.text,'photo':photo,'video':video});await _save();if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Guardar'))])));
  }

  Widget _breedingPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _heading('Reproducción','Parejas y registro de pichones',Icons.add, _addPair),
    if(pairs.isEmpty) const _Empty('Registra una pareja para comenzar.'),
    for(final p in pairs) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('${birdLabel(birdById(p['male'])??{})} × ${birdLabel(birdById(p['female'])??{})}',style:const TextStyle(fontWeight:FontWeight.bold)),
      Text('Juntos desde: ${p['date']}'),
      if((p['notes']??'').toString().isNotEmpty) Text(p['notes']),
      Align(alignment:Alignment.centerRight,child:FilledButton.tonal(onPressed:()=>_addChick(p),child:const Text('Registrar pichón')))
    ])))
  ]);
  Future<void> _addPair() async {
    String male='',female='';final date=TextEditingController(text:DateTime.now().toIso8601String().substring(0,10)),notes=TextEditingController();
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('Registrar pareja'),content:SizedBox(width:360,child:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<String>(value:male.isEmpty?null:male,decoration:const InputDecoration(labelText:'Macho'),items:birds.where((b)=>b['sex']!='Hembra').map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b)))).toList(),onChanged:(v)=>setD(()=>male=v??'')),
      DropdownButtonFormField<String>(value:female.isEmpty?null:female,decoration:const InputDecoration(labelText:'Hembra'),items:birds.where((b)=>b['sex']!='Macho').map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b)))).toList(),onChanged:(v)=>setD(()=>female=v??'')),
      _field(date,'Fecha en que se echaron juntos'),_field(notes,'Observaciones')
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),FilledButton(onPressed:()async{if(male.isEmpty||female.isEmpty||male==female){snack('Selecciona macho y hembra');return;}data['pairs'].add({'id':id(),'male':male,'female':female,'date':date.text,'notes':notes.text});await _save();if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Guardar'))])));
  }
  Future<void> _addChick(Map p) async {
    final ring=TextEditingController(),name=TextEditingController(),birth=TextEditingController();String sex='Sin especificar',photo='';
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('Registrar pichón'),content:SizedBox(width:360,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      OutlinedButton.icon(onPressed:()async{final x=await choosePhoto();if(x!=null)setD(()=>photo=x);},icon:const Icon(Icons.photo),label:Text(photo.isEmpty?'Foto (opcional)':'Foto seleccionada')),
      _field(ring,'Anilla *'),_field(name,'Nombre'),_field(birth,'Fecha de nacimiento'),DropdownButtonFormField<String>(value:sex,items:['Macho','Hembra','Sin especificar'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setD(()=>sex=v!))
    ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),FilledButton(onPressed:()async{if(ring.text.trim().isEmpty)return; if(birds.any((b)=>b['ring']==ring.text.trim())){snack('Anilla ya registrada');return;}data['birds'].add({'id':id(),'ring':ring.text.trim(),'name':name.text,'sex':sex,'birth':birth.text,'father':p['male'],'mother':p['female'],'photo':photo,'color':'','origin':'','notes':''});await _save();if(ctx.mounted)Navigator.pop(ctx);snack('Pichón añadido a Mis palomas con sus padres vinculados.');},child:const Text('Guardar pichón'))])));
  }

  Widget _treePage()=>ListView(padding:const EdgeInsets.all(14),children:[
    const Text('Árbol genealógico',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
    if(birds.isEmpty) const _Empty('Registra palomas y sus padres para construir el árbol.'),
    for(final b in birds) Card(child:ExpansionTile(title:Text(birdLabel(b)),subtitle:Text('Padres y ascendencia registrada'),children:[
      _ancestor(b['father'],'Padre',0),_ancestor(b['mother'],'Madre',0),
      for(final child in birds.where((x)=>x['father']==b['id']||x['mother']==b['id'])) ListTile(leading:const Icon(Icons.arrow_downward),title:Text('Descendiente: ${birdLabel(child)}'))
    ]))
  ]);
  Widget _ancestor(String? bid,String label,int depth){
    final b=birdById(bid);if(b==null)return ListTile(dense:true,title:Text('$label: No registrado'));
    return Padding(padding:EdgeInsets.only(left:depth*12.0),child:ExpansionTile(tilePadding:const EdgeInsets.only(left:8),title:Text('$label: ${birdLabel(b)}'),children:depth<2?[_ancestor(b['father'],'Abuelo paterno/materno',depth+1),_ancestor(b['mother'],'Abuela paterna/materna',depth+1)]:[]));
  }

  Widget _healthPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _heading('Salud y cuidados','Organiza las atenciones del palomar',Icons.add, _addHealth),
    if(health.isEmpty) const _Empty('No hay cuidados registrados.'),
    for(final h in health) Card(child:ListTile(title:Text(h['type']??''),subtitle:Text('${h['date']} ${h['time']??''}\n${h['bird']==''?'Todo el palomar':birdLabel(birdById(h['bird'])??{})} · ${h['product']??''}'),isThreeLine:true,leading:Icon(h['done']==true?Icons.check_circle:Icons.schedule,color:h['done']==true?Colors.green:null),trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='toggle')h['done']=!(h['done']==true);else data['health'].removeWhere((x)=>x['id']==h['id']);await _save();},itemBuilder:(_)=>[const PopupMenuItem(value:'toggle',child:Text('Cambiar estado')),const PopupMenuItem(value:'delete',child:Text('Eliminar'))])))
  ]);
  Future<void> _addHealth() async {
    final date=TextEditingController(text:DateTime.now().toIso8601String().substring(0,10)),time=TextEditingController(),product=TextEditingController(),notes=TextEditingController(),repeat=TextEditingController();
    String type='Desparasitación',bird='';
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('Añadir cuidado'),content:SizedBox(width:360,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<String>(value:type,items:['Desparasitación','Vitaminas','Vacunas','Tratamiento','Revisión','Otro'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setD(()=>type=v!)),
      DropdownButtonFormField<String>(value:bird,decoration:const InputDecoration(labelText:'Asignar a'),items:[const DropdownMenuItem(value:'',child:Text('Todo el palomar')),...birds.map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b))))],onChanged:(v)=>setD(()=>bird=v??'')),
      _field(date,'Fecha'),_field(time,'Hora'),_field(product,'Producto / medicamento'),_field(repeat,'Repetir cada (días, opcional)'),_field(notes,'Notas',max:2)
    ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),FilledButton(onPressed:()async{data['health'].add({'id':id(),'type':type,'bird':bird,'date':date.text,'time':time.text,'product':product.text,'repeat':repeat.text,'notes':notes.text,'done':false});await _save();if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Guardar'))])));
  }

  Widget _backupPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    const Text('Respaldo de datos',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
    const Card(child:Padding(padding:EdgeInsets.all(14),child:Text('Los registros se guardan en este teléfono. Exporta periódicamente una copia para proteger tus datos. Esta versión inicial ofrece respaldo en el almacenamiento local; la función de compartir/recuperar archivo se añadirá en la siguiente etapa.'))),
    Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
      Text('Palomas: ${birds.length}  ·  Capturas: ${captures.length}  ·  Parejas: ${pairs.length}  ·  Cuidados: ${health.length}'),
      const SizedBox(height:10),FilledButton.icon(onPressed:()=>snack('Los datos se guardan automáticamente en este dispositivo.'),icon:const Icon(Icons.check),label:const Text('Guardado automático activado'))
    ])))
  ]);
}

Widget _field(TextEditingController c,String label,{int max=1})=>Padding(padding:const EdgeInsets.only(top:6),child:TextField(controller:c,maxLines:max,decoration:InputDecoration(labelText:label,border:const OutlineInputBorder(),isDense:true)));
class _Empty extends StatelessWidget { final String text; const _Empty(this.text); @override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(24),child:Center(child:Text(text,textAlign:TextAlign.center,style:const TextStyle(color:Colors.black54))))); }

// Uses dart:io File without exposing a platform-specific UI dependency.
