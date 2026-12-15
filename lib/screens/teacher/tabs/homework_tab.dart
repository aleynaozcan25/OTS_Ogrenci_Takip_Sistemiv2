import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/curriculum.dart';
import '../../../models/models.dart';
import '../../../services/excel_service.dart';
import '../../../services/supabase_service.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/student_checklist_picker.dart';

class TeacherHomeworkTab extends StatefulWidget {
  final String department;
  final List<Ogrenci> deptStudents;
  final Future<void> Function() onRefresh;

  const TeacherHomeworkTab({
    super.key,
    required this.department,
    required this.deptStudents,
    required this.onRefresh,
  });

  @override
  State<TeacherHomeworkTab> createState() => _TeacherHomeworkTabState();
}

class _TeacherHomeworkTabState extends State<TeacherHomeworkTab> {
  final _dateFmt = DateFormat('dd.MM.yyyy');
  String _courseFilter = 'Tüm Dersler';
  String _sinifFilter = 'Tüm Sınıflar';
  String _titleFilter = 'Tüm Ödevler';

  List<OdevDurumu> get _allHomeworks {
    return widget.deptStudents.expand((s) => s.odevler).toList()
      ..sort((a, b) => (b.teslimTarihi ?? b.sonTeslimTarihi)
          .compareTo(a.teslimTarihi ?? a.sonTeslimTarihi));
  }

  List<OdevDurumu> get _filteredHomeworks {
    return _allHomeworks.where((h) {
      if (_courseFilter != 'Tüm Dersler' && h.dersAdi != _courseFilter) {
        return false;
      }
      if (_sinifFilter != 'Tüm Sınıflar' && h.sinif != _sinifFilter) {
        return false;
      }
      if (_titleFilter != 'Tüm Ödevler' && h.odevBasligi != _titleFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openAssignHomeworkSheet() async {
    final dersler = CurriculumData.getDersler(widget.department);
    var selectedDers = dersler.first;
    var selectedStatus = CurriculumData.odevDurumlari.first;
    var dueDate = DateTime.now().add(const Duration(days: 7));
    var selectedIds = <int>{};
    final titleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool saving = false;
    bool uploading = false;
    String? modalError;
    String? attachedFileUrl;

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
                  'Ödev Tanımla (${widget.department})',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                StudentChecklistPicker(
                  students: widget.deptStudents,
                  selectedIds: selectedIds,
                  onChanged: (next) => setModalState(() {
                    selectedIds = next;
                    modalError = null;
                  }),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedDers,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Ders',
                    border: OutlineInputBorder(),
                  ),
                  items: dersler
                      .map((d) => DropdownMenuItem(
                            value: d,
                            child: Text(d, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedDers = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ödev Başlığı',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Açıklama / Yönerge (İsteğe Bağlı)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: (uploading || saving)
                      ? null
                      : () async {
                          try {
                            final picked =
                                await FilePicker.pickFile(type: FileType.any);
                            if (picked == null) return;
                            setModalState(() {
                              uploading = true;
                              modalError = null;
                            });
                            final bytes = await picked.readAsBytes();
                            final url = await SupabaseService.uploadFileToBucket(
                              folder: 'akademisyen_dokuman',
                              fileName: picked.name,
                              bytes: bytes,
                            );
                            setModalState(() {
                              attachedFileUrl = url;
                              if (noteCtrl.text.trim().isEmpty) {
                                noteCtrl.text = 'Ek Dosya: $url';
                              } else {
                                noteCtrl.text =
                                    '${noteCtrl.text.trim()} | Ek: $url';
                              }
                            });
                          } catch (e) {
                            setModalState(() =>
                                modalError = 'Dosya yüklenemedi: $e');
                          } finally {
                            if (ctx.mounted) {
                              setModalState(() => uploading = false);
                            }
                          }
                        },
                  icon: uploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.attach_file),
                  label: Text(
                    attachedFileUrl == null
                        ? 'Ödev Dokümanı Ekle (İsteğe Bağlı)'
                        : 'Doküman Eklendi ✅',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: dueDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2032),
                    );
                    if (picked != null) {
                      setModalState(() => dueDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text('Son Teslim Tarihi: ${_dateFmt.format(dueDate)}'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  decoration: const InputDecoration(
                    labelText: 'Başlangıç Durumu',
                    border: OutlineInputBorder(),
                  ),
                  items: CurriculumData.odevDurumlari
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedStatus = v);
                  },
                ),
                if (modalError != null) ...[
                  const SizedBox(height: 12),
                  InlineMessageBanner(message: modalError!),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: (saving || uploading)
                      ? null
                      : () async {
                          if (selectedIds.isEmpty) {
                            setModalState(() {
                              modalError =
                                  'Lütfen yukarıdaki listeden en az 1 öğrenci işaretleyin.';
                            });
                            return;
                          }
                          if (titleCtrl.text.trim().isEmpty) {
                            setModalState(() {
                              modalError = 'Lütfen ödev başlığı giriniz.';
                            });
                            return;
                          }
                          setModalState(() {
                            saving = true;
                            modalError = null;
                          });
                          try {
                            await SupabaseService.addTopluOdev(
                              ogrenciIds: selectedIds.toList(),
                              dersAdi: selectedDers,
                              odevBasligi: titleCtrl.text,
                              sonTeslimTarihi: dueDate,
                              durum: selectedStatus,
                              ogretmenNotu: noteCtrl.text,
                            );
                            await widget.onRefresh();
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (mounted) {
                              showAppSnack(
                                context,
                                'Ödev ${selectedIds.length} öğrenciye tanımlandı!',
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setModalState(() => modalError = 'Kayıt hatası: $e');
                            }
                          } finally {
                            if (ctx.mounted) setModalState(() => saving = false);
                          }
                        },
                  icon: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Seçili Öğrencilere Ata'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _openEvaluationSheet(OdevDurumu odev) async {
    String initialScore = '';
    if (odev.ogretmenNotu.contains('Puan:')) {
      final after = odev.ogretmenNotu.split('Puan:').last.trim();
      initialScore = after.split(RegExp(r'[/\s\-|]')).first.trim();
    }
    final scoreCtrl = TextEditingController(text: initialScore);
    final noteCtrl = TextEditingController(text: odev.ogretmenNotu);
    var status = CurriculumData.odevDurumlari.contains(odev.durum)
        ? odev.durum
        : 'Yapıldı';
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
                  '${odev.ogrenciAdi} • ${odev.odevBasligi}',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(odev.dersAdi),
                if (odev.teslimDosyaVeyaLink.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      final target = odev.teslimDosyaVeyaLink.trim();
                      if (target.startsWith('http')) {
                        launchUrl(
                          Uri.parse(target),
                          mode: LaunchMode.externalApplication,
                        );
                      } else {
                        setModalState(() => modalError = 'Teslim: $target');
                      }
                    },
                    icon: const Icon(Icons.open_in_new),
                    label: Text(
                      'Teslimi Aç (${odev.teslimDosyaVeyaLink})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                if (modalError != null) ...[
                  const SizedBox(height: 10),
                  InlineMessageBanner(message: modalError!),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: scoreCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Puan (0-100)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(
                    labelText: 'Durum',
                    border: OutlineInputBorder(),
                  ),
                  items: CurriculumData.odevDurumlari
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => status = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Öğretmen Geri Bildirimi / Not',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                      onPressed: saving
                          ? null
                          : () async {
                              await _deleteHomework(odev);
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Sil'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                setModalState(() {
                                  saving = true;
                                  modalError = null;
                                });
                                final score = scoreCtrl.text.trim();
                                final fb = noteCtrl.text.trim();
                                final composed = score.isNotEmpty
                                    ? 'Puan: $score/100${fb.isNotEmpty ? ' - $fb' : ''}'
                                    : (fb.isNotEmpty
                                        ? fb
                                        : 'Öğretmen tarafından değerlendirildi.');

                                try {
                                  await SupabaseService.updateOdevEvaluation(
                                    id: odev.id,
                                    durum: status,
                                    ogretmenNotu: composed,
                                  );
                                  await widget.onRefresh();
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                  if (mounted) {
                                    showAppSnack(
                                      context,
                                      'Değerlendirme kaydedildi!',
                                    );
                                  }
                                } catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => modalError = 'Hata: $e');
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setModalState(() => saving = false);
                                  }
                                }
                              },
                        icon: const Icon(Icons.check),
                        label: const Text('Kaydet'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    scoreCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _deleteHomework(OdevDurumu odev) async {
    final matching = _allHomeworks
        .where((h) =>
            h.dersAdi == odev.dersAdi && h.odevBasligi == odev.odevBasligi)
        .toList();

    if (matching.length > 1) {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ödevi Kaldır'),
          content: Text(
            "'${odev.odevBasligi}' ödevi ${matching.length} öğrenciye atanmış. Nasıl silinsin?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('cancel'),
              child: const Text('İptal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('single'),
              child: Text('Sadece ${odev.ogrenciAdi}'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.of(ctx).pop('all'),
              child: Text('Tüm ${matching.length} Öğrenciden Sil'),
            ),
          ],
        ),
      );
      if (choice == 'single') {
        await SupabaseService.deleteOdev(odev.id);
      } else if (choice == 'all') {
        await SupabaseService.deleteOdevToplu(matching.map((m) => m.id).toList());
      } else {
        return;
      }
    } else {
      final ok = await showConfirmDialog(
        context,
        title: 'Ödevi Sil',
        message: "'${odev.odevBasligi}' ödevini silmek istiyor musunuz?",
        confirmText: 'Sil',
        confirmColor: Colors.red,
      );
      if (!ok) return;
      await SupabaseService.deleteOdev(odev.id);
    }

    await widget.onRefresh();
    if (mounted) showAppSnack(context, 'Ödev silindi.');
  }

  Future<void> _exportExcel() async {
    final items = _filteredHomeworks;
    if (items.isEmpty) {
      showAppSnack(context, 'Dışa aktarılacak ödev kaydı bulunamadı.');
      return;
    }

    final grouped = <String, List<OdevDurumu>>{};
    for (final item in items) {
      final key = item.dersAdi.isEmpty ? 'Ders' : item.dersAdi;
      grouped.putIfAbsent(key, () => []).add(item);
    }

    try {
      final path = await ExcelService.exportHomeworkReport(
        title: '${widget.department}_Odev_Raporu',
        groupedByCourse: grouped,
      );
      if (mounted) showAppSnack(context, 'Excel raporu hazırlandı: $path');
    } catch (e) {
      if (mounted) showAppSnack(context, 'Excel hatası: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _allHomeworks;
    final filtered = _filteredHomeworks;
    final courses = {
      'Tüm Dersler',
      ...all.map((h) => h.dersAdi),
      ...CurriculumData.getDersler(widget.department),
    }.toList();
    final titles = {
      'Tüm Ödevler',
      ...all
          .where((h) =>
              _courseFilter == 'Tüm Dersler' || h.dersAdi == _courseFilter)
          .map((h) => h.odevBasligi),
    }.toList();
    if (!titles.contains(_titleFilter)) _titleFilter = 'Tüm Ödevler';

    final deliveredCount = filtered.where((h) => h.teslimEdildiMi).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _openAssignHomeworkSheet,
                    icon: const Icon(Icons.add_task),
                    label: const Text('Yeni Toplu Ödev Ata'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _exportExcel,
                    icon: const Icon(Icons.table_view),
                    label: const Text('Excel İndir'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: _courseFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Ders',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: courses
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _courseFilter = v);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 165,
                    child: DropdownButtonFormField<String>(
                      initialValue: _sinifFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Sınıf',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: ['Tüm Sınıflar', ...CurriculumData.siniflar]
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _sinifFilter = v);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: DropdownButtonFormField<String>(
                      initialValue: _titleFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Ödev Başlığı',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: titles
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Text(t, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _titleFilter = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Kayıt: ${filtered.length} | Teslim Edilen: $deliveredCount',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Seçili filtrede ödev kaydı yok.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final h = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () => _openEvaluationSheet(h),
                        title: Text('${h.ogrenciAdi} • ${h.odevBasligi}'),
                        subtitle: Text(
                          '${h.dersAdi}\nSon Teslim: ${_dateFmt.format(h.sonTeslimTarihi)}'
                          '${h.ogretmenNotu.isNotEmpty ? ' • ${h.ogretmenNotu}' : ''}',
                        ),
                        isThreeLine: true,
                        trailing: StatusBadge.fromHomeworkStatus(h.durum),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
