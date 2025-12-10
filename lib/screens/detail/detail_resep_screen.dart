import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/resep_model.dart';
import '../../models/profile_model.dart'; 
import '../../services/resep_service.dart';
import '../upload/edit_resep_screen.dart';
import '../main_screen.dart';
import '../../models/comment_model.dart'; 
import '../profile/public_profile_screen.dart'; 

class DetailResepScreen extends StatefulWidget {
  final ResepModel resep;
  final bool enableEdit;

  const DetailResepScreen({
    super.key, 
    required this.resep,
    this.enableEdit = false, 
  });

  @override
  State<DetailResepScreen> createState() => _DetailResepScreenState();
}

class _DetailResepScreenState extends State<DetailResepScreen> {
  late ResepModel _resep; 
  final _resepService = ResepService();

  // Variabel Data Penulis 
  ProfileModel? _authorProfile;
  bool _isLoadingAuthor = true;

  // Variabel Interaktif 
  bool _isLiked = false;
  bool _isBookmarked = false;
  int _likeCount = 0;
  bool _isLoadingInteractive = true;

  // Variabel Komentar
  final _commentController = TextEditingController();
  List<CommentModel> _comments = [];
  bool _isLoadingComments = true;
  bool _isSendingComment = false;

  @override
  void initState() {
    super.initState();
    _resep = widget.resep; 
    _fetchAuthorData(); 
    _initInteractiveData(); 
    _fetchComments(); 
  }

  // FUNGSI AMBIL DATA 
  void _fetchAuthorData() async {
    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', _resep.userId)
          .single();
      
      if (mounted) {
        setState(() {
          _authorProfile = ProfileModel.fromJson(data);
          _isLoadingAuthor = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingAuthor = false);
    }
  }

  void _initInteractiveData() async {
    final resepId = _resep.id;
    final results = await Future.wait<dynamic>([
      _resepService.isBookmarked(resepId),
      _resepService.isLiked(resepId),
      _resepService.getLikeCount(resepId)
    ]);
    if (mounted) {
      setState(() {
        _isBookmarked = results[0] as bool;
        _isLiked = results[1] as bool;
        _likeCount = results[2] as int;
        _isLoadingInteractive = false;
      });
    }
  }

  void _fetchComments() async {
    final data = await _resepService.getComments(_resep.id);
    if (mounted) {
      setState(() {
        _comments = data;
        _isLoadingComments = false;
      });
    }
  }

  // FUNGSI AKSI 
  
  void _toggleLike() async { 
    setState(() { _isLiked = !_isLiked; _isLiked ? _likeCount++ : _likeCount--; }); 
    await _resepService.toggleLike(_resep.id); 
  }
  
  void _toggleBookmark() async { 
    setState(() => _isBookmarked = !_isBookmarked); 
    final newStatus = await _resepService.toggleBookmark(_resep.id); 
    if(mounted) setState(() => _isBookmarked = newStatus); 
  }

  void _sendComment() async {
    if (_commentController.text.trim().isEmpty) return;

    setState(() => _isSendingComment = true);
    FocusScope.of(context).unfocus();

    final success = await _resepService.postComment(_resep.id, _commentController.text);

    if (success) {
      _commentController.clear(); 
      _fetchComments(); 
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Komentar terkirim! 💬")));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal mengirim komentar.")));
    }
    
    if (mounted) setState(() => _isSendingComment = false);
  }

  void _confirmDelete() {
      showDialog(context: context, builder: (ctx) => AlertDialog(
        title: const Text("Hapus Resep?"),
        content: const Text("Resep ini akan dihapus permanen. Yakin?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          TextButton(onPressed: () async {
              Navigator.pop(ctx);
              final success = await ResepService().deleteResep(_resep.id);
              if (success && mounted) {
                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Resep berhasil dihapus.")));
                 Navigator.pop(context, true);
              }
            }, child: const Text("HAPUS", style: TextStyle(color: Colors.red))),
        ],
      ));
  }

  Future<void> _refreshPage() async {
    try {
      final data = await Supabase.instance.client.from('resep').select().eq('id', _resep.id).single();
      if (mounted) {
        setState(() { _resep = ResepModel.fromJson(data); });
      }
    } catch (e) { print("Gagal refresh: $e"); }
  }

  bool get _isMyResep {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    return currentUserId == _resep.userId; 
  }

  String _getTimeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inDays > 7) return "${dateTime.day}/${dateTime.month}/${dateTime.year}";
    if (diff.inDays >= 1) return "${diff.inDays} hari yang lalu";
    if (diff.inHours >= 1) return "${diff.inHours} jam yang lalu";
    if (diff.inMinutes >= 1) return "${diff.inMinutes} menit yang lalu";
    return "Baru saja";
  }

  // WIDGET BUILDER
  Widget _buildCommentItem(CommentModel comment) {
    return FutureBuilder(
      future: Supabase.instance.client.from('profiles').select().eq('id', comment.userId).single(),
      builder: (context, snapshot) {
        final profileData = snapshot.data as Map<String, dynamic>?;
        final name = profileData?['full_name'] ?? 'User';
        final avatarUrl = profileData?['avatar_url'];
        
        final myId = Supabase.instance.client.auth.currentUser?.id;
        final isMyComment = myId == comment.userId;

        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: GestureDetector(
            onTap: () {
               Navigator.push(context, MaterialPageRoute(builder: (c) => PublicProfileScreen(userId: comment.userId)));
            },
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Colors.grey[200],
              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
              child: avatarUrl == null ? const Icon(Icons.person, size: 18, color: Colors.grey) : null,
            ),
          ),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          subtitle: Text(comment.content),
          trailing: isMyComment 
            ? IconButton(
                icon: const Icon(Icons.delete, size: 16, color: Colors.grey),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text("Hapus Komentar?"),
                      content: const Text("Komentar ini akan dihapus permanen."),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx), 
                          child: const Text("Batal"),
                        ),
                        TextButton(
                          onPressed: () async {
                            Navigator.pop(ctx); 
                            await _resepService.deleteComment(comment.id);
                            _fetchComments(); 
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Komentar dihapus."))
                              );
                            }
                          },
                          child: const Text("Hapus", style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                },
              ) 
            : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320.0,
            pinned: true,
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle),
              child: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
            ),
            actions: [
               if (_isMyResep && widget.enableEdit) ...[
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle),
                  child: IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () async {
                      final result = await Navigator.push(context, MaterialPageRoute(builder: (ctx) => EditResepScreen(resep: _resep)));
                      if (result == true) await _refreshPage();
                  }),
                ),
                const SizedBox(width: 8),
                Container(
                  margin: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle),
                  child: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: _confirmDelete),
                ),
              ] else ...[
                Container(
                  margin: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle),
                  child: IconButton(icon: const Icon(Icons.share, color: Colors.black), onPressed: () {
                    Share.share(
                      " *${_resep.judul}*\n"
                      "Oleh: ${_authorProfile?.fullName ?? 'Chef Dessertie'}\n\n"
                      "Waktu: ${_resep.estimasiWaktu}\n"
                      "Lihat resep lengkapnya di aplikasi Dessertie!"
                    );
                  }),
                ),
              ]
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(_resep.fotoUrl, fit: BoxFit.cover, errorBuilder: (ctx, _, __) => Container(color: Colors.grey[200])),
                  const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black26]))),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Container(
              transform: Matrix4.translationValues(0, -20, 0),
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(margin: const EdgeInsets.only(top: 12, bottom: 20), width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_resep.judul, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
                        const SizedBox(height: 8),
                        
                        Text(
                          "Diposting ${_getTimeAgo(_resep.createdAt)} • ${_resep.estimasiWaktu}", 
                          style: TextStyle(color: Colors.grey[500], fontSize: 13),
                        ),

                        const SizedBox(height: 20),

                        //  BAGIAN PROFIL & TOMBOL INTERAKTIF 
                        Row(
                          children: [
                            // BAGIAN PROFIL 
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PublicProfileScreen(userId: _resep.userId),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundColor: Colors.pinkAccent,
                                      backgroundImage: _authorProfile?.avatarUrl != null 
                                        ? NetworkImage(_authorProfile!.avatarUrl!) 
                                        : null,
                                      child: _authorProfile?.avatarUrl == null 
                                        ? const Icon(Icons.person, color: Colors.white) 
                                        : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _isLoadingAuthor 
                                            ? Container(width: 100, height: 10, color: Colors.grey[200]) 
                                            : Text(
                                                _authorProfile?.fullName ?? "Chef Anonim", 
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                          const Text("Lihat Profil", style: TextStyle(fontSize: 12, color: Colors.blueGrey)), // Penanda visual
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            
                            // TOMBOL LIKE & BOOKMARK
                            const SizedBox(width: 8),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: _toggleLike,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(color: _isLiked ? Colors.pink[50] : Colors.grey[100], borderRadius: BorderRadius.circular(20)),
                                    child: Row(
                                      children: [
                                        Icon(_isLiked ? Icons.favorite : Icons.favorite_border, color: _isLiked ? Colors.pinkAccent : Colors.grey, size: 20),
                                        const SizedBox(width: 6),
                                        Text("$_likeCount", style: TextStyle(fontWeight: FontWeight.bold, color: _isLiked ? Colors.pinkAccent : Colors.grey[800])),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                InkWell(
                                  onTap: _toggleBookmark,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(color: _isBookmarked ? Colors.pinkAccent : Colors.grey[100], shape: BoxShape.circle),
                                    child: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border, color: _isBookmarked ? Colors.white : Colors.grey[800], size: 20),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        
                        const Divider(height: 40, thickness: 1, color: Colors.black12),
                        Text(_resep.deskripsi, style: TextStyle(fontSize: 15, color: Colors.grey[700], height: 1.6, fontStyle: FontStyle.italic)),
                        const SizedBox(height: 30),
                        const Text("Bahan-bahan", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text("${_resep.bahan.split('\n').length} Barang", style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[200]!)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: _resep.bahan.split('\n').map((item) {
                              if (item.trim().isEmpty) return const SizedBox.shrink();
                              return Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.check_circle_outline, color: Colors.pinkAccent, size: 20), const SizedBox(width: 10), Expanded(child: Text(item.trim(), style: const TextStyle(fontSize: 15, color: Colors.black87)))]));
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 30),
                        const Text("Cara Membuat", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        Column(
                          children: _resep.caraMasak.split('\n').asMap().entries.map((entry) {
                            int idx = entry.key + 1; String step = entry.value; if (step.trim().isEmpty) return const SizedBox.shrink();
                            return Padding(padding: const EdgeInsets.only(bottom: 24), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 30, height: 30, alignment: Alignment.center, decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(10)), child: Text("$idx", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Langkah $idx", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), const SizedBox(height: 4), Text(step.trim(), style: TextStyle(fontSize: 15, color: Colors.grey[800], height: 1.6))]))]));
                          }).toList(),
                        ),
                        
                        const SizedBox(height: 30),
                        const Divider(thickness: 1),
                        
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Text("Komentar", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ),

                        //  LIST KOMENTAR
                        _isLoadingComments
                            ? const Center(child: CircularProgressIndicator())
                            : _comments.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Center(child: Text("Belum ada komentar. Jadilah yang pertama!", style: TextStyle(color: Colors.grey))),
                                  )
                                : ListView.builder(
                                    shrinkWrap: true, 
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: _comments.length,
                                    itemBuilder: (context, index) {
                                      return _buildCommentItem(_comments[index]);
                                    },
                                  ),
                        
                        const SizedBox(height: 80), 
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      
      //  INPUT KOMENTAR DI BAWAH 
      bottomSheet: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5, offset: const Offset(0, -2))],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _commentController,
                decoration: InputDecoration(
                  hintText: "Tulis komentar...",
                  filled: true,
                  fillColor: Colors.grey[100],
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _isSendingComment ? null : _sendComment,
              icon: _isSendingComment 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                : const Icon(Icons.send, color: Colors.pinkAccent),
            ),
          ],
        ),
      ),
    );
  }
}