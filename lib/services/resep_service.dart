import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/resep_model.dart';
import '../models/comment_model.dart'; 

class ResepService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Fungsi Upload Foto ke Storage
  Future<String?> uploadFoto(File imageFile) async {
    try {
      final userId = _supabase.auth.currentUser!.id;
      final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await _supabase.storage.from('foto-makanan').upload(
        fileName,
        imageFile,
        fileOptions: const FileOptions(upsert: true),
      );

      final imageUrl = _supabase.storage
          .from('foto-makanan')
          .getPublicUrl(fileName);
          
      return imageUrl;
    } catch (e) {
      return null;
    }
  }

  //  Fungsi Simpan Data Resep ke Database
  Future<bool> createResep(ResepModel resep) async {
    try {
      await _supabase.from('resep').insert(resep.toJson());
      return true;
    } catch (e) {
      print("Error upload resep: $e");
      return false;
    }
  }

  Future<bool> isBookmarked(int resepId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    final data = await _supabase
        .from('bookmarks')
        .select()
        .eq('user_id', userId)
        .eq('resep_id', resepId)
        .maybeSingle();

    return data != null; 
  }

  //  Tambah/Hapus Bookmark 
  Future<bool> toggleBookmark(int resepId) async {
    final userId = _supabase.auth.currentUser!.id;
    
    final isExist = await isBookmarked(resepId);

    if (isExist) {
      await _supabase
          .from('bookmarks')
          .delete()
          .eq('user_id', userId)
          .eq('resep_id', resepId);
      return false; 
    } else {
      await _supabase.from('bookmarks').insert({
        'user_id': userId,
        'resep_id': resepId,
      });
      return true; 
    }
  }

  Future<List<ResepModel>> getFavoriteResep() async {
    final userId = _supabase.auth.currentUser!.id;

    final bookmarkData = await _supabase
        .from('bookmarks')
        .select('resep_id')
        .eq('user_id', userId);
    
    if (bookmarkData.isEmpty) return [];

    final List<int> resepIds = (bookmarkData as List)
        .map((e) => e['resep_id'] as int)
        .toList();

    final response = await _supabase
        .from('resep')
        .select()
        .filter('id', 'in', resepIds);

    final data = response as List<dynamic>;
    return data.map((json) => ResepModel.fromJson(json)).toList();
  }

  //  Fungsi Hapus Resep
  Future<bool> deleteResep(int resepId) async {
    try {
      await _supabase.from('resep').delete().eq('id', resepId);
      return true;
    } catch (e) {
      print("Error hapus: $e");
      return false;
    }
  }

  //  Fungsi Update Resep
  Future<bool> updateResep(ResepModel resep) async {
    try {
      await _supabase.from('resep').update({
        'judul': resep.judul,
        'deskripsi': resep.deskripsi,
        'bahan': resep.bahan,
        'cara_masak': resep.caraMasak,
        'kategori_id': resep.kategoriId,
        'foto_url': resep.fotoUrl, 
      }).eq('id', resep.id);
      
      return true;
    } catch (e) {
      print("Error update: $e");
      return false;
    }
  }

  // --- FITUR LIKE ---

  Future<int> getLikeCount(int resepId) async {
    try {
      final response = await _supabase
          .from('likes')
          .select('user_id') 
          .eq('resep_id', resepId)
          .count(CountOption.exact);

      return response.count;
    } catch (e) {
      return 0;
    }
  }

  Future<bool> isLiked(int resepId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    try {
      final data = await _supabase
          .from('likes')
          .select()
          .eq('resep_id', resepId)
          .eq('user_id', userId)
          .maybeSingle(); 

      return data != null; 
    } catch (e) {
      return false;
    }
  }

  Future<bool> toggleLike(int resepId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    final alreadyLiked = await isLiked(resepId);

    if (alreadyLiked) {
      await _supabase
          .from('likes')
          .delete()
          .eq('resep_id', resepId)
          .eq('user_id', userId);
      return false; 
    } else {
      await _supabase.from('likes').insert({
        'user_id': userId,
        'resep_id': resepId,
      });
      return true; 
    }
  }

  // --- FITUR POPULER ---
  Future<List<ResepModel>> getPopularResep() async {
    try {
      final response = await _supabase.from('resep').select().order('created_at', ascending: false);
      final data = response as List<dynamic>;
      List<ResepModel> allResep = data.map((json) => ResepModel.fromJson(json)).toList();

      List<Map<String, dynamic>> resepWithLikes = [];

      for (var resep in allResep) {
        final count = await getLikeCount(resep.id);
        if (count > 0) { 
          resepWithLikes.add({
            'resep': resep,
            'likes': count,
          });
        }
      }

      resepWithLikes.sort((a, b) => (b['likes'] as int).compareTo(a['likes'] as int));

      return resepWithLikes.take(5).map((e) => e['resep'] as ResepModel).toList();

    } catch (e) {
      print("Gagal ambil popular: $e");
      return [];
    }
  }

  // --- FITUR KOMENTAR ---

  Future<List<CommentModel>> getComments(int resepId) async {
    try {
      final response = await _supabase
          .from('comments')
          .select()
          .eq('resep_id', resepId)
          .order('created_at', ascending: false);

      final data = response as List<dynamic>;
      return data.map((json) => CommentModel.fromJson(json)).toList();
    } catch (e) {
      print("Gagal ambil komentar: $e");
      return [];
    }
  }

  Future<bool> postComment(int resepId, String content) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    try {
      await _supabase.from('comments').insert({
        'user_id': userId,
        'resep_id': resepId,
        'content': content,
      });
      return true;
    } catch (e) {
      print("Gagal kirim komentar: $e");
      return false;
    }
  }
  
  //  Hapus Komentar 
  Future<bool> deleteComment(int commentId) async {
    try {
      await _supabase.from('comments').delete().eq('id', commentId);
      return true;
    } catch (e) {
      return false;
    }
  }
}