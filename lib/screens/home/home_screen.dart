import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/kategori_model.dart';
import 'resep_list_screen.dart';
import '../../widgets/resep_card.dart';
import '../../services/resep_service.dart';
import '../../models/resep_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _resepService = ResepService();

  final List<String> _bannerImages = [
    'https://txksfooitdvbmwpzjzag.supabase.co/storage/v1/object/public/foto-makanan/cookies.png',
    'https://txksfooitdvbmwpzjzag.supabase.co/storage/v1/object/public/foto-makanan/donut.png',
    'https://txksfooitdvbmwpzjzag.supabase.co/storage/v1/object/public/foto-makanan/macarons.png',
    'https://txksfooitdvbmwpzjzag.supabase.co/storage/v1/object/public/foto-makanan/slide%201.png',
  ];

  Future<List<KategoriModel>> _getKategori() async {
    final response = await Supabase.instance.client
        .from('kategori')
        .select()
        .order('id', ascending: true);
    
    final data = response as List<dynamic>;
    return data.map((json) => KategoriModel.fromJson(json)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Dessertie",
          style: TextStyle(
            color: Colors.pinkAccent, 
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            

            CarouselSlider(
              options: CarouselOptions(
                height: 180.0,
                autoPlay: true,
                enlargeCenterPage: true,
                aspectRatio: 16 / 9,
                viewportFraction: 0.9,
              ),
              items: _bannerImages.map((imageUrl) {
                return Builder(
                  builder: (BuildContext context) {
                    return Container(
                      width: MediaQuery.of(context).size.width,
                      margin: const EdgeInsets.symmetric(horizontal: 5.0),
                      decoration: BoxDecoration(
                        color: Colors.grey,
                        borderRadius: BorderRadius.circular(16),
                        image: DecorationImage(
                          image: NetworkImage(imageUrl),
                          fit: BoxFit.cover,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                    );
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 30),

            // Kategori
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Kategori",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "Lihat Semua",
                    style: TextStyle(color: Colors.pinkAccent[400], fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            FutureBuilder<List<KategoriModel>>(
              future: _getKategori(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final kategoriList = snapshot.data!;
                return SizedBox(
                  height: 120,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: kategoriList.length,
                    itemBuilder: (context, index) {
                      final kategori = kategoriList[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ResepListScreen(
                                kategoriId: kategori.id,
                                namaKategori: kategori.nama,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: 100,
                          margin: const EdgeInsets.only(right: 12),
                          child: Column(
                            children: [
                              Container(
                                height: 70,
                                width: 70,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  image: kategori.fotoSampul != null 
                                    ? DecorationImage(
                                        image: NetworkImage(kategori.fotoSampul!),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                                  color: Colors.pink[50],
                                ),
                                child: kategori.fotoSampul == null 
                                  ? const Icon(Icons.fastfood, color: Colors.pinkAccent) 
                                  : null,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                kategori.nama,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),

            const SizedBox(height: 20),




//  Menu Populer
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Text("Menu Populer", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),

            SizedBox(
              height: 280,
              child: FutureBuilder<List<ResepModel>>(
                future: _resepService.getPopularResep(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text("Belum ada data populer."));
                  }

                  final popularList = snapshot.data!;

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: popularList.length,
                    itemBuilder: (context, index) {
                      return ResepCardItem(
                        resep: popularList[index],
                        onBack: () {
                           setState(() {});
                        },
                      );
                    },
                  );
                },
              ),
            ),


            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }
}