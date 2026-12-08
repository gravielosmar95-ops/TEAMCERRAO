import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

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
  Future<void> _load() async {
    data = await LocalData.load();
    if (mounted) setState(() => loading = false);
  }
  Future<void> _save() async { await LocalData.save(data); if (mounted) setState(() {}); }
  String id() => DateTime.now().microsecondsSinceEpoch.toString();
  String birdLabel(Map b) => '${b['name']?.toString().isNotEmpty == true ? b['name'] : 'Sin nombre'} · ${b['ring'] ?? ''}';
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

  int get _navIndex => tab == 6 ? 3 : (tab >= 0 && tab <= 2 ? tab : 0);

  void _goTo(int page) {
    if (mounted) setState(() => tab = page);
  }

  Future<void> _openQuickMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 42, height: 4,
            decoration: BoxDecoration(color: muted.withOpacity(.5),
              borderRadius: BorderRadius.circular(8))),
          const SizedBox(height: 18),
          const Text('ACCESOS RÁPIDOS', style: TextStyle(
            color: gold, fontWeight: FontWeight.w900, letterSpacing: 2)),
          const SizedBox(height: 12),
          _quickMenuTile(ctx, Icons.health_and_safety_rounded, 'Salud',
            'Tratamientos y cuidados del palomar', aqua, 5),
          _quickMenuTile(ctx, Icons.favorite_rounded, 'Parejas',
            'Reproducción y registro de pichones', gold, 3),
          _quickMenuTile(ctx, Icons.account_tree_rounded, 'Pedigree',
            'Ascendencia y descendientes', const Color(0xFF58B9FF), 4),
        ]),
      )),
    );
  }

  Widget _quickMenuTile(BuildContext ctx, IconData icon, String title,
      String subtitle, Color color, int destination) => Card(
    color: panel2,
    child: ListTile(
      leading: Container(width: 44, height: 44,
        decoration: BoxDecoration(color: color.withOpacity(.13),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(.45))),
        child: Icon(icon, color: color)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle, style: const TextStyle(color: muted, fontSize: 11)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: aqua),
      onTap: () { Navigator.pop(ctx); _goTo(destination); },
    ),
  );

  @override Widget build(BuildContext context) {
    final pages = [_dashboardPage(), _birdsPage(), _capturesPage(),
      _breedingPage(), _treePage(), _healthPage(), _backupPage(),
      _statisticsPage(), _settingsPage(), _aboutPage()];
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.hub_rounded, color: gold, size: 25),
          SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('TEAM CERRAO', style: TextStyle(fontWeight: FontWeight.w900,
              letterSpacing: 1.8, fontSize: 17)),
            Text('CONTROL DE ENCIERRE', style: TextStyle(fontSize: 9,
              color: aqua, letterSpacing: 2.1, fontWeight: FontWeight.bold)),
          ]),
        ]),
        actions: [IconButton(tooltip: 'Inicio', onPressed: () => _goTo(0),
          icon: const Icon(Icons.dashboard_customize_outlined, color: gold))],
      ),
      body: loading ? const Center(child: CircularProgressIndicator(color: aqua))
        : IndexedStack(index: tab, children: pages),
      floatingActionButton: Container(
        decoration: BoxDecoration(shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: aqua.withOpacity(.38), blurRadius: 20, spreadRadius: 2)]),
        child: FloatingActionButton(
          heroTag: 'teamCerraoQuickMenu',
          onPressed: _openQuickMenu,
          backgroundColor: gold,
          foregroundColor: bg,
          tooltip: 'Más opciones',
          child: const Icon(Icons.add_rounded, size: 32),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (v) => _goTo([0, 1, 2, 6][v]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.dashboard), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.pets_outlined), selectedIcon: Icon(Icons.pets), label: 'Palomas'),
          NavigationDestination(icon: Icon(Icons.center_focus_strong), label: 'Capturas'),
          NavigationDestination(icon: Icon(Icons.backup_outlined), label: 'Respaldo'),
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
    borderRadius: BorderRadius.circular(19),
    onTap: () => _goTo(destination),
    child: Container(
      height: 148,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF142638), Color(0xFF050A10), Color(0xFF101B29)]),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: color.withOpacity(.86), width: 1.35),
        boxShadow: [BoxShadow(color: color.withOpacity(.22), blurRadius: 17, spreadRadius: 1)],
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 54, height: 54,
          decoration: BoxDecoration(shape: BoxShape.circle,
            color: color.withOpacity(.10),
            border: Border.all(color: color.withOpacity(.75), width: 1.2),
            boxShadow: [BoxShadow(color: color.withOpacity(.20), blurRadius: 13)]),
          child: Icon(icon, color: color, size: 30)),
        const SizedBox(height: 10),
        Text(title, textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14,
            color: Colors.white, letterSpacing: .2)),
        const SizedBox(height: 3),
        Text(subtitle, textAlign: TextAlign.center, maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: muted, fontSize: 9)),
      ]),
    ),
  ));

  Widget _dashboardPage() {
    final year = DateTime.now().year.toString();
    final yearCaptures = captures.where((c) =>
      (c['date'] ?? '').toString().startsWith(year)).length;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 110), children: [
      Container(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF182B3A), Color(0xFF080D12), Color(0xFF111A25)]),
          border: Border.all(color: gold.withOpacity(.72), width: 1.25),
          boxShadow: [BoxShadow(color: aqua.withOpacity(.16), blurRadius: 26, spreadRadius: 1)],
        ),
        child: Column(children: [
          Container(width: 82, height: 82,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: const Color(0xFF0B151E),
              border: Border.all(color: gold.withOpacity(.85), width: 1.6),
              boxShadow: [BoxShadow(color: gold.withOpacity(.20), blurRadius: 20)]),
            child: const Icon(Icons.pets_rounded, size: 45, color: gold)),
          const SizedBox(height: 12),
          const Text('TEAM CERRAO', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900,
              letterSpacing: 3.0, color: gold, shadows: [Shadow(color: gold, blurRadius: 12)])),
          const SizedBox(height: 5),
          const Text('UNIÓN  •  PASIÓN  •  LEALTAD', textAlign: TextAlign.center,
            style: TextStyle(color: aqua, fontSize: 10, letterSpacing: 2.1,
              fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          Container(height: 1, color: gold.withOpacity(.38)),
          const SizedBox(height: 14),
          const Text('CENTRO DE CONTROL', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 13, letterSpacing: 2.4,
              fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Row(children: [
            _dashboardStat('PALOMAS', '${birds.length}', Icons.pets, gold, 1),
            const SizedBox(width: 8),
            _dashboardStat('CAPTURAS', '${captures.length}', Icons.center_focus_strong, aqua, 2),
            const SizedBox(width: 8),
            _dashboardStat('ESTE AÑO', '$yearCaptures', Icons.calendar_month, const Color(0xFF58B9FF), 7),
          ]),
        ]),
      ),
      const SizedBox(height: 23),
      const Text('ACCESO PRINCIPAL', textAlign: TextAlign.center,
        style: TextStyle(color: gold, fontSize: 11, letterSpacing: 2.5,
          fontWeight: FontWeight.w900)),
      const SizedBox(height: 13),
      Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _dashboardAction('Palomas', 'Fichas individuales', Icons.pets_rounded, gold, 1),
        const SizedBox(width: 11),
        _dashboardAction('Parejas', 'Reproducción', Icons.favorite_rounded, const Color(0xFFFF78A8), 3),
      ]),
      const SizedBox(height: 11),
      Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _dashboardAction('Capturas', 'Historial de encierres', Icons.center_focus_strong, aqua, 2),
        const SizedBox(width: 11),
        _dashboardAction('Estadísticas', 'Resumen por año', Icons.query_stats_rounded, const Color(0xFF58B9FF), 7),
      ]),
      const SizedBox(height: 11),
      Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _dashboardAction('Configuración', 'Opciones de la app', Icons.settings_rounded, const Color(0xFFB9A5FF), 8),
        const SizedBox(width: 11),
        _dashboardAction('Acerca de', 'TEAM CERRAO', Icons.info_outline_rounded, muted, 9),
      ]),
      const SizedBox(height: 16),
      Card(child: ListTile(
        leading: const Icon(Icons.bolt_rounded, color: gold, size: 27),
        title: const Text('Más herramientas', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Salud y Pedigree están disponibles en el botón +',
          style: TextStyle(color: muted, fontSize: 11)),
        trailing: const Icon(Icons.add_circle_outline, color: aqua),
      )),
    ]);
  }

  Widget _statisticsPage() {
    final year = DateTime.now().year.toString();
    final current = captures.where((c) => (c['date'] ?? '').toString().startsWith(year)).length;
    final males = birds.where((b) => b['sex'] == 'Macho').length;
    final females = birds.where((b) => b['sex'] == 'Hembra').length;
    return ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 28), children: [
      _sectionTitle('Estadísticas', 'Resumen general de TEAM CERRAO', Icons.query_stats_rounded,
        () => _goTo(2), button: 'Ver capturas'),
      Row(children: [
        _dashboardStat('PALOMAS', '${birds.length}', Icons.pets, gold, 1),
        const SizedBox(width: 8),
        _dashboardStat('CAPTURAS', '${captures.length}', Icons.center_focus_strong, aqua, 2),
      ]),
      const SizedBox(height: 9),
      Row(children: [
        _dashboardStat('AÑO $year', '$current', Icons.calendar_month, const Color(0xFF58B9FF), 2),
        const SizedBox(width: 8),
        _dashboardStat('PAREJAS', '${pairs.length}', Icons.favorite, const Color(0xFFFF78A8), 3),
      ]),
      const SizedBox(height: 18),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('COMPOSICIÓN DEL PALOMAR', style: TextStyle(color: gold,
            fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 11)),
          const SizedBox(height: 15),
          _stat('Machos', '$males', Icons.male, const Color(0xFF58B9FF)),
          const SizedBox(height: 9),
          _stat('Hembras', '$females', Icons.female, const Color(0xFFFF78A8)),
          const SizedBox(height: 9),
          _stat('Cuidados registrados', '${health.length}', Icons.health_and_safety, aqua),
        ]))),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: () => _goTo(2), icon: const Icon(Icons.photo_library_outlined),
        label: const Text('Abrir historial de capturas')),
    ]);
  }

  Widget _settingsPage() => ListView(padding: const EdgeInsets.all(14), children: [
    _sectionTitle('Configuración', 'Herramientas y datos de la aplicación', Icons.settings_rounded,
      () => _goTo(6), button: 'Respaldo'),
    Card(child: Column(children: [
      ListTile(leading: const Icon(Icons.backup_rounded, color: aqua),
        title: const Text('Respaldo de datos'), subtitle: const Text('Información del almacenamiento local'),
        onTap: () => _goTo(6)),
      const Divider(height: 1),
      ListTile(leading: const Icon(Icons.health_and_safety, color: gold),
        title: const Text('Salud del palomar'), subtitle: const Text('Tratamientos y cuidados'),
        onTap: () => _goTo(5)),
      const Divider(height: 1),
      ListTile(leading: const Icon(Icons.account_tree, color: Color(0xFF58B9FF)),
        title: const Text('Pedigree'), subtitle: const Text('Árbol genealógico'),
        onTap: () => _goTo(4)),
      const Divider(height: 1),
      ListTile(leading: const Icon(Icons.info_outline, color: muted),
        title: const Text('Acerca de TEAM CERRAO'), onTap: () => _goTo(9)),
    ])),
  ]);

  Widget _aboutPage() => ListView(padding: const EdgeInsets.all(18), children: [
    const SizedBox(height: 22),
    Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24), color: panel,
      border: Border.all(color: gold.withOpacity(.55))),
      child: const Column(children: [
        Icon(Icons.pets_rounded, color: gold, size: 58),
        SizedBox(height: 14),
        Text('TEAM CERRAO', style: TextStyle(color: gold, fontSize: 25,
          fontWeight: FontWeight.w900, letterSpacing: 2.5)),
        SizedBox(height: 7),
        Text('UNIÓN • PASIÓN • LEALTAD', style: TextStyle(color: aqua,
          fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.bold)),
        SizedBox(height: 20),
        Text('Aplicación para organizar el palomar, registrar encierres, administrar parejas y conservar la genealogía de cada ejemplar.',
          textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.5)),
      ])),
  ]);

  Widget _birdsPage() => ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 22), children: [
    Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF1B3541), Color(0xFF111A22), Color(0xFF171A22)]),
        border: Border.all(color: aqua.withOpacity(.28)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('CENTRO DE CONTROL', style: TextStyle(color: aqua, fontSize: 10,
          letterSpacing: 2, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        const Text('Tu palomar,\\ntodo bajo control.', style: TextStyle(fontSize: 23,
          height: 1.1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _stat('Palomas', '${birds.length}', Icons.pets, gold)),
          const SizedBox(width: 8),
          Expanded(child: _stat('Capturas', '${captures.length}', Icons.center_focus_strong, aqua)),
          const SizedBox(width: 8),
          Expanded(child: _stat('Parejas', '${pairs.length}', Icons.favorite, Colors.pinkAccent)),
        ]),
      ]),
    ),
    const SizedBox(height: 20),
    _sectionTitle('Mis palomas', 'Fichas individuales y anillas', Icons.pets, _addBird),
    if (birds.isEmpty) const _Empty('Todavía no hay palomas. Pulsa Añadir para comenzar.'),
    for (final sex in ['Macho','Hembra','Sin especificar']) ...[
      if (birds.any((b) => (b['sex'] ?? 'Sin especificar') == sex))
        _groupCard(sex, birds.where((b) => (b['sex'] ?? 'Sin especificar') == sex).toList()),
    ],
  ]);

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

  Widget _photo(String? path) {
    final exists = path != null && path.isNotEmpty && File(path).existsSync();
    return Container(width: 48, height: 48,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
        color: panel2, border: Border.all(color: gold.withOpacity(.35)),
        image: exists ? DecorationImage(image: FileImage(File(path!)), fit: BoxFit.cover) : null),
      child: exists ? null : const Icon(Icons.pets, color: gold));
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
        _field(ring,'Anilla *'),_field(name,'Nombre'),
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
          if(ring.text.trim().isEmpty){snack('La anilla es obligatoria');return;}
          if(birds.any((b)=>b['ring']==ring.text.trim())){snack('Esa anilla ya está registrada');return;}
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
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(photo), height: 110, width: 140, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: muted),
                        ),
                      ),
                    ),
                  _field(ring, 'Anilla *'),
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
                if (newRing.isEmpty) {
                  snack('La anilla es obligatoria');
                  return;
                }
                if (birds.any((x) =>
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

  void _birdDetail(Map<String,dynamic> b) {
    final own=captures.where((c)=>c['bird']==b['id']).toList();
    showModalBottomSheet(context:context,isScrollControlled:true,backgroundColor:panel,
      builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.all(18),child:SingleChildScrollView(child:Column(
        crossAxisAlignment:CrossAxisAlignment.start, children:[
          Row(children:[_photo(b['photo']),const SizedBox(width:12),Expanded(child:Text(birdLabel(b),
            style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold)))]),
          const SizedBox(height:14),
          Text('Sexo: ${b['sex']}\\nColor: ${b['color']}\\nNacimiento: ${b['birth']}\\nProcedencia: ${b['origin']}\\nPadre: ${birdLabel(birdById(b['father'])??{})}\\nMadre: ${birdLabel(birdById(b['mother'])??{})}\\n\\n${b['notes']}',
            style:const TextStyle(color:muted,height:1.5)),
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
        if(photo.isNotEmpty) Padding(padding:const EdgeInsets.all(8),child:ClipRRect(
          borderRadius:BorderRadius.circular(12),child:Image.file(File(photo),height:100,fit:BoxFit.cover))),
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
    _sectionTitle('Reproducción','Parejas y registro de pichones',Icons.favorite,_addPair),
    if(pairs.isEmpty) const _Empty('Registra una pareja para comenzar.'),
    for(final p in pairs) Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${birdLabel(birdById(p['male'])??{})} × ${birdLabel(birdById(p['female'])??{})}',
          style:const TextStyle(fontWeight:FontWeight.bold)),
        const SizedBox(height:5),Text('Juntos desde: ${p['date']}',style:const TextStyle(color:muted)),
        if((p['notes']??'').toString().isNotEmpty) Text(p['notes']),
        Align(alignment:Alignment.centerRight,child:FilledButton.tonal(
          onPressed:()=>_addChick(p),child:const Text('Registrar pichón'))),
      ],
    ))),
  ]);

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
        _field(ring,'Anilla *'),_field(name,'Nombre'),_field(birth,'Fecha de nacimiento'),
        DropdownButtonFormField<String>(value:sex,items:['Macho','Hembra','Sin especificar'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),
          onChanged:(v)=>setD(()=>sex=v!)),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()async{if(ring.text.trim().isEmpty)return;
          if(birds.any((b)=>b['ring']==ring.text.trim())){snack('Anilla ya registrada');return;}
          data['birds'].add({'id':id(),'ring':ring.text.trim(),'name':name.text,'sex':sex,
            'birth':birth.text,'father':p['male'],'mother':p['female'],'photo':photo,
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

  Widget _healthPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _sectionTitle('Salud y cuidados','Organiza las atenciones del palomar',Icons.health_and_safety,_addHealth),
    if(health.isEmpty) const _Empty('No hay cuidados registrados.'),
    for(final h in health) Card(child:ListTile(
      title:Text(h['type']??''),subtitle:Text('${h['date']} ${h['time']??''}\\n${h['bird']==''?'Todo el palomar':birdLabel(birdById(h['bird'])??{})} · ${h['product']??''}',
        style:const TextStyle(color:muted,fontSize:11)),
      isThreeLine:true,leading:Icon(h['done']==true?Icons.check_circle:Icons.schedule,
        color:h['done']==true?aqua:gold),
      trailing:PopupMenuButton<String>(onSelected:(v)async{
        if(v=='toggle')h['done']=!(h['done']==true);else data['health'].removeWhere((x)=>x['id']==h['id']);
        await _save();
      },itemBuilder:(_)=>[const PopupMenuItem(value:'toggle',child:Text('Cambiar estado')),
        const PopupMenuItem(value:'delete',child:Text('Eliminar'))]),
    )),
  ]);

  Future<void> _addHealth() async {
    final date=TextEditingController(text:DateTime.now().toIso8601String().substring(0,10)),
      time=TextEditingController(),product=TextEditingController(),notes=TextEditingController(),repeat=TextEditingController();
    String type='Desparasitación',bird='';
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
      backgroundColor:panel,title:const Text('Añadir cuidado'),
      content:SizedBox(width:360,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:type,items:['Desparasitación','Vitaminas','Vacunas','Tratamiento','Revisión','Otro'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),
          onChanged:(v)=>setD(()=>type=v!)),
        DropdownButtonFormField<String>(value:bird,decoration:const InputDecoration(labelText:'Asignar a'),
          items:[const DropdownMenuItem(value:'',child:Text('Todo el palomar')),...birds.map((b)=>DropdownMenuItem(value:b['id'].toString(),child:Text(birdLabel(b))))],
          onChanged:(v)=>setD(()=>bird=v??'')),
        _field(date,'Fecha'),_field(time,'Hora'),_field(product,'Producto / medicamento'),
        _field(repeat,'Repetir cada (días, opcional)'),_field(notes,'Notas',max:2),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()async{data['health'].add({'id':id(),'type':type,'bird':bird,
          'date':date.text,'time':time.text,'product':product.text,'repeat':repeat.text,
          'notes':notes.text,'done':false});await _save();if(ctx.mounted)Navigator.pop(ctx);},
          child:const Text('Guardar'))],
    )));
  }

  Widget _backupPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    _sectionTitle('Respaldo de datos','Protección de tus registros',Icons.backup,()=>snack('El respaldo exportable se añadirá en una siguiente mejora.'),button:'Información'),
    Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Icon(Icons.shield_outlined,color:aqua,size:30),
      const SizedBox(height:10),
      const Text('Almacenamiento local',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
      const SizedBox(height:6),
      const Text('Los registros se guardan en este teléfono. Las nuevas fotos y vídeos se copian al almacenamiento privado de TEAM CERRAO.',
        style:TextStyle(color:muted,height:1.4)),
      const Divider(height:24),
      Text('Palomas: ${birds.length}  ·  Capturas: ${captures.length}\\nParejas: ${pairs.length}  ·  Cuidados: ${health.length}',
        style:const TextStyle(color:gold,fontWeight:FontWeight.bold)),
      const SizedBox(height:10),
      const Text('Importante: antes de cambiar de teléfono, necesitaremos incorporar una función de exportación y recuperación de copias que incluya también las fotos y vídeos.',
        style:TextStyle(color:muted,fontSize:11)),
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
