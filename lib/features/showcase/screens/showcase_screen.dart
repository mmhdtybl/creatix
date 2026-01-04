import 'dart:io';
import 'dart:typed_data'; // Untuk menangani bytes gambar
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http; // Untuk mengambil data gambar dari URL
import 'package:gal/gal.dart'; // Untuk menyimpan ke galeri mobile
import 'showcase_detail_screen.dart';

class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({super.key});

  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<Map<String, dynamic>> _items = [];
  List<String> _savedIds = [];

  @override
  void initState() {
    super.initState();
    _fetchShowcaseData();
    _fetchSavedStatus();
  }

  // --- AMBIL DATA UTAMA ---
  Future<void> _fetchShowcaseData() async {
    try {
      final data = await _supabase.from('showcase').select().order('created_at', ascending: false);
      setState(() {
        _items = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error Fetch Data: $e");
    }
  }

  // --- CEK STATUS SIMPANAN ---
  Future<void> _fetchSavedStatus() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    final data = await _supabase.from('saved_designs').select('showcase_id').eq('user_id', userId);
    setState(() {
      _savedIds = List<String>.from(data.map((e) => e['showcase_id'].toString()));
    });
  }

  // --- FUNGSI DOWNLOAD GAMBAR (MOBILE) ---
  Future<void> _downloadImage(String url, String title) async {
    try {
      // Memberi tahu user proses dimulai
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Sedang mengunduh gambar..."), duration: Duration(seconds: 1)),
      );

      // 1. Ambil bytes gambar dari URL
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) throw Exception("Gagal mengambil gambar");
      
      final Uint8List bytes = response.bodyBytes;

      // 2. Simpan ke Galeri menggunakan library Gal
      await Gal.putImageBytes(bytes, name: title);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Gambar berhasil disimpan ke galeri!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("Download Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal mengunduh: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  // --- FUNGSI TOGGLE SIMPAN/HAPUS KOLEKSI ---
  Future<void> _toggleSave(String showcaseId) async {
    final userId = _supabase.auth.currentUser!.id;
    final isSaved = _savedIds.contains(showcaseId);

    try {
      if (isSaved) {
        await _supabase.from('saved_designs').delete().eq('user_id', userId).eq('showcase_id', showcaseId);
        setState(() => _savedIds.remove(showcaseId));
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dihapus dari koleksi")));
      } else {
        await _supabase.from('saved_designs').insert({'user_id': userId, 'showcase_id': showcaseId});
        setState(() => _savedIds.add(showcaseId));
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Disimpan ke koleksi")));
      }
    } catch (e) {
      debugPrint("Toggle Save Error: $e");
    }
  }

  // --- FUNGSI UPLOAD ---
  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    showDialog(context: context, barrierDismissible: false, builder: (context) => const Center(child: CircularProgressIndicator()));

    try {
      final file = File(image.path);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      // Upload ke bucket 'designs' folder 'uploads'
      await _supabase.storage.from('designs').upload('uploads/$fileName', file);
      final imageUrl = _supabase.storage.from('designs').getPublicUrl('uploads/$fileName');

      await _supabase.from('showcase').insert({
        'title': 'Desain Baru',
        'image_url': imageUrl,
        'user_id': _supabase.auth.currentUser!.id,
      });

      if (mounted) {
        Navigator.pop(context); // Tutup loading
        _fetchShowcaseData(); // Refresh data
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      debugPrint("Upload Error: $e");
    }
  }

  // --- MENU TITIK 3 ---
  void _showMoreMenu(Map<String, dynamic> item) {
    final id = item['id'].toString();
    final isSaved = _savedIds.contains(id);
    final imageUrl = item['image_url'];
    final title = item['title'] ?? "design_${DateTime.now().millisecondsSinceEpoch}";

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Wrap(
        children: [
          // TOMBOL DOWNLOAD
          ListTile(
            leading: const Icon(Icons.file_download_outlined, color: Colors.blue),
            title: const Text("Simpan ke Galeri HP"),
            onTap: () {
              Navigator.pop(context);
              _downloadImage(imageUrl, title);
            },
          ),
          ListTile(
            leading: Icon(isSaved ? Icons.bookmark_remove : Icons.bookmark_add, color: isSaved ? Colors.orange : Colors.black),
            title: Text(isSaved ? "Hapus dari Koleksi" : "Simpan ke Koleksi"),
            onTap: () {
              Navigator.pop(context);
              _toggleSave(id);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: const Text("Hapus Postingan", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              await _supabase.from('showcase').delete().eq('id', id);
              _fetchShowcaseData();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Text("DESIGN SHOWCASE", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
        centerTitle: true, backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        onPressed: _pickAndUpload,
        child: const Icon(Icons.add_a_photo, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : MasonryGridView.count(
              padding: const EdgeInsets.all(12),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              itemCount: _items.length,
              itemBuilder: (context, index) => _buildCard(context, _items[index]),
            ),
    );
  }

  Widget _buildCard(BuildContext context, Map<String, dynamic> item) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ShowcaseDetailScreen(item: item))),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Image.network(
                    item['image_url'], 
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(height: 150, color: Colors.grey[200], child: const Center(child: CircularProgressIndicator(strokeWidth: 2)));
                    },
                  ),
                ),
              ),
              Positioned(
                top: 8, right: 8,
                child: GestureDetector(
                  onTap: () => _showMoreMenu(item),
                  child: const CircleAvatar(radius: 14, backgroundColor: Colors.black45, child: Icon(Icons.more_vert, color: Colors.white, size: 16)),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['title'] ?? "Tanpa Judul", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.favorite_border, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text("${item['likes_count'] ?? 0}", style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 10),
                    const Icon(Icons.chat_bubble_outline, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text("${item['comments_count'] ?? 0}", style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}