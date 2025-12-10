import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:share_plus/share_plus.dart'; 
import '../models/resep_model.dart';
import '../models/profile_model.dart';
import '../services/resep_service.dart';
import '../screens/detail/detail_resep_screen.dart';

class ResepCardItem extends StatefulWidget {
  final ResepModel resep;
  final VoidCallback? onBack;

  const ResepCardItem({
    super.key,
    required this.resep,
    this.onBack,
  });

  @override
  State<ResepCardItem> createState() => _ResepCardItemState();
}

class _ResepCardItemState extends State<ResepCardItem> {
  final _resepService = ResepService();
  bool _isBookmarked = false;
  bool _isLoading = true;
  bool _isLiked = false;
  int _likeCount = 0;
  ProfileModel? _authorProfile;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  void _initData() async {
    final resepId = widget.resep.id;
    final userId = widget.resep.userId;

    final results = await Future.wait<dynamic>([
      _resepService.isBookmarked(resepId),
      _resepService.isLiked(resepId),
      _resepService.getLikeCount(resepId),
      Supabase.instance.client.from('profiles').select().eq('id', userId).maybeSingle(),
    ]);

    if (mounted) {
      setState(() {
        _isBookmarked = results[0] as bool;
        _isLiked = results[1] as bool;
        _likeCount = results[2] as int;
        final profileData = results[3] as Map<String, dynamic>?;
        if (profileData != null) {
          _authorProfile = ProfileModel.fromJson(profileData);
        }
        _isLoading = false;
      });
    }
  }

  void _onBookmarkTap() async {
    setState(() => _isBookmarked = !_isBookmarked);
    final newStatus = await _resepService.toggleBookmark(widget.resep.id);
    if (mounted) {
      setState(() => _isBookmarked = newStatus);
      if (newStatus) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Disimpan ke Favorit"),
            duration: Duration(milliseconds: 800),
            backgroundColor: Colors.pinkAccent));
      }
    }
  }

  void _onLikeTap() async {
    setState(() {
      _isLiked = !_isLiked;
      if (_isLiked) { _likeCount++; } else { _likeCount--; }
    });
    await _resepService.toggleLike(widget.resep.id);
  }

  void _shareResep() {
    final String text = 
      "Cobain resep *${widget.resep.judul}* di aplikasi Dessertie!\n\n"
      "${widget.resep.deskripsi}\n\n"
      "Estimasi: ${widget.resep.estimasiWaktu}\n\n"
      "Lihat resep lengkapnya di sini:\n"
      "https://dessertie.app/resep/${widget.resep.id}";
    
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => DetailResepScreen(resep: widget.resep)),
        );
        if (widget.onBack != null) widget.onBack!();
        _initData();
      },
      child: Container(
        width: 200, 
        margin: const EdgeInsets.only(right: 16, bottom: 8), 
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FOTO
            Expanded(
              flex: 6,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: Image.network(widget.resep.fotoUrl, width: double.infinity, height: double.infinity, fit: BoxFit.cover, errorBuilder: (ctx, _, __) => Container(color: Colors.grey[100])),
                  ),
                  Positioned(
                    top: 5, right: 5,
                    child: Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(50), onTap: _onBookmarkTap, child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), shape: BoxShape.circle), child: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border, size: 20, color: _isBookmarked ? Colors.pinkAccent : Colors.black87)))),
                  ),
                ],
              ),
            ),
            // INFO
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Judul & Share
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(widget.resep.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                        GestureDetector(
                          onTap: _shareResep,
                          child: const Icon(Icons.share, size: 16, color: Colors.grey),
                        )
                      ],
                    ),
                    
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Row(children: [CircleAvatar(radius: 8, backgroundColor: Colors.grey[300], backgroundImage: _authorProfile?.avatarUrl != null ? NetworkImage(_authorProfile!.avatarUrl!) : null, child: _authorProfile?.avatarUrl == null ? const Icon(Icons.person, size: 10, color: Colors.white) : null), const SizedBox(width: 4), Expanded(child: Text(_authorProfile?.fullName ?? "Chef", style: TextStyle(fontSize: 10, color: Colors.grey[600]), maxLines: 1, overflow: TextOverflow.ellipsis))])),
                        InkWell(onTap: _onLikeTap, child: Row(children: [Icon(_isLiked ? Icons.favorite : Icons.favorite_border, size: 18, color: _isLiked ? Colors.pinkAccent : Colors.grey), const SizedBox(width: 4), Text("$_likeCount", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _isLiked ? Colors.pinkAccent : Colors.grey[700]))])),
                      ],
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}