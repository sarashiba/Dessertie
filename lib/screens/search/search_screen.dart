import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/kategori_model.dart';
import '../../models/resep_model.dart';
import '../../widgets/resep_card.dart';
import '../home/resep_list_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  List<ResepModel> _searchResults = [];
  bool _isSearching = false;
  
  void _searchResep(String query) async {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    setState(() => _isSearching = true);

    // Pencarian Case-Insensitive 
    final response = await Supabase.instance.client
        .from('resep')
        .select()
        .ilike('judul', '%$query%'); 

    final data = response as List<dynamic>;
    setState(() {
      _searchResults = data.map((json) => ResepModel.fromJson(json)).toList();
    });
  }

  Future<List<KategoriModel>> _getAllKategori() async {
    final response = await Supabase.instance.client
        .from('kategori')
        .select()
        .order('nama', ascending: true);
    final data = response as List<dynamic>;
    return data.map((json) => KategoriModel.fromJson(json)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Container(
          height: 45,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: _searchResep,
            decoration: InputDecoration(
              hintText: "Cari resep disini",
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: _isSearching
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: () {
                        _searchController.clear();
                        _searchResep('');
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isSearching ? _buildSearchResults() : _buildKategoriGrid(),
    );
  }

  // --- TAMPILAN HASIL PENCARIAN  ---
  Widget _buildSearchResults() {
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 10),
            const Text("Tidak ada resep ditemukan.", style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, 
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.65, 
      ),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        return ResepCardItem(
          resep: _searchResults[index],
          onBack: () {
            setState(() {});
          },
        );
      },
    );
  }

  // --- TAMPILAN KATEGORI  ---
  Widget _buildKategoriGrid() {
    return FutureBuilder<List<KategoriModel>>(
      future: _getAllKategori(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final listKategori = snapshot.data!;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                "KATEGORI", 
                style: TextStyle(
                  fontWeight: FontWeight.bold, 
                  fontSize: 18, 
                  color: Colors.pinkAccent,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                itemCount: listKategori.length,
                separatorBuilder: (context, index) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final kategori = listKategori[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ResepListScreen(
                            kategoriId: kategori.id, 
                            namaKategori: kategori.nama
                          ),
                        ),
                      );
                    },
                    child: Container(
                      height: 120,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        image: kategori.fotoSampul != null 
                          ? DecorationImage(
                              image: NetworkImage(kategori.fotoSampul!),
                              fit: BoxFit.cover,
                              colorFilter: ColorFilter.mode(
                                Colors.black.withOpacity(0.3), 
                                BlendMode.darken
                              ),
                            ) 
                          : null,
                        color: Colors.grey[300],
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            kategori.nama.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                              shadows: [
                                Shadow(offset: Offset(0, 2), blurRadius: 4.0, color: Colors.black45),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}