import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const bg = Color(0xFF080D12);
const panel = Color(0xFF111B24);
const panel2 = Color(0xFF172530);
const gold = Color(0xFFD6AE55);
const aqua = Color(0xFF38D6C4);
const muted = Color(0xFF9AAAB5);

void main() => runApp(const TeamCerraoApp());

class TeamCerraoApp extends StatelessWidget {
  const TeamCerraoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TEAM CERRAO',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: gold, secondary: aqua, surface: panel,
        onPrimary: bg, onSecondary: bg, onSurface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg, foregroundColor: Colors.white,
        elevation: 0, centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: panel, elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF263744)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: panel2,
        labelStyle: const TextStyle(color: muted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFF304552))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFF304552))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: aqua, width: 1.4)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0D151D),
        indicatorColor: aqua.withOpacity(.15),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
      ),
    ),
    home: const HomePage(),
  );
}

class LocalData {
  static const _key = 'team_cerrao_data_v1'; // Conserva la clave de la versión anterior.
  static Future<Map<String, dynamic>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return {'birds': [], 'captures': [], 'pairs': [], 'health': [], 'agenda': []};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      for (final k in ['birds','captures','pairs','health','agenda']) { m.putIfAbsent(k, () => []); }
      return m;
    } catch (_) {
      return {'birds': [], 'captures': [], 'pairs': [], 'health': [], 'agenda': []};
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
  Map<String,dynamic> data = {'birds': [], 'captures': [], 'pairs': [], 'health': [], 'agenda': []};
  int tab = 0;
  String birdFilter = 'Macho';
  bool loading = true;
  final picker = ImagePicker();

  List<Map<String,dynamic>> get birds => List<Map<String,dynamic>>.from(data['birds']);
  List<Map<String,dynamic>> get captures => List<Map<String,dynamic>>.from(data['captures']);
  List<Map<String,dynamic>> get pairs => List<Map<String,dynamic>>.from(data['pairs']);
  List<Map<String,dynamic>> get health => List<Map<String,dynamic>>.from(data['health']);
  List<Map<String,dynamic>> get agenda => List<Map<String,dynamic>>.from(data['agenda']);
  final FlutterLocalNotificationsPlugin notifications = FlutterLocalNotificationsPlugin();
  DateTime selectedAgendaDate = DateTime.now();
  String get palomarName => (data['settings']?['name'] ?? 'TEAM CERRAO').toString();
  String? get palomarLogo => data['settings']?['logo']?.toString();

  @override void initState() { super.initState(); _load(); }

  static const String _alarmChannelId = 'team_cerrao_alarm_v4';

  Future<void> _initAgendaNotifications() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Puerto_Rico'));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'));
    await notifications.initialize(settings);
    final android = notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    // Canal nuevo: Android no permite cambiar el sonido de un canal ya creado.
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      _alarmChannelId,
      'Alarmas de TEAM CERRAO',
      description: 'Avisos sonoros del almanaque del palomar',
      importance: Importance.max,
      playSound: true,
      sound: UriAndroidNotificationSound('content://settings/system/alarm_alert'),
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    ));
  }

  Future<bool> _requestAlarmPermissions() async {
    final android = notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    var exact = await android?.canScheduleExactNotifications() ?? false;
    if (!exact) {
      await android?.requestExactAlarmsPermission();
      exact = await android?.canScheduleExactNotifications() ?? false;
    }
    return exact;
  }

  Future<void> _testAlarmSound() async {
    final android = notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await notifications.show(
      2147483000,
      'Prueba de alarma · TEAM CERRAO',
      'Si escuchas este sonido, el canal de alarmas está funcionando.',
      const NotificationDetails(android: AndroidNotificationDetails(
        _alarmChannelId,
        'Alarmas de TEAM CERRAO',
        channelDescription: 'Avisos sonoros del almanaque del palomar',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        sound: UriAndroidNotificationSound('content://settings/system/alarm_alert'),
        playSound: true,
        enableVibration: true,
        autoCancel: true,
      )),
    );
  }

  int _agendaNotificationId(Map<String,dynamic> item) =>
      int.parse(item['id'].toString()) % 2147483647;

  Future<void> _scheduleAgendaAlarm(Map<String,dynamic> item) async {
    final notificationId = _agendaNotificationId(item);
    if (item['alarm'] != true || item['done'] == true) {
      await notifications.cancel(notificationId);
      return;
    }
    final date = DateTime.tryParse('${item['date']} ${item['time']}');
    if (date == null || !date.isAfter(DateTime.now())) {
      await notifications.cancel(notificationId);
      return;
    }
    final when = tz.TZDateTime.from(date, tz.local);
    final android = notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await android?.canScheduleExactNotifications() ?? false;
    if (!canExact) {
      debugPrint('Permiso de alarma exacta no concedido; se usará programación inexacta compatible.');
    }
    await notifications.zonedSchedule(
      notificationId,
      'TEAM CERRAO · ${item['title']}',
      (item['notes'] ?? '').toString().isEmpty ? 'Tienes una actividad pendiente en tu almanaque.' : item['notes'].toString(),
      when,
      const NotificationDetails(android: AndroidNotificationDetails(
        _alarmChannelId, 'Alarmas de TEAM CERRAO',
        channelDescription: 'Avisos sonoros del almanaque del palomar',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        sound: UriAndroidNotificationSound('content://settings/system/alarm_alert'),
        playSound: true,
        enableVibration: true,
        autoCancel: true)),
      androidScheduleMode: canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
  }

  Future<void> _restoreAgendaAlarms() async {
    for (final item in agenda) {
      if (item['done'] != true && item['alarm'] == true) {
        try {
          await _scheduleAgendaAlarm(item);
        } catch (e) {
          debugPrint('No se pudo restaurar la alarma ${item['id']}: $e');
        }
      }
    }
  }

  Future<void> _load() async {
    await _initAgendaNotifications();
    data = await LocalData.load();
    data.putIfAbsent('settings', () => <String,dynamic>{'name':'TEAM CERRAO','logo':''});
    if (mounted) setState(() => loading = false);
    await _restoreAgendaAlarms();
  }
  Future<void> _save() async { await LocalData.save(data); if (mounted) setState(() {}); }
  String id() => DateTime.now().microsecondsSinceEpoch.toString();
  String birdLabel(Map b) { final name = b['name']?.toString().trim(); final ring = b['ring']?.toString().trim(); return [if (name != null && name.isNotEmpty) name else 'Sin nombre', if (ring != null && ring.isNotEmpty) 'Anilla $ring'].join(' · '); }
  bool _isChick(Map<String,dynamic> bird) {
    final raw = (bird['birth'] ?? '').toString().trim();
    final birth = DateTime.tryParse(raw);
    if (birth == null) {
      return bird['stage'] == 'Pichón' || bird['isChick'] == true;
    }
    final now = DateTime.now();
    final nineMonthLimit = DateTime(now.year, now.month - 9, now.day);
    return birth.isAfter(nineMonthLimit);
  }

  Map<String,dynamic>? birdById(String? value) {
    for (final b in birds) { if (b['id'] == value) return b; }
    return null;
  }
  void snack(String s) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(s), behavior: SnackBarBehavior.floating,
      backgroundColor: panel2));

  // Copia los archivos seleccionados a una carpeta privada y persistente de la app.
  Future<String?> _keepMedia(String source, String folder) async {
    try {
      final root = await getApplicationDocumentsDirectory();
      final dir = Directory('${root.path}/team_cerrao/$folder');
      if (!await dir.exists()) await dir.create(recursive: true);
      final ext = source.contains('.') ? source.substring(source.lastIndexOf('.')) : '';
      final target = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}$ext';
      return (await File(source).copy(target)).path;
    } catch (e) {
      snack('No se pudo guardar el archivo: $e');
      return null;
    }
  }
  Future<String?> choosePhoto() async {
    final f = await picker.pickImage(source: ImageSource.gallery,
      imageQuality: 84, maxWidth: 1800);
    if (f == null) return null;
    return await _keepMedia(f.path, 'fotos');
  }
  Future<String?> chooseVideo() async {
    final f = await picker.pickVideo(source: ImageSource.gallery,
      maxDuration: const Duration(seconds: 30));
    if (f == null) return null;
    return await _keepMedia(f.path, 'videos');
  }

  int get _navIndex => tab == 0 ? 0 : tab == 1 ? 1 : tab == 2 ? 2 : tab == 3 ? 3 : 4;

  void _goTo(int page) {
    if (mounted) setState(() => tab = page);
  }

  @override Widget build(BuildContext context) {
    final pages = [_dashboardPage(), _birdsPage(), _capturesPage(),
      _breedingPage(), _treePage(), _agendaPage(), _backupPage(), _statsPage()];
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Icon(Icons.hub_rounded, color: gold, size: 25),
          SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(palomarName, style: const TextStyle(fontWeight: FontWeight.w900,
              letterSpacing: 1.8, fontSize: 17)),
            const Text('CONTROL DE ENCIERRE', style: TextStyle(fontSize: 9,
              color: aqua, letterSpacing: 2.1, fontWeight: FontWeight.bold)),
          ]),
        ]),
        actions: const [],
      ),
      body: loading ? const Center(child: CircularProgressIndicator(color: aqua))
        : IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (v) => _goTo([0, 1, 2, 3, 6][v]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.dashboard), label: 'INICIO'),
          NavigationDestination(icon: Icon(Icons.pets_outlined), selectedIcon: Icon(Icons.pets), label: 'PALOMAS'),
          NavigationDestination(icon: Icon(Icons.center_focus_strong), label: 'CAPTURAS'),
          NavigationDestination(icon: Icon(Icons.favorite_outline_rounded), selectedIcon: Icon(Icons.favorite_rounded), label: 'PAREJAS'),
          NavigationDestination(icon: Icon(Icons.settings_rounded), selectedIcon: Icon(Icons.settings), label: 'AJUSTES'),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle, IconData icon, VoidCallback action,
      {String button = 'Añadir'}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(children: [
      Container(width: 42, height: 42,
        decoration: BoxDecoration(color: aqua.withOpacity(.10), borderRadius: BorderRadius.circular(13)),
        child: Icon(icon, color: aqua)),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        Text(subtitle, style: const TextStyle(color: muted, fontSize: 11)),
      ])),
      FilledButton.tonal(onPressed: action,
        style: FilledButton.styleFrom(backgroundColor: gold.withOpacity(.15), foregroundColor: gold),
        child: Text(button)),
    ]),
  );

  Widget _stat(String label, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withOpacity(.25))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 19),
      const SizedBox(height: 9),
      Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      Text(label, style: const TextStyle(color: muted, fontSize: 10)),
    ]),
  );

  Widget _dashboardStat(String label, String value, IconData icon,
      Color color, int destination) => Expanded(child: InkWell(
    borderRadius: BorderRadius.circular(17),
    onTap: () => _goTo(destination),
    child: Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: color.withOpacity(.38)),
        boxShadow: [BoxShadow(color: color.withOpacity(.08), blurRadius: 14)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 9),
        Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
        Text(label, style: const TextStyle(color: muted, fontSize: 10)),
      ]),
    ),
  ));

  Widget _dashboardAction(String title, String subtitle, IconData icon,
      Color color, int destination) => Expanded(child: InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () => _goTo(destination),
    child: Container(
      height: 145,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [color.withOpacity(.19), panel, panel]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(.42)),
        boxShadow: [BoxShadow(color: color.withOpacity(.07), blurRadius: 16)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 27),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(color: muted, fontSize: 10)),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerRight,
          child: Icon(Icons.arrow_forward_rounded, color: color, size: 18)),
      ]),
    ),
  ));

  Widget _dashboardPage() {
    final year = DateTime.now().year.toString();
    final yearCaptures = captures.where((c) =>
      (c['date'] ?? '').toString().startsWith(year)).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 100),
      children: [
        Container(
          height: 290,
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF071522), Color(0xFF102B43), Color(0xFF080D12)],
            ),
            border: Border.all(color: gold.withOpacity(.8), width: 1.5),
            boxShadow: [BoxShadow(color: aqua.withOpacity(.18), blurRadius: 22)],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (palomarLogo != null && palomarLogo!.isNotEmpty && File(palomarLogo!).existsSync())
                ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.file(File(palomarLogo!), height: 175, width: 250, fit: BoxFit.contain))
              else const Icon(Icons.add_photo_alternate_outlined, size: 72, color: gold),
              const SizedBox(height: 14),
              Text(palomarName.toUpperCase(), textAlign: TextAlign.center,
                style: const TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 18)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _monthlyCapturesCard(year: DateTime.now().year, total: yearCaptures),
      ],
    );
  }

  Widget _monthlyCapturesCard({required int year, required int total}) {
    const months = ['ENE','FEB','MAR','ABR','MAY','JUN','JUL','AGO','SEP','OCT','NOV','DIC'];
    final counts = List<int>.generate(12, (index) {
      final month = index + 1;
      return captures.where((c) {
        final date = DateTime.tryParse((c['date'] ?? '').toString());
        return date != null && date.year == year && date.month == month;
      }).length;
    });
    final maximum = counts.fold<int>(0, (current, value) => value > current ? value : current);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF58B9FF).withOpacity(.45)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.bar_chart_rounded, color: Color(0xFF58B9FF)),
          const SizedBox(width: 9),
          Expanded(child: Text('CAPTURAS POR MES · $year',
            style: const TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: 1))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(color: aqua.withOpacity(.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: aqua.withOpacity(.35))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('TOTAL DEL AÑO', style: TextStyle(color: muted, fontSize: 8, fontWeight: FontWeight.w800)),
              Text('$total', style: const TextStyle(color: aqua, fontSize: 22, fontWeight: FontWeight.w900)),
            ])),
        ]),
        const SizedBox(height: 5),
        const Text('Resumen mensual de los encierres registrados',
          style: TextStyle(color: muted, fontSize: 10)),
        const SizedBox(height: 16),
        SizedBox(height: 118, child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(12, (index) {
            final value = counts[index];
            final barHeight = maximum == 0 ? 4.0 : (78.0 * value / maximum).clamp(4.0, 78.0).toDouble();
            return Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('$value', style: const TextStyle(color: muted, fontSize: 9, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Container(height: barHeight, decoration: BoxDecoration(
                  color: const Color(0xFF58B9FF).withOpacity(value == 0 ? .18 : .9),
                  borderRadius: BorderRadius.circular(5),
                )),
                const SizedBox(height: 6),
                Text(months[index], style: const TextStyle(color: muted, fontSize: 8, fontWeight: FontWeight.w700)),
              ]),
            ));
          }),
        )),
      ]),
    );
  }

  Widget _birdsPage() {
    final visibleBirds = birdFilter == 'Pichones'
        ? birds.where((b) => _isChick(b)).toList()
        : birds.where((b) => b['sex'] == birdFilter && !_isChick(b)).toList();
    final count = visibleBirds.length;
    final filterColor = birdFilter == 'Macho' ? const Color(0xFF168CFF)
        : birdFilter == 'Hembra' ? const Color(0xFFFF72B6) : const Color(0xFFFFD34E);
    final filterIcon = birdFilter == 'Macho' ? Icons.male
        : birdFilter == 'Hembra' ? Icons.female : Icons.egg_alt;
    final maleCount = birds.where((b) => b['sex'] == 'Macho' && !_isChick(b)).length;
    final femaleCount = birds.where((b) => b['sex'] == 'Hembra' && !_isChick(b)).length;
    final chickCount = birds.where((b) => _isChick(b)).length;

    return ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 90), children: [
      _sectionTitle('PALOMAS', 'Organiza tus ejemplares por categoría', Icons.pets, _addBird),
      const SizedBox(height: 8),
      SizedBox(width: double.infinity, child: FilledButton.icon(
        onPressed: _addBird,
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('REGISTRAR NUEVA PALOMA'),
        style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      )),
      const SizedBox(height: 16),
      const Text('MIS EJEMPLARES', style: TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
      const SizedBox(height: 8),
      _sexFilterButton('Macho', Icons.male, const Color(0xFF168CFF), maleCount),
      const SizedBox(height: 9),
      _sexFilterButton('Hembra', Icons.female, const Color(0xFFFF72B6), femaleCount),
      const SizedBox(height: 9),
      _sexFilterButton('Pichones', Icons.egg_alt, const Color(0xFFFFD34E), chickCount),
      const SizedBox(height: 16),
      Container(padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: filterColor, width: 1.2)),
        child: Row(children: [
          Icon(filterIcon, color: filterColor, size: 25), const SizedBox(width: 9),
          Text(birdFilter.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.4)),
          const Spacer(), Text('$count EJEMPLARES', style: const TextStyle(color: muted, fontSize: 10)),
        ])),
      const SizedBox(height: 8),
      if (visibleBirds.isEmpty) _Empty(birdFilter == 'Pichones'
        ? 'No hay pichones menores de nueve meses registrados.'
        : 'Todavía no hay ejemplares en este grupo.'),
      if (visibleBirds.isNotEmpty) _groupCard(birdFilter, visibleBirds),
    ]);
  }

  Widget _birdCategoryPage(String sex) {
    final group = sex == 'Pichones'
        ? birds.where((b) => _isChick(b)).toList()
        : birds.where((b) => b['sex'] == sex && !_isChick(b)).toList();
    final color = sex == 'Macho' ? const Color(0xFF168CFF)
        : sex == 'Hembra' ? const Color(0xFFFF72B6) : const Color(0xFFFFD34E);
    return ListView(padding: const EdgeInsets.all(14), children: [
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(
        color: panel, borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(.55))),
        child: Row(children: [
          Icon(sex == 'Macho' ? Icons.male : sex == 'Hembra' ? Icons.female : Icons.egg_alt,
            color: color, size: 28),
          const SizedBox(width: 10),
          Expanded(child: Text('${group.length} ejemplares registrados',
            style: const TextStyle(fontWeight: FontWeight.w800))),
        ])),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _addBird, icon: const Icon(Icons.add),
        label: const Text('REGISTRAR EJEMPLAR')),
      const SizedBox(height: 10),
      if (group.isEmpty) const _Empty('Todavía no hay ejemplares en esta categoría.'),
      if (group.isNotEmpty) _groupCard(sex, group),
    ]);
  }

  Widget _sexFilterButton(String sex, IconData icon, Color color, int count) => InkWell(
    onTap: () {
      setState(() => birdFilter = sex);
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(
        appBar: AppBar(title: Text(sex == 'Pichones' ? 'PICHONES' : '${sex.toUpperCase()}S')),
        body: _birdCategoryPage(sex),
      )));
    },
    borderRadius: BorderRadius.circular(15),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: birdFilter == sex ? color.withOpacity(.18) : panel,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: birdFilter == sex ? color : color.withOpacity(.35),
          width: birdFilter == sex ? 2 : 1),
      ),
      child: Row(children: [
        Container(width: 42, height: 42,
          decoration: BoxDecoration(color: color.withOpacity(.16), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 25)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(sex == 'Pichones' ? 'PICHONES' : sex.toUpperCase() + 'S',
            style: TextStyle(color: color, fontWeight: FontWeight.w900, letterSpacing: .7, fontSize: 12)),
          const SizedBox(height: 3),
          Text('$count ejemplares', style: const TextStyle(color: muted, fontSize: 10)),
        ])),
        Icon(birdFilter == sex ? Icons.check_circle : Icons.chevron_right,
          color: birdFilter == sex ? color : muted, size: 20),
      ]),
    ),
  );

  Widget _groupCard(String sex, List<Map<String,dynamic>> group) => Card(
    child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(sex.toUpperCase(), style: const TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const Spacer(), Text('${group.length} EJEMPLARES', style: const TextStyle(color: muted, fontSize: 10)),
        ]),
        const Divider(color: Color(0xFF293B47)),
        for (final b in group)
          ListTile(contentPadding: EdgeInsets.zero, leading: _photo(b['photo']),
            title: Text(birdLabel(b), style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Color: ${b['color'] ?? '—'}  ·  Nacimiento: ${b['birth'] ?? '—'}',
              style: const TextStyle(color: muted, fontSize: 11)),
            trailing: const Icon(Icons.chevron_right, color: aqua),
            onTap: () => _birdDetail(b)),
      ],
    )),
  );

  Future<void> _showPhoto(String path) async {
    if (!File(path).existsSync() || !mounted) return;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(.96),
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(child: Stack(children: [
          Positioned.fill(
            child: Center(child: InteractiveViewer(
              minScale: 0.7, maxScale: 5,
              child: Image.file(File(path), fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: muted, size: 48)),
            )),
          ),
          Positioned(top: 8, right: 8, child: IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: panel2),
            tooltip: 'Cerrar fotografía',
            onPressed: () => Navigator.pop(ctx),
            icon: const Icon(Icons.close, color: Colors.white),
          )),
        ])),
      ),
    );
  }

  Widget _photo(String? path) {
    final exists = path != null && path.isNotEmpty && File(path).existsSync();
    return GestureDetector(
      onTap: exists ? () => _showPhoto(path!) : null,
      child: Container(width: 48, height: 48,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
          color: panel2, border: Border.all(color: gold.withOpacity(.35)),
          image: exists ? DecorationImage(image: FileImage(File(path!)), fit: BoxFit.cover) : null),
        child: exists ? null : const Icon(Icons.pets, color: gold)),
    );
  }

  Widget _photoPreview(String? path, {double height = 110, double? width}) {
    final exists = path != null && path.isNotEmpty && File(path).existsSync();
    if (!exists) return const SizedBox.shrink();
    return GestureDetector(
      onTap: () => _showPhoto(path!),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(File(path!), height: height, width: width,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: muted)),
      ),
    );
  }

  Future<void> _addBird() async {
    final ring=TextEditingController(), name=TextEditingController(), color=TextEditingController(),
      birth=TextEditingController(), origin=TextEditingController(), notes=TextEditingController();
    String sex='Sin especificar', father='', mother='', photo='';
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
      backgroundColor: panel, title: const Text('Registrar paloma'),
      content: SizedBox(width:380,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        OutlinedButton.icon(onPressed:()async{final p=await choosePhoto();if(p!=null)setD(()=>photo=p);},
          icon:const Icon(Icons.photo,color:aqua),label:Text(photo.isEmpty?'Añadir foto':'Foto guardada')),
        _field(ring,'Anilla (opcional)'),_field(name,'Nombre'),
        DropdownButtonFormField<String>(value:sex,decoration:const InputDecoration(labelText:'Sexo'),
          items:['Macho','Hembra','Sin especificar'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),
          onChanged:(v)=>setD(()=>sex=v!)),
        _field(color,'Color / variedad'),_field(birth,'Fecha de nacimiento (AAAA-MM-DD)'),_field(origin,'Procedencia'),
        DropdownButtonFormField<String>(value:father,decoration:const InputDecoration(labelText:'Padre'),
          items:[const DropdownMenuItem(value:'',child:Text('No especificado')),...birds.map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b))))],
          onChanged:(v)=>setD(()=>father=v??'')),
        DropdownButtonFormField<String>(value:mother,decoration:const InputDecoration(labelText:'Madre'),
          items:[const DropdownMenuItem(value:'',child:Text('No especificado')),...birds.map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b))))],
          onChanged:(v)=>setD(()=>mother=v??'')),
        _field(notes,'Observaciones',max:2)
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()async{
          final newRing = ring.text.trim();
          if(newRing.isNotEmpty && birds.any((b)=>(b['ring'] ?? '').toString().trim()==newRing)){snack('Esa anilla ya está registrada');return;}
          data['birds'].add({'id':id(),'ring':ring.text.trim(),'name':name.text.trim(),'sex':sex,
            'color':color.text,'birth':birth.text,'origin':origin.text,'notes':notes.text,
            'father':father,'mother':mother,'photo':photo});
          await _save();if(ctx.mounted)Navigator.pop(ctx);
        },child:const Text('Guardar'))],
    )));
  }


  Future<void> _editBird(Map<String,dynamic> b) async {
    final ring = TextEditingController(text: (b['ring'] ?? '').toString());
    final name = TextEditingController(text: (b['name'] ?? '').toString());
    final color = TextEditingController(text: (b['color'] ?? '').toString());
    final birth = TextEditingController(text: (b['birth'] ?? '').toString());
    final origin = TextEditingController(text: (b['origin'] ?? '').toString());
    final notes = TextEditingController(text: (b['notes'] ?? '').toString());

    String sex = ['Macho', 'Hembra', 'Sin especificar'].contains(b['sex'])
        ? b['sex'].toString() : 'Sin especificar';
    final otherBirds = birds.where((x) => x['id'] != b['id']).toList();
    String father = otherBirds.any((x) => x['id'] == b['father'])
        ? b['father'].toString() : '';
    String mother = otherBirds.any((x) => x['id'] == b['mother'])
        ? b['mother'].toString() : '';
    String photo = (b['photo'] ?? '').toString();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: panel,
          title: const Text('Editar ficha de paloma'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final selected = await choosePhoto();
                      if (selected != null) setD(() => photo = selected);
                    },
                    icon: const Icon(Icons.photo_camera, color: aqua),
                    label: Text(photo.isEmpty ? 'Añadir foto' : 'Cambiar fotografía'),
                  ),
                  if (photo.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: _photoPreview(photo, height: 110, width: 140),
                    ),
                  _field(ring, 'Anilla (opcional)'),
                  _field(name, 'Nombre'),
                  DropdownButtonFormField<String>(
                    value: sex,
                    decoration: const InputDecoration(labelText: 'Sexo'),
                    items: ['Macho', 'Hembra', 'Sin especificar']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setD(() => sex = v ?? 'Sin especificar'),
                  ),
                  _field(color, 'Color / variedad'),
                  _field(birth, 'Fecha de nacimiento (AAAA-MM-DD)'),
                  _field(origin, 'Procedencia'),
                  DropdownButtonFormField<String>(
                    value: father,
                    decoration: const InputDecoration(labelText: 'Padre'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('No especificado')),
                      ...otherBirds.map((x) => DropdownMenuItem(
                        value: x['id'].toString(), child: Text(birdLabel(x)),
                      )),
                    ],
                    onChanged: (v) => setD(() => father = v ?? ''),
                  ),
                  DropdownButtonFormField<String>(
                    value: mother,
                    decoration: const InputDecoration(labelText: 'Madre'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('No especificado')),
                      ...otherBirds.map((x) => DropdownMenuItem(
                        value: x['id'].toString(), child: Text(birdLabel(x)),
                      )),
                    ],
                    onChanged: (v) => setD(() => mother = v ?? ''),
                  ),
                  _field(notes, 'Observaciones', max: 3),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final newRing = ring.text.trim();
                if (newRing.isNotEmpty && birds.any((x) =>
                    x['id'] != b['id'] && (x['ring'] ?? '').toString().trim() == newRing)) {
                  snack('Esa anilla ya está registrada');
                  return;
                }
                // Actualiza el mismo registro: conserva su ID y las capturas vinculadas.
                b['ring'] = newRing;
                b['name'] = name.text.trim();
                b['sex'] = sex;
                b['color'] = color.text.trim();
                b['birth'] = birth.text.trim();
                b['origin'] = origin.text.trim();
                b['father'] = father;
                b['mother'] = mother;
                b['notes'] = notes.text.trim();
                b['photo'] = photo;
                await _save();
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) snack('Ficha actualizada correctamente');
              },
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar cambios'),
            ),
          ],
        ),
      ),
    );

    ring.dispose();
    name.dispose();
    color.dispose();
    birth.dispose();
    origin.dispose();
    notes.dispose();
  }

  Widget _detailChip(String label, dynamic value) => Container(
    padding: const EdgeInsets.symmetric(horizontal:10, vertical:7),
    decoration: BoxDecoration(color:panel2,borderRadius:BorderRadius.circular(10),
      border:Border.all(color:aqua.withOpacity(.2))),
    child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label.toUpperCase(),style:const TextStyle(color:muted,fontSize:8,fontWeight:FontWeight.w800)),
      Text((value==null||value.toString().trim().isEmpty)?'—':value.toString(),
        style:const TextStyle(fontSize:10,fontWeight:FontWeight.w700)),
    ]),
  );

  Widget _pedigreePersonCard(String label, Map<String,dynamic>? bird) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color:panel2,borderRadius:BorderRadius.circular(13),
        border:Border.all(color:gold.withOpacity(.24))),
      child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(label.toUpperCase(),style:const TextStyle(color:gold,fontSize:9,fontWeight:FontWeight.w900,letterSpacing:.5)),
        const SizedBox(height:6),
        Text(bird == null ? 'No registrado' : birdLabel(bird),
          style:TextStyle(color:bird == null ? muted : Colors.white,fontSize:11,fontWeight:FontWeight.w800)),
        if (bird != null)
          Text('${bird['sex'] ?? 'Sexo —'} · ${bird['color'] ?? 'Color —'}',
            style:const TextStyle(color:muted,fontSize:9)),
      ]),
    ),
  );

  Widget _pedigreeSection(Map<String,dynamic> bird) {
    final father = birdById(bird['father']?.toString());
    final mother = birdById(bird['mother']?.toString());
    final descendants = birds.where((x) =>
      x['father'] == bird['id'] || x['mother'] == bird['id']).toList();
    return Card(child:Padding(padding:const EdgeInsets.all(13),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Row(children:[
          Icon(Icons.account_tree_rounded,color:gold),SizedBox(width:8),
          Text('PEDIGRÍ DEL EJEMPLAR',style:TextStyle(color:gold,fontWeight:FontWeight.w900,letterSpacing:.7)),
        ]),
        const SizedBox(height:12),
        const Text('GENERACIÓN 1 · PADRES',style:TextStyle(color:aqua,fontSize:10,fontWeight:FontWeight.w900)),
        const SizedBox(height:7),
        Row(children:[
          _pedigreePersonCard('Padre',father),const SizedBox(width:7),
          _pedigreePersonCard('Madre',mother),
        ]),
        const SizedBox(height:13),
        const Text('GENERACIÓN 2 · ABUELOS',style:TextStyle(color:aqua,fontSize:10,fontWeight:FontWeight.w900)),
        const SizedBox(height:7),
        Row(children:[
          _pedigreePersonCard('Abuelo paterno',father == null ? null : birdById(father['father']?.toString())),
          const SizedBox(width:7),
          _pedigreePersonCard('Abuela paterna',father == null ? null : birdById(father['mother']?.toString())),
        ]),
        const SizedBox(height:7),
        Row(children:[
          _pedigreePersonCard('Abuelo materno',mother == null ? null : birdById(mother['father']?.toString())),
          const SizedBox(width:7),
          _pedigreePersonCard('Abuela materna',mother == null ? null : birdById(mother['mother']?.toString())),
        ]),
        const SizedBox(height:13),
        Row(children:[
          const Text('DESCENDENCIA',style:TextStyle(color:aqua,fontSize:10,fontWeight:FontWeight.w900)),
          const Spacer(),
          Text('${descendants.length} registrados',style:const TextStyle(color:muted,fontSize:10)),
        ]),
        if(descendants.isEmpty)
          const Padding(padding:EdgeInsets.only(top:7),child:Text('Todavía no hay descendientes vinculados.',style:TextStyle(color:muted,fontSize:11)))
        else
          for(final child in descendants)
            ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:_photo(child['photo']),
              title:Text(birdLabel(child),style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
              subtitle:Text('Hijo/a · ${child['sex'] ?? 'Sexo no indicado'}',style:const TextStyle(color:muted,fontSize:10))),
      ],
    )));
  }

  void _birdDetail(Map<String,dynamic> b) {
    final own=captures.where((c)=>c['bird']==b['id']).toList();
    showModalBottomSheet(context:context,isScrollControlled:true,backgroundColor:panel,
      builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.all(18),child:SingleChildScrollView(child:Column(
        crossAxisAlignment:CrossAxisAlignment.start, children:[
          Row(children:[
            _photo(b['photo']),const SizedBox(width:12),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(birdLabel(b),style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900)),
              Text('Anilla: ${b['ring'] ?? '—'}',style:const TextStyle(color:muted,fontSize:11)),
            ])),
          ]),
          const SizedBox(height:12),
          Wrap(spacing:7,runSpacing:7,children:[
            _detailChip('Sexo',b['sex']),
            _detailChip('Color',b['color']),
            _detailChip('Nacimiento',b['birth']),
            _detailChip('Procedencia',b['origin']),
          ]),
          if ((b['notes'] ?? '').toString().trim().isNotEmpty) ...[
            const SizedBox(height:10),
            const Text('OBSERVACIONES',style:TextStyle(color:gold,fontSize:10,fontWeight:FontWeight.w900)),
            Text(b['notes'].toString(),style:const TextStyle(color:muted,height:1.4)),
          ],
          const SizedBox(height:12),
          _pedigreeSection(b),
          const SizedBox(height:14),Text('CAPTURAS REALIZADAS: ${own.length}',
            style:const TextStyle(color:gold,fontWeight:FontWeight.bold)),
          for(final c in own) ListTile(leading:_photo(c['photo']),
            title:Text('Anilla capturada: ${c['ring']}'),
            subtitle:Text(c['date']??'',style:const TextStyle(color:muted)),
            trailing:(c['video']??'').toString().isNotEmpty
              ? IconButton(icon:const Icon(Icons.play_circle_fill,color:aqua),onPressed:()=>_playVideo(c['video']))
              : null),
          Wrap(spacing:8,runSpacing:8,children:[
            FilledButton.icon(
              onPressed:(){
                Navigator.pop(ctx);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _editBird(b);
                });
              },
              icon:const Icon(Icons.edit_outlined),
              label:const Text('Editar ficha'),
            ),
            FilledButton.tonal(
              onPressed:(){Navigator.pop(ctx);setState(()=>tab=2);_addCapture(preselected:b['id']);},
              child:const Text('Registrar captura')),
            TextButton(onPressed:()async{Navigator.pop(ctx);data['birds'].removeWhere((x)=>x['id']==b['id']);await _save();},
              child:const Text('Eliminar ficha')),
          ]),
        ],
      )))));
  }

  Widget _capturesPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _sectionTitle('Capturas','Historial de encierres por ejemplar',Icons.add_a_photo,()=>_addCapture()),
    Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(children:[
      Row(children:[
        const Icon(Icons.insights,color:aqua),const SizedBox(width:10),
        const Expanded(child:Text('TOTAL REGISTRADO',style:TextStyle(color:muted,fontSize:10,letterSpacing:1))),
        Text('${captures.length}',style:const TextStyle(fontSize:24,fontWeight:FontWeight.w900,color:gold)),
      ]),
      const Divider(color:Color(0xFF293B47),height:22),
      Row(children:[
        const Icon(Icons.calendar_month,color:Color(0xFF58B9FF)),const SizedBox(width:10),
        const Expanded(child:Text('CAPTURAS DE ESTE AÑO',style:TextStyle(color:muted,fontSize:10,letterSpacing:1))),
        Text('${captures.where((c)=>(c['date']??'').toString().startsWith(DateTime.now().year.toString())).length}',
          style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:Color(0xFF58B9FF))),
      ]),
    ]))),
    const SizedBox(height:14),
    const Text('CAPTURAS POR EJEMPLAR',style:TextStyle(color:gold,fontWeight:FontWeight.w900,fontSize:11,letterSpacing:1.5)),
    const SizedBox(height:6),
    if(birds.isEmpty) const _Empty('Registra palomas para ver sus estadísticas.'),
    for(final b in birds) ...[
      Builder(builder:(context){
        final count=captures.where((c)=>c['bird']==b['id']).length;
        return Card(child:ListTile(
          leading:_photo(b['photo']),
          title:Text(birdLabel(b),style:const TextStyle(fontWeight:FontWeight.bold)),
          subtitle:Text('$count capturas realizadas',style:const TextStyle(color:muted,fontSize:11)),
          trailing:const Icon(Icons.chevron_right,color:aqua),
          onTap:()=>_birdDetail(b),
        ));
      }),
    ],
    const SizedBox(height:12),
    const Text('TODOS LOS ENCIERRES',style:TextStyle(color:gold,fontWeight:FontWeight.w900,fontSize:11,letterSpacing:1.5)),
    const SizedBox(height:6),
    if(captures.isEmpty) const _Empty('Todavía no hay capturas registradas.'),
    for(final c in captures.reversed) Card(child:ListTile(
      leading:_photo(c['photo']),title:Text('Anilla capturada: ${c['ring']}',
        style:const TextStyle(fontWeight:FontWeight.bold)),
      subtitle:Text('${c['date']} · ${birdLabel(birdById(c['bird'])??{})}',
        style:const TextStyle(color:muted,fontSize:11)),
      trailing:Row(mainAxisSize:MainAxisSize.min,children:[
        if((c['video']??'').toString().isNotEmpty)
          IconButton(tooltip:'Reproducir vídeo',icon:const Icon(Icons.play_circle_fill,color:aqua),
            onPressed:()=>_playVideo(c['video'])),
        IconButton(icon:const Icon(Icons.delete_outline,color:muted),onPressed:()async{
          data['captures'].removeWhere((x)=>x['id']==c['id']);await _save();
        }),
      ]),
    )),
  ]);

  Future<void> _addCapture({String? preselected}) async {
    final ring=TextEditingController(),date=TextEditingController(text:DateTime.now().toIso8601String().substring(0,10));
    String bird=preselected??(birds.isNotEmpty?birds.first['id'].toString():''),photo='',video='';
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
      backgroundColor:panel,title:const Text('Registrar captura'),
      content:SizedBox(width:380,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        if(birds.isEmpty) const Text('Primero registra una paloma en Mis palomas.'),
        DropdownButtonFormField<String>(value:bird.isEmpty?null:bird,
          decoration:const InputDecoration(labelText:'Paloma que hizo el encierre'),
          items:birds.map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b)))).toList(),
          onChanged:(v)=>setD(()=>bird=v??'')),
        _field(ring,'Anilla de la paloma capturada *'),_field(date,'Fecha (AAAA-MM-DD)'),
        OutlinedButton.icon(onPressed:()async{final p=await choosePhoto();if(p!=null)setD(()=>photo=p);},
          icon:const Icon(Icons.photo,color:aqua),label:Text(photo.isEmpty?'Foto de la paloma capturada':'Foto guardada en el teléfono')),
        if(photo.isNotEmpty) Padding(padding:const EdgeInsets.all(8),
          child:_photoPreview(photo,height:100)),
        OutlinedButton.icon(onPressed:()async{final p=await chooseVideo();if(p!=null)setD(()=>video=p);},
          icon:const Icon(Icons.videocam,color:aqua),label:Text(video.isEmpty?'Vídeo del encierre (máx. 30 s)':'Vídeo guardado · tocar para vista previa')),
        if(video.isNotEmpty) TextButton.icon(onPressed:()=>_playVideo(video),
          icon:const Icon(Icons.play_arrow,color:gold),label:const Text('Probar vídeo')),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()async{
          if(bird.isEmpty||ring.text.trim().isEmpty||photo.isEmpty){
            snack('Selecciona la paloma y añade foto y anilla');return;
          }
          data['captures'].add({'id':id(),'bird':bird,'ring':ring.text.trim(),
            'date':date.text,'photo':photo,'video':video});
          await _save();if(ctx.mounted)Navigator.pop(ctx);
        },child:const Text('Guardar captura'))],
    )));
  }

  Future<void> _playVideo(String? path) async {
    if(path==null||path.isEmpty||!File(path).existsSync()){
      snack('No se encuentra el vídeo guardado.');return;
    }
    if(!mounted)return;
    await showDialog(context:context,builder:(ctx)=>Dialog(
      backgroundColor:panel,child:Padding(padding:const EdgeInsets.all(12),
        child:VideoPlayback(path:path)),
    ));
  }

  Widget _breedingPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _sectionTitle('PAREJAS','Parejas conformadas y reproducción',Icons.favorite,_addPair),
    if(pairs.isEmpty) const _Empty('Registra una pareja para comenzar.'),
    for(final p in pairs) Builder(builder: (context) {
      final male = birdById(p['male']);
      final female = birdById(p['female']);
      return Card(child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openPairDetail(p),
        child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          Row(children: [
            Expanded(child: Column(children: [
              _photoPreview(male?['photo'], height: 88, width: 100),
              const SizedBox(height: 5),
              Text(male == null ? 'Macho no disponible' : birdLabel(male),
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
              const Text('MACHO', style: TextStyle(color: Color(0xFF168CFF), fontSize: 10)),
            ])),
            const Icon(Icons.favorite, color: gold, size: 25),
            Expanded(child: Column(children: [
              _photoPreview(female?['photo'], height: 88, width: 100),
              const SizedBox(height: 5),
              Text(female == null ? 'Hembra no disponible' : birdLabel(female),
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
              const Text('HEMBRA', style: TextStyle(color: Color(0xFFFF72B6), fontSize: 10)),
            ])),
          ]),
          const SizedBox(height: 8),
          Text('Desde: ${p['date'] ?? '—'}', style: const TextStyle(color: muted, fontSize: 11)),
          Row(children: [
            Expanded(child: Text('Toca para ver fichas y pedigrí', style: const TextStyle(color: muted, fontSize: 10))),
            TextButton(onPressed: () => _addChick(p), child: const Text('Registrar pichón')),
            const Icon(Icons.chevron_right, color: aqua),
          ]),
        ])),
      ));
    }),
  ]);

  void _openPairDetail(Map<String,dynamic> pair) {
    final male = birdById(pair['male']);
    final female = birdById(pair['female']);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(
      appBar: AppBar(title: const Text('DETALLE DE LA PAREJA')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        _pairBirdDetail(male, 'MACHO', 'Padre', 'Madre'),
        const SizedBox(height: 14),
        _pairBirdDetail(female, 'HEMBRA', 'Padre', 'Madre'),
        const SizedBox(height: 14),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('REPRODUCCIÓN', style: TextStyle(color: gold, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('Fecha de anidamiento: ${pair['date'] ?? '—'}'),
            if ((pair['notes'] ?? '').toString().isNotEmpty) Text('Notas: ${pair['notes']}'),
            const SizedBox(height: 8),
            FilledButton.icon(onPressed: () => _addChick(pair),
              icon: const Icon(Icons.egg_alt), label: const Text('REGISTRAR PICHÓN')),
          ],
        ))),
      ]),
    )));
  }

  Widget _pairBirdDetail(Map<String,dynamic>? bird, String sex, String fatherLabel, String motherLabel) {
    if (bird == null) return const _Empty('No se encontró este ejemplar.');
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(sex, style: const TextStyle(color: gold, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Center(child: _photoPreview(bird['photo'], height: 170, width: 220)),
        const SizedBox(height: 8),
        Text(birdLabel(bird), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        Text('Anilla: ${bird['ring'] ?? '—'} · Color: ${bird['color'] ?? '—'}'),
        Text('Nacimiento: ${bird['birth'] ?? '—'} · Procedencia: ${bird['origin'] ?? '—'}'),
        const Divider(height: 22),
        const Text('PEDIGRÍ · ASCENDENCIA', style: TextStyle(color: aqua, fontWeight: FontWeight.w900)),
        _ancestor(bird['father'], fatherLabel, 0),
        _ancestor(bird['mother'], motherLabel, 0),
      ],
    )));
  }

  Future<void> _addPair() async {
    String male='',female='';
    final date=TextEditingController(text:DateTime.now().toIso8601String().substring(0,10)),notes=TextEditingController();
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
      backgroundColor:panel,title:const Text('Registrar pareja'),
      content:SizedBox(width:360,child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:male.isEmpty?null:male,decoration:const InputDecoration(labelText:'Macho'),
          items:birds.where((b)=>b['sex']!='Hembra').map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b)))).toList(),
          onChanged:(v)=>setD(()=>male=v??'')),
        DropdownButtonFormField<String>(value:female.isEmpty?null:female,decoration:const InputDecoration(labelText:'Hembra'),
          items:birds.where((b)=>b['sex']!='Macho').map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b)))).toList(),
          onChanged:(v)=>setD(()=>female=v??'')),
        _field(date,'Fecha en que se echaron juntos'),_field(notes,'Observaciones'),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()async{if(male.isEmpty||female.isEmpty||male==female){snack('Selecciona macho y hembra');return;}
          data['pairs'].add({'id':id(),'male':male,'female':female,'date':date.text,'notes':notes.text});
          await _save();if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Guardar'))],
    )));
  }

  Future<void> _addChick(Map p) async {
    final ring=TextEditingController(),name=TextEditingController(),birth=TextEditingController();
    String sex='Sin especificar',photo='';
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
      backgroundColor:panel,title:const Text('Registrar pichón'),
      content:SizedBox(width:360,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        OutlinedButton.icon(onPressed:()async{final x=await choosePhoto();if(x!=null)setD(()=>photo=x);},
          icon:const Icon(Icons.photo,color:aqua),label:Text(photo.isEmpty?'Foto (opcional)':'Foto guardada')),
        _field(ring,'Anilla (opcional)'),_field(name,'Nombre'),_field(birth,'Fecha de nacimiento'),
        DropdownButtonFormField<String>(value:sex,items:['Macho','Hembra','Sin especificar'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),
          onChanged:(v)=>setD(()=>sex=v!)),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()async{final newRing=ring.text.trim();
          if(newRing.isNotEmpty && birds.any((b)=>(b['ring']??'').toString().trim()==newRing)){snack('Anilla ya registrada');return;}
          data['birds'].add({'id':id(),'ring':ring.text.trim(),'name':name.text,'sex':sex,
            'birth':birth.text,'father':p['male'],'mother':p['female'],'photo':photo,
            'stage':'Pichón','isChick':true,
            'color':'','origin':'','notes':''});
          await _save();if(ctx.mounted)Navigator.pop(ctx);snack('Pichón añadido con sus padres vinculados.');
        },child:const Text('Guardar pichón'))],
    )));
  }

  Widget _treePage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _sectionTitle('Árbol genealógico','Padres, abuelos y descendientes',Icons.account_tree,()=>setState(()=>tab=1),button:'Ver palomas'),
    if(birds.isEmpty) const _Empty('Registra palomas y sus padres para construir el árbol.'),
    for(final b in birds) Card(child:ExpansionTile(
      title:Text(birdLabel(b),style:const TextStyle(fontWeight:FontWeight.bold)),
      subtitle:const Text('Ascendencia y descendientes',style:TextStyle(color:muted)),
      children:[
        _ancestor(b['father'],'Padre',0),_ancestor(b['mother'],'Madre',0),
        for(final child in birds.where((x)=>x['father']==b['id']||x['mother']==b['id']))
          ListTile(leading:const Icon(Icons.south,color:aqua),title:Text('Descendiente: ${birdLabel(child)}')),
      ],
    )),
  ]);
  Widget _ancestor(String? bid,String label,int depth){
    final b=birdById(bid);if(b==null)return ListTile(dense:true,title:Text('$label: No registrado',style:const TextStyle(color:muted)));
    return Padding(padding:EdgeInsets.only(left:depth*12.0),child:ExpansionTile(
      tilePadding:const EdgeInsets.only(left:8),
      title:Text('$label: ${birdLabel(b)}'),
      children:depth<2?[_ancestor(b['father'],'Abuelo',depth+1),_ancestor(b['mother'],'Abuela',depth+1)]:[],
    ));
  }

  Widget _agendaPage() {
    final year = selectedAgendaDate.year;
    final month = selectedAgendaDate.month;
    final first = DateTime(year, month, 1);
    final days = DateUtils.getDaysInMonth(year, month);
    final offset = first.weekday - 1;
    final selectedKey = _agendaDateKey(selectedAgendaDate);
    final dayItems = agenda.where((a) => a['date'] == selectedKey).toList()
      ..sort((a,b) => (a['time'] ?? '').toString().compareTo((b['time'] ?? '').toString()));
    final upcoming = agenda.where((a) => (a['date'] ?? '').toString().compareTo(_agendaDateKey(DateTime.now())) >= 0 && a['done'] != true).toList()
      ..sort((a,b) => '${a['date']} ${a['time']}'.compareTo('${b['date']} ${b['time']}'));
    return ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 100), children: [
      _sectionTitle('ALARMAS', 'Todas las alarmas y recordatorios del palomar', Icons.alarm_rounded, _addAgendaItem, button: 'Nueva alarma'),
      Card(child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('CONFIGURACIÓN DE ALARMAS', style: TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: .8)),
        const SizedBox(height: 6),
        const Text('Android 9 a 11 programa alarmas exactas sin permiso especial. En Android 12 o superior puedes permitir alarmas exactas; si no, TEAM CERRAO utilizará avisos programados no exactos.', style: TextStyle(color: muted, fontSize: 11, height: 1.4)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(onPressed: () async {
            final exact = await _requestAlarmPermissions();
            snack(exact ? 'Permisos de notificación y alarmas exactas revisados.' : 'Se usarán alarmas no exactas si Android no concede el permiso especial.');
          }, icon: const Icon(Icons.settings_suggest, color: aqua), label: const Text('CONFIGURAR PERMISOS')),
          OutlinedButton.icon(onPressed: _testAlarmSound, icon: const Icon(Icons.volume_up_rounded, color: aqua), label: const Text('PROBAR SONIDO')),
        ]),
      ]))),
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(
        color: panel, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: aqua.withOpacity(.35))),
        child: Column(children: [
          Row(children: [
            IconButton(onPressed: () => setState(() => selectedAgendaDate = DateTime(year, month-1, 1)), icon: const Icon(Icons.chevron_left, color: gold)),
            Expanded(child: Text('${_monthName(month).toUpperCase()} $year', textAlign: TextAlign.center,
              style: const TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: 1.5))),
            IconButton(onPressed: () => setState(() => selectedAgendaDate = DateTime(year, month+1, 1)), icon: const Icon(Icons.chevron_right, color: gold)),
          ]),
          Row(children: [
            for (final d in ['L','M','X','J','V','S','D']) Expanded(child: Center(child: Text(d, style: const TextStyle(color: muted, fontWeight: FontWeight.bold)))),
          ]),
          const SizedBox(height: 7),
          for (int row=0; row<((offset+days+6)~/7); row++) Row(children: [
            for (int col=0; col<7; col++) Builder(builder: (context) {
              final day = row*7+col-offset+1;
              if (day<1 || day>days) return const Expanded(child: SizedBox(height:42));
              final date = DateTime(year,month,day);
              final key = _agendaDateKey(date);
              final has = agenda.any((a)=>a['date']==key && a['done']!=true);
              final chosen = key==selectedKey;
              final today = key==_agendaDateKey(DateTime.now());
              return Expanded(child: InkWell(onTap: ()=>setState(()=>selectedAgendaDate=date), child: Container(
                height:42, margin:const EdgeInsets.all(2), decoration:BoxDecoration(
                  color:chosen?aqua.withOpacity(.22):Colors.transparent,
                  borderRadius:BorderRadius.circular(11),
                  border:Border.all(color:chosen?aqua:(today?gold.withOpacity(.7):Colors.transparent))),
                child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                  Text('$day',style:TextStyle(color:chosen?aqua:Colors.white,fontWeight:chosen?FontWeight.w900:FontWeight.normal)),
                  if(has) Container(width:5,height:5,decoration:const BoxDecoration(color:gold,shape:BoxShape.circle)),
                ]),
              )));
            }),
          ]),
        ])),
      const SizedBox(height:16),
      Text('ACTIVIDADES · ${selectedAgendaDate.day.toString().padLeft(2,'0')}/${month.toString().padLeft(2,'0')}/$year',
        style:const TextStyle(color:gold,fontWeight:FontWeight.w900,letterSpacing:1.1)),
      const SizedBox(height:8),
      if(dayItems.isEmpty) const _Empty('No tienes notas para esta fecha. Pulsa “Nueva nota” para apuntar algo.'),
      for(final a in dayItems) _agendaCard(a),
      const SizedBox(height:16),
      const Text('PRÓXIMOS RECORDATORIOS',style:TextStyle(color:gold,fontWeight:FontWeight.w900,letterSpacing:1.1)),
      const SizedBox(height:8),
      if(upcoming.isEmpty) const _Empty('No hay actividades pendientes.'),
      for(final a in upcoming.take(8)) _agendaCard(a),
    ]);
  }

  String _agendaDateKey(DateTime d) => '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  String _monthName(int m) => const ['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'][m-1];

  Widget _agendaCard(Map<String,dynamic> a) => Card(child:ListTile(
    leading:Icon(a['done']==true?Icons.check_circle:((a['alarm']==true)?Icons.alarm:Icons.sticky_note_2),color:a['done']==true?aqua:gold),
    title:Text(a['title']??'Nota',style:const TextStyle(fontWeight:FontWeight.w800)),
    subtitle:Text('${a['date']??''} · ${a['time']??'Sin hora'}${(a['notes']??'').toString().isEmpty?'':'\n${a['notes']}'}',style:const TextStyle(color:muted,fontSize:11)),
    isThreeLine:(a['notes']??'').toString().isNotEmpty,
    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        tooltip: a['done'] == true ? 'Marcar pendiente' : 'Marcar realizada',
        icon: Icon(a['done'] == true ? Icons.check_circle : Icons.circle_outlined,
          color: aqua),
        onPressed: () async {
          a['done'] = !(a['done'] == true);
          if (a['done'] == true) {
            await notifications.cancel(_agendaNotificationId(a));
          } else {
            try { await _scheduleAgendaAlarm(a); }
            catch (e) { snack('No se pudo reactivar la alarma: $e'); }
          }
          await _save();
        },
      ),
      IconButton(
        tooltip: 'Eliminar recordatorio',
        icon: const Icon(Icons.delete_outline, color: Color(0xFFFF7777)),
        onPressed: () => _deleteAgendaItem(a),
      ),
    ]),
  ));

  Future<void> _deleteAgendaItem(Map<String,dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panel,
        title: const Text('Eliminar recordatorio'),
        content: Text('¿Quieres borrar "${item['title'] ?? 'esta actividad'}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB83A45)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await notifications.cancel(_agendaNotificationId(item));
    data['agenda'] = List<Map<String,dynamic>>.from(data['agenda'] ?? [])
      ..removeWhere((x) => x['id'].toString() == item['id'].toString());
    await LocalData.save(data);
    if (mounted) setState(() {});
    if (mounted) snack('Recordatorio eliminado.');
  }

  Future<void> _addAgendaItem() async {
    final title=TextEditingController(),notes=TextEditingController();
    DateTime date=selectedAgendaDate; TimeOfDay time=TimeOfDay.now(); bool alarm=true;
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
      backgroundColor:panel,title:const Text('Nueva nota / recordatorio'),
      content:SizedBox(width:360,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        _field(title,'Título o actividad'),
        ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.calendar_month,color:gold),title:Text(_agendaDateKey(date)),subtitle:const Text('Fecha'),onTap:()async{final d=await showDatePicker(context:ctx,initialDate:date,firstDate:DateTime(2020),lastDate:DateTime(2100));if(d!=null)setD(()=>date=d);}),
        ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.access_time,color:aqua),title:Text(time.format(ctx)),subtitle:const Text('Hora de la alarma'),onTap:()async{final t=await showTimePicker(context:ctx,initialTime:time);if(t!=null)setD(()=>time=t);}),
        _field(notes,'Notas / detalles',max:3),
        SwitchListTile(contentPadding:EdgeInsets.zero,value:alarm,activeColor:aqua,title:const Text('Activar alarma'),subtitle:const Text('Aviso en el teléfono a la fecha y hora elegidas'),onChanged:(v)=>setD(()=>alarm=v),),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()async{
          if(title.text.trim().isEmpty){snack('Escribe un título para la nota.');return;}
          final idValue=id(); final dateKey=_agendaDateKey(date); final timeText='${time.hour.toString().padLeft(2,'0')}:${time.minute.toString().padLeft(2,'0')}';
          final item=<String,dynamic>{'id':idValue,'title':title.text.trim(),'date':dateKey,'time':timeText,'notes':notes.text.trim(),'alarm':alarm,'done':false};
          data['agenda'].add(item); await _save();
          if (alarm) {
            try {
              final exactGranted = await _requestAlarmPermissions();
              if (!exactGranted) throw Exception('Permite las alarmas exactas desde los ajustes de Android.');
              await _scheduleAgendaAlarm(item);
              snack('Alarma programada correctamente.');
            } catch(e) {
              snack('La nota se guardó, pero la alarma no quedó activa: $e');
            }
          }
          if(ctx.mounted)Navigator.pop(ctx); setState(()=>selectedAgendaDate=date);
        },child:const Text('Guardar'))],
    )));
  }

  Widget _statsPage() {
    final year = DateTime.now().year.toString();
    final current = captures.where((c) => (c['date'] ?? '').toString().startsWith(year)).toList();
    final counts = <String,int>{};
    for (final b in birds) {
      counts[birdLabel(b)] = captures.where((c) => c['bird'] == b['id']).length;
    }
    final best = counts.values.isEmpty ? 0 : counts.values.reduce((a,b) => a > b ? a : b);
    return ListView(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(0, 12, 0, 12), children: [
      _sectionTitle('ESTADÍSTICAS', 'Rendimiento de cada ejemplar y del palomar', Icons.query_stats, () => _goTo(2), button: 'Ver capturas'),
      Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20), gradient: const LinearGradient(
          colors: [Color(0xFF18334A), Color(0xFF101820)]), border: Border.all(color: gold.withOpacity(.55))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('RESULTADO DEL PALOMAR · $year', style: const TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _stat('Capturas del año', '${current.length}', Icons.center_focus_strong, aqua)),
            const SizedBox(width: 9),
            Expanded(child: _stat('Ejemplares', '${birds.length}', Icons.pets, const Color(0xFF58B9FF))),
            const SizedBox(width: 9),
            Expanded(child: _stat('Parejas', '${pairs.length}', Icons.favorite, gold)),
          ]),
        ])),
      const SizedBox(height: 18),
      const Text('PROCESO DE CADA EJEMPLAR', style: TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
      const SizedBox(height: 8),
      if (birds.isEmpty) const _Empty('Añade palomas y registra sus capturas para ver el rendimiento.'),
      for (final b in birds) Builder(builder: (context) {
        final all = captures.where((c) => c['bird'] == b['id']).length;
        final thisYear = current.where((c) => c['bird'] == b['id']).length;
        final progress = best == 0 ? 0.0 : all / best;
        return Card(child: Padding(padding: const EdgeInsets.all(13), child: Column(children: [
          Row(children: [_photo(b['photo']), const SizedBox(width:10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(birdLabel(b), style: const TextStyle(fontWeight: FontWeight.w900)),
            Text('${b['sex'] ?? 'Sexo no indicado'} · ${b['color'] ?? 'Color no indicado'}', style: const TextStyle(color: muted, fontSize: 11)),
          ])), Text('$all', style: const TextStyle(color: gold, fontSize: 24, fontWeight: FontWeight.w900))]),
          const SizedBox(height: 10), LinearProgressIndicator(value: progress, minHeight: 7,
            backgroundColor: panel2, color: aqua, borderRadius: BorderRadius.circular(8)),
          const SizedBox(height: 7), Row(children: [
            Text('Total: $all capturas', style: const TextStyle(color: muted, fontSize: 10)),
            const Spacer(), Text('Este año: $thisYear', style: const TextStyle(color: aqua, fontSize: 10, fontWeight: FontWeight.bold)),
          ]),
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => _birdDetail(b), child: const Text('Ver ficha y proceso'))),
        ])));
      }),
    ]);
  }

  Future<void> _editPalomarSettings() async {
    final settings = Map<String,dynamic>.from(data['settings'] ?? {});
    final name = TextEditingController(text: (settings['name'] ?? 'TEAM CERRAO').toString());
    String logo = (settings['logo'] ?? '').toString();
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        backgroundColor: panel, title: const Text('Datos del palomar'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre del palomar')),
          const SizedBox(height: 12),
          if (logo.isNotEmpty && File(logo).existsSync())
            ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File(logo), height: 120, fit: BoxFit.contain))
          else const Icon(Icons.add_photo_alternate_outlined, color: gold, size: 64),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () async { final path = await choosePhoto(); if (path != null) setD(() => logo = path); },
            icon: const Icon(Icons.photo_library_outlined), label: const Text('Elegir foto del logo')),
          if (logo.isNotEmpty) TextButton.icon(onPressed: () => setD(() => logo = ''),
            icon: const Icon(Icons.delete_outline), label: const Text('Quitar logo')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () async {
            if (name.text.trim().isEmpty) { snack('Escribe el nombre del palomar.'); return; }
            data['settings'] = {'name': name.text.trim(), 'logo': logo};
            await _save(); if (ctx.mounted) Navigator.pop(ctx);
          }, child: const Text('Guardar cambios')),
        ],
      ),
    ));
  }

  void _collectMediaPaths(dynamic value, Set<String> paths) {
    if (value is Map) { for (final v in value.values) { _collectMediaPaths(v, paths); } }
    else if (value is List) { for (final v in value) { _collectMediaPaths(v, paths); } }
    else if (value is String && value.startsWith('/')) { paths.add(value); }
  }

  void _replaceBackupPath(dynamic value, String oldPath, String newPath) {
    if (value is Map) {
      for (final key in value.keys.toList()) {
        if (value[key] == oldPath) value[key] = newPath;
        else _replaceBackupPath(value[key], oldPath, newPath);
      }
    } else if (value is List) {
      for (var i = 0; i < value.length; i++) {
        if (value[i] == oldPath) value[i] = newPath;
        else _replaceBackupPath(value[i], oldPath, newPath);
      }
    }
  }

  Future<Uint8List> _createBackupZip() async {
    final root = await getApplicationDocumentsDirectory();
    final mediaRoot = Directory('${root.path}/team_cerrao');
    final snapshot = jsonDecode(jsonEncode(data));
    final paths = <String>{}; _collectMediaPaths(snapshot, paths);
    final archive = Archive(); final used = <String>{};
    for (final path in paths) {
      if (!path.startsWith(mediaRoot.path)) continue;
      final file = File(path); if (!await file.exists()) continue;
      final relative = path.substring(mediaRoot.path.length).replaceAll('\\\\', '/').replaceFirst(RegExp(r'^/'), '');
      if (used.add(relative)) {
        final bytes = await file.readAsBytes();
        archive.addFile(ArchiveFile('media/$relative', bytes.length, bytes));
      }
      _replaceBackupPath(snapshot, path, 'BACKUP_MEDIA:$relative');
    }
    final jsonBytes = utf8.encode(jsonEncode(snapshot));
    archive.addFile(ArchiveFile('team_cerrao_backup.json', jsonBytes.length, jsonBytes));
    final zipped = ZipEncoder().encode(archive);
    if (zipped == null) throw Exception('No se pudo crear el archivo ZIP.');
    return Uint8List.fromList(zipped);
  }

  Future<void> _exportBackup({bool share = false}) async {
    try {
      final bytes = await _createBackupZip();
      final fileName = 'TEAM_CERRAO_respaldo_${DateTime.now().toIso8601String().substring(0,10)}.zip';
      if (share) {
        final temp = await getTemporaryDirectory();
        final file = File('${temp.path}/$fileName');
        await file.writeAsBytes(bytes, flush: true);
        await Share.shareXFiles([XFile(file.path)], text: 'Copia de seguridad de ${palomarName}. Puedes enviarla a tu correo o guardarla en Drive.');
      } else {
        final path = await FilePicker.platform.saveFile(dialogTitle: 'Guardar copia de TEAM CERRAO',
          fileName: fileName, type: FileType.custom, allowedExtensions: ['zip'], bytes: bytes);
        if (path != null) snack('Copia exportada correctamente.');
      }
    } catch (e) { snack('No se pudo exportar la copia: $e'); }
  }

  Future<void> _importBackup() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['zip'], withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final decoded = ZipDecoder().decodeBytes(picked.files.single.bytes!);
      ArchiveFile? jsonFile;
      for (final f in decoded.files) { if (f.isFile && f.name == 'team_cerrao_backup.json') { jsonFile = f; break; } }
      if (jsonFile == null) { snack('El archivo no es una copia válida de TEAM CERRAO.'); return; }
      final imported = jsonDecode(utf8.decode(jsonFile.content as List<int>)) as Map<String,dynamic>;
      for (final key in ['birds','captures','pairs','health','agenda']) { imported.putIfAbsent(key, () => []); }
      imported.putIfAbsent('settings', () => {'name':'TEAM CERRAO','logo':''});
      final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        backgroundColor: panel, title: const Text('Restaurar copia'),
        content: const Text('La importación reemplazará los registros actuales de este teléfono. ¿Deseas continuar?'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restaurar'))],
      ));
      if (confirmed != true) return;
      final root = await getApplicationDocumentsDirectory();
      final mediaRoot = Directory('${root.path}/team_cerrao'); await mediaRoot.create(recursive: true);
      for (final file in decoded.files.where((f) => f.isFile && f.name.startsWith('media/'))) {
        final relative = file.name.substring(6);
        final target = File('${mediaRoot.path}/$relative');
        await target.parent.create(recursive: true);
        await target.writeAsBytes(file.content as List<int>, flush: true);
        _replaceBackupPath(imported, 'BACKUP_MEDIA:$relative', target.path);
      }
      await notifications.cancelAll(); data = imported; await _save();
      await _restoreAgendaAlarms(); snack('Copia restaurada correctamente.');
    } catch (e) { snack('No se pudo importar la copia: $e'); }
  }

  Widget _backupPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _sectionTitle('AJUSTES','Preferencias y herramientas del palomar',Icons.settings_rounded,_editPalomarSettings,button:'Editar'),
    Card(child: ListTile(leading: const Icon(Icons.alarm_rounded, color: gold, size: 28),
      title: const Text('ALARMAS', style: TextStyle(fontWeight: FontWeight.w900)),
      subtitle: const Text('Abrir calendario y programar alarmas del teléfono'),
      trailing: const Icon(Icons.chevron_right, color: aqua), onTap: () => _goTo(5))),
    Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('IDENTIDAD DEL PALOMAR',style:TextStyle(color:gold,fontWeight:FontWeight.w900)),
      const SizedBox(height:10),
      Row(children:[
        if(palomarLogo!=null && palomarLogo!.isNotEmpty && File(palomarLogo!).existsSync())
          ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(palomarLogo!),width:64,height:64,fit:BoxFit.cover))
        else const Icon(Icons.home_work_outlined,color:aqua,size:48),
        const SizedBox(width:12), Expanded(child:Text(palomarName,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:18))),
      ]),
      const Divider(height:24),
      const Text('COPIAS DE SEGURIDAD',style:TextStyle(color:gold,fontWeight:FontWeight.w900)),
      const SizedBox(height:8),
      Text('Palomas: ${birds.length} · Capturas: ${captures.length} · Parejas: ${pairs.length} · Notas: ${agenda.length}',style:const TextStyle(color:muted,fontSize:11)),
      const SizedBox(height:10),
      SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>_exportBackup(),icon:const Icon(Icons.file_download_outlined),label:const Text('EXPORTAR CONTENIDO'))),
      const SizedBox(height:8),
      SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:_importBackup,icon:const Icon(Icons.file_upload_outlined),label:const Text('IMPORTAR CONTENIDO'))),
      const SizedBox(height:8),
      SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:()=>_exportBackup(share:true),icon:const Icon(Icons.cloud_upload_outlined),label:const Text('ENVIAR A CORREO O NUBE'))),
      const SizedBox(height:8),
      const Text('Al compartir, podrás elegir Gmail, Google Drive u otra aplicación disponible. El ZIP incluye registros, fotografías y vídeos.',style:TextStyle(color:muted,fontSize:11,height:1.4)),
    ]))),
  ]);
}

