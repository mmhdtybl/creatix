import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

class ShowcaseDetailScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  const ShowcaseDetailScreen({super.key, required this.item});

  @override
  State<ShowcaseDetailScreen> createState() => _ShowcaseDetailScreenState();
}

class _ShowcaseDetailScreenState extends State<ShowcaseDetailScreen> {
  final _commentController = TextEditingController();
  final _supabase = Supabase.instance.client;
  
  bool _isLiked = false;
  bool _isSaved = false;
  int _likeCount = 0;

  @override
  void initState() {
    super.initState();
    _likeCount = widget.item['likes_count'] ?? 0;
    _checkInitialStatus();
  }

  Future<void> _checkInitialStatus() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    final saved = await _supabase
        .from('saved_designs')
        .select()
        .eq('user_id', userId)
        .eq('showcase_id', widget.item['id'])
        .maybeSingle();

    if (mounted) {
      setState(() {
        _isSaved = saved != null;
      });
    }
  }

  Future<void> _toggleLike() async {
    setState(() {
      _isLiked = !_isLiked;
      _isLiked ? _likeCount++ : _likeCount--;
    });
    try {
      await _supabase.rpc('handle_showcase_like', params: {
        'row_id': widget.item['id'],
        'increment_val': _isLiked ? 1 : -1
      });
    } catch (e) {
      debugPrint("Error like: $e");
    }
  }

  Future<void> _toggleSave() async {
    final userId = _supabase.auth.currentUser!.id;
    setState(() => _isSaved = !_isSaved);
    try {
      if (_isSaved) {
        await _supabase.from('saved_designs').insert({
          'user_id': userId,
          'showcase_id': widget.item['id'],
        });
      } else {
        await _supabase.from('saved_designs')
            .delete()
            .eq('user_id', userId)
            .eq('showcase_id', widget.item['id']);
      }
    } catch (e) {
      debugPrint("Error save: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text("DISKUSI", style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.network(widget.item['image_url'], width: double.infinity, fit: BoxFit.contain),

                  // --- TOOLBAR INTERAKSI DENGAN JUMLAH KOMENTAR ---
                  StreamBuilder(
                    stream: _supabase.from('showcase_comments').stream(primaryKey: ['id']).eq('showcase_id', widget.item['id']),
                    builder: (context, snapshot) {
                      final commentCount = snapshot.data?.length ?? 0;
                      
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            // Tombol Like
                            GestureDetector(
                              onTap: _toggleLike,
                              child: Icon(
                                _isLiked ? Icons.favorite : Icons.favorite_border,
                                color: _isLiked ? Colors.red : Colors.black,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            
                            // JUMLAH KOMENTAR + LOGO KOMENTAR
                            Row(
                              children: [
                                Text(
                                  "$commentCount", 
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.chat_bubble_outline, size: 24),
                              ],
                            ),
                            
                            const SizedBox(width: 16),
                            // Tombol Share
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.send_outlined, size: 24),
                              onPressed: () => Share.share("Cek desain ini: ${widget.item['image_url']}"),
                            ),
                            const Spacer(),
                            // Tombol Simpan
                            GestureDetector(
                              onTap: _toggleSave,
                              child: Icon(
                                _isSaved ? Icons.bookmark : Icons.bookmark_border,
                                size: 28,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                  ),

                  // Statistik Likes & Caption
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("$_likeCount suka", style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(color: Colors.black),
                            children: [
                              TextSpan(text: "${widget.item['user_email']?.split('@')[0]} ", style: const TextStyle(fontWeight: FontWeight.bold)),
                              TextSpan(text: widget.item['title'] ?? ""),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 30),

                  // List Komentar
                  StreamBuilder(
                    stream: _supabase.from('showcase_comments').stream(primaryKey: ['id']).eq('showcase_id', widget.item['id']),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox();
                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: snapshot.data!.length,
                        itemBuilder: (context, i) {
                          final comment = snapshot.data![i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                            child: RichText(
                              text: TextSpan(
                                style: const TextStyle(color: Colors.black, fontSize: 13),
                                children: [
                                  TextSpan(text: "${comment['user_email'].split('@')[0]} ", style: const TextStyle(fontWeight: FontWeight.bold)),
                                  TextSpan(text: comment['comment_text']),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Input Box
          Container(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 10, left: 14, right: 14, top: 10),
            decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(hintText: "Berikan komentar...", border: InputBorder.none),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    if (_commentController.text.isEmpty) return;
                    await _supabase.from('showcase_comments').insert({
                      'showcase_id': widget.item['id'],
                      'user_email': _supabase.auth.currentUser?.email ?? "Guest",
                      'comment_text': _commentController.text,
                    });
                    _commentController.clear();
                  },
                  child: const Text("Kirim", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}