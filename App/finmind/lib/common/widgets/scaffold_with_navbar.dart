import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/anggaran_page.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';
import 'package:finmind/presentation/choses_mode/pages/rekomendasi_keuangan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/transaksi_page.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';

/// Definisi item menu pada Bottom Navigation Bar FinMind.
class FinMindNavItem {
  const FinMindNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;

  static final List<FinMindNavItem> defaults = [
    FinMindNavItem(
      label: AppConstants.bottomNavLabels[0],
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    FinMindNavItem(
      label: AppConstants.bottomNavLabels[1],
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    FinMindNavItem(
      label: AppConstants.bottomNavLabels[2],
      icon: Icons.pie_chart_outline,
      activeIcon: Icons.pie_chart_rounded,
    ),
    FinMindNavItem(
      label: AppConstants.bottomNavLabels[3],
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
    ),
  ];
}

/// Bottom Navigation Bar reusable bergaya pill modern FinMind dengan 4 tab utama.
class FinMindBottomNavBar extends StatelessWidget {
  FinMindBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    List<FinMindNavItem>? items,
    this.backgroundColor,
  }) : items = items ?? FinMindNavItem.defaults;

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<FinMindNavItem> items;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.background;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          top: BorderSide(
            color: AppColors.cardBorder.withValues(alpha: 0.45),
            width: 0.8,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: AppColors.cardBorder.withValues(alpha: 0.8),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = index == currentIndex;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(index),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.lightBlueBackground
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            // Ikon berganti bentuk (outline → rounded). Dibungkus
                            // `AnimatedSwitcher` dengan fade pendek agar
                            // pergantiannya tidak "patah" saat tab ditekan.
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              switchInCurve: Curves.easeOut,
                              switchOutCurve: Curves.easeIn,
                              child: Icon(
                                isSelected ? item.activeIcon : item.icon,
                                key: ValueKey<bool>(isSelected),
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                                size: 21,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wrapper `Scaffold` reusable yang menyertakan [FinMindBottomNavBar].
///
/// Dipakai oleh halaman **sekunder** yang tetap ingin menampilkan bilah menu
/// (mis. Profil, Forecasting). Halaman tab utama **tidak** memakai ini lagi —
/// lihat [MainShell], yang menyimpan AppBar dan bilah menu di satu tempat agar
/// perpindahan tab tidak membangun ulang keduanya.
class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({
    super.key,
    required this.currentIndex,
    required this.body,
    this.appBar,
    this.onTabSelected,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.backgroundColor,
    this.useSafeArea = true,
  });

  /// Indeks tab aktif (`0`: Beranda, `1`: Transaksi, `2`: Anggaran, `3`: Wawasan).
  /// Nilai negatif seperti `-1` menandakan halaman sekunder (misalnya Profil).
  final int currentIndex;

  /// Konten utama halaman.
  final Widget body;

  /// AppBar halaman (disarankan menggunakan [FinMindAppBar]).
  final PreferredSizeWidget? appBar;

  /// Handler custom perpindahan tab. Jika `null`, perpindahan diarahkan ke
  /// [MainShell] terdekat sehingga tab tetap berbagi satu route.
  final ValueChanged<int>? onTabSelected;

  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Color? backgroundColor;
  final bool useSafeArea;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.background;
    return Scaffold(
      backgroundColor: bg,
      appBar: appBar,
      body: useSafeArea ? SafeArea(bottom: false, child: body) : body,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      bottomNavigationBar: FinMindBottomNavBar(
        currentIndex: currentIndex,
        backgroundColor: bg,
        onTap: (index) {
          if (onTabSelected != null) {
            onTabSelected!(index);
            return;
          }
          // Halaman sekunder tidak boleh mendorong route baru hanya untuk
          // berpindah tab: tutup dulu halaman ini, lalu minta [MainShell]
          // menampilkan tab tujuan.
          final shell = MainShell.maybeOf(context);
          if (shell != null) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            shell.selectTab(index);
          }
        },
      ),
    );
  }
}

/// Halaman tab utama dapat dipakai dalam dua konteks:
///
/// 1. Di dalam [MainShell] — AppBar dan bilah menu sudah disediakan shell,
///    sehingga halaman hanya perlu mengembalikan isi yang dapat digulir.
/// 2. Berdiri sendiri (mis. pada tes widget `MaterialApp(home: XPage())`) —
///    isi perlu dibungkus `Scaffold` agar `SnackBar`, `MediaQuery` padding, dan
///    `ScaffoldMessenger` tetap berfungsi.
///
/// [TabPageSurface] memilih salah satu secara otomatis: bila berada di bawah
/// [MainShell] ia meneruskan [child] apa adanya, jika tidak ia membungkusnya
/// dengan `Scaffold` polos.
class TabPageSurface extends StatelessWidget {
  const TabPageSurface({super.key, required this.child});

  /// Isi halaman yang dapat digulir.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MainShell.maybeOf(context) != null) return child;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(bottom: false, child: child),
    );
  }
}

/// Kerangka utama aplikasi: satu `Scaffold` yang menampung **keempat** tab
/// FinMind sekaligus.
///
/// Alasan desain:
///
/// 1. **Isi tab hidup terus.** Keempat halaman disimpan dalam [IndexedStack],
///    jadi `State`-nya (posisi gulir, filter, bulan terpilih, status sembunyi
///    nominal) tidak hilang saat pengguna berpindah tab. Sebelumnya setiap
///    perpindahan memakai `Navigator.pushReplacement`, sehingga halaman lama
///    dibuang dan `initState`-nya memicu permintaan jaringan lagi.
/// 2. **Hanya isi halaman yang beranimasi.** AppBar dan [FinMindBottomNavBar]
///    berada di luar area animasi, jadi menu tidak ikut bergeser atau berkedip
///    saat tab berganti.
/// 3. **Tidak ada tumpukan route samping.** Berpindah tab tidak menambah entri
///    navigasi, sehingga tombol kembali tetap menutup aplikasi seperti yang
///    diharapkan pada halaman akar.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  /// Tab yang ditampilkan pertama kali (dipakai oleh tes).
  final int initialIndex;

  /// Durasi animasi silang antar isi tab.
  ///
  /// Cukup singkat agar terasa responsif, tetapi tetap terlihat halus saat isi
  /// tab memudar masuk. AppBar dan bilah menu **tidak** ikut beranimasi karena
  /// berada di luar area transisi.
  static const Duration transitionDuration = Duration(milliseconds: 280);

  /// Mengambil [MainShellState] terdekat, atau `null` bila widget ini tidak
  /// berada di bawah [MainShell].
  static MainShellState? maybeOf(BuildContext context) {
    return context.findAncestorStateOfType<MainShellState>();
  }

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  static const int _tabCount = 4;

  late int _currentIndex = widget.initialIndex.clamp(0, _tabCount - 1);

  /// Pengendali animasi transisi isi tab.
  ///
  /// Dipakai sebagai *fade-in* ringan setiap kali tab berganti: isi tab baru
  /// sudah tersedia (karena [IndexedStack] tidak pernah dibuang), lalu lapisan
  /// transparan memudar agar pergantiannya terasa halus.
  late final AnimationController _transition = AnimationController(
    vsync: this,
    duration: MainShell.transitionDuration,
    value: 1,
  );

  /// Tab yang pernah dibuka.
  ///
  /// Halaman tab hanya dibangun setelah tab-nya pertama kali dikunjungi, lalu
  /// dibiarkan hidup di [IndexedStack]. Dengan begitu login tidak langsung
  /// memicu empat permintaan jaringan sekaligus, sementara `State` tab yang
  /// sudah dibuka tetap utuh saat pengguna berpindah-pindah.
  late final Set<int> _visitedTabs = {_currentIndex};

  @override
  void dispose() {
    _transition.dispose();
    super.dispose();
  }

  /// Aksi notifikasi milik tab aktif.
  ///
  /// Tab yang punya lembar notifikasi sendiri (mis. Beranda menampilkan status
  /// model ML) mendaftarkan handler-nya di sini, sehingga AppBar bersama tetap
  /// menjalankan aksi yang benar tanpa perlu tahu isi tiap halaman.
  final Map<int, VoidCallback> _notificationHandlers = {};

  /// Mendaftarkan aksi notifikasi untuk [tabIndex].
  void registerNotificationHandler(int tabIndex, VoidCallback handler) {
    _notificationHandlers[tabIndex] = handler;
  }

  /// Melepas aksi notifikasi milik [tabIndex] bila masih menunjuk ke [handler].
  void unregisterNotificationHandler(int tabIndex, VoidCallback handler) {
    if (_notificationHandlers[tabIndex] == handler) {
      _notificationHandlers.remove(tabIndex);
    }
  }

  /// Tab yang sedang aktif.
  int get currentIndex => _currentIndex;

  /// Berpindah ke tab [index].
  ///
  /// Aman dipanggil dari mana pun di dalam [MainShell], termasuk dari halaman
  /// sekunder yang sedang terbuka. Bila [index] sama dengan tab aktif, tidak
  /// ada yang berubah sehingga tidak ada animasi atau permintaan data baru.
  void selectTab(int index) {
    if (index < 0 || index >= _tabCount || index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
      _visitedTabs.add(index);
    });
    // Mulai ulang fade-in agar perpindahan terasa halus.
    _transition.forward(from: 0);
  }

  /// AppBar mengikuti tab aktif supaya aksi tetap relevan, sementara posisinya
  /// tidak ikut beranimasi.
  PreferredSizeWidget _appBarFor(int index) {
    return switch (index) {
      1 => const FinMindAppBar(
        badgeText: AppConstants.defaultSemesterBadge,
        hasUnreadNotification: true,
      ),
      2 => FinMindAppBar(
        badgeText: AppConstants.defaultSemesterBadge,
        hasUnreadNotification: _budgetHasError(),
        onNotificationTap: () => _notify(2, _showBudgetNotificationHint),
      ),
      _ => FinMindAppBar(
        badgeText: AppConstants.defaultSemesterBadge,
        onNotificationTap: () => _notify(0, _showNotificationHint),
      ),
    };
  }

  /// Menjalankan aksi notifikasi tab aktif bila terdaftar, atau [fallback].
  void _notify(int tabIndex, VoidCallback fallback) {
    final handler = _notificationHandlers[tabIndex];
    if (handler != null) {
      handler();
      return;
    }
    fallback();
  }

  bool _budgetHasError() {
    final state = context.watch<BudgetCubit?>()?.state;
    return state?.error != null;
  }

  void _showNotificationHint() {
    _showSnackBar('Tidak ada pemberitahuan baru.');
  }

  void _showBudgetNotificationHint() {
    final error = context.read<BudgetCubit?>()?.state.error;
    _showSnackBar(error?.message ?? 'Tidak ada pemberitahuan anggaran baru.');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _appBarFor(_currentIndex),
      body: SafeArea(
        bottom: false,
        // `IndexedStack` sengaja berada **di luar** animasi. Bila ia menjadi
        // anak `AnimatedSwitcher`, setiap pergantian tab akan membuang seluruh
        // subtree — termasuk `State` keempat halaman — sehingga data dimuat
        // ulang dan efek "semua halaman ter-refresh" kembali terjadi.
        //
        // Animasi hanya berupa **fade-in tanpa geser**: pergeseran posisi
        // (slide) membuat isi tab terlihat "melompat" lalu berkedip karena
        // area yang belum terisi memperlihatkan latar belakang. Fade murni
        // dengan kurva `easeOut` memberi kesan tenang dan tidak mengubah
        // tata letak apa pun.
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: _transition,
            curve: Curves.easeOut,
          ),
          child: _buildTabBody(_currentIndex),
        ),
      ),
      bottomNavigationBar: FinMindBottomNavBar(
        currentIndex: _currentIndex,
        backgroundColor: AppColors.background,
        onTap: selectTab,
      ),
    );
  }

  /// [IndexedStack] berisi tab yang sudah pernah dikunjungi.
  ///
  /// **Tidak** diberi `Key` per indeks: kalau kuncinya berubah, Flutter akan
  /// membuang seluruh subtree beserta `State` setiap halaman — persis efek
  /// "semua halaman ter-refresh" yang ingin dihindari. Perpindahan tab cukup
  /// mengubah properti `index`.
  Widget _buildTabBody(int index) {
    return IndexedStack(
      index: index,
      sizing: StackFit.expand,
      children: [
        for (var tab = 0; tab < _tabCount; tab++)
          if (_visitedTabs.contains(tab))
            _tabContent(tab)
          else
            // Placeholder harus ikut mengisi ruang; `SizedBox.shrink()`
            // membuat `IndexedStack` mengecil dan isi tab terpotong.
            const SizedBox.expand(),
      ],
    );
  }

  Widget _tabContent(int index) {
    return switch (index) {
      0 => const DashboardPage(),
      1 => const TransaksiPage(),
      2 => const AnggaranPage(),
      _ => const RekomendasiKeuanganPage(),
    };
  }
}
