import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';

class StudentScreen extends StatefulWidget {
  final Kullanici kullanici;
  final Ogrenci initialOgrenci;

  const StudentScreen({
    super.key,
    required this.kullanici,
    required this.initialOgrenci,
  });

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  late Ogrenci _ogrenci;
  bool _isRefreshing = false;
  RealtimeChannel? _channel;
  int _tabIndex = 0;

  final _dateFmt = DateFormat('dd.MM.yyyy');
  final _timeFmt = DateFormat('HH:mm:ss');

  @override
  void initState() {
    super.initState();
    _ogrenci = widget.initialOgrenci;
    _channel = SupabaseService.subscribeChanges(_refreshData);
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    setState(() => _isRefreshing = true);
    try {
      final updated = await SupabaseService.fetchOgrenciById(_ogrenci.id);
      if (updated != null && mounted) {
        setState(() => _ogrenci = updated);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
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

  Future<void> _openHomeworkSubmitSheet(OdevDurumu odev) async {
    final linkCtrl = TextEditingController(text: odev.teslimDosyaVeyaLink);
    bool isUploading = false;
    bool isSaving = false;
    String? modalMessage;
    bool modalIsError = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> pickAndUpload() async {
            setModalState(() => modalMessage = null);
            try {
              final picked = await FilePicker.pickFile(type: FileType.any);
              if (picked == null) return;

              setModalState(() => isUploading = true);
              final bytes = await picked.readAsBytes();
              final publicUrl = await SupabaseService.uploadFileToBucket(
                folder: _ogrenci.ogrenciNo,
                fileName: picked.name,
                bytes: bytes,
              );
              linkCtrl.text = publicUrl;
              if (ctx.mounted) {
                setModalState(() {
                  modalIsError = false;
                  modalMessage = "'${picked.name}' buluta yüklendi! Şimdi 'Ödevi Teslim Et' butonuna basın.";
                });
              }
            } catch (e) {
              if (ctx.mounted) {
                setModalState(() {
                  modalIsError = true;
                  modalMessage = 'Dosya yüklenemedi: $e';
                });
              }
            } finally {
              if (ctx.mounted) setModalState(() => isUploading = false);
            }
          }

          Future<void> submit() async {
            if (linkCtrl.text.trim().isEmpty) {
              setModalState(() {
                modalIsError = true;
                modalMessage = 'Lütfen önce bir dosya seçin veya teslim bağlantısı girin.';
              });
              return;
            }
            setModalState(() {
              isSaving = true;
              modalMessage = null;
            });
            try {
              await SupabaseService.submitStudentHomework(
                odevId: odev.id,
                linkOrFileUrl: linkCtrl.text,
                existingTeacherNote: odev.ogretmenNotu,
              );
              await _refreshData();
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (mounted) {
                showAppSnack(
                  context,
                  'Ödeviniz teslim edildi ve durum İncelemede olarak güncellendi.',
                );
              }
            } catch (e) {
              if (ctx.mounted) {
                setModalState(() {
                  modalIsError = true;
                  modalMessage = 'Teslim hatası: $e';
                });
              }
            } finally {
              if (ctx.mounted) setModalState(() => isSaving = false);
            }
          }

          return Padding(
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
                    odev.odevBasligi,
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${odev.dersAdi} • Son Teslim: ${_dateFmt.format(odev.sonTeslimTarihi)}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  if (odev.ogretmenNotu.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('Öğretmen Notu: ${odev.ogretmenNotu}'),
                    ),
                  ],
                  if (modalMessage != null) ...[
                    const SizedBox(height: 12),
                    InlineMessageBanner(
                      message: modalMessage!,
                      isError: modalIsError,
                    ),
                  ],
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: isUploading ? null : pickAndUpload,
                    icon: isUploading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file),
                    label: Text(
                      isUploading
                          ? 'Dosya Buluta Yükleniyor...'
                          : 'Telefondan Dosya Seç ve Yükle',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: linkCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Teslim Bağlantısı veya Yüklenen Dosya Linki',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: (isUploading || isSaving) ? null : submit,
                    icon: const Icon(Icons.rocket_launch),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Ödevi Teslim Et'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    linkCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bekleyenOdev = _ogrenci.odevler.where((o) => o.durum != 'Yapıldı').length;
    final teslimOdev = _ogrenci.odevler
        .where((o) => o.durum == 'Yapıldı' || o.durum == 'İncelemede')
        .length;
    final katilinanEtkinlik =
        _ogrenci.etkinlikler.where((e) => e.isCompleted).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Öğrenci Portalı'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _isRefreshing ? null : _refreshData,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
          const ThemeToggleIconButton(),
          IconButton(
            tooltip: 'Çıkış Yap',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Ödevlerim',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'Etkinliklerim',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildProfileBanner(),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 700;
                final cards = [
                  StatCard(
                    title: 'Bekleyen Ödev',
                    value: '$bekleyenOdev',
                    icon: Icons.pending_actions,
                    color: Colors.orange,
                  ),
                  StatCard(
                    title: 'Teslim Edilen',
                    value: '$teslimOdev',
                    icon: Icons.task_alt,
                    color: Colors.green,
                  ),
                  StatCard(
                    title: 'Etkinlik Katılımı',
                    value: '$katilinanEtkinlik',
                    icon: Icons.celebration,
                    color: Colors.blue,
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
            if (_tabIndex == 0) _buildHomeworkList() else _buildEventsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.primaryContainer],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            child: Text(
              _ogrenci.ad.isNotEmpty ? _ogrenci.ad[0].toUpperCase() : 'Ö',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _ogrenci.fullName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'No: ${_ogrenci.ogrenciNo} • ${_ogrenci.sinif}',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
                ),
                Text(
                  _ogrenci.bolum,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeworkList() {
    if (_ogrenci.odevler.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: Text('Henüz atanmış ödeviniz bulunmuyor.')),
        ),
      );
    }

    final sorted = [..._ogrenci.odevler]
      ..sort((a, b) => a.sonTeslimTarihi.compareTo(b.sonTeslimTarihi));

    return Column(
      children: sorted.map((odev) {
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        odev.odevBasligi,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    StatusBadge.fromHomeworkStatus(odev.durum),
                  ],
                ),
                const SizedBox(height: 4),
                Text(odev.dersAdi),
                const SizedBox(height: 4),
                Text(
                  'Son Teslim: ${_dateFmt.format(odev.sonTeslimTarihi)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (odev.ogretmenNotu.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Not / Yönerge: ${odev.ogretmenNotu}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _openHomeworkSubmitSheet(odev),
                      icon: const Icon(Icons.upload),
                      label: Text(
                        odev.teslimDosyaVeyaLink.isEmpty
                            ? 'Teslim Et'
                            : 'Teslimi Güncelle',
                      ),
                    ),
                    if (odev.teslimDosyaVeyaLink.startsWith('http'))
                      OutlinedButton.icon(
                        onPressed: () => launchUrl(
                          Uri.parse(odev.teslimDosyaVeyaLink),
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Dosyayı Aç'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEventsList() {
    if (_ogrenci.etkinlikler.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: Text('Kayıtlı etkinlik bulunmuyor.')),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _ogrenci.etkinlikler.map((ev) {
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ev.etkinlikAdi,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    StatusBadge.fromEventStatus(
                      isCompleted: ev.isCompleted,
                      isInProgress: ev.isInProgress,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${ev.kategori} • ${_dateFmt.format(ev.tarih)}'),
                if (ev.aciklama.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    ev.aciklama,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (ev.girisZamani != null || ev.cikisZamani != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Giriş: ${ev.girisZamani != null ? _timeFmt.format(ev.girisZamani!) : '-'}'
                    '  |  Çıkış: ${ev.cikisZamani != null ? _timeFmt.format(ev.cikisZamani!) : '-'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: (ev.girisZamani != null || ev.isCompleted)
                            ? null
                            : () async {
                                try {
                                  await SupabaseService.checkInEvent(ev.id);
                                  await _refreshData();
                                  if (mounted) {
                                    showAppSnack(
                                      context,
                                      'Etkinliğe giriş saatiniz kaydedildi!',
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    showAppSnack(
                                      context,
                                      'Giriş hatası: $e',
                                      isError: true,
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.login),
                        label: const Text('Giriş Yap'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: (!ev.isInProgress)
                            ? null
                            : () async {
                                try {
                                  await SupabaseService.checkOutEvent(ev.id);
                                  await _refreshData();
                                  if (mounted) {
                                    showAppSnack(
                                      context,
                                      'Çıkış kaydedildi, katılım tamamlandı!',
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    showAppSnack(
                                      context,
                                      'Çıkış hatası: $e',
                                      isError: true,
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.flag),
                        label: const Text('Çıkış Yap'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