class VideoPlayback extends StatefulWidget {
  final String path;
  const VideoPlayback({super.key,required this.path});
  @override State<VideoPlayback> createState()=>_VideoPlaybackState();
}
class _VideoPlaybackState extends State<VideoPlayback> {
  late final VideoPlayerController controller;
  bool failed=false;
  @override void initState(){
    super.initState();
    controller=VideoPlayerController.file(File(widget.path))
      ..initialize().then((_){if(mounted)setState((){});}).catchError((_){if(mounted)setState(()=>failed=true);});
  }
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    if(failed)return const Padding(padding:EdgeInsets.all(24),child:Text('No se pudo abrir este vídeo.'));
    if(!controller.value.isInitialized)return const SizedBox(height:180,child:Center(child:CircularProgressIndicator(color:aqua)));
    return Column(mainAxisSize:MainAxisSize.min,children:[
      ClipRRect(borderRadius:BorderRadius.circular(12),child:AspectRatio(
        aspectRatio:controller.value.aspectRatio,child:VideoPlayer(controller))),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        IconButton(icon:Icon(controller.value.isPlaying?Icons.pause_circle:Icons.play_circle,
          color:aqua,size:38),onPressed:()=>setState(()=>controller.value.isPlaying?controller.pause():controller.play())),
        IconButton(icon:const Icon(Icons.replay,color:gold),onPressed:()=>controller.seekTo(Duration.zero)),
        IconButton(icon:const Icon(Icons.close),onPressed:()=>Navigator.pop(context)),
      ]),
      VideoProgressIndicator(controller,allowScrubbing:true,padding:const EdgeInsets.symmetric(vertical:8)),
    ]);
  }
}

Widget _field(TextEditingController c,String label,{int max=1})=>Padding(
  padding:const EdgeInsets.only(top:7),
  child:TextField(controller:c,maxLines:max,decoration:InputDecoration(labelText:label,isDense:true)));
class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);
  @override Widget build(BuildContext context)=>Card(child:Padding(
    padding:const EdgeInsets.all(24),child:Center(child:Column(children:[
      const Icon(Icons.inbox_outlined,color:gold,size:30),const SizedBox(height:8),
      Text(text,textAlign:TextAlign.center,style:const TextStyle(color:muted)),
    ]))));
}
