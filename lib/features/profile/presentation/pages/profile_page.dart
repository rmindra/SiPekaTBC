import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sipekatbc/core/constants/app_colors.dart';
import 'package:sipekatbc/core/session/user_session.dart';
import 'package:sipekatbc/features/auth/presentation/controllers/auth_controller.dart';
import 'package:sipekatbc/features/education/data/article_repository.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AuthController _authController = AuthController();
  final ImagePicker _imagePicker = ImagePicker();
  final ArticleRepository _articleRepository = ArticleRepository();
  bool _isUploadingAvatar = false;
  int _weeklyReadCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshProfile();
  }

  Future<void> _refreshProfile() async {
    final profile = await _authController.fetchProfile();
    final weeklyReadCount = await _articleRepository.fetchWeeklyReadCount();

    if (!mounted) return;

    if (profile != null) {
      UserSession.currentUser = profile;
    }

    setState(() {
      _weeklyReadCount = weeklyReadCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 32),
            _buildStatsCard(),
            const SizedBox(height: 24),
            _buildMenuList(),
            const SizedBox(height: 32),
            _buildLogoutButton(context),
            const SizedBox(height: 40), // Spacing ekstra bawah
          ],
        ),
      ),
      floatingActionButton: _buildCenterFAB(context),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      centerTitle: true,
      title: const Text(
        'SiPekaTBC',
        style: TextStyle(
          color: AppColors.primaryGreen,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
    );
  }

  // --- PROFILE HEADER (Foto, Nama, Email) ---
  Widget _buildProfileHeader() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(4), // Border putih luar
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundColor: AppColors.grayForm,
                backgroundImage: UserSession.currentUser?.avatarUrl != null
                    ? NetworkImage(UserSession.currentUser!.avatarUrl!)
                    : null,
                child: UserSession.currentUser?.avatarUrl == null
                    ? const Icon(Icons.person)
                    : null,
              ),
            ),
            // Tombol Edit (Pensil)
            Positioned(
              bottom: 4,
              right: 4,
              child: InkWell(
                onTap: _isUploadingAvatar
                    ? null
                    : () => _changeProfilePicture(context),
                customBorder: const CircleBorder(),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: _isUploadingAvatar
                      ? const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.edit, color: Colors.white, size: 14),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          UserSession.currentUser?.name ?? 'Nama Pengguna',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          UserSession.currentUser?.email ?? 'email@example.com',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  // --- STATS CARD (Statistik Belajar) ---
  Widget _buildStatsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFFE3E9E8), // Sesuai warna menu grid sebelumnya
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.menu_book,
              color: AppColors.primaryGreen,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Statistik Belajar',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    children: [
                      const TextSpan(text: 'Kamu telah membaca '),
                      TextSpan(
                        text: '$_weeklyReadCount Artikel',
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const TextSpan(text: ' minggu ini!'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- MENU LIST TILE ---
  Widget _buildMenuList() {
    return Column(
      children: [
        _buildMenuListItem(Icons.bookmark_outline, 'Bookmark Artikel', () {
          context.push('/bookmarks');
        }),
        const SizedBox(height: 12),
        _buildMenuListItem(Icons.history, 'Riwayat Bacaan', () {
          context.push('/riwayat');
        }),
        const SizedBox(height: 12),
        _buildMenuListItem(
          Icons.info_outline,
          'Tentang SiPekaTBC',
          () => context.push('/tentang'),
        ),
        const SizedBox(height: 12),
        _buildMenuListItem(
          Icons.health_and_safety_outlined,
          'Syarat & Ketentuan /\nDisclaimer Medis',
          () => context.push('/tnc'),
        ),
      ],
    );
  }

  Widget _buildMenuListItem(IconData icon, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grayForm), // Border tipis
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.grayIcon),
          ],
        ),
      ),
    );
  }

  // --- LOGOUT BUTTON ---
  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: OutlinedButton.icon(
        onPressed: () {
          AuthController().logout();
          context.go('/login');
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.redButton.withValues(
            alpha: 0.1,
          ), // Efek merah sangat transparan
          side: const BorderSide(color: AppColors.redButtonBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          elevation: 0,
        ),
        icon: const Icon(Icons.logout, color: AppColors.redButtonText),
        label: const Text(
          'Keluar',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.redButtonText,
          ),
        ),
      ),
    );
  }

  // --- FLOATING ACTION BUTTON ---
  Widget _buildCenterFAB(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 30),
      height: 65,
      width: 65,
      child: FloatingActionButton(
        onPressed: () => context.push('/chatbot'),
        backgroundColor: AppColors.primaryGreen,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
        child: const Icon(
          Icons.smart_toy_outlined,
          color: Colors.white,
          size: 32,
        ),
      ),
    );
  }

  // --- BOTTOM NAVIGATION BAR ---
  Widget _buildBottomNav(BuildContext context) {
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8.0,
      color: Colors.white,
      elevation: 10,
      child: SizedBox(
        height: 65,
        child: Row(
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    Icons.home_outlined,
                    'Home',
                    false,
                    () => context.go('/dashboard'),
                  ),
                  _buildNavItem(
                    Icons.map_outlined,
                    'Maps',
                    false,
                    () => context.go('/maps'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 72),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    Icons.menu_book,
                    'Education',
                    false,
                    () => context.go('/education'),
                  ),
                  _buildNavItem(Icons.person_outline, 'Profile', true, () {}),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    bool isActive,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          // Jika aktif, beri background hijau pudar seperti di desain UI
          color: isActive
              ? AppColors.primaryGreen.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive ? AppColors.primaryGreen : AppColors.grayIcon,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: isActive ? AppColors.primaryGreen : AppColors.grayIcon,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeProfilePicture(BuildContext context) async {
    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image == null) {
      return;
    }

    setState(() => _isUploadingAvatar = true);

    final result = await _authController.updateAvatar(image.path);

    if (!mounted) return;

    setState(() => _isUploadingAvatar = false);

    if (result != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result)));
      return;
    }

    setState(() {});
  }
}
