import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/curriculum.dart';
import '../../models/models.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common_widgets.dart';
import '../login_screen.dart';
import 'tabs/dashboard_tab.dart';
import 'tabs/events_tab.dart';
import 'tabs/homework_tab.dart';
import 'tabs/students_tab.dart';

class TeacherHomeScreen extends StatefulWidget {
  final Kullanici kullanici;

  const TeacherHomeScreen({super.key, required this.kullanici});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _selectedIndex = 0;
  bool _isLoading = true;
  List<Ogrenci> _students = [];
  RealtimeChannel? _channel;
  late final String _branchDepartment;

  @override
  void initState() {
    super.initState();
    _branchDepartment = CurriculumData.bolumDersleri.containsKey(
      widget.kullanici.bolum,
    )
        ? widget.kullanici.bolum
        : CurriculumData.bolumDersleri.keys.first;
    _loadData();
    _channel = SupabaseService.subscribeChanges(_loadData);
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final list = await SupabaseService.fetchAllOgrenciler();
      if (!mounted) return;
      setState(() {
        _students = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showAppSnack(context, 'Veri yükleme hatası: $e', isError: true);
    }
  }

  List<Ogrenci> get _branchStudents {
    return _students
        .where((s) =>
            s.bolum.toLowerCase() == _branchDepartment.toLowerCase())
        .toList();
  }

  Future<void> _logout() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Çıkış Yap',
      message: 'Oturumu kapatmak istediğinize emin misiniz?',
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 900;
    final branchStudents = _branchStudents;

    final tabs = [
      TeacherDashboardTab(
        department: _branchDepartment,
        allStudents: branchStudents,
        onNavigateTab: (i) => setState(() => _selectedIndex = i),
      ),
      TeacherStudentsTab(
        defaultDepartment: _branchDepartment,
        students: branchStudents,
        onRefresh: _loadData,
      ),
      TeacherHomeworkTab(
        department: _branchDepartment,
        deptStudents: branchStudents,
        onRefresh: _loadData,
      ),
      TeacherEventsTab(
        department: _branchDepartment,
        deptStudents: branchStudents,
        onRefresh: _loadData,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Akademisyen • ${widget.kullanici.fullName}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              _branchDepartment,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Buluttan Yenile',
            onPressed: _loadData,
            icon: const Icon(Icons.sync),
          ),
          const ThemeToggleIconButton(),
          IconButton(
            tooltip: 'Çıkış Yap',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Genel',
                ),
                NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups),
                  label: 'Öğrenciler',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment),
                  label: 'Ödevler',
                ),
                NavigationDestination(
                  icon: Icon(Icons.event_outlined),
                  selectedIcon: Icon(Icons.event),
                  label: 'Etkinlikler',
                ),
              ],
            ),
      body: Row(
        children: [
          if (isDesktop)
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text('Genel Bakış'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups),
                  label: Text('Öğrenciler'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment),
                  label: Text('Ödevler'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.event_outlined),
                  selectedIcon: Icon(Icons.event),
                  label: Text('Etkinlikler'),
                ),
              ],
            ),
          if (isDesktop) const VerticalDivider(width: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : tabs[_selectedIndex],
          ),
        ],
      ),
    );
  }
}
