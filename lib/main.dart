import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  try {
    const webKey = String.fromEnvironment('APP_CHECK_WEB_KEY');
    if (!kIsWeb || webKey.isNotEmpty) {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
        providerApple: kDebugMode
            ? const AppleDebugProvider()
            : const AppleAppAttestProvider(),
        providerWeb: webKey.isEmpty ? null : ReCaptchaV3Provider(webKey),
      );
    }
  } catch (_) {
    // App Check yapılandırma hatası uygulamanın açılmasını engellemez.
  }
  runApp(const KafeRestoranApp());
}

FirebaseFunctions get appFunctions =>
    FirebaseFunctions.instanceFor(region: 'europe-west1');

bool functionsUnavailable(FirebaseFunctionsException error) => const {
  'not-found',
  'unavailable',
  'internal',
  'unknown',
}.contains(error.code);

Future<void> signOutManager() async {
  final user = FirebaseAuth.instance.currentUser;
  try {
    final token = await FirebaseMessaging.instance.getToken();
    if (user != null && token != null) {
      final devices = await FirebaseFirestore.instance
          .collection('businesses')
          .doc(user.uid)
          .collection('devices')
          .where('token', isEqualTo: token)
          .get();
      for (final device in devices.docs) {
        await device.reference.delete();
      }
    }
  } catch (_) {}
  await FirebaseAuth.instance.signOut();
}

class KafeRestoranApp extends StatelessWidget {
  const KafeRestoranApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Servis Pro Kafe/Restoran',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F172A),
          primary: const Color(0xFF0F172A),
          secondary: const Color(0xFFF97316),
          surface: const Color(0xFFF8FAFC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: switch (Uri.base.path) {
        final path when path.startsWith('/q') => const PublicQrScreen(),
        '/privacy' => const PrivacyPolicyScreen(),
        '/account-deletion' => const AccountDeletionInfoScreen(),
        _ => const AuthGate(),
      },
    );
  }
}

class AppColors {
  static const navy = Color(0xFF0F172A);
  static const orange = Color(0xFFF97316);
  static const green = Color(0xFF16A34A);
  static const red = Color(0xFFDC2626);
  static const yellow = Color(0xFFEAB308);
  static const background = Color(0xFFF8FAFC);
  static const card = Colors.white;
  static const textDark = Color(0xFF111827);
  static const textSoft = Color(0xFF64748B);
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Gizlilik Politikası')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: const [
        Text(
          'Servis Pro Kafe/Restoran Gizlilik Politikası',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
        ),
        SizedBox(height: 8),
        Text(
          'Yürürlük tarihi: 12 Temmuz 2026',
          style: TextStyle(color: AppColors.textSoft),
        ),
        SizedBox(height: 20),
        Text(
          'Servis Pro Kafe/Restoran; yönetici hesabı için ad, e-posta ve telefon; işletme kurulumu için işletme adı, telefon ve şehir bilgilerini işler. Müşteriler hesap açmaz. QR değerlendirmelerinde puan, isteğe bağlı yorum, masa veya garson hedefi ve gönderim zamanı işlenir.',
        ),
        SizedBox(height: 14),
        Text(
          'Veriler yalnızca kimlik doğrulama, işletme yönetimi, menü gösterimi, servis kalitesi raporları, güvenlik ve bildirim amaçlarıyla kullanılır. Firebase Authentication, Firestore, Storage, Cloud Functions, Hosting, App Check ve Messaging hizmetleri kullanılabilir.',
        ),
        SizedBox(height: 14),
        Text(
          'İşletme verileri hesap aktif olduğu sürece saklanır. Yönetici uygulamadaki Ayarlar > Hesabımı ve Verilerimi Sil bölümünden hesabını, işletme kayıtlarını, cihaz belirteçlerini, değerlendirmeleri ve görselleri kalıcı olarak silebilir.',
        ),
        SizedBox(height: 14),
        Text(
          'Müşteri değerlendirmeleri ilgili işletmenin yönetimine görünür. Veriler reklam amacıyla satılmaz. Yasal zorunluluklar ve hizmet sağlayıcı altyapısı dışında üçüncü taraflarla paylaşılmaz.',
        ),
        SizedBox(height: 14),
        Text(
          'Erişim, düzeltme ve silme talepleri uygulama içindeki hesap ve işletme ayarlarından yönetilebilir.',
        ),
      ],
    ),
  );
}

class AccountDeletionInfoScreen extends StatelessWidget {
  const AccountDeletionInfoScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hesap ve Veri Silme')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: const [
        Text(
          'Servis Pro Kafe/Restoran hesabınızı silme',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
        ),
        SizedBox(height: 18),
        Text(
          '1. Yönetici hesabınızla uygulamaya giriş yapın.\n2. Ayarlar bölümünü açın.\n3. “Hesabı ve Verileri Sil” seçeneğine dokunun.\n4. Şifrenizi girip kalıcı silme onayını verin.',
        ),
        SizedBox(height: 18),
        Text(
          'İşlem; yönetici hesabını, işletme profilini, masa ve garson kayıtlarını, menü ürünlerini ve görsellerini, cihaz bildirim belirteçlerini ve müşteri değerlendirmelerini kalıcı olarak siler. İşlem geri alınamaz.',
        ),
      ],
    ),
  );
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.room_service_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Servis Pro Kafe/Restoran',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Şikâyeti internete düşmeden yakala.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Restoranınızın servis kalitesini ölçün, garson performansını takip edin ve müşteri memnuniyetsizliğini anında yakalayın.',
                style: TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ManagerRegistrationScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'İşletme Kurulumu',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white24),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                  child: const Text(
                    'Yönetici Girişi',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'Müşteriler QR üzerinden, hesap açmadan değerlendirir.',
                  style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    registerNotificationDevice();
  }

  Future<void> registerNotificationDevice() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      Future<void> saveToken(String token) async {
        final devices = FirebaseFirestore.instance
            .collection('businesses')
            .doc(user.uid)
            .collection('devices');
        final id = token.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
        await devices.doc(id).set({
          'token': token,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await saveToken(token);
      FirebaseMessaging.instance.onTokenRefresh.listen(saveToken);
    } catch (_) {
      // Bildirim izni verilmemesi panel kullanımını engellemez.
    }
  }

  final pages = const [
    DashboardScreen(),
    WaitersScreen(),
    QrScreen(),
    ReportsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        height: 72,
        indicatorColor: AppColors.orange.withValues(alpha: 0.16),
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Garsonlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_outlined),
            selectedIcon: Icon(Icons.qr_code_2_rounded),
            label: 'QR',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Raporlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Ayarlar',
          ),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return AppPage(
      title:
          'Merhaba, ${FirebaseAuth.instance.currentUser?.displayName?.split(' ').first ?? 'Yönetici'}',
      subtitle: 'Bugünkü servis durumu',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('publicBusinesses')
            .doc(uid)
            .collection('feedback')
            .where(
              'createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(
                DateTime(
                  DateTime.now().year,
                  DateTime.now().month,
                  DateTime.now().day,
                ),
              ),
            )
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          final feedback = snapshot.data?.docs ?? [];
          final scores = feedback
              .map((doc) => (doc.data()['score'] as num?)?.toDouble() ?? 0)
              .where((score) => score > 0)
              .toList();
          final average = scores.isEmpty
              ? 0.0
              : scores.reduce((a, b) => a + b) / scores.length;
          final lowCount = scores.where((score) => score <= 2).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      title: 'Ortalama Puan',
                      value: average == 0 ? '—' : average.toStringAsFixed(1),
                      suffix: average == 0 ? '' : '/ 5',
                      icon: Icons.star_rounded,
                      color: AppColors.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MetricCard(
                      title: 'Geri Bildirim',
                      value: '${feedback.length}',
                      suffix: '',
                      icon: Icons.chat_bubble_rounded,
                      color: AppColors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      title: 'Düşük Puan',
                      value: '$lowCount',
                      suffix: '',
                      icon: Icons.warning_rounded,
                      color: AppColors.red,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: MetricCard(
                      title: 'Kayıt Durumu',
                      value: 'Aktif',
                      suffix: '',
                      icon: Icons.verified_rounded,
                      color: AppColors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const SectionTitle(title: 'Son Geri Bildirimler'),
              const SizedBox(height: 12),
              if (feedback.isEmpty)
                const Text(
                  'Henüz müşteri değerlendirmesi bulunmuyor.',
                  style: TextStyle(color: AppColors.textSoft),
                ),
              ...feedback.take(5).map((doc) {
                final data = doc.data();
                final score = (data['score'] as num?)?.toInt() ?? 0;
                final target = data['tableId'] != null
                    ? 'Masa değerlendirmesi'
                    : data['waiterId'] != null
                    ? 'Garson değerlendirmesi'
                    : 'Genel değerlendirme';
                return AlertCard(
                  title: '$target • $score/5',
                  description: data['comment']?.toString().isNotEmpty == true
                      ? data['comment']
                      : 'Yorum bırakılmadı.',
                  icon: score <= 2
                      ? Icons.priority_high_rounded
                      : Icons.thumb_up_alt_rounded,
                  color: score <= 2 ? AppColors.red : AppColors.green,
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

class WaitersScreen extends StatelessWidget {
  const WaitersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return AppPage(
      title: 'Garsonlar',
      subtitle: 'Personel performans listesi',
      action: IconButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FeatureManagementScreen()),
        ),
        icon: const Icon(Icons.add_circle_rounded),
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('businesses')
            .doc(uid)
            .collection('waiters')
            .orderBy('createdAt')
            .snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('publicBusinesses')
                .doc(uid)
                .collection('feedback')
                .snapshots(),
            builder: (context, feedbackSnapshot) {
              final feedback = feedbackSnapshot.data?.docs ?? [];
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(
                    '${docs.length} / 20 garson',
                    style: const TextStyle(
                      color: AppColors.textSoft,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (docs.isEmpty)
                    const Text(
                      'Henüz garson eklenmedi. Garson QR özelliği isteğe bağlıdır.',
                    ),
                  ...docs.map((doc) {
                    final data = doc.data();
                    final waiterFeedback = feedback
                        .where((item) => item.data()['waiterId'] == doc.id)
                        .toList();
                    final scores = waiterFeedback
                        .map(
                          (item) =>
                              (item.data()['score'] as num?)?.toDouble() ?? 0,
                        )
                        .where((score) => score > 0)
                        .toList();
                    final score = scores.isEmpty
                        ? 0.0
                        : scores.reduce((a, b) => a + b) / scores.length;
                    return WaiterCard(
                      waiter: Waiter(
                        data['name'] ?? 'Garson',
                        data['role'] ?? 'Garson',
                        score,
                        waiterFeedback.length,
                        scores.where((value) => value >= 4).length,
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class WaiterDetailScreen extends StatelessWidget {
  final Waiter waiter;

  const WaiterDetailScreen({super.key, required this.waiter});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(waiter.name),
        backgroundColor: AppColors.background,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: cardDecoration(),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.orange.withValues(alpha: 0.14),
                  child: Text(
                    waiter.name.characters.first,
                    style: const TextStyle(
                      fontSize: 30,
                      color: AppColors.orange,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  waiter.name,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  waiter.role,
                  style: const TextStyle(color: AppColors.textSoft),
                ),
                const SizedBox(height: 18),
                Text(
                  waiter.score.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 46,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
                  ),
                ),
                const Text(
                  'Genel Ortalama Puan',
                  style: TextStyle(color: AppColors.textSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ReportCard(
            title: 'Toplam Değerlendirme',
            value: '${waiter.feedbackCount}',
            description:
                '${waiter.positiveComments} değerlendirme 4 veya 5 yıldız.',
            icon: Icons.forum_rounded,
            color: AppColors.orange,
          ),
          const Text(
            'Detaylı yorumlar ve gelişim alanları, bu garsona özel QR üzerinden yeterli değerlendirme geldikçe burada gösterilir.',
            style: TextStyle(color: AppColors.textSoft, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class QrScreen extends StatelessWidget {
  const QrScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'QR Kod',
      subtitle: 'Müşteri değerlendirme kodları',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'QR Kullanım Seçenekleri',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                const QrOption(
                  icon: Icons.storefront_rounded,
                  title: 'Genel İşletme QR',
                  subtitle: 'Menü ve genel değerlendirme bağlantısı',
                ),
                const QrOption(
                  icon: Icons.person_rounded,
                  title: 'Garson QR',
                  subtitle: 'Garsona özel değerlendirme',
                ),
                const QrOption(
                  icon: Icons.table_restaurant_rounded,
                  title: 'Masa QR',
                  subtitle: 'Masaya özel değerlendirme',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.orange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FeatureManagementScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.tune_rounded),
                    label: const Text(
                      'Masa ve Garson QR Kodlarını Yönet',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(26),
            decoration: cardDecoration(),
            child: Column(
              children: [
                Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: QrImageView(
                    data:
                        'https://servis-pro-e0adb.web.app/q?business=${FirebaseAuth.instance.currentUser?.uid ?? ''}',
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.all(12),
                    eyeStyle: const QrEyeStyle(color: AppColors.navy),
                    dataModuleStyle: const QrDataModuleStyle(
                      color: AppColors.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'İşletme Genel QR Kodu',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Müşteriler bu kodla açık olan menü ve değerlendirme sekmelerine hesap oluşturmadan erişir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSoft, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int days = 30;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return AppPage(
      title: 'Raporlar',
      subtitle: 'Son $days günlük servis kalitesi analizleri',
      action: DropdownButton<int>(
        value: days,
        underline: const SizedBox.shrink(),
        items: const [
          DropdownMenuItem(value: 7, child: Text('7 gün')),
          DropdownMenuItem(value: 30, child: Text('30 gün')),
          DropdownMenuItem(value: 90, child: Text('90 gün')),
          DropdownMenuItem(value: 365, child: Text('1 yıl')),
        ],
        onChanged: (value) => setState(() => days = value ?? days),
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('publicBusinesses')
            .doc(uid)
            .collection('feedback')
            .where(
              'createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(
                DateTime.now().subtract(Duration(days: days)),
              ),
            )
            .snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          final scores = docs
              .map((doc) => (doc.data()['score'] as num?)?.toDouble() ?? 0)
              .where((score) => score > 0)
              .toList();
          final average = scores.isEmpty
              ? 0.0
              : scores.reduce((a, b) => a + b) / scores.length;
          final low = scores.where((score) => score <= 2).length;
          final tableFeedback = docs
              .where((doc) => doc.data()['tableId'] != null)
              .length;
          final waiterFeedback = docs
              .where((doc) => doc.data()['waiterId'] != null)
              .length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              ReportCard(
                title: 'Ortalama Memnuniyet',
                value: scores.isEmpty
                    ? 'Veri yok'
                    : '${average.toStringAsFixed(1)} / 5',
                description:
                    '${scores.length} geçerli değerlendirme üzerinden hesaplandı.',
                icon: Icons.trending_up_rounded,
                color: AppColors.green,
              ),
              ReportCard(
                title: 'Düşük Puan',
                value: '$low',
                description: '1 veya 2 yıldız verilen değerlendirmeler.',
                icon: Icons.error_rounded,
                color: AppColors.red,
              ),
              ReportCard(
                title: 'Masa Değerlendirmeleri',
                value: '$tableFeedback',
                description: 'Masa QR bağlantılarından gelen geri bildirimler.',
                icon: Icons.table_restaurant_rounded,
                color: AppColors.orange,
              ),
              ReportCard(
                title: 'Garson Değerlendirmeleri',
                value: '$waiterFeedback',
                description:
                    'Garson QR bağlantılarından gelen geri bildirimler.',
                icon: Icons.groups_rounded,
                color: AppColors.yellow,
              ),
            ],
          );
        },
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Ayarlar',
      subtitle: 'İşletme ve uygulama ayarları',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          SettingsTile(
            icon: Icons.store_rounded,
            title: 'İşletme Bilgileri',
            subtitle: 'Logo, adres ve iletişim bilgileri',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BusinessInfoScreen()),
            ),
          ),
          SettingsTile(
            icon: Icons.tune_rounded,
            title: 'Özellikler ve QR Kurulumu',
            subtitle: 'Masa, garson, menü ve değerlendirme ayarları',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const FeatureManagementScreen(),
              ),
            ),
          ),
          SettingsTile(
            icon: Icons.restaurant_menu_rounded,
            title: 'Dijital Menü',
            subtitle: 'Kategori, ürün, görsel ve fiyatları yönetin',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MenuManagementScreen()),
            ),
          ),
          SettingsTile(
            icon: Icons.notifications_rounded,
            title: 'Bildirimler',
            subtitle: 'Düşük puan ve rapor bildirimleri',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationSettingsScreen(),
              ),
            ),
          ),
          SettingsTile(
            icon: Icons.workspace_premium_rounded,
            title: 'Abonelik',
            subtitle: 'Paket ve fatura bilgileri',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
            ),
          ),
          SettingsTile(
            icon: Icons.logout_rounded,
            title: 'Çıkış Yap',
            subtitle: FirebaseAuth.instance.currentUser?.email ?? '',
            onTap: signOutManager,
          ),
          SettingsTile(
            icon: Icons.delete_forever_rounded,
            title: 'Hesabı ve Verileri Sil',
            subtitle:
                'Yönetici hesabını ve işletme verilerini kalıcı olarak sil',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DeleteAccountScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class BusinessInfoScreen extends StatefulWidget {
  const BusinessInfoScreen({super.key});

  @override
  State<BusinessInfoScreen> createState() => _BusinessInfoScreenState();
}

class _BusinessInfoScreenState extends State<BusinessInfoScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final city = TextEditingController();
  bool loading = true;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final data =
        (await FirebaseFirestore.instance
                .collection('businesses')
                .doc(uid)
                .get())
            .data();
    name.text = data?['businessName']?.toString() ?? '';
    phone.text = data?['phone']?.toString() ?? '';
    city.text = data?['city']?.toString() ?? '';
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty) return;
    setState(() => busy = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final batch = FirebaseFirestore.instance.batch();
      batch.update(
        FirebaseFirestore.instance.collection('businesses').doc(uid),
        {
          'businessName': name.text.trim(),
          'phone': phone.text.trim(),
          'city': city.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
      batch.update(
        FirebaseFirestore.instance.collection('publicBusinesses').doc(uid),
        {
          'businessName': name.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
      await batch.commit();
      if (mounted) showMessage(context, 'İşletme bilgileri güncellendi.');
    } on FirebaseException catch (error) {
      if (mounted) {
        showMessage(context, error.message ?? 'Bilgiler güncellenemedi.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('İşletme Bilgileri')),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'İşletme adı'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'İşletme telefonu',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: city,
                decoration: const InputDecoration(labelText: 'Şehir'),
              ),
              const SizedBox(height: 24),
              PrimaryButton(label: 'Kaydet', busy: busy, onPressed: _save),
            ],
          ),
  );
}

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance
        .collection('businesses')
        .doc(FirebaseAuth.instance.currentUser!.uid);
    return Scaffold(
      appBar: AppBar(title: const Text('Bildirimler')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ref.snapshots(),
        builder: (context, snapshot) {
          final preferences = Map<String, dynamic>.from(
            snapshot.data?.data()?['notificationPreferences'] as Map? ?? {},
          );
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SwitchListTile(
                title: const Text('Düşük puan uyarıları'),
                subtitle: const Text(
                  '1 ve 2 yıldızlı değerlendirmelerde bildirim gönder.',
                ),
                value: preferences['lowScore'] != false,
                onChanged: (value) =>
                    ref.update({'notificationPreferences.lowScore': value}),
              ),
              SwitchListTile(
                title: const Text('Haftalık özet'),
                subtitle: const Text(
                  'Haftalık performans özeti hazır olduğunda bildir.',
                ),
                value: preferences['weeklySummary'] == true,
                onChanged: (value) => ref.update({
                  'notificationPreferences.weeklySummary': value,
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Abonelik')),
    body: const Padding(
      padding: EdgeInsets.all(24),
      child: Card(
        child: ListTile(
          leading: Icon(Icons.verified_rounded, color: AppColors.green),
          title: Text(
            'Test Paketi',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          subtitle: Text(
            'Test süresince tüm özellikler açıktır. Ücretli paket ve faturalandırma henüz etkin değildir.',
          ),
        ),
      ),
    ),
  );
}

class AppPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;

  const AppPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.textSoft,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                action ?? const SizedBox.shrink(),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String suffix;
  final IconData icon;
  final Color color;

  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.suffix,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 142,
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                ),
              ),
              if (suffix.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Text(
                    suffix,
                    style: const TextStyle(
                      color: AppColors.textSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class AlertCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const AlertCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WaiterCard extends StatelessWidget {
  final Waiter waiter;

  const WaiterCard({super.key, required this.waiter});

  @override
  Widget build(BuildContext context) {
    final color = waiter.score >= 4.5
        ? AppColors.green
        : waiter.score >= 4.0
        ? AppColors.orange
        : AppColors.red;

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => WaiterDetailScreen(waiter: waiter)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.navy.withValues(alpha: 0.08),
              child: Text(
                waiter.name.characters.first,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    waiter.name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${waiter.role} • ${waiter.feedbackCount} değerlendirme',
                    style: const TextStyle(
                      color: AppColors.textSoft,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${waiter.positiveComments} olumlu yorum',
                    style: const TextStyle(
                      color: AppColors.textSoft,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Text(
                  waiter.score.toStringAsFixed(1),
                  style: TextStyle(
                    color: color,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSoft,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class QrOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const QrOption({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.navy),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class ReportCard extends StatelessWidget {
  final String title;
  final String value;
  final String description;
  final IconData icon;
  final Color color;

  const ReportCard({
    super.key,
    required this.title,
    required this.value,
    required this.description,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.orange.withValues(alpha: 0.12),
              child: Icon(icon, color: AppColors.orange),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

class CommentCard extends StatelessWidget {
  final String text;
  final int score;

  const CommentCard({super.key, required this.text, required this.score});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('“$text”', style: const TextStyle(fontSize: 15, height: 1.35)),
          const SizedBox(height: 10),
          Row(
            children: List.generate(
              5,
              (index) => Icon(
                index < score ? Icons.star_rounded : Icons.star_border_rounded,
                color: AppColors.orange,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SkillChip extends StatelessWidget {
  final String text;

  const SkillChip({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(text),
      backgroundColor: AppColors.orange.withValues(alpha: 0.12),
      side: BorderSide.none,
      labelStyle: const TextStyle(
        color: AppColors.navy,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class FilterChipDemo extends StatelessWidget {
  final String label;
  final bool selected;

  const FilterChipDemo({super.key, required this.label, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      backgroundColor: selected ? AppColors.navy : Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textDark,
        fontWeight: FontWeight.w700,
      ),
      side: BorderSide(
        color: selected ? AppColors.navy : const Color(0xFFE2E8F0),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w900,
        color: AppColors.textDark,
      ),
    );
  }
}

BoxDecoration cardDecoration() {
  return BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(24),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.045),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

class Waiter {
  final String name;
  final String role;
  final double score;
  final int feedbackCount;
  final int positiveComments;

  Waiter(
    this.name,
    this.role,
    this.score,
    this.feedbackCount,
    this.positiveComments,
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        final user = snapshot.data;
        if (user == null) return const WelcomeScreen();
        if (!user.emailVerified) return const EmailVerificationScreen();
        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance
              .collection('businesses')
              .doc(user.uid)
              .get(),
          builder: (context, businessSnapshot) {
            if (businessSnapshot.connectionState != ConnectionState.done) {
              return const SplashScreen();
            }
            if (!(businessSnapshot.data?.exists ?? false)) {
              return const BusinessSetupScreen();
            }
            return const MainShell();
          },
        );
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: AppColors.navy,
    body: Center(child: CircularProgressIndicator(color: AppColors.orange)),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool busy = false;
  bool obscure = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } on FirebaseAuthException catch (error) {
      if (mounted) showMessage(context, authMessage(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Yönetici Girişi',
    subtitle: 'Servis Pro Kafe/Restoran yönetim paneline güvenli giriş yapın.',
    child: Form(
      key: formKey,
      child: Column(
        children: [
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'E-posta'),
            validator: validateEmail,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: password,
            obscureText: obscure,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(
              labelText: 'Şifre',
              suffixIcon: IconButton(
                onPressed: () => setState(() => obscure = !obscure),
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) =>
                (value?.isEmpty ?? true) ? 'Şifrenizi girin.' : null,
            onFieldSubmitted: (_) => submit(),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
              ),
              child: const Text('Şifremi unuttum'),
            ),
          ),
          PrimaryButton(label: 'Giriş Yap', busy: busy, onPressed: submit),
          const SizedBox(height: 14),
          const Text(
            'Yeni hesap yalnızca İşletme Kurulumu bölümünden oluşturulur.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSoft),
          ),
        ],
      ),
    ),
  );
}

class ManagerRegistrationScreen extends StatefulWidget {
  const ManagerRegistrationScreen({super.key});

  @override
  State<ManagerRegistrationScreen> createState() =>
      _ManagerRegistrationScreenState();
}

class _ManagerRegistrationScreenState extends State<ManagerRegistrationScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool busy = false;
  bool accepted = false;

  @override
  void dispose() {
    for (final controller in [name, email, phone, password, confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    if (!accepted) {
      showMessage(
        context,
        'Kullanım ve gizlilik koşullarını kabul etmelisiniz.',
      );
      return;
    }
    setState(() => busy = true);
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email.text.trim(),
            password: password.text,
          );
      await credential.user!.updateDisplayName(name.text.trim());
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
            'name': name.text.trim(),
            'email': credential.user!.email,
            'phone': phone.text.trim(),
            'role': 'owner',
            'businessId': credential.user!.uid,
            'emailVerified': false,
            'privacyConsentVersion': '1.0',
            'privacyConsentAt': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
          });
      await credential.user!.sendEmailVerification();
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } on FirebaseAuthException catch (error) {
      if (mounted) showMessage(context, authMessage(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Yönetici Hesabı',
    subtitle:
        'Önce hesabınızı oluşturun. İşletme bilgileri e-posta doğrulamasından sonra alınır.',
    child: Form(
      key: formKey,
      child: Column(
        children: [
          TextFormField(
            controller: name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Ad soyad'),
            validator: requiredField,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'E-posta'),
            validator: validateEmail,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Telefon'),
            validator: requiredField,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Şifre'),
            validator: validatePassword,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: confirmation,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Şifre tekrarı'),
            validator: (value) =>
                value != password.text ? 'Şifreler eşleşmiyor.' : null,
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: accepted,
            onChanged: (value) => setState(() => accepted = value ?? false),
            title: const Text(
              'Kullanım ve gizlilik koşullarını kabul ediyorum.',
              style: TextStyle(fontSize: 14),
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          PrimaryButton(
            label: 'Doğrulama E-postası Gönder',
            busy: busy,
            onPressed: submit,
          ),
        ],
      ),
    ),
  );
}

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool busy = false;
  DateTime? lastSentAt;

  Future<void> check() async {
    setState(() => busy = true);
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      final user = FirebaseAuth.instance.currentUser;
      if (user?.emailVerified == true) {
        await user?.getIdToken(true);
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .update({'emailVerified': true});
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const BusinessSetupScreen()),
            (_) => false,
          );
        }
      } else if (mounted) {
        showMessage(context, 'E-posta henüz doğrulanmamış.');
      }
    } on FirebaseException catch (error) {
      if (mounted) showMessage(context, error.message ?? 'Kontrol edilemedi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    canPop: false,
    title: 'E-postanızı Doğrulayın',
    subtitle:
        '${FirebaseAuth.instance.currentUser?.email ?? ''} adresine gönderilen bağlantıya dokunun. Doğrulama tamamlanmadan yönetim paneli açılmaz.',
    child: Column(
      children: [
        const Icon(
          Icons.mark_email_unread_rounded,
          size: 76,
          color: AppColors.orange,
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Doğrulamayı Kontrol Et',
          busy: busy,
          onPressed: check,
        ),
        TextButton(
          onPressed: () async {
            final now = DateTime.now();
            if (lastSentAt != null &&
                now.difference(lastSentAt!).inSeconds < 60) {
              showMessage(context, 'Tekrar göndermek için 60 saniye bekleyin.');
              return;
            }
            try {
              await FirebaseAuth.instance.currentUser?.sendEmailVerification();
              lastSentAt = now;
              if (context.mounted) {
                showMessage(context, 'Doğrulama e-postası yeniden gönderildi.');
              }
            } on FirebaseAuthException catch (error) {
              if (context.mounted) showMessage(context, authMessage(error));
            }
          },
          child: const Text('E-postayı yeniden gönder'),
        ),
        TextButton(
          onPressed: FirebaseAuth.instance.signOut,
          child: const Text('Farklı hesapla giriş yap'),
        ),
      ],
    ),
  );
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final email = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Şifremi Unuttum',
    subtitle:
        'E-posta adresinize güvenli şifre yenileme bağlantısı gönderilir.',
    child: Column(
      children: [
        TextFormField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'E-posta'),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: 'Yenileme Bağlantısı Gönder',
          busy: busy,
          onPressed: () async {
            if (validateEmail(email.text) != null) {
              showMessage(context, 'Geçerli bir e-posta adresi girin.');
              return;
            }
            setState(() => busy = true);
            try {
              await FirebaseAuth.instance.sendPasswordResetEmail(
                email: email.text.trim(),
              );
              if (context.mounted) {
                showMessage(context, 'Şifre yenileme bağlantısı gönderildi.');
              }
            } on FirebaseAuthException catch (error) {
              if (context.mounted) showMessage(context, authMessage(error));
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
        ),
      ],
    ),
  );
}

class BusinessSetupScreen extends StatefulWidget {
  const BusinessSetupScreen({super.key});

  @override
  State<BusinessSetupScreen> createState() => _BusinessSetupScreenState();
}

class _BusinessSetupScreenState extends State<BusinessSetupScreen> {
  final businessName = TextEditingController();
  final phone = TextEditingController();
  final city = TextEditingController();
  final formKey = GlobalKey<FormState>();
  String type = 'Restoran';
  bool busy = false;

  @override
  void dispose() {
    businessName.dispose();
    phone.dispose();
    city.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser!;
    setState(() => busy = true);
    try {
      final manager = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final managerPhone = manager.data()?['phone']?.toString() ?? '';
      final batch = FirebaseFirestore.instance.batch();
      batch.set(
        FirebaseFirestore.instance.collection('businesses').doc(user.uid),
        {
          'businessName': businessName.text.trim(),
          'ownerId': user.uid,
          'email': user.email,
          'phone': phone.text.trim(),
          'city': city.text.trim(),
          'businessType': type,
          'features': {
            'tableQr': false,
            'waiterQr': false,
            'menu': false,
            'feedback': true,
          },
          'limits': {'tables': 20, 'waiters': 20},
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
      batch.set(
        FirebaseFirestore.instance.collection('users').doc(user.uid),
        {
          'name': user.displayName,
          'email': user.email,
          'phone': managerPhone,
          'role': 'owner',
          'businessId': user.uid,
          'emailVerified': true,
          'privacyConsentVersion':
              manager.data()?['privacyConsentVersion'] ?? '1.0',
          'privacyConsentAt':
              manager.data()?['privacyConsentAt'] ??
              FieldValue.serverTimestamp(),
          'createdAt':
              manager.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      batch.set(
        FirebaseFirestore.instance.collection('publicBusinesses').doc(user.uid),
        {
          'businessName': businessName.text.trim(),
          'ownerId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'features': {
            'tableQr': false,
            'waiterQr': false,
            'menu': false,
            'feedback': true,
          },
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
      await batch.commit();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainShell()),
          (_) => false,
        );
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        showMessage(
          context,
          'İşletme kaydedilemedi: ${error.message ?? error.code}',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    canPop: false,
    title: 'İşletme Kaydı',
    subtitle:
        'Temel bilgileri tamamlayın. Şube, masa, garson ve menü daha sonra isteğe bağlı olarak eklenir.',
    child: Form(
      key: formKey,
      child: Column(
        children: [
          TextFormField(
            controller: businessName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'İşletme adı'),
            validator: requiredField,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'İşletme telefonu'),
            validator: requiredField,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: city,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Şehir'),
            validator: requiredField,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: type,
            decoration: const InputDecoration(labelText: 'İşletme türü'),
            items:
                const [
                      'Restoran',
                      'Kafe',
                      'Kahvaltıcı',
                      'Lokanta',
                      'Otel restoranı',
                      'Nargile kafe',
                      'Diğer',
                    ]
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
            onChanged: (value) => setState(() => type = value ?? type),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'İşletmeyi Kaydet ve Panele Geç',
            busy: busy,
            onPressed: save,
          ),
          TextButton(
            onPressed: FirebaseAuth.instance.signOut,
            child: const Text('Çıkış yap'),
          ),
        ],
      ),
    ),
  );
}

class AuthScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final bool canPop;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.canPop = true,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: canPop ? AppBar(backgroundColor: AppColors.background) : null,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.orange,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.room_service_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    height: 1.45,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 26),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: cardDecoration(),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback onPressed;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 54,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.orange,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
    ),
  );
}

String? requiredField(String? value) =>
    (value?.trim().isEmpty ?? true) ? 'Bu alan zorunludur.' : null;

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
      ? null
      : 'Geçerli bir e-posta adresi girin.';
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.length < 8) return 'Şifre en az 8 karakter olmalıdır.';
  if (!RegExp(r'[A-Z]').hasMatch(password) ||
      !RegExp(r'[a-z]').hasMatch(password) ||
      !RegExp(r'[0-9]').hasMatch(password)) {
    return 'Büyük harf, küçük harf ve rakam kullanın.';
  }
  return null;
}

String authMessage(FirebaseAuthException error) => switch (error.code) {
  'email-already-in-use' => 'Bu e-posta adresi zaten kayıtlı.',
  'invalid-email' => 'E-posta adresi geçersiz.',
  'invalid-credential' ||
  'user-not-found' ||
  'wrong-password' => 'E-posta veya şifre hatalı.',
  'weak-password' => 'Şifre yeterince güçlü değil.',
  'too-many-requests' =>
    'Çok fazla deneme yapıldı. Lütfen daha sonra tekrar deneyin.',
  'network-request-failed' => 'İnternet bağlantısı kurulamadı.',
  _ => error.message ?? 'İşlem tamamlanamadı.',
};

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class FeatureManagementScreen extends StatelessWidget {
  const FeatureManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Özellikler ve QR'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Özellikler'),
              Tab(text: 'Masalar'),
              Tab(text: 'Garsonlar'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('businesses')
                  .doc(uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final features = Map<String, dynamic>.from(
                  snapshot.data?.data()?['features'] as Map? ?? {},
                );
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text(
                      'İşletmenizin kullanacağı özellikleri bağımsız olarak seçin.',
                      style: TextStyle(color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 16),
                    FeatureSwitch(
                      title: 'Masa QR',
                      subtitle: 'Her masa için ayrı QR ve masa bazlı rapor',
                      value: features['tableQr'] == true,
                      onChanged: (value) =>
                          updateFeature(uid, 'tableQr', value),
                    ),
                    FeatureSwitch(
                      title: 'Garson QR',
                      subtitle: 'Her garson için ayrı QR ve performans takibi',
                      value: features['waiterQr'] == true,
                      onChanged: (value) =>
                          updateFeature(uid, 'waiterQr', value),
                    ),
                    FeatureSwitch(
                      title: 'Dijital Menü',
                      subtitle: 'QR web sayfasında ürün kataloğunu göster',
                      value: features['menu'] == true,
                      onChanged: (value) => updateFeature(uid, 'menu', value),
                    ),
                    FeatureSwitch(
                      title: 'Değerlendirme',
                      subtitle: 'Müşteri hesabı olmadan geri bildirim al',
                      value: features['feedback'] != false,
                      onChanged: (value) =>
                          updateFeature(uid, 'feedback', value),
                    ),
                  ],
                );
              },
            ),
            EntityListTab(
              businessId: uid,
              collection: 'tables',
              singular: 'Masa',
              fieldName: 'name',
              maxCount: 20,
            ),
            EntityListTab(
              businessId: uid,
              collection: 'waiters',
              singular: 'Garson',
              fieldName: 'name',
              maxCount: 20,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> updateFeature(String uid, String key, bool value) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final collection in ['businesses', 'publicBusinesses']) {
      batch.update(FirebaseFirestore.instance.collection(collection).doc(uid), {
        'features.$key': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}

class FeatureSwitch extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const FeatureSwitch({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: SwitchListTile(
      value: value,
      onChanged: onChanged,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
    ),
  );
}

class EntityListTab extends StatelessWidget {
  final String businessId;
  final String collection;
  final String singular;
  final String fieldName;
  final int maxCount;

  const EntityListTab({
    super.key,
    required this.businessId,
    required this.collection,
    required this.singular,
    required this.fieldName,
    required this.maxCount,
  });

  CollectionReference<Map<String, dynamic>> get reference => FirebaseFirestore
      .instance
      .collection('businesses')
      .doc(businessId)
      .collection(collection);

  Future<void> add(BuildContext context, int currentCount) async {
    if (currentCount >= maxCount) {
      showMessage(context, '$singular sınırı $maxCount kayıttır.');
      return;
    }
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$singular Ekle'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: '$singular adı/numarası'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.isEmpty) return;
    try {
      await appFunctions.httpsCallable('createBusinessEntity').call({
        'type': collection,
        'name': result,
      });
    } on FirebaseFunctionsException catch (error) {
      if (functionsUnavailable(error)) {
        await reference.add({
          fieldName: result,
          'active': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else if (context.mounted) {
        showMessage(context, error.message ?? 'Kayıt eklenemedi.');
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: reference.orderBy('createdAt').snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          return Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  '${docs.length} / $maxCount $singular',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textSoft,
                  ),
                ),
                const SizedBox(height: 12),
                if (docs.isEmpty)
                  Text('Henüz $singular eklenmedi. Bu adım isteğe bağlıdır.'),
                ...docs.map(
                  (doc) => Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text('${docs.indexOf(doc) + 1}'),
                      ),
                      title: Text(
                        doc.data()[fieldName]?.toString() ?? singular,
                      ),
                      subtitle: Text(
                        doc.data()['active'] == false ? 'Pasif' : 'Aktif',
                      ),
                      onTap: () => showQrDialog(
                        context,
                        businessId,
                        collection == 'tables' ? 'table' : 'waiter',
                        doc.id,
                        doc.data()[fieldName]?.toString() ?? singular,
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) async {
                          if (value == 'toggle') {
                            await doc.reference.update({
                              'active': doc.data()['active'] == false,
                            });
                          }
                          if (value == 'delete') await doc.reference.delete();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'toggle',
                            child: Text('Aktif/Pasif'),
                          ),
                          PopupMenuItem(value: 'delete', child: Text('Sil')),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => add(context, docs.length),
              icon: const Icon(Icons.add),
              label: Text('$singular Ekle'),
            ),
          );
        },
      );
}

Future<void> showQrDialog(
  BuildContext context,
  String businessId,
  String target,
  String targetId,
  String title,
) {
  final url = Uri.https('servis-pro-e0adb.web.app', '/q', {
    'business': businessId,
    target: targetId,
  }).toString();
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('$title QR Kodu'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QrImageView(data: url, size: 230, backgroundColor: Colors.white),
          const SizedBox(height: 12),
          SelectableText(
            url,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textSoft),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Kapat'),
        ),
      ],
    ),
  );
}

class MenuManagementScreen extends StatelessWidget {
  const MenuManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final reference = FirebaseFirestore.instance
        .collection('publicBusinesses')
        .doc(uid)
        .collection('menuItems');
    return Scaffold(
      appBar: AppBar(title: const Text('Dijital Menü')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: reference.orderBy('category').snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Ürün adı zorunludur. Kategori, açıklama, görsel ve fiyat alanları isteğe bağlıdır.',
                style: TextStyle(color: AppColors.textSoft),
              ),
              const SizedBox(height: 16),
              if (docs.isEmpty)
                const Text(
                  'Menünüz boş. Menü özelliğini ürün eklemeden de kapalı tutabilirsiniz.',
                ),
              ...docs.map((doc) {
                final item = doc.data();
                final price = item['price'];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: item['imageUrl']?.toString().isNotEmpty == true
                        ? CircleAvatar(
                            backgroundImage: NetworkImage(item['imageUrl']),
                          )
                        : const CircleAvatar(
                            child: Icon(Icons.restaurant_menu_rounded),
                          ),
                    title: Text(
                      item['name'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      [item['category'], item['description']]
                          .where(
                            (value) => value?.toString().isNotEmpty == true,
                          )
                          .join(' • '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (price != null)
                          Text(
                            '${price.toStringAsFixed(2)} ₺',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        IconButton(
                          onPressed: () => doc.reference.delete(),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    onTap: () =>
                        showMenuItemEditor(context, reference, document: doc),
                  ),
                );
              }),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showMenuItemEditor(context, reference),
        icon: const Icon(Icons.add),
        label: const Text('Ürün Ekle'),
      ),
    );
  }
}

Future<void> showMenuItemEditor(
  BuildContext context,
  CollectionReference<Map<String, dynamic>> reference, {
  DocumentSnapshot<Map<String, dynamic>>? document,
}) async {
  final data = document?.data() ?? {};
  final name = TextEditingController(text: data['name']);
  final category = TextEditingController(text: data['category']);
  final description = TextEditingController(text: data['description']);
  final imageUrl = TextEditingController(text: data['imageUrl']);
  String imagePath = data['imagePath']?.toString() ?? '';
  String? newlyUploadedPath;
  final price = TextEditingController(text: data['price']?.toString());
  bool active = data['active'] != false;
  final result = await showDialog<Map<String, dynamic>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(document == null ? 'Ürün Ekle' : 'Ürünü Düzenle'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Ürün adı *'),
              ),
              TextField(
                controller: category,
                decoration: const InputDecoration(
                  labelText: 'Kategori (isteğe bağlı)',
                ),
              ),
              TextField(
                controller: description,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Açıklama (isteğe bağlı)',
                ),
              ),
              TextField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Fiyat (isteğe bağlı)',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final file = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 82,
                    maxWidth: 1600,
                  );
                  if (file == null) return;
                  final uid = FirebaseAuth.instance.currentUser!.uid;
                  final storage = FirebaseStorage.instance.ref(
                    'businesses/$uid/menu/${DateTime.now().millisecondsSinceEpoch}.jpg',
                  );
                  await storage.putData(
                    await file.readAsBytes(),
                    SettableMetadata(contentType: 'image/jpeg'),
                  );
                  imageUrl.text = await storage.getDownloadURL();
                  if (newlyUploadedPath != null) {
                    await FirebaseStorage.instance
                        .ref(newlyUploadedPath!)
                        .delete()
                        .catchError((_) {});
                  }
                  imagePath = storage.fullPath;
                  newlyUploadedPath = storage.fullPath;
                  setState(() {});
                },
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  imageUrl.text.isEmpty
                      ? 'Galeriden Görsel Seç'
                      : 'Görseli Değiştir',
                ),
              ),
              if (imageUrl.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Image.network(
                    imageUrl.text,
                    height: 100,
                    fit: BoxFit.cover,
                  ),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Menüde göster'),
                value: active,
                onChanged: (value) => setState(() => active = value),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty) return;
              Navigator.pop(context, {
                'name': name.text.trim(),
                'category': category.text.trim(),
                'description': description.text.trim(),
                'imageUrl': imageUrl.text.trim(),
                'imagePath': imagePath,
                'price': double.tryParse(price.text.replaceAll(',', '.')),
                'active': active,
                'updatedAt': FieldValue.serverTimestamp(),
                if (document == null) 'createdAt': FieldValue.serverTimestamp(),
              });
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ),
  );
  for (final controller in [name, category, description, imageUrl, price]) {
    controller.dispose();
  }
  if (result == null) {
    if (newlyUploadedPath != null) {
      await FirebaseStorage.instance
          .ref(newlyUploadedPath!)
          .delete()
          .catchError((_) {});
    }
    return;
  }
  if (document == null) {
    await reference.add(result);
  } else {
    await document.reference.update(result);
  }
}

class PublicQrScreen extends StatefulWidget {
  const PublicQrScreen({super.key});

  @override
  State<PublicQrScreen> createState() => _PublicQrScreenState();
}

class _PublicQrScreenState extends State<PublicQrScreen> {
  int score = 0;
  final comment = TextEditingController();
  bool sent = false;
  bool busy = false;

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final businessId = Uri.base.queryParameters['business'] ?? '';
    final tableId = Uri.base.queryParameters['table'];
    final waiterId = Uri.base.queryParameters['waiter'];
    if (businessId.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('QR bağlantısı geçersiz.')),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('publicBusinesses')
          .doc(businessId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SplashScreen();
        if (!snapshot.data!.exists) {
          return const Scaffold(
            body: Center(child: Text('İşletme bulunamadı.')),
          );
        }
        final data = snapshot.data!.data()!;
        final features = Map<String, dynamic>.from(
          data['features'] as Map? ?? {},
        );
        final menuEnabled = features['menu'] == true;
        final feedbackEnabled = features['feedback'] != false;
        final tabs = <Tab>[];
        final pages = <Widget>[];
        if (menuEnabled) {
          tabs.add(
            const Tab(icon: Icon(Icons.restaurant_menu_rounded), text: 'Menü'),
          );
          pages.add(PublicMenuTab(businessId: businessId));
        }
        if (feedbackEnabled) {
          tabs.add(
            const Tab(icon: Icon(Icons.star_rounded), text: 'Değerlendir'),
          );
          pages.add(
            sent
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.green,
                            size: 72,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Teşekkür ederiz',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Geri bildiriminiz işletme yöneticisine iletildi.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : feedbackForm(businessId, tableId, waiterId),
          );
        }
        if (tabs.isEmpty) {
          return const Scaffold(
            body: Center(
              child: Text('Bu QR için açık bir özellik bulunmuyor.'),
            ),
          );
        }
        return DefaultTabController(
          length: tabs.length,
          child: Scaffold(
            appBar: AppBar(
              title: Text(data['businessName'] ?? 'Servis Pro Kafe/Restoran'),
              bottom: TabBar(tabs: tabs),
            ),
            body: TabBarView(children: pages),
          ),
        );
      },
    );
  }

  Widget feedbackForm(String businessId, String? tableId, String? waiterId) =>
      ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (tableId != null || waiterId != null) ...[
            Chip(
              avatar: Icon(
                tableId != null
                    ? Icons.table_restaurant_rounded
                    : Icons.person_rounded,
              ),
              label: Text(
                tableId != null
                    ? 'Masaya özel değerlendirme'
                    : 'Garsona özel değerlendirme',
              ),
            ),
            const SizedBox(height: 12),
          ],
          const Text(
            'Servisimizi değerlendirir misiniz?',
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          const Text(
            'Geri bildiriminiz servis kalitemizi artırmamıza yardımcı olur.',
            style: TextStyle(color: AppColors.textSoft),
          ),
          const SizedBox(height: 28),
          const Text(
            'Genel memnuniyet puanınız',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (index) => IconButton(
                onPressed: () => setState(() => score = index + 1),
                icon: Icon(
                  index < score
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: AppColors.orange,
                  size: 38,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: comment,
            maxLines: 4,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Yorumunuz (isteğe bağlı)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Değerlendirmeyi Gönder',
            busy: busy,
            onPressed: () async {
              if (score == 0) {
                showMessage(context, 'Lütfen bir puan seçin.');
                return;
              }
              setState(() => busy = true);
              try {
                await appFunctions.httpsCallable('submitFeedback').call({
                  'businessId': businessId,
                  'score': score,
                  'comment': comment.text.trim(),
                  'tableId': tableId,
                  'waiterId': waiterId,
                });
                if (mounted) setState(() => sent = true);
              } on FirebaseFunctionsException catch (error) {
                if (functionsUnavailable(error)) {
                  try {
                    await FirebaseFirestore.instance
                        .collection('publicBusinesses')
                        .doc(businessId)
                        .collection('feedback')
                        .add({
                          'score': score,
                          'comment': comment.text.trim(),
                          'tableId': tableId,
                          'waiterId': waiterId,
                          'createdAt': FieldValue.serverTimestamp(),
                        });
                    if (mounted) setState(() => sent = true);
                  } on FirebaseException catch (fallbackError) {
                    if (mounted) {
                      showMessage(
                        context,
                        fallbackError.message ?? 'Değerlendirme gönderilemedi.',
                      );
                    }
                  }
                } else if (mounted) {
                  showMessage(
                    context,
                    error.message ??
                        'Değerlendirme gönderilemedi. Lütfen tekrar deneyin.',
                  );
                }
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
          ),
        ],
      );
}

class PublicMenuTab extends StatelessWidget {
  final String businessId;
  const PublicMenuTab({super.key, required this.businessId});

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('publicBusinesses')
            .doc(businessId)
            .collection('menuItems')
            .where('active', isEqualTo: true)
            .snapshots(),
        builder: (context, snapshot) {
          final items = snapshot.data?.docs ?? [];
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return const Center(child: Text('Menü henüz hazırlanıyor.'));
          }
          items.sort(
            (a, b) => (a.data()['category'] ?? '').toString().compareTo(
              (b.data()['category'] ?? '').toString(),
            ),
          );
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index].data();
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: item['imageUrl']?.toString().isNotEmpty == true
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            item['imageUrl'],
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                        )
                      : null,
                  title: Text(
                    item['name'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(
                    [item['category'], item['description']]
                        .where((value) => value?.toString().isNotEmpty == true)
                        .join('\n'),
                  ),
                  trailing: item['price'] == null
                      ? null
                      : Text(
                          '${(item['price'] as num).toStringAsFixed(2)} ₺',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.orange,
                          ),
                        ),
                ),
              );
            },
          );
        },
      );
}

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final password = TextEditingController();
  bool confirmed = false;
  bool busy = false;

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> deleteCollection(
    CollectionReference<Map<String, dynamic>> reference,
  ) async {
    while (true) {
      final snapshot = await reference.limit(400).get();
      if (snapshot.docs.isEmpty) return;
      final batch = FirebaseFirestore.instance.batch();
      for (final document in snapshot.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
    }
  }

  Future<void> deleteStorageFolder(Reference reference) async {
    final result = await reference.listAll();
    for (final item in result.items) {
      await item.delete();
    }
    for (final prefix in result.prefixes) {
      await deleteStorageFolder(prefix);
    }
  }

  Future<void> deleteClientData(User user) async {
    final privateBusiness = FirebaseFirestore.instance
        .collection('businesses')
        .doc(user.uid);
    final publicBusiness = FirebaseFirestore.instance
        .collection('publicBusinesses')
        .doc(user.uid);
    for (final reference in [
      privateBusiness.collection('tables'),
      privateBusiness.collection('waiters'),
      privateBusiness.collection('devices'),
      publicBusiness.collection('menuItems'),
      publicBusiness.collection('feedback'),
    ]) {
      await deleteCollection(reference);
    }
    try {
      await deleteStorageFolder(
        FirebaseStorage.instance.ref('businesses/${user.uid}'),
      );
    } on FirebaseException catch (_) {}
    final batch = FirebaseFirestore.instance.batch();
    batch.delete(FirebaseFirestore.instance.collection('users').doc(user.uid));
    batch.delete(publicBusiness);
    batch.delete(privateBusiness);
    await batch.commit();
  }

  Future<void> deleteAccount() async {
    if (!confirmed || password.text.isEmpty) {
      showMessage(context, 'Onayı işaretleyin ve mevcut şifrenizi girin.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser!;
    setState(() => busy = true);
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: user.email!,
          password: password.text,
        ),
      );
      await user.getIdToken(true);
      try {
        await appFunctions.httpsCallable('deleteAccount').call();
      } on FirebaseFunctionsException catch (error) {
        if (!functionsUnavailable(error)) rethrow;
        await deleteClientData(user);
        await user.delete();
      }
      await FirebaseAuth.instance.signOut();
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } on FirebaseAuthException catch (error) {
      if (mounted) showMessage(context, authMessage(error));
    } on FirebaseFunctionsException catch (error) {
      if (mounted) showMessage(context, error.message ?? 'Hesap silinemedi.');
    } on FirebaseException catch (error) {
      if (mounted) {
        showMessage(
          context,
          'Veriler silinemedi: ${error.message ?? error.code}',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hesabı Sil')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.warning_amber_rounded, size: 72, color: AppColors.red),
        const SizedBox(height: 18),
        const Text(
          'Bu işlem geri alınamaz',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        const Text(
          'Yönetici hesabınız, işletme kaydınız, masalar, garsonlar, menü ve müşteri geri bildirimleri kalıcı olarak silinir.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSoft, height: 1.5),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Mevcut şifreniz'),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: confirmed,
          onChanged: (value) => setState(() => confirmed = value ?? false),
          title: const Text(
            'Tüm verilerin kalıcı olarak silineceğini anlıyorum.',
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        PrimaryButton(
          label: 'Hesabımı ve Verilerimi Sil',
          busy: busy,
          onPressed: deleteAccount,
        ),
      ],
    ),
  );
}
