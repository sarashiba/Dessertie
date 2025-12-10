import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/resep_model.dart';
import '../../models/kategori_model.dart';
import '../../services/resep_service.dart';

class EditResepScreen extends StatefulWidget {
  final ResepModel resep; 

  const EditResepScreen({super.key, required this.resep});

  @override
  State<EditResepScreen> createState() => _EditResepScreenState();
}

class _EditResepScreenState extends State<EditResepScreen> {
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _bahanController = TextEditingController();
  final _caraMasakController = TextEditingController();
  final _estimasiController = TextEditingController();

  File? _newImageFile; 
  int? _selectedKategoriId;
  bool _isLoading = false;
  List<KategoriModel> _kategoriList = [];

  final _resepService = ResepService();

  @override
  void initState() {
    super.initState();
    _fetchKategori();
    
    _judulController.text = widget.resep.judul;
    _deskripsiController.text = widget.resep.deskripsi;
    _bahanController.text = widget.resep.bahan;
    _caraMasakController.text = widget.resep.caraMasak;
    _estimasiController.text = widget.resep.estimasiWaktu; 
    _selectedKategoriId = widget.resep.kategoriId;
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
        _newImageFile = File(pickedFile.path);
      });
    }
  }

  void _saveChanges() async {
    if (_judulController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Judul tidak boleh kosong")));
      return;
    }

    setState(() => _isLoading = true);

    String finalFotoUrl = widget.resep.fotoUrl; 

    if (_newImageFile != null) {
      final newUrl = await _resepService.uploadFoto(_newImageFile!);
      if (newUrl != null) {
        finalFotoUrl = newUrl;
      }
    }

    final updatedResep = ResepModel(
      id: widget.resep.id, 
      userId: widget.resep.userId, 
      judul: _judulController.text,
      deskripsi: _deskripsiController.text,
      bahan: _bahanController.text,
      caraMasak: _caraMasakController.text,
      fotoUrl: finalFotoUrl,
      kategoriId: _selectedKategoriId,
      estimasiWaktu: _estimasiController.text, 
      createdAt: widget.resep.createdAt, 
    );

    final success = await _resepService.updateResep(updatedResep);

    setState(() => _isLoading = false);

    if (success) {
      if (mounted) {
        Navigator.pop(context, true); 
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Resep berhasil diupdate!")));
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal update resep")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Resep")),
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
                  image: _newImageFile != null
                      ? DecorationImage(image: FileImage(_newImageFile!), fit: BoxFit.cover) 
                      : DecorationImage(image: NetworkImage(widget.resep.fotoUrl), fit: BoxFit.cover), 
                ),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    color: Colors.black54,
                    child: const Text("Ganti Foto", style: TextStyle(color: Colors.white)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            TextField(controller: _judulController, decoration: const InputDecoration(labelText: "Judul", border: OutlineInputBorder())),
            const SizedBox(height: 15),

            DropdownButtonFormField<int>(
              decoration: const InputDecoration(labelText: "Kategori", border: OutlineInputBorder()),
              value: _selectedKategoriId,
              items: _kategoriList.map((k) => DropdownMenuItem(value: k.id, child: Text(k.nama))).toList(),
              onChanged: (val) => setState(() => _selectedKategoriId = val),
            ),
            const SizedBox(height: 15),

            TextField(controller: _deskripsiController, maxLines: 2, decoration: const InputDecoration(labelText: "Deskripsi", border: OutlineInputBorder())),
            const SizedBox(height: 15),

            TextField(
              controller: _estimasiController, 
              decoration: const InputDecoration(
                labelText: "Estimasi Waktu", 
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.timer)
              )
            ),
            const SizedBox(height: 15),

            TextField(controller: _bahanController, maxLines: 4, decoration: const InputDecoration(labelText: "Bahan", border: OutlineInputBorder())),
            const SizedBox(height: 15),

            TextField(controller: _caraMasakController, maxLines: 4, decoration: const InputDecoration(labelText: "Cara Masak", border: OutlineInputBorder())),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text("SIMPAN PERUBAHAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}