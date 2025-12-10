import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile_model.dart';

class ProfileService {
  final _supabase = Supabase.instance.client;

  Future<ProfileModel?> getProfile() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return null;

    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle(); 

      if (data == null) return null;
      return ProfileModel.fromJson(data);
    } catch (e) {
      print("Error getProfile: $e");
      return null;
    }
  }

  Future<String?> uploadAvatar(File imageFile) async {
    try {
      final userId = _supabase.auth.currentUser!.id;
  
      final fileExt = imageFile.path.split('.').last;
      final fileName = '$userId-${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      final filePath = '/$fileName';

      
      await _supabase.storage.from('avatars').upload(filePath, imageFile);

 
      final imageUrl = _supabase.storage.from('avatars').getPublicUrl(fileName);
      return imageUrl;
    } catch (e) {
      print("Error upload avatar: $e");
      return null;
    }
  }

  // Simpan / Update Profil (UPSERT)
  Future<bool> updateProfile({required String fullName, String? avatarUrl}) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    try {

      await _supabase.from('profiles').upsert({
        'id': userId,
        'full_name': fullName,
        'avatar_url': avatarUrl, 
      });
      return true;
    } catch (e) {
      print("Error update profile: $e");
      return false;
    }
  }
}