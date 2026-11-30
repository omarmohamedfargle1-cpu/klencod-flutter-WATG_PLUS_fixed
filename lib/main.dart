import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = WatgController();
  await controller.loadState();
  runApp(WatgScope(controller: controller, child: const WatgPlusApp()));
}

class WatgScope extends InheritedNotifier<WatgController> {
  const WatgScope({
    super.key,
    required WatgController controller,
    required super.child,
  }) : super(notifier: controller);

  static WatgController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<WatgScope>();
    assert(scope != null, 'WatgScope not found in context');
    return scope!.notifier!;
  }
}

enum FontPreset { defaultFont, iphoneStyle, samsungStyle }

enum AppThemePreset { obsidianNeon, emeraldGlass, royalViolet }

class WatgAccount {
  final String id;
  final String name;
  final String platform;
  final String phoneOrHandle;
  final DateTime knownSince;

  WatgAccount({
    required this.id,
    required this.name,
    required this.platform,
    required this.phoneOrHandle,
    required this.knownSince,
  });
}

class VisitorLogItem {
  final String name;
  final String platform;
  final String timeAgo;
  final int visitCount;

  VisitorLogItem({
    required this.name,
    required this.platform,
    required this.timeAgo,
    required this.visitCount,
  });
}

class StoryArchiveItem {
  final String id;
  final String sender;
  final String platform;
  final String caption;
  final String mediaType;
  final String savedAt;

  StoryArchiveItem({
    required this.id,
    required this.sender,
    required this.platform,
    required this.caption,
    required this.mediaType,
    required this.savedAt,
  });
}

class WatgController extends ChangeNotifier {
  String decoratedTitle = '𝒲𝒜𝒯𝒢 𝒫𝐿𝒰𝒮';
  bool neonBorderEnabled = true;
  bool glassBlurEnabled = true;
  double glassOpacity = 0.22;
  bool autoRotateWallpaper = true;
  int wallpaperIndex = 0;
  final customGalleryWallpapers = <String>[];
  FontPreset fontPreset = FontPreset.defaultFont;
  AppThemePreset themePreset = AppThemePreset.obsidianNeon;

  bool waAutoForwardEnabled = true;
  bool tgAutoForwardEnabled = true;
  bool dualDirectionSync = true;
  String botToken = '';
  String targetChatId = '';
  String directForwardPhone = '';

  bool spamAlertEnabled = true;
  int spamThresholdPerMinute = 12;
  int currentMessageRate = 4;
  bool hideReadReceipts = true;
  bool freezeLastSeen = false;
  bool onlyFavoritesFilter = false;
  final favoriteChats = <String, bool>{
    'مجموعة الفريق الأساسي': true,
    'قناة التنبيهات': true,
    'دعم WATG': false,
    'أرشيف الرسائل الخاصة': false,
  };

  final visitorLogs = <VisitorLogItem>[
    VisitorLogItem(name: 'أحمد سامي', platform: 'WA', timeAgo: 'منذ 3 دقائق', visitCount: 4),
    VisitorLogItem(name: 'سارة منصور', platform: 'TG', timeAgo: 'منذ 18 دقيقة', visitCount: 2),
    VisitorLogItem(name: 'كريم عادل', platform: 'WA', timeAgo: 'منذ ساعة', visitCount: 6),
  ];

  String activeAccountId = 'acc_1';
  final accounts = <WatgAccount>[
    WatgAccount(
      id: 'acc_1',
      name: 'الحساب الأساسي',
      platform: 'WA + TG',
      phoneOrHandle: '+20 100 000 0001',
      knownSince: DateTime(2024, 5, 10),
    ),
    WatgAccount(
      id: 'acc_2',
      name: 'حساب الإدارة والبوتات',
      platform: 'TG Bot',
      phoneOrHandle: '@watg_admin_hub',
      knownSince: DateTime(2025, 1, 20),
    ),
    WatgAccount(
      id: 'acc_3',
      name: 'حساب التجارب السريعة',
      platform: 'WA',
      phoneOrHandle: '+20 111 222 3334',
      knownSince: DateTime(2025, 8, 15),
    ),
  ];

