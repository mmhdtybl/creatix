import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';

class PaletteScreen extends StatefulWidget {
  const PaletteScreen({super.key});

  @override
  State<PaletteScreen> createState() => _PaletteScreenState();
}

class _PaletteScreenState extends State<PaletteScreen> {
  final _paletteStream = Supabase.instance.client
      .from('palettes')
      .stream(primaryKey: ['id']);

  final _nameController = TextEditingController();
  final _hexController = TextEditingController();
  bool _isLoading = false;

  // FUNGSI SIMPAN YANG SUDAH DISINKRONKAN DENGAN DATABASE ANDA
  Future<void> _addNewPalette() async {
    final name = _nameController.text.trim();
    final hex = _hexController.text.trim();

    if (name.isEmpty || hex.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      await Supabase.instance.client.from('palettes').insert({
        'name': name, // Mengirim ke kolom 'name' yang baru dibuat
        'hex_colors': [hex.startsWith('#') ? hex : '#$hex'], // Mengirim ke kolom 'hex_colors' (array)
      });
      
      if (mounted) {
        Navigator.pop(context);
        _nameController.clear();
        _hexController.clear();
      }
    } catch (e) {
      debugPrint("Error detail: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gagal: Cek kembali kolom 'name' di Supabase")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAddDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20, right: 20, top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Tambah Palette Baru", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Nama Palette", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _hexController,
              decoration: const InputDecoration(labelText: "Kode HEX (e.g. #FF5500)", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _addNewPalette,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6200EE), foregroundColor: Colors.white),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text("SIMPAN"),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("COLOR PALETTES")),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: const Color(0xFF6200EE),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _paletteStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final palettes = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: palettes.length,
            itemBuilder: (context, index) {
              final item = palettes[index];
              
              // Mengambil elemen pertama dari array hex_colors
              final List<dynamic> colors = item['hex_colors'] ?? ["#6200EE"];
              final String hexDisplay = colors.isNotEmpty ? colors[0] : "#6200EE";
              
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: Color(int.parse(hexDisplay.replaceAll('#', '0xFF'))),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  title: Text(item['name'] ?? "Tanpa Nama", style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(hexDisplay),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: hexDisplay));
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Copied $hexDisplay!")));
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}