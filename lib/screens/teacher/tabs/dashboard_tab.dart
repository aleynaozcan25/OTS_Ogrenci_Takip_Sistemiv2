import 'package:material_ui/material_ui.dart';
import '../../../models/models.dart';
import '../../../widgets/common_widgets.dart';

class TeacherDashboardTab extends StatelessWidget {
  final String department;
  final List<Ogrenci> allStudents;
  final ValueChanged<int> onNavigateTab;

  const TeacherDashboardTab({
    super.key,
    required this.department,
    required this.allStudents,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final totalStudents = allStudents.length;
    final totalHomeworks =
        allStudents.fold<int>(0, (sum, s) => sum + s.odevler.length);
    final totalEvents =
        allStudents.fold<int>(0, (sum, s) => sum + s.etkinlikler.length);
    final recent = allStudents.take(10).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Genel Bakış • $department',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 700;
            final cards = [
              StatCard(
                title: 'Toplam Öğrenci',
                value: '$totalStudents',
                icon: Icons.groups,
                color: Colors.blue,
              ),
              StatCard(
                title: 'Atanan Ödev',
                value: '$totalHomeworks',
                icon: Icons.assignment,
                color: Colors.orange,
              ),
              StatCard(
                title: 'Etkinlik Kaydı',
                value: '$totalEvents',
                icon: Icons.event_available,
                color: Colors.green,
              ),
            ];
            if (wide) {
              return Row(
                children: cards
                    .map((c) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: c,
                          ),
                        ))
                    .toList(),
              );
            }
            return Column(
              children: cards
                  .map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: c,
                      ))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => onNavigateTab(1),
              icon: const Icon(Icons.person_add),
              label: const Text('Öğrenci Yönetimi'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => onNavigateTab(2),
              icon: const Icon(Icons.add_task),
              label: const Text('Ödev Tanımla / İncele'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => onNavigateTab(3),
              icon: const Icon(Icons.celebration),
              label: const Text('Seminer & Etkinlik'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Kayıtlı Öğrenciler (İlk 10)',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Henüz öğrenci kaydı bulunmuyor.')),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final s = recent[index];
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(s.ad.isNotEmpty ? s.ad[0].toUpperCase() : 'Ö'),
                  ),
                  title: Text(s.fullName),
                  subtitle: Text('${s.ogrenciNo} • ${s.bolum} • ${s.sinif}'),
                  trailing: Text(
                    '${s.odevler.length} ödev',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
