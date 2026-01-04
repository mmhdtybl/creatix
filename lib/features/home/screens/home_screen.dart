import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';

// Import Screens (Pastikan path sesuai project Anda)
import '../../palette/screens/palette_screen.dart';
import '../../elements/screens/elements_screen.dart';
import '../../typography/screens/font_screen.dart';
import '../../showcase/screens/showcase_screen.dart';
import '../../home/screens/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();
  
  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;

  // --- LOGIKA PENCARIAN ---
  Future<void> _searchAllData(String query) async {
    if (query.isEmpty) {
      setState(() { _searchResults = []; _isLoading = false; });
      return;
    }
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        supabase.from('fonts').select().ilike('name', '%$query%'),
        supabase.from('palettes').select().ilike('name', '%$query%'),
        supabase.from('elements').select().ilike('name', '%$query%'),
        supabase.from('showcases').select().ilike('title', '%$query%'),
      ]);
      
      List<Map<String, dynamic>> combined = [];
      for (var item in results[0]) combined.add({'title': item['name'], 'sub': item['font_family'] ?? 'Google Font', 'type': 'Font', 'page': const FontScreen()});
      for (var item in results[1]) combined.add({'title': item['name'], 'sub': item['hex_code'], 'type': 'Warna', 'page': const PaletteScreen(), 'hex': item['hex_code']});
      for (var item in results[2]) combined.add({'title': item['name'], 'sub': 'UI Element', 'type': 'Element', 'page': const ElementsScreen(), 'img': item['image_url']});
      for (var item in results[3]) combined.add({'title': item['title'], 'sub': 'Inspiration', 'type': 'Showcase', 'page': const ShowcaseScreen(), 'img': item['image_url']});
      
      setState(() { _searchResults = combined; _isLoading = false; });
    } catch (e) {
      setState(() { _searchResults = []; _isLoading = false; });
    }
  }

  void _showCopySnackBar(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("$text disalin!"), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFF00C4CC), duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    final String displayName = user?.userMetadata?['display_name'] ?? user?.userMetadata?['username'] ?? "Designer";
    final String? avatarUrl = user?.userMetadata?['avatar_url'];
    final String initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : "D";

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCanvaHeader(displayName, avatarUrl, initial),
            _searchController.text.isNotEmpty ? _buildSearchResultView() : _buildDefaultHomeView(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultHomeView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMiniMenuGrid(),
        _buildSectionTitle("Rekomendasi Terpopuler"),
        _buildAllRecommendations(),
      ],
    );
  }

  // --- REKOMENDASI LENGKAP (ELEMENTS & SHOWCASE) ---
  Widget _buildAllRecommendations() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // 1. TYPOGRAPHY
          _buildCategoryWrapper(
            category: "Typography",
            accentColor: Colors.orange,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFontItem("Montserrat", "GoogleFonts.montserrat()"),
                  _buildFontItem("Poppins", "GoogleFonts.poppins()"),
                  _buildFontItem("Playfair", "GoogleFonts.playfairDisplay()"),
                  _buildFontItem("Lato", "GoogleFonts.lato()"),
                  _buildFontItem("Roboto", "GoogleFonts.roboto()"),
                ],
              ),
            ),
          ),
_buildCategoryWrapper(
            category: "Color Palette",
            accentColor: Colors.deepPurple,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildColorCircle(const Color(0xFF6200EA), "#6200EA"),
                  _buildColorCircle(const Color(0xFF03DAC6), "#03DAC6"),
                  _buildColorCircle(const Color(0xFFFF0266), "#FF0266"),
                  _buildColorCircle(const Color(0xFFF4FF81), "#F4FF81"),
                  _buildColorCircle(const Color(0xFF3D5AFE), "#3D5AFE"),
                  _buildColorCircle(const Color(0xFF00E676), "#00E676"),
                  _buildColorCircle(const Color(0xFFFFAB00), "#FFAB00"),
                  _buildColorCircle(const Color(0xFFD500F9), "#D500F9"),
                  _buildColorCircle(const Color(0xFF00B0FF), "#00B0FF"),
                  _buildColorCircle(const Color(0xFFFF5252), "#FF5252"),
                ],
              ),
            ),
          ),
          // 2. UI ELEMENTS (DENGAN 10 ITEM)
          _buildCategoryWrapper(
            category: "UI Elements",
            accentColor: Colors.blue,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildSmallImageCard("Glass Card", "https://picsum.photos/id/20/200", const ElementsScreen()),
                  _buildSmallImageCard("Neo Box", "https://picsum.photos/id/60/200", const ElementsScreen()),
                  _buildSmallImageCard("3D Button", "https://picsum.photos/id/42/200", const ElementsScreen()),
                  _buildSmallImageCard("Soft UI", "https://picsum.photos/id/55/200", const ElementsScreen()),
                  _buildSmallImageCard("Mesh Gradient", "https://picsum.photos/id/70/200", const ElementsScreen()),
                  _buildSmallImageCard("Dark Mode", "https://picsum.photos/id/80/200", const ElementsScreen()),
                  _buildSmallImageCard("Bento Grid", "https://picsum.photos/id/90/200", const ElementsScreen()),
                  _buildSmallImageCard("Claymorphism", "https://picsum.photos/id/100/200", const ElementsScreen()),
                  _buildSmallImageCard("Glass Icon", "https://picsum.photos/id/110/200", const ElementsScreen()),
                  _buildSmallImageCard("Animated Card", "https://picsum.photos/id/120/200", const ElementsScreen()),
                ],
              ),
            ),
          ),

          // 3. SHOWCASE DESIGN (DENGAN 10 ITEM)
          _buildCategoryWrapper(
            category: "Showcase Inspiration",
            accentColor: Colors.pink,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildSmallImageCard("E-Commerce", "https://picsum.photos/id/3/200", const ShowcaseScreen()),
                  _buildSmallImageCard("Dashboard", "https://picsum.photos/id/5/200", const ShowcaseScreen()),
                  _buildSmallImageCard("Mobile App", "https://picsum.photos/id/11/200", const ShowcaseScreen()),
                  _buildSmallImageCard("Fitness", "https://picsum.photos/id/13/200", const ShowcaseScreen()),
                  _buildSmallImageCard("Travel Web", "https://picsum.photos/id/15/200", const ShowcaseScreen()),
                  _buildSmallImageCard("Fintech", "https://picsum.photos/id/18/200", const ShowcaseScreen()),
                  _buildSmallImageCard("SaaS Land", "https://picsum.photos/id/22/200", const ShowcaseScreen()),
                  _buildSmallImageCard("NFT Market", "https://picsum.photos/id/25/200", const ShowcaseScreen()),
                  _buildSmallImageCard("Music App", "https://picsum.photos/id/28/200", const ShowcaseScreen()),
                  _buildSmallImageCard("Smart Home", "https://picsum.photos/id/30/200", const ShowcaseScreen()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- UI COMPONENTS ---
  Widget _buildCanvaHeader(String name, String? url, String initial) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF8E2DE2), Color(0xFF4A00E0)]), 
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30))
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text("Halo, $name!", style: GoogleFonts.poppins(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          GestureDetector(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
              setState(() {}); 
            }, 
            child: CircleAvatar(
              backgroundColor: Colors.white30,
              backgroundImage: url != null ? NetworkImage(url) : null,
              child: url == null ? Text(initial, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)) : null,
            ),
          ),
        ]),
        const SizedBox(height: 25),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
          child: TextField(
            controller: _searchController,
            onChanged: (val) { _searchAllData(val); },
            decoration: InputDecoration(hintText: "Cari ide desain...", border: InputBorder.none, icon: const Icon(Icons.search)),
          ),
        ),
      ]),
    );
  }

  Widget _buildSmallImageCard(String title, String imageUrl, Widget dest) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => dest)), 
      child: Container(
        width: 110, margin: const EdgeInsets.only(right: 12), 
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(imageUrl, height: 75, width: 110, fit: BoxFit.cover)), 
          const SizedBox(height: 6), 
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))
        ])
      )
    );
  }

  // (Widget pendukung lainnya seperti _buildMiniMenuGrid, _buildCategoryWrapper, dll tetap sama)
  Widget _buildMiniMenuGrid() {
    return Padding(padding: const EdgeInsets.all(16.0), child: GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 4, children: [
      _buildMenuIcon('Palette', Icons.palette, Colors.deepPurple, const PaletteScreen()),
      _buildMenuIcon('Fonts', Icons.text_fields, Colors.orange, const FontScreen()),
      _buildMenuIcon('UI Kit', Icons.category, Colors.blue, const ElementsScreen()),
      _buildMenuIcon('Showcase', Icons.auto_awesome_mosaic, Colors.pink, const ShowcaseScreen()),
    ]));
  }

  Widget _buildMenuIcon(String label, IconData icon, Color color, Widget page) {
    return GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => page)), child: Column(children: [CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)), const SizedBox(height: 8), Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))]));
  }

  Widget _buildCategoryWrapper({required String category, required Color accentColor, required Widget child}) {
    return Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(category.toUpperCase(), style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w800, color: accentColor, letterSpacing: 1.5)), const SizedBox(height: 12), child]));
  }

  Widget _buildFontItem(String name, String code) {
    return GestureDetector(
      onTap: () { Clipboard.setData(ClipboardData(text: code)); _showCopySnackBar(name); },
      child: Container(
        margin: const EdgeInsets.only(right: 12), padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.orange.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange.withOpacity(0.1))),
        child: Column(children: [Text("Aa", style: GoogleFonts.getFont(name, fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(name, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600))]),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 10), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));
  }

  Widget _buildSearchResultView() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    return const Center(child: Text("Fitur pencarian aktif..."));
  }

  Widget _buildColorCircle(Color color, String hex) {
    return Padding(
      padding: const EdgeInsets.only(right: 15),
      child: GestureDetector(onTap: () { Clipboard.setData(ClipboardData(text: hex)); _showCopySnackBar(hex); }, child: Column(children: [CircleAvatar(backgroundColor: color, radius: 20), const SizedBox(height: 5), Text(hex, style: const TextStyle(fontSize: 10))])),
    );
  }
}