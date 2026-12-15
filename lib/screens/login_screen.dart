import 'package:material_ui/material_ui.dart';
import '../data/curriculum.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../widgets/common_widgets.dart';
import 'student_screen.dart';
import 'teacher/teacher_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isRegisterTab = false;
  bool _isLoading = false;
  bool _showLoginPass = false;
  bool _showRegPass = false;
  String? _errorText;

  // Giriş alanları
  final _loginUserCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();

  // Kayıt alanları
  final _regAdCtrl = TextEditingController();
  final _regSoyadCtrl = TextEditingController();
  final _regUserCtrl = TextEditingController();
  final _regPassCtrl = TextEditingController();
  bool _regIsOgrenci = true;
  String _regBolum = CurriculumData.bolumDersleri.keys.first;
  String _regSinif = CurriculumData.siniflar.first;

  @override
  void dispose() {
    _loginUserCtrl.dispose();
    _loginPassCtrl.dispose();
    _regAdCtrl.dispose();
    _regSoyadCtrl.dispose();
    _regUserCtrl.dispose();
    _regPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      final res = await SupabaseService.login(
        _loginUserCtrl.text,
        _loginPassCtrl.text,
      );

      if (!mounted) return;

      final Widget destination = res.kullanici.rol == KullaniciRolu.ogretmenAdmin
          ? TeacherHomeScreen(kullanici: res.kullanici)
          : StudentScreen(
              kullanici: res.kullanici,
              initialOgrenci: res.ogrenci!,
            );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => destination),
      );
    } catch (e) {
      setState(() => _errorText = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleRegister() async {
    final ad = _regAdCtrl.text.trim();
    final soyad = _regSoyadCtrl.text.trim();
    final user = _regUserCtrl.text.trim();
    final pass = _regPassCtrl.text.trim();

    if (ad.isEmpty || soyad.isEmpty || user.isEmpty || pass.isEmpty) {
      setState(() => _errorText = 'Lütfen tüm zorunlu alanları doldurunuz.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      await SupabaseService.register(
        ad: ad,
        soyad: soyad,
        kullaniciAdi: user,
        sifre: pass,
        isOgrenci: _regIsOgrenci,
        bolum: _regBolum,
        sinif: _regSinif,
      );

      if (!mounted) return;
      showAppSnack(
        context,
        'Hesabınız bulut veritabanına kaydedildi! Şimdi giriş yapabilirsiniz.',
      );

      setState(() {
        _isRegisterTab = false;
        _loginUserCtrl.text = user;
        _loginPassCtrl.text = pass;
        _errorText = null;
      });
    } catch (e) {
      setState(() => _errorText = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: const [ThemeToggleIconButton(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.school_rounded,
                        size: 56,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Öğrenci Takip Sistemi',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Supabase Bulut Senkronizasyonlu Mobil & Masaüstü Portalı',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 20),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Giriş Yap')),
                          ButtonSegment(value: true, label: Text('Kayıt Ol')),
                        ],
                        selected: {_isRegisterTab},
                        onSelectionChanged: (val) => setState(() {
                          _isRegisterTab = val.first;
                          _errorText = null;
                        }),
                      ),
                      const SizedBox(height: 20),
                      if (_errorText != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: scheme.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _errorText!,
                            style: TextStyle(color: scheme.onErrorContainer),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (!_isRegisterTab) ...[
                        TextField(
                          controller: _loginUserCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Kullanıcı Adı veya Öğrenci No',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _loginPassCtrl,
                          obscureText: !_showLoginPass,
                          onSubmitted: (_) => _isLoading ? null : _handleLogin(),
                          decoration: InputDecoration(
                            labelText: 'Şifre',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(_showLoginPass
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () => setState(
                                () => _showLoginPass = !_showLoginPass,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _isLoading ? null : _handleLogin,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.login),
                          label: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Text('Giriş Yap'),
                          ),
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _regAdCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Ad',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _regSoyadCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Soyad',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<bool>(
                          initialValue: _regIsOgrenci,
                          decoration: const InputDecoration(
                            labelText: 'Hesap Türü',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: true, child: Text('Öğrenci')),
                            DropdownMenuItem(
                              value: false,
                              child: Text('Öğretmen / Akademisyen'),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _regIsOgrenci = v ?? true),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _regUserCtrl,
                          decoration: InputDecoration(
                            labelText:
                                _regIsOgrenci ? 'Öğrenci No' : 'Kullanıcı Adı',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _regBolum,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Bölüm',
                            border: OutlineInputBorder(),
                          ),
                          items: CurriculumData.bolumDersleri.keys
                              .map((b) => DropdownMenuItem(
                                    value: b,
                                    child: Text(b, overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _regBolum = v);
                          },
                        ),
                        if (_regIsOgrenci) ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _regSinif,
                            decoration: const InputDecoration(
                              labelText: 'Sınıf',
                              border: OutlineInputBorder(),
                            ),
                            items: CurriculumData.siniflar
                                .map((s) =>
                                    DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _regSinif = v);
                            },
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: _regPassCtrl,
                          obscureText: !_showRegPass,
                          decoration: InputDecoration(
                            labelText: 'Şifre',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(_showRegPass
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () =>
                                  setState(() => _showRegPass = !_showRegPass),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _isLoading ? null : _handleRegister,
                          icon: const Icon(Icons.person_add),
                          label: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Text('Kayıt Ol'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
