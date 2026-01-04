import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  TabController? _tabController;
  List<Map<String, dynamic>> _savedItems = [];
  bool _isLoading = false;
  bool _isFetchingKoleksi = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchSavedDesigns();
  }

  // --- LOGIKA UPLOAD GAMBAR PROFIL (DIPERBARUI) ---
  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    // Gunakan kualitas menengah agar tidak error memori (GC) saat upload
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    
    if (image == null) return;

    setState(() => _isLoading = true);
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final file = File(image.path);
      // Nama file unik berdasarkan ID User dan Timestamp untuk menghindari cache
      final fileExt = image.path.split('.').last;
      final fileName = '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$fileExt';

      // 1. Upload ke Storage Supabase
      await _supabase.storage.from('avatars').upload(
        fileName,
        file,
        fileOptions: const FileOptions(upsert: true),
      );

      // 2. Ambil Public URL
      final imageUrl = _supabase.storage.from('avatars').getPublicUrl(fileName);

      // 3. Update User Metadata
      await _supabase.auth.updateUser(
        UserAttributes(data: {'avatar_url': imageUrl}),
      );

      // 4. Refresh Session agar data lokal terbaru
      await _supabase.auth.refreshSession();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Foto profil berhasil diperbarui!")),
        );
      }
    } catch (e) {
      debugPrint("Upload error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal upload: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- LOGIKA EDIT NAMA ---
  void _showEditNameDialog() {
    final user = _supabase.auth.currentUser;
    final controller = TextEditingController(
      text: user?.userMetadata?['display_name'] ?? user?.email?.split('@')[0]
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Ubah Nama Profil", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: "Nama Anda",
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _supabase.auth.updateUser(UserAttributes(data: {'display_name': controller.text.trim()}));
                await _supabase.auth.refreshSession();
                if (mounted) {
                  setState(() {}); 
                  Navigator.pop(context);
                }
              }
            },
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _fetchSavedDesigns() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      final data = await _supabase.from('saved_designs').select('id, showcase:showcase_id(*)').eq('user_id', user.id);
      if (mounted) {
        setState(() {
          _savedItems = List<Map<String, dynamic>>.from(data);
          _isFetchingKoleksi = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isFetchingKoleksi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    final avatarUrl = user?.userMetadata?['avatar_url'];
    final displayName = user?.userMetadata?['display_name'] ?? user?.email?.split('@')[0];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text("MY PROFILE", style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: 1.2)),
        centerTitle: true, elevation: 0, backgroundColor: Colors.transparent, foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          _buildProfessionalHeader(avatarUrl, displayName, user?.email),
          const SizedBox(height: 25),
          _buildModernTabBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSavedGrid(),
                _buildSettingsList(avatarUrl != null),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfessionalHeader(String? url, String name, String? email) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: CircleAvatar(
                radius: 55, 
                backgroundColor: Colors.deepPurple[50],
                // Gunakan Key unik agar Flutter tidak menampilkan gambar lama (Cache)
                backgroundImage: url != null ? NetworkImage(url) : null,
                child: url == null || _isLoading 
                  ? (_isLoading ? const CircularProgressIndicator(color: Colors.deepPurple) : Icon(Icons.person, size: 50, color: Colors.deepPurple[200])) 
                  : null,
              ),
            ),
            GestureDetector(
              onTap: _isLoading ? null : _pickAndUploadImage,
              child: CircleAvatar(
                radius: 18, 
                backgroundColor: Colors.deepPurple, 
                child: _isLoading 
                  ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.camera_alt, size: 16, color: Colors.white)
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _showEditNameDialog,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(name, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              const Icon(Icons.edit_note, color: Colors.deepPurple, size: 22),
            ],
          ),
        ),
        Text(email ?? "", style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[500])),
      ],
    );
  }

  // --- SISANYA TETAP SAMA SEPERTI KODE ANDA ---
  Widget _buildModernTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 25),
      height: 45,
      decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(15)),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)]),
        labelColor: Colors.deepPurple, unselectedLabelColor: Colors.grey,
        tabs: const [Tab(text: "Koleksi"), Tab(text: "Pengaturan")],
      ),
    );
  }

  Widget _buildSavedGrid() {
    if (_isFetchingKoleksi) return const Center(child: CircularProgressIndicator());
    if (_savedItems.isEmpty) return Center(child: Text("Koleksi Kosong", style: TextStyle(color: Colors.grey[400])));

    return MasonryGridView.count(
      padding: const EdgeInsets.all(20), crossAxisCount: 2, mainAxisSpacing: 15, crossAxisSpacing: 15,
      itemCount: _savedItems.length,
      itemBuilder: (context, index) {
        final item = _savedItems[index]['showcase'];
        if (item == null) return const SizedBox.shrink();
        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(item['image_url'], fit: BoxFit.cover),
        );
      },
    );
  }

  Widget _buildSettingsList(bool hasAvatar) {
    return ListView(
      padding: const EdgeInsets.all(25),
      children: [
        _buildMenuCard(Icons.badge_outlined, "Ubah Nama Profil", "Ketuk nama di atas atau klik di sini", Colors.blue, _showEditNameDialog),
        if (hasAvatar)
          _buildMenuCard(Icons.no_photography_outlined, "Hapus Foto Profil", "Kembali ke default", Colors.orange, () async {
            await _supabase.auth.updateUser(UserAttributes(data: {'avatar_url': null}));
            await _supabase.auth.refreshSession();
            setState(() {});
          }),
        _buildMenuCard(Icons.logout_rounded, "Keluar Akun", "Akhiri sesi", Colors.grey, () => _supabase.auth.signOut()),
        const Divider(height: 50),
        _buildMenuCard(Icons.delete_forever_rounded, "Hapus Akun", "Data permanen dihapus", Colors.red, () {}),
      ],
    );
  }

  Widget _buildMenuCard(IconData icon, String title, String sub, Color color, VoidCallback onTap) {
    return Card(
      elevation: 0, margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey[100]!)),
      child: ListTile(
        leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 22)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(sub, style: const TextStyle(fontSize: 11)),
        onTap: onTap,
      ),
    );
  }
}