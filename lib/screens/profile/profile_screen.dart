import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../models/resep_model.dart';
import '../../models/profile_model.dart'; 
import '../../services/profile_service.dart'; 
import '../auth/login_screen.dart';
import '../detail/detail_resep_screen.dart';
import 'edit_profile_screen.dart'; 

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileService = ProfileService();
  
  // Variabel untuk menyimpan data profil
  ProfileModel? _myProfile;
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  // Data Profil dari Database
  Future<void> _fetchProfileData() async {
    final profile = await _profileService.getProfile();
    if (mounted) {
      setState(() {
        _myProfile = profile;
        _isLoadingProfile = false;
      });
    }
  }

  // Ambil Resep Buatan Sendiri
  Future<List<ResepModel>> _fetchMyResep() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return [];

    final response = await Supabase.instance.client
        .from('resep')
        .select()
        .eq('user_id', userId) 
        .order('created_at', ascending: false);

    final data = response as List<dynamic>;
    return data.map((json) => ResepModel.fromJson(json)).toList();
  }

  //  FUNGSI LOGOUT
  void _logout() async {
    final confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Yakin ingin keluar dari akun?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Keluar", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      // Logout dari Google 
      try {
        await GoogleSignIn().signOut();
      } catch (e) {
      }

      // Logout dari Supabase
      await Supabase.instance.client.auth.signOut();
      
      if (mounted) {
        // Kembali ke Login dan hapus riwayat navigasi
        Navigator.pushAndRemoveUntil(
          context, 
          MaterialPageRoute(builder: (ctx) => const LoginScreen()),
          (route) => false 
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Profil Saya", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: Colors.red),
            tooltip: "Logout",
          )
        ],
      ),
      body: _isLoadingProfile
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // BAGIAN HEADER PROFIL
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.grey[200],
                        backgroundImage: _myProfile?.avatarUrl != null
                            ? NetworkImage(_myProfile!.avatarUrl!)
                            : null,
                        child: _myProfile?.avatarUrl == null
                            ? const Icon(Icons.person, size: 50, color: Colors.grey)
                            : null,
                      ),
                      
                      // Tombol Edit Profil
                      GestureDetector(
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (ctx) => EditProfileScreen(currentProfile: _myProfile)),
                          );
                          
                          if (result == true) {
                            _fetchProfileData(); 
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.pinkAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.edit, size: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Nama Pengguna & Email
                  Text(
                    _myProfile?.fullName ?? "User Baru",
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    Supabase.instance.client.auth.currentUser?.email ?? "",
                    style: TextStyle(color: Colors.grey[600]),
                  ),

                  const SizedBox(height: 30),
                  const Divider(),
                  const SizedBox(height: 10),

                  //  BAGIAN DAFTAR RESEP
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Resep Masakanmu",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 16),

                  FutureBuilder<List<ResepModel>>(
                    future: _fetchMyResep(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 30),
                            child: Column(
                              children: [
                                Icon(Icons.kitchen, size: 60, color: Colors.grey[300]),
                                const SizedBox(height: 10),
                                Text("Belum ada resep yang diupload.", style: TextStyle(color: Colors.grey[500])),
                              ],
                            ),
                          ),
                        );
                      }

                      final myResepList = snapshot.data!;
                      
                      // Grid Resep
                      return GridView.builder(
                        shrinkWrap: true, 
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.75,
                        ),
                        itemCount: myResepList.length,
                        itemBuilder: (context, index) {
                          final resep = myResepList[index];
                          
                          return GestureDetector(
                            onTap: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => DetailResepScreen(
                                    resep: resep,
                                    enableEdit: true, 
                                  ),
                                ),
                              );
                              
                              if (result == true) {
                                setState(() {}); 
                              }
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: Colors.white,
                                boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 5)],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                      child: Image.network(
                                        resep.fotoUrl,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (ctx, _, __) => Container(color: Colors.grey[200]),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Text(
                                      resep.judul,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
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
    );
  }
}