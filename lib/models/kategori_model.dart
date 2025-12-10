class KategoriModel {
  final int id;
  final String nama;
  final String? fotoSampul;

  KategoriModel({
    required this.id,
    required this.nama,
    this.fotoSampul,
  });

  factory KategoriModel.fromJson(Map<String, dynamic> json) {
    return KategoriModel(
      id: json['id'],
      nama: json['nama'] ?? 'Tanpa Nama', 
      fotoSampul: json['foto_sampul'], 
    );
  }
}