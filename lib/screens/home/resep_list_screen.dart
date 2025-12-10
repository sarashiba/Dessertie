import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/resep_model.dart';
import '../../widgets/resep_card.dart';

class ResepListScreen extends StatefulWidget {
  final int kategoriId;
  final String namaKategori;

  const ResepListScreen({
    super.key,
    required this.kategoriId,
    required this.namaKategori,
  });

  @override
  State<ResepListScreen> createState() => _ResepListScreenState();
}

class _ResepListScreenState extends State<ResepListScreen> {
  // Fungsi Fetch Data
  Future<List<ResepModel>> _fetchResep() async {
    final response = await Supabase.instance.client
        .from('resep')
        .select()
        .eq('kategori_id', widget.kategoriId)
        .order('created_at', ascending: false);

    final data = response as List<dynamic>;
    return data.map((json) => ResepModel.fromJson(json)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.namaKategori.toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: FutureBuilder<List<ResepModel>>(
        future: _fetchResep(), 
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Belum ada resep."));
          }

          final resepList = snapshot.data!;

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.65,
            ),
            itemCount: resepList.length,
            itemBuilder: (context, index) {
              return ResepCardItem(
                resep: resepList[index],
                onBack: () {
                  setState(() {}); 
                },
              );
            },
          );
        },
      ),
    );
  }
}