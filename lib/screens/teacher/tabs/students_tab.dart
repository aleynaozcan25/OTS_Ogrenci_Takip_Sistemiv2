import 'package:material_ui/material_ui.dart';
import '../../../data/curriculum.dart';
import '../../../models/models.dart';
import '../../../services/supabase_service.dart';
import '../../../widgets/common_widgets.dart';

class TeacherStudentsTab extends StatefulWidget {
  final String defaultDepartment;
  final List<Ogrenci> students;
  final Future<void> Function() onRefresh;

  const TeacherStudentsTab({
    super.key,
    required this.defaultDepartment,
    required this.students,
    required this.onRefresh,
  });

  @override
  State<TeacherStudentsTab> createState() => _TeacherStudentsTabState();
}

class _TeacherStudentsTabState extends State<TeacherStudentsTab> {
  String _search = '';

  List<Ogrenci> get _filtered {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return widget.students;
    return widget.students
        .where((s) =>
            s.fullName.toLowerCase().contains(q) ||
            s.ogrenciNo.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _openStudentForm([Ogrenci? existing]) async {
    final noCtrl = TextEditingController(text: existing?.ogrenciNo ?? '');
    final adCtrl = TextEditingController(text: existing?.ad ?? '');
    final soyadCtrl = TextEditingController(text: existing?.soyad ?? '');
    final bolum = widget.defaultDepartment;
    var sinif = existing?.sinif ?? CurriculumData.siniflar.first;
    bool saving = false;
    String? modalError;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  existing == null ? 'Yeni Öğrenci Ekle' : 'Öğrenciyi Düzenle',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Bölüm: $bolum',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                if (modalError != null) ...[
                  const SizedBox(height: 10),
                  InlineMessageBanner(message: modalError!),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: noCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Öğrenci No',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: adCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Ad',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: soyadCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Soyad',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: sinif,
                  decoration: const InputDecoration(
                    labelText: 'Sınıf',
                    border: OutlineInputBorder(),
                  ),
                  items: CurriculumData.siniflar
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => sinif = v);
                  },
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          if (noCtrl.text.trim().isEmpty ||
                              adCtrl.text.trim().isEmpty ||
                              soyadCtrl.text.trim().isEmpty) {
                            setModalState(() {
                              modalError =
                                  'Lütfen Öğrenci No, Ad ve Soyad alanlarını doldurun.';
                            });
                            return;
                          }
                          setModalState(() {
                            saving = true;
                            modalError = null;
                          });
                          try {
                            if (existing == null) {
                              await SupabaseService.addOgrenci(
                                ogrenciNo: noCtrl.text,
                                ad: adCtrl.text,
                                soyad: soyadCtrl.text,
                                bolum: bolum,
                                sinif: sinif,
                              );
                            } else {
                              await SupabaseService.updateOgrenci(
                                id: existing.id,
                                ogrenciNo: noCtrl.text,
                                ad: adCtrl.text,
                                soyad: soyadCtrl.text,
                                bolum: bolum,
                                sinif: sinif,
                              );
                            }
                            await widget.onRefresh();
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (mounted) {
                              showAppSnack(
                                context,
                                existing == null
                                    ? 'Yeni öğrenci eklendi.'
                                    : 'Öğrenci güncellendi.',
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setModalState(() {
                                modalError =
                                    e.toString().replaceFirst('Exception: ', '');
                              });
                            }
                          } finally {
                            if (ctx.mounted) setModalState(() => saving = false);
                          }
                        },
                  icon: const Icon(Icons.save),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(existing == null ? 'Kaydet' : 'Güncelle'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    noCtrl.dispose();
    adCtrl.dispose();
    soyadCtrl.dispose();
  }

  Future<void> _deleteStudent(Ogrenci student) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Öğrenciyi Sil',
      message:
          '${student.fullName} (${student.ogrenciNo}) kaydını silmek istediğinize emin misiniz?',
      confirmText: 'Sil',
      confirmColor: Colors.red,
    );
    if (!ok) return;
    try {
      await SupabaseService.deleteOgrenci(student.id);
      await widget.onRefresh();
      if (mounted) showAppSnack(context, 'Öğrenci silindi.');
    } catch (e) {
      if (mounted) showAppSnack(context, 'Hata: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Öğrenci ara (Ad, Soyad veya No)...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _openStudentForm(),
                icon: const Icon(Icons.person_add),
                label: const Text('Ekle'),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    '${widget.defaultDepartment} bölümünde öğrenci bulunamadı.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final s = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            s.ad.isNotEmpty ? s.ad[0].toUpperCase() : 'Ö',
                          ),
                        ),
                        title: Text('${s.fullName} (${s.ogrenciNo})'),
                        subtitle: Text('${s.bolum} • ${s.sinif}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Düzenle',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _openStudentForm(s),
                            ),
                            IconButton(
                              tooltip: 'Sil',
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                              onPressed: () => _deleteStudent(s),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
