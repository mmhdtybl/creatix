import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart'; // MENGGUNAKAN GAL SESUAI PUBSPEC ANDA

class ElementsScreen extends StatefulWidget {
  const ElementsScreen({super.key});

  @override
  State<ElementsScreen> createState() => _ElementsScreenState();
}

class _ElementsScreenState extends State<ElementsScreen> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;
  final List<String> _categories = ["Semua", "Grafis", "Foto", "Bingkai", "Stiker"];
  int _selectedCategoryIndex = 0;

  // --- 1. FUNGSI DOWNLOAD KE GALERI (MENGGUNAKAN GAL) ---
  Future<void> _downloadElement(String url) async {
    try {
      setState(() => _isLoading = true);

      // Cek izin galeri (Khusus library Gal)
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        await Gal.requestAccess();
      }

      final tempDir = await getTemporaryDirectory();
      final path = '${tempDir.path}/creatix_element_${DateTime.now().millisecondsSinceEpoch}.png';
      
      // Download ke folder temp
      await Dio().download(url, path);
      
      // Simpan ke galeri menggunakan Gal
      await Gal.putImage(path);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Berhasil diunduh ke Galeri"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint("Download Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gagal mengunduh atau izin ditolak"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. FUNGSI HAPUS ELEMEN ---
  Future<void> _deleteElement(String id, String imageUrl) async {
    try {
      await _supabase.from('design_elements').delete().eq('id', id);
      final fileName = imageUrl.split('/').last;
      await _supabase.storage.from('elements').remove([fileName]);
      
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Elemen dihapus")));
    } catch (e) {
      debugPrint("Delete Error: $e");
    }
  }

  // --- 3. MENU TITIK 3 ---
  void _showElementMenu(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.download_rounded),
            title: const Text("Download Mentahan"),
            onTap: () {
              Navigator.pop(context);
              _downloadElement(item['image_url']);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: const Text("Hapus Elemen", style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(context);
              _deleteElement(item['id'].toString(), item['image_url']);
            },
          ),
        ],
      ),
    );
  }

  // --- 4. FUNGSI UPLOAD ---
  Future<void> _pickAndUpload(String selectedCategory) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    setState(() => _isLoading = true);
    try {
      final file = File(image.path);
      final fileName = '${selectedCategory}_${DateTime.now().millisecondsSinceEpoch}.png';
      
      await _supabase.storage.from('elements').upload(fileName, file);
      final url = _supabase.storage.from('elements').getPublicUrl(fileName);

      await _supabase.from('design_elements').insert({
        'name': 'Element $selectedCategory',
        'image_url': url,
        'category': selectedCategory,
      });
    } catch (e) {
      debugPrint("Upload Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showUploadPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Pilih Kategori Upload", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 15),
            ..._categories.where((c) => c != "Semua").map((category) => ListTile(
              leading: const Icon(Icons.add_photo_alternate_outlined, color: Colors.deepPurple),
              title: Text(category),
              onTap: () {
                Navigator.pop(context);
                _pickAndUpload(category);
              },
            )).toList(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0.5,
        title: Text("ELEMENTS", style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 15)),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _showUploadPicker, icon: const Icon(Icons.add_circle_outline, color: Colors.deepPurple)),
        ],
      ),
      body: Column(
        children: [
          _buildCategoryTab(),
          const Divider(height: 1),
          Expanded(
            child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : StreamBuilder<List<Map<String, dynamic>>>(
                stream: _getElementsStream(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final items = snapshot.data!;
                  return GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[100], borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                              image: DecorationImage(image: NetworkImage(item['image_url']), fit: BoxFit.contain),
                            ),
                          ),
                          Positioned(
                            top: 4, right: 4,
                            child: GestureDetector(
                              onTap: () => _showElementMenu(item),
                              child: const CircleAvatar(
                                radius: 12, backgroundColor: Colors.black26,
                                child: Icon(Icons.more_vert, color: Colors.white, size: 14),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
          ),
        ],
      ),
    );
  }

  Stream<List<Map<String, dynamic>>> _getElementsStream() {
    if (_selectedCategoryIndex != 0) {
      return _supabase.from('design_elements').stream(primaryKey: ['id']).eq('category', _categories[_selectedCategoryIndex]);
    }
    return _supabase.from('design_elements').stream(primaryKey: ['id']);
  }

  Widget _buildCategoryTab() {
    return Container(
      height: 55,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemBuilder: (context, index) {
          bool isSelected = _selectedCategoryIndex == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryIndex = index),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: isSelected ? Colors.deepPurple : Colors.grey[100],
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                _categories[index],
                style: TextStyle(color: isSelected ? Colors.white : Colors.black, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          );
        },
      ),
    );
  }
}