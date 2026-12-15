import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../data/curriculum.dart';
import '../../../models/models.dart';
import '../../../services/excel_service.dart';
import '../../../services/supabase_service.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/student_checklist_picker.dart';

class TeacherEventsTab extends StatefulWidget {
  final String department;
  final List<Ogrenci> deptStudents;
  final Future<void> Function() onRefresh;

  const TeacherEventsTab({
    super.key,
    required this.department,
    required this.deptStudents,
    required this.onRefresh,
  });

  @override
  State<TeacherEventsTab> createState() => _TeacherEventsTabState();
}

class _TeacherEventsTabState extends State<TeacherEventsTab> {
  final _dateFmt = DateFormat('dd.MM.yyyy');
  final _timeFmt = DateFormat('HH:mm');
  String _eventFilter = 'Tüm Etkinlikler';
  String _sinifFilter = 'Tüm Sınıflar';

  List<EtkinlikKatilim> get _allEvents {
    return widget.deptStudents.expand((s) => s.etkinlikler).toList()
      ..sort((a, b) => b.tarih.compareTo(a.tarih));
  }

  List<EtkinlikKatilim> get _filteredEvents {
    return _allEvents.where((e) {
      if (_eventFilter != 'Tüm Etkinlikler' && e.etkinlikAdi != _eventFilter) {
        return false;
      }
      if (_sinifFilter != 'Tüm Sınıflar' && e.sinif != _sinifFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openAssignEventSheet() async {
    var selectedIds = <int>{};
    var category = CurriculumData.etkinlikKategorileri.first;
    var eventDate = DateTime.now();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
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
                  'Seminer / Etkinlik Tanımla (${widget.department})',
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
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Etkinlik / Seminer Adı',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(),
                  ),
                  items: CurriculumData.etkinlikKategorileri
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => category = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Açıklama / Yer Bilgisi (İsteğe Bağlı)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: eventDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2032),
                    );
                    if (picked != null) {
                      setModalState(() => eventDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text('Etkinlik Tarihi: ${_dateFmt.format(eventDate)}'),
                ),
                if (modalError != null) ...[
                  const SizedBox(height: 12),
                  InlineMessageBanner(message: modalError!),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          if (selectedIds.isEmpty) {
                            setModalState(() {
                              modalError =
                                  'Lütfen yukarıdaki listeden en az 1 öğrenci işaretleyin.';
                            });
                            return;
                          }
                          if (nameCtrl.text.trim().isEmpty) {
                            setModalState(() {
                              modalError = 'Lütfen etkinlik adı giriniz.';
                            });
                            return;
                          }
                          setModalState(() {
                            saving = true;
                            modalError = null;
                          });
                          try {
                            await SupabaseService.addTopluEtkinlik(
                              ogrenciIds: selectedIds.toList(),
                              etkinlikAdi: nameCtrl.text,
                              kategori: category,
                              tarih: eventDate,
                              aciklama: descCtrl.text,
                            );
                            await widget.onRefresh();
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (mounted) {
                              showAppSnack(
                                context,
                                'Etkinlik ${selectedIds.length} öğrenciye tanımlandı!',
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
                      : const Icon(Icons.celebration),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Seçili Öğrencilere Tanımla'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _exportExcel() async {
    final items = _filteredEvents;
    if (items.isEmpty) {
      showAppSnack(context, 'Dışa aktarılacak etkinlik kaydı bulunamadı.');
      return;
    }

    final grouped = <String, List<EtkinlikKatilim>>{};
    for (final item in items) {
      final key = item.etkinlikAdi.isEmpty ? 'Etkinlik' : item.etkinlikAdi;
      grouped.putIfAbsent(key, () => []).add(item);
    }

    try {
      final path = await ExcelService.exportEventReport(
        title: '${widget.department}_Seminer_Katilim_Raporu',
        groupedByEvent: grouped,
      );
      if (mounted) showAppSnack(context, 'Excel raporu hazırlandı: $path');
    } catch (e) {
      if (mounted) showAppSnack(context, 'Excel hatası: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _allEvents;
    final filtered = _filteredEvents;
    final titles = {'Tüm Etkinlikler', ...all.map((e) => e.etkinlikAdi)}.toList();
    if (!titles.contains(_eventFilter)) _eventFilter = 'Tüm Etkinlikler';

    final completed = filtered.where((e) => e.isCompleted).length;
    final inProgress = filtered.where((e) => e.isInProgress).length;
    final absent = filtered.length - completed - inProgress;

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
                    onPressed: _openAssignEventSheet,
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Yeni Etkinlik / Seminer'),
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
                      initialValue: _eventFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Etkinlik Filtresi',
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
                        if (v != null) setState(() => _eventFilter = v);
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
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Katılan: $completed | Çıkış Bekleyen: $inProgress | Katılmayan: $absent',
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
              ? const Center(child: Text('Kayıtlı etkinlik bulunamadı.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final ev = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text('${ev.ogrenciAdi} • ${ev.etkinlikAdi}'),
                        subtitle: Text(
                          '${ev.kategori} • ${_dateFmt.format(ev.tarih)}'
                          '${ev.girisZamani != null ? ' • Giriş: ${_timeFmt.format(ev.girisZamani!)}' : ''}'
                          '${ev.cikisZamani != null ? ' - Çıkış: ${_timeFmt.format(ev.cikisZamani!)}' : ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusBadge.fromEventStatus(
                              isCompleted: ev.isCompleted,
                              isInProgress: ev.isInProgress,
                            ),
                            IconButton(
                              tooltip: 'Sil',
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                              onPressed: () async {
                                final ok = await showConfirmDialog(
                                  context,
                                  title: 'Etkinliği Sil',
                                  message:
                                      "'${ev.etkinlikAdi}' (${ev.ogrenciAdi}) kaydını silmek istiyor musunuz?",
                                  confirmText: 'Sil',
                                  confirmColor: Colors.red,
                                );
                                if (!ok) return;
                                await SupabaseService.deleteEtkinlik(ev.id);
                                await widget.onRefresh();
                                if (!mounted) return;
                                showAppSnack(this.context, 'Etkinlik silindi.');
                              },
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