  final storiesArchive = <StoryArchiveItem>[
    StoryArchiveItem(
      id: 'st_1',
      sender: 'مروان حسن',
      platform: 'WA',
      caption: 'لقطة سريعة من الرحلة اليومية',
      mediaType: 'صورة',
      savedAt: 'اليوم 11:20 ص',
    ),
    StoryArchiveItem(
      id: 'st_2',
      sender: 'نور الهدى',
      platform: 'TG',
      caption: 'مقطع صوتي محفوظ تلقائيًا',
      mediaType: 'صوت',
      savedAt: 'أمس 09:45 م',
    ),
  ];

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool isMusicPlaying = false;
  bool autoPauseOnVoiceNote = true;
  bool isVoiceNoteActive = false;
  int currentTrackIndex = 0;
  final tracks = <Map<String, String>>[
    {'title': 'نبض الليل الهادئ', 'artist': 'WATG Synth'},
    {'title': 'أفق زجاجي', 'artist': 'Neon Waves'},
    {'title': 'إيقاع التركيز', 'artist': 'Glass Studio'},
  ];

  final builtinGradients = <List<Color>>[
    [const Color(0xFF090B10), const Color(0xFF132238), const Color(0xFF0A121E)],
    [const Color(0xFF0C1713), const Color(0xFF13362B), const Color(0xFF08120F)],
    [const Color(0xFF150C21), const Color(0xFF2B1444), const Color(0xFF0D0814)],
  ];

  WatgAccount get activeAccount =>
      accounts.firstWhere((a) => a.id == activeAccountId, orElse: () => accounts.first);

  Color get primaryAccent {
    switch (themePreset) {
      case AppThemePreset.obsidianNeon:
        return const Color(0xFF00F5D4);
      case AppThemePreset.emeraldGlass:
        return const Color(0xFF2CEAA3);
      case AppThemePreset.royalViolet:
        return const Color(0xFFB565FF);
    }
  }

  Color get secondaryAccent {
    switch (themePreset) {
      case AppThemePreset.obsidianNeon:
        return const Color(0xFF00BBF9);
      case AppThemePreset.emeraldGlass:
        return const Color(0xFF7AE582);
      case AppThemePreset.royalViolet:
        return const Color(0xFFFF5CA8);
    }
  }

  String? get fontFamilyName {
    switch (fontPreset) {
      case FontPreset.defaultFont:
        return null;
      case FontPreset.iphoneStyle:
        return 'sans-serif-light';
      case FontPreset.samsungStyle:
        return 'sans-serif-medium';
    }
  }

  Future<void> loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      decoratedTitle = prefs.getString('decoratedTitle') ?? decoratedTitle;
      neonBorderEnabled = prefs.getBool('neonBorderEnabled') ?? neonBorderEnabled;
      glassBlurEnabled = prefs.getBool('glassBlurEnabled') ?? glassBlurEnabled;
      autoRotateWallpaper = prefs.getBool('autoRotateWallpaper') ?? autoRotateWallpaper;
      waAutoForwardEnabled = prefs.getBool('waAutoForwardEnabled') ?? waAutoForwardEnabled;
      tgAutoForwardEnabled = prefs.getBool('tgAutoForwardEnabled') ?? tgAutoForwardEnabled;
      dualDirectionSync = prefs.getBool('dualDirectionSync') ?? dualDirectionSync;
      botToken = prefs.getString('botToken') ?? botToken;
      targetChatId = prefs.getString('targetChatId') ?? targetChatId;
      directForwardPhone = prefs.getString('directForwardPhone') ?? directForwardPhone;
      spamAlertEnabled = prefs.getBool('spamAlertEnabled') ?? spamAlertEnabled;
      spamThresholdPerMinute = prefs.getInt('spamThresholdPerMinute') ?? spamThresholdPerMinute;
      hideReadReceipts = prefs.getBool('hideReadReceipts') ?? hideReadReceipts;
      freezeLastSeen = prefs.getBool('freezeLastSeen') ?? freezeLastSeen;
      autoPauseOnVoiceNote = prefs.getBool('autoPauseOnVoiceNote') ?? autoPauseOnVoiceNote;
      activeAccountId = prefs.getString('activeAccountId') ?? activeAccountId;
      themePreset = AppThemePreset.values[
          (prefs.getInt('themePreset') ?? 0).clamp(0, AppThemePreset.values.length - 1)];
      fontPreset = FontPreset.values[
          (prefs.getInt('fontPreset') ?? 0).clamp(0, FontPreset.values.length - 1)];
      final savedGallery = prefs.getStringList('customGalleryWallpapers');
      if (savedGallery != null) {
        customGalleryWallpapers
          ..clear()
          ..addAll(savedGallery);
      }
    } catch (_) {}
  }

  Future<void> saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('decoratedTitle', decoratedTitle);
      await prefs.setBool('neonBorderEnabled', neonBorderEnabled);
      await prefs.setBool('glassBlurEnabled', glassBlurEnabled);
      await prefs.setBool('autoRotateWallpaper', autoRotateWallpaper);
      await prefs.setBool('waAutoForwardEnabled', waAutoForwardEnabled);
      await prefs.setBool('tgAutoForwardEnabled', tgAutoForwardEnabled);
      await prefs.setBool('dualDirectionSync', dualDirectionSync);
      await prefs.setString('botToken', botToken);
      await prefs.setString('targetChatId', targetChatId);
      await prefs.setString('directForwardPhone', directForwardPhone);
      await prefs.setBool('spamAlertEnabled', spamAlertEnabled);
      await prefs.setInt('spamThresholdPerMinute', spamThresholdPerMinute);
      await prefs.setBool('hideReadReceipts', hideReadReceipts);
      await prefs.setBool('freezeLastSeen', freezeLastSeen);
      await prefs.setBool('autoPauseOnVoiceNote', autoPauseOnVoiceNote);
      await prefs.setString('activeAccountId', activeAccountId);
      await prefs.setInt('themePreset', themePreset.index);
      await prefs.setInt('fontPreset', fontPreset.index);
      await prefs.setStringList('customGalleryWallpapers', customGalleryWallpapers);
    } catch (_) {}
  }

  void rotateWallpaperTick() {
    if (!autoRotateWallpaper) return;
    final total = builtinGradients.length + customGalleryWallpapers.length;
    if (total > 0) {
      wallpaperIndex = (wallpaperIndex + 1) % total;
      notifyListeners();
    }
  }

  Future<void> pickWallpaperFromGallery() async {
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(source: ImageSource.gallery);
      if (file != null) {
        customGalleryWallpapers.add(file.path);
        wallpaperIndex = builtinGradients.length + customGalleryWallpapers.length - 1;
        await saveState();
        notifyListeners();
      }
    } catch (_) {}
  }

  void simulateIncomingMessage({required String platform, required String sender}) {
    currentMessageRate += 1;
    if (autoRotateWallpaper) {
      rotateWallpaperTick();
    }
    visitorLogs.insert(
      0,
      VisitorLogItem(
        name: sender,
        platform: platform,
        timeAgo: 'الآن',
        visitCount: 1,
      ),
    );
    if (visitorLogs.length > 25) {
      visitorLogs.removeLast();
    }
    notifyListeners();
  }

  void resetRateCounter() {
    currentMessageRate = 0;
    notifyListeners();
  }

  Future<void> toggleMusic() async {
    if (isVoiceNoteActive && !isMusicPlaying && autoPauseOnVoiceNote) {
      return;
    }
    isMusicPlaying = !isMusicPlaying;
    try {
      if (!isMusicPlaying) {
        await _audioPlayer.pause();
      }
    } catch (_) {}
    notifyListeners();
  }

  void setVoiceNoteActive(bool active) {
    isVoiceNoteActive = active;
    if (active && autoPauseOnVoiceNote && isMusicPlaying) {
      isMusicPlaying = false;
      _audioPlayer.pause().catchError((_) {});
    }
    notifyListeners();
  }

  void nextTrack() {
    currentTrackIndex = (currentTrackIndex + 1) % tracks.length;
    notifyListeners();
  }

  void addArchivedStory({
    required String sender,
    required String platform,
    required String caption,
    required String mediaType,
  }) {
    storiesArchive.insert(
      0,
      StoryArchiveItem(
        id: 'st_${DateTime.now().millisecondsSinceEpoch}',
        sender: sender,
        platform: platform,
        caption: caption,
        mediaType: mediaType,
        savedAt: 'الآن',
      ),
    );
    notifyListeners();
  }

  Future<String> sendTestTelegramForward(String sampleText) async {
    if (botToken.trim().isEmpty || targetChatId.trim().isEmpty) {
      return 'تم تسجيل التحويل محليًا (أدخل Bot Token و Chat ID للإرسال الفعلي عبر Telegram API).';
    }
    try {
      final uri = Uri.parse('https://api.telegram.org/bot${botToken.trim()}/sendMessage');
      final res = await http
          .post(uri, body: {'chat_id': targetChatId.trim(), 'text': sampleText})
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        return 'تم إرسال رسالة الاختبار بنجاح إلى تيليجرام.';
      }
      return 'تعذر الإرسال (رمز الاستجابة: ${res.statusCode}).';
    } catch (e) {
      return 'حدث خطأ أثناء الاتصال: $e';
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}

class WatgPlusApp extends StatelessWidget {
  const WatgPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = WatgScope.of(context);
    return MaterialApp(
      title: 'WATG Plus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: ctrl.fontFamilyName,
        scaffoldBackgroundColor: const Color(0xFF07090E),
        colorScheme: ColorScheme.dark(
          primary: ctrl.primaryAccent,
          secondary: ctrl.secondaryAccent,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class DynamicBackground extends StatelessWidget {
  final Widget child;
  const DynamicBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final ctrl = WatgScope.of(context);
    final totalBuiltin = ctrl.builtinGradients.length;
    Widget bg;
    if (ctrl.wallpaperIndex < totalBuiltin) {
      final colors = ctrl.builtinGradients[ctrl.wallpaperIndex];
      bg = Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
      );
    } else {
      final galleryIdx = (ctrl.wallpaperIndex - totalBuiltin)
          .clamp(0, ctrl.customGalleryWallpapers.length - 1);
      final path = ctrl.customGalleryWallpapers[galleryIdx];
      bg = Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: const Color(0xFF090B10)),
          ),
          Container(color: Colors.black.withValues(alpha: 0.45)),
        ],
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: bg),
        Positioned.fill(child: child),
      ],
    );
  }
}

class GlassNeonCard extends StatefulWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const GlassNeonCard({
    super.key,
    required this.child,
    this.radius = 18,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  @override
  State<GlassNeonCard> createState() => _GlassNeonCardState();
}

class _GlassNeonCardState extends State<GlassNeonCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = WatgScope.of(context);

    Widget content = Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: ctrl.glassBlurEnabled ? ctrl.glassOpacity : 0.65),
        borderRadius: BorderRadius.circular(widget.radius),
        border: ctrl.neonBorderEnabled
            ? null
            : Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.2),
      ),
      child: widget.child,
    );

    if (ctrl.glassBlurEnabled) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: content,
        ),
      );
    }

    if (ctrl.neonBorderEnabled) {
      content = AnimatedBuilder(
        animation: _anim,
        builder: (_, child) {
          return CustomPaint(
            painter: _NeonBorderPainter(
              progress: _anim.value,
              radius: widget.radius,
              colorA: ctrl.primaryAccent,
              colorB: ctrl.secondaryAccent,
            ),
            child: child,
          );
        },
        child: content,
      );
    }

    if (widget.onTap != null) {
      return InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(widget.radius),
        child: content,
      );
    }
    return content;
  }
}

class _NeonBorderPainter extends CustomPainter {
  final double progress;
  final double radius;
  final Color colorA;
  final Color colorB;

  _NeonBorderPainter({
    required this.progress,
    required this.radius,
    required this.colorA,
    required this.colorB,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: GradientRotation(progress * math.pi * 2),
        colors: [colorA, colorB, Colors.white.withValues(alpha: 0.7), colorA],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _NeonBorderPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.colorA != colorA ||
      oldDelegate.colorB != colorB;
}

class FixedHeader extends StatefulWidget {
  const FixedHeader({super.key});

  @override
  State<FixedHeader> createState() => _FixedHeaderState();
}

class _FixedHeaderState extends State<FixedHeader> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _clockText(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _dateText(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '${dt.year}/$mo/$d';
  }

  String _knownSinceText(DateTime since) {
    final diff = DateTime.now().difference(since);
    final days = diff.inDays;
    final months = days ~/ 30;
    if (months > 0) {
      return '$months شهر ($days يوم)';
    }
    return '$days يوم';
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = WatgScope.of(context);
    final acc = ctrl.activeAccount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: GlassNeonCard(
        radius: 20,
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: Text(
                ctrl.decoratedTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.4,
                  shadows: [
                    Shadow(color: ctrl.primaryAccent.withValues(alpha: 0.7), blurRadius: 12),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الساعة: ${_clockText(_now)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                Text(
                  'التاريخ: ${_dateText(_now)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الحساب: ${acc.name}',
                  style: TextStyle(color: ctrl.primaryAccent, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Text(
                  'معروف منذ: ${_knownSinceText(acc.knownSince)}',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = WatgScope.of(context);
    final isSpamHigh =
        ctrl.spamAlertEnabled && ctrl.currentMessageRate >= ctrl.spamThresholdPerMinute;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: DynamicBackground(
          child: SafeArea(
            child: Column(
              children: [
                const FixedHeader(),
                if (isSpamHigh)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.redAccent),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.amberAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'تنبيه سرعة السبام: معدل الرسائل (${ctrl.currentMessageRate}/د) تجاوز الحد (${ctrl.spamThresholdPerMinute}/د)!',
                              style: const TextStyle(color: Colors.white, fontSize: 12.5),
                            ),
                          ),
                          TextButton(
                            onPressed: ctrl.resetRateCounter,
                            child: const Text('تصفير'),
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        GlassNeonCard(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PlatformHubScreen(platform: 'WA'),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.chat_bubble_outline, color: ctrl.primaryAccent, size: 28),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'واتساب (WA)',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'التحويل التلقائي، المفضلة، الزوار، وإخفاء القراءة',
                                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_left, color: Colors.white70),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GlassNeonCard(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PlatformHubScreen(platform: 'TG'),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.send_outlined, color: ctrl.secondaryAccent, size: 28),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'تيليجرام (TG)',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'ربط Bot Token و Chat ID والتحويل الثنائي المباشر',
                                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_left, color: Colors.white70),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GlassNeonCard(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SettingsHubScreen()),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.settings_outlined, color: Colors.white, size: 28),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'الإعدادات',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'النيون والبلور، الحسابات، أرشيف الستوريات، البلاغات، والموسيقى',
                                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_left, color: Colors.white70),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        GlassNeonCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'معدل الرسائل: ${ctrl.currentMessageRate}/د',
                                style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                              ),
                              ElevatedButton.icon(
                                onPressed: () => ctrl.simulateIncomingMessage(
                                  platform: 'WA/TG',
                                  sender: 'مستخدم نشط',
                                ),
                                icon: const Icon(Icons.bolt, size: 16),
                                label: const Text('محاكاة رسالة'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PlatformHubScreen extends StatefulWidget {
  final String platform;
  const PlatformHubScreen({super.key, required this.platform});

  @override
  State<PlatformHubScreen> createState() => _PlatformHubScreenState();
}

class _PlatformHubScreenState extends State<PlatformHubScreen> {
  late TextEditingController _botTokenCtrl;
  late TextEditingController _chatIdCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _testMsgCtrl;
  String _statusMsg = '';

  @override
  void initState() {
    super.initState();
    _botTokenCtrl = TextEditingController();
    _chatIdCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _testMsgCtrl = TextEditingController(text: 'رسالة اختبار تحويل من WATG Plus');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ctrl = WatgScope.of(context);
    if (_botTokenCtrl.text.isEmpty && ctrl.botToken.isNotEmpty) {
      _botTokenCtrl.text = ctrl.botToken;
    }
    if (_chatIdCtrl.text.isEmpty && ctrl.targetChatId.isNotEmpty) {
      _chatIdCtrl.text = ctrl.targetChatId;
    }
    if (_phoneCtrl.text.isEmpty && ctrl.directForwardPhone.isNotEmpty) {
      _phoneCtrl.text = ctrl.directForwardPhone;
    }
  }

  @override
  void dispose() {
    _botTokenCtrl.dispose();
    _chatIdCtrl.dispose();
    _phoneCtrl.dispose();
    _testMsgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = WatgScope.of(context);
    final isWa = widget.platform == 'WA';
    final title = isWa ? 'واتساب (WA)' : 'تيليجرام (TG)';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(title), backgroundColor: Colors.black45),
        body: DynamicBackground(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              GlassNeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'التحويل التلقائي ثنائي الاتجاه ($title)',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    SwitchListTile(
                      title: Text(isWa ? 'تفعيل تحويل واتساب' : 'تفعيل تحويل تيليجرام'),
                      value: isWa ? ctrl.waAutoForwardEnabled : ctrl.tgAutoForwardEnabled,
                      onChanged: (v) {
                        if (isWa) {
                          ctrl.waAutoForwardEnabled = v;
                        } else {
                          ctrl.tgAutoForwardEnabled = v;
                        }
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      title: const Text('مزامنة ثنائية الاتجاه (WA <-> TG)'),
                      value: ctrl.dualDirectionSync,
                      onChanged: (v) {
                        ctrl.dualDirectionSync = v;
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    TextField(
                      controller: _botTokenCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Telegram Bot Token',
                        hintText: '123456:ABC-DEF...',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _chatIdCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Target Chat ID',
                        hintText: '-1001234567890',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'رقم الهاتف للتحويل المباشر',
                        hintText: '+2010xxxxxxxx',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: () async {
                            ctrl.botToken = _botTokenCtrl.text.trim();
                            ctrl.targetChatId = _chatIdCtrl.text.trim();
                            ctrl.directForwardPhone = _phoneCtrl.text.trim();
                            await ctrl.saveState();
                            setState(() => _statusMsg = 'تم حفظ إعدادات التحويل.');
                          },
                          child: const Text('حفظ الإعدادات'),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () async {
                            setState(() => _statusMsg = 'جاري الإرسال...');
                            final res = await ctrl.sendTestTelegramForward(_testMsgCtrl.text);
                            setState(() => _statusMsg = res);
                          },
                          child: const Text('اختبار إرسال'),
                        ),
                      ],
                    ),
                    if (_statusMsg.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        _statusMsg,
                        style: TextStyle(color: ctrl.primaryAccent, fontSize: 12.5),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassNeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الخصوصية، السبام، وفلترة المفضلة',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    SwitchListTile(
                      title: const Text('تجاوز علامة القراءة (إخفاء الصح الأزرق)'),
                      value: ctrl.hideReadReceipts,
                      onChanged: (v) {
                        ctrl.hideReadReceipts = v;
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      title: const Text('تجميد آخر ظهور / الطابع الزمني'),
                      value: ctrl.freezeLastSeen,
                      onChanged: (v) {
                        ctrl.freezeLastSeen = v;
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      title: const Text('تنبيه سرعة السبام'),
                      value: ctrl.spamAlertEnabled,
                      onChanged: (v) {
                        ctrl.spamAlertEnabled = v;
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      title: const Text('فلترة المحادثات المفضلة فقط'),
                      value: ctrl.onlyFavoritesFilter,
                      onChanged: (v) {
                        ctrl.onlyFavoritesFilter = v;
                        setState(() {});
                      },
                    ),
                    const Divider(),
                    const Text(
                      'قائمة المحادثات والمفضلة:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ...ctrl.favoriteChats.entries
                        .where((e) => !ctrl.onlyFavoritesFilter || e.value)
                        .map(
                          (entry) => CheckboxListTile(
                            title: Text(entry.key),
                            value: entry.value,
                            onChanged: (checked) {
                              ctrl.favoriteChats[entry.key] = checked ?? false;
                              setState(() {});
                            },
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassNeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'سجل زوار البروفايل',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...ctrl.visitorLogs.map(
                      (v) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.visibility_outlined),
                        title: Text('${v.name} (${v.platform})'),
                        subtitle: Text(v.timeAgo),
                        trailing: Text('${v.visitCount} زيارة'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsHubScreen extends StatefulWidget {
  const SettingsHubScreen({super.key});

  @override
  State<SettingsHubScreen> createState() => _SettingsHubScreenState();
}

class _SettingsHubScreenState extends State<SettingsHubScreen> {
  late TextEditingController _titleCtrl;
  late TextEditingController _bugDescCtrl;
  String _generatedReport = '';

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController();
    _bugDescCtrl = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ctrl = WatgScope.of(context);
    if (_titleCtrl.text.isEmpty) {
      _titleCtrl.text = ctrl.decoratedTitle;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bugDescCtrl.dispose();
    super.dispose();
  }

  void _buildBugReport(WatgController ctrl) {
    final desc = _bugDescCtrl.text.trim().isEmpty
        ? 'وصف سريع للملاحظة أو العطل أثناء الاستخدام'
        : _bugDescCtrl.text.trim();
    setState(() {
      _generatedReport = '''
=== تقرير WATG Plus ===
الحساب النشط: ${ctrl.activeAccount.name} (${ctrl.activeAccount.phoneOrHandle})
الثيم: ${ctrl.themePreset.name} | الخط: ${ctrl.fontPreset.name}
النيون: ${ctrl.neonBorderEnabled ? 'مفعل' : 'متوقف'} | البلور: ${ctrl.glassBlurEnabled ? 'مفعل' : 'متوقف'}
معدل الرسائل: ${ctrl.currentMessageRate}/د
التفاصيل: $desc
========================''';
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = WatgScope.of(context);
    final currentTrack = ctrl.tracks[ctrl.currentTrackIndex];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الإعدادات'), backgroundColor: Colors.black45),
        body: DynamicBackground(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              GlassNeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'المظهر، النيون، البلور، الخلفيات والخطوط',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(labelText: 'الاسم المزخرف في الهيدر'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () async {
                        ctrl.decoratedTitle = _titleCtrl.text.trim().isEmpty
                            ? '𝒲𝒜𝒯𝒢 𝒫𝐿𝒰𝒮'
                            : _titleCtrl.text.trim();
                        await ctrl.saveState();
                        setState(() {});
                      },
                      child: const Text('تحديث الاسم المزخرف'),
                    ),
                    SwitchListTile(
                      title: const Text('حدود نيون متحركة'),
                      value: ctrl.neonBorderEnabled,
                      onChanged: (v) {
                        ctrl.neonBorderEnabled = v;
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      title: const Text('طبقات شفافة ببلور زجاجي'),
                      value: ctrl.glassBlurEnabled,
                      onChanged: (v) {
                        ctrl.glassBlurEnabled = v;
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      title: const Text('تدوير الخلفية تلقائيًا'),
                      value: ctrl.autoRotateWallpaper,
                      onChanged: (v) {
                        ctrl.autoRotateWallpaper = v;
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: ctrl.pickWallpaperFromGallery,
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('خلفية من المعرض'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            final total =
                                ctrl.builtinGradients.length + ctrl.customGalleryWallpapers.length;
                            if (total > 0) {
                              ctrl.wallpaperIndex = (ctrl.wallpaperIndex + 1) % total;
                              setState(() {});
                            }
                          },
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('تبديل الخلفية'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<AppThemePreset>(
                      value: ctrl.themePreset,
                      decoration: const InputDecoration(labelText: 'الثيم'),
                      items: const [
                        DropdownMenuItem(
                          value: AppThemePreset.obsidianNeon,
                          child: Text('Obsidian Neon'),
                        ),
                        DropdownMenuItem(
                          value: AppThemePreset.emeraldGlass,
                          child: Text('Emerald Glass'),
                        ),
                        DropdownMenuItem(
                          value: AppThemePreset.royalViolet,
                          child: Text('Royal Violet'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          ctrl.themePreset = v;
                          ctrl.saveState();
                          setState(() {});
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<FontPreset>(
                      value: ctrl.fontPreset,
                      decoration: const InputDecoration(labelText: 'نوع الخط'),
                      items: const [
                        DropdownMenuItem(
                          value: FontPreset.defaultFont,
                          child: Text('افتراضي النظام'),
                        ),
                        DropdownMenuItem(
                          value: FontPreset.iphoneStyle,
                          child: Text('نمط خط iPhone'),
                        ),
                        DropdownMenuItem(
                          value: FontPreset.samsungStyle,
                          child: Text('نمط خط Samsung'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          ctrl.fontPreset = v;
                          ctrl.saveState();
                          setState(() {});
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassNeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مبدّل الحسابات المتعددة',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    ...ctrl.accounts.map(
                      (acc) => RadioListTile<String>(
                        title: Text(acc.name),
                        subtitle: Text('${acc.platform} • ${acc.phoneOrHandle}'),
                        value: acc.id,
                        groupValue: ctrl.activeAccountId,
                        onChanged: (val) async {
                          if (val != null) {
                            ctrl.activeAccountId = val;
                            await ctrl.saveState();
                            setState(() {});
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassNeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مشغّل الموسيقى والإيقاف التلقائي للبصمات',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        ctrl.isMusicPlaying ? Icons.music_note : Icons.music_off,
                        color: ctrl.primaryAccent,
                      ),
                      title: Text(currentTrack['title'] ?? ''),
                      subtitle: Text(currentTrack['artist'] ?? ''),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(ctrl.isMusicPlaying ? Icons.pause : Icons.play_arrow),
                            onPressed: () async {
                              await ctrl.toggleMusic();
                              setState(() {});
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.skip_next),
                            onPressed: () {
                              ctrl.nextTrack();
                              setState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('إيقاف الموسيقى تلقائيًا أثناء الرسائل الصوتية'),
                      value: ctrl.autoPauseOnVoiceNote,
                      onChanged: (v) {
                        ctrl.autoPauseOnVoiceNote = v;
                        ctrl.saveState();
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      title: const Text('محاكاة تشغيل/تسجيل رسالة صوتية الآن'),
                      value: ctrl.isVoiceNoteActive,
                      onChanged: (v) {
                        ctrl.setVoiceNoteActive(v);
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassNeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'أرشيف ستوريات الوسائط',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            ctrl.addArchivedStory(
                              sender: 'عضو المجموعة',
                              platform: 'WA',
                              caption: 'ستوري محفوظة يدويًا',
                              mediaType: 'صورة',
                            );
                            setState(() {});
                          },
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('حفظ ستوري'),
                        ),
                      ],
                    ),
                    ...ctrl.storiesArchive.map(
                      (st) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.perm_media_outlined),
                        title: Text('${st.sender} (${st.platform} - ${st.mediaType})'),
                        subtitle: Text('${st.caption} • ${st.savedAt}'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassNeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مولّد تقارير البلاغات والأعطال',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _bugDescCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'اكتب وصف المشكلة أو البلاغ',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: () => _buildBugReport(ctrl),
                          child: const Text('توليد التقرير'),
                        ),
                        if (_generatedReport.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _generatedReport));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('تم نسخ التقرير.')),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('نسخ'),
                          ),
                        ],
                      ],
                    ),
                    if (_generatedReport.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _generatedReport,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}