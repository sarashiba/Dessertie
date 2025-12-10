import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/resep_model.dart';
import '../../models/kategori_model.dart';
import '../../services/resep_service.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _bahanController = TextEditingController();
  final _caraMasakController = TextEditingController();
  final _estimasiController = TextEditingController(); 

  File? _imageFile;
  int? _selectedKategoriId;
  bool _isLoading = false;
  List<KategoriModel> _kategoriList = [];

  final _resepService = ResepService();

  @override
  void initState() {
    super.initState();
    _fetchKategori();
  }

  void _fetchKategori() async {
    final response = await Supabase.instance.client.from('kategori').select();
    final data = response as List<dynamic>;
    setState(() {
      _kategoriList = data.map((json) => KategoriModel.fromJson(json)).toList();
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  void _uploadResep() async {
    if (_imageFile == null || _judulController.text.isEmpty || _selectedKategoriId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lengkapi data & foto!")));
      return;
    }

    setState(() => _isLoading = true);

    final imageUrl = await _resepService.uploadFoto(_imageFile!);
    if (imageUrl == null) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal upload foto")));
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return; 

    final newResep = ResepModel(
      id: 0, 
      userId: user.id, 
      judul: _judulController.text,
      deskripsi: _deskripsiController.text,
      bahan: _bahanController.text,
      caraMasak: _caraMasakController.text,
      fotoUrl: imageUrl,
      kategoriId: _selectedKategoriId,
      estimasiWaktu: _estimasiController.text.isEmpty ? '30 Menit' : _estimasiController.text, 
      createdAt: DateTime.now(),
    );

    final success = await _resepService.createResep(newResep);

    setState(() => _isLoading = false);

    if (success) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Resep berhasil diupload!")));
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal upload resep")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upload Resep Baru")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                  image: _imageFile != null
                      ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover)
                      : null,
                ),
                child: _imageFile == null
                    ? const Center(child: Icon(Icons.add_a_photo, size: 50, color: Colors.grey))
                    : null,
              ),
            ),
            const SizedBox(height: 20),

            TextField(controller: _judulController, decoration: const InputDecoration(labelText: "Judul Resep", border: OutlineInputBorder())),
            const SizedBox(height: 15),

            DropdownButtonFormField<int>(
              decoration: const InputDecoration(labelText: "Kategori", border: OutlineInputBorder()),
              value: _selectedKategoriId,
              items: _kategoriList.map((k) => DropdownMenuItem(value: k.id, child: Text(k.nama))).toList(),
              onChanged: (val) => setState(() => _selectedKategoriId = val),
            ),
            const SizedBox(height: 15),

            TextField(controller: _deskripsiController, maxLines: 2, decoration: const InputDecoration(labelText: "Deskripsi Singkat", border: OutlineInputBorder())),
            const SizedBox(height: 15),

            // INPUT FIELD ESTIMASI WAKTU
            TextField(
              controller: _estimasiController, 
              decoration: const InputDecoration(
                labelText: "Estimasi Waktu (cth: 45 Menit)", 
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.timer)
              )
            ),
            const SizedBox(height: 15),

            TextField(controller: _bahanController, maxLines: 4, decoration: const InputDecoration(labelText: "Bahan-bahan (Pisahkan dengan Enter)", border: OutlineInputBorder())),
            const SizedBox(height: 15),

            TextField(controller: _caraMasakController, maxLines: 4, decoration: const InputDecoration(labelText: "Cara Membuat (Langkah demi langkah)", border: OutlineInputBorder())),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _uploadResep,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text("UPLOAD SEKARANG", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}