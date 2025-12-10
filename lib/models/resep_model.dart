class ResepModel {
  final int id;
  final String judul;
  final String deskripsi;
  final String bahan;
  final String caraMasak;
  final String fotoUrl;
  final int? kategoriId;
  final String userId;
  final String estimasiWaktu;
  final DateTime createdAt;

  ResepModel({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.bahan,
    required this.caraMasak,
    required this.fotoUrl,
    this.kategoriId,
    required this.userId,
    required this.estimasiWaktu,
    required this.createdAt,
  });

  factory ResepModel.fromJson(Map<String, dynamic> json) {
    return ResepModel(
      id: json['id'],
      judul: json['judul'] ?? '',
      deskripsi: json['deskripsi'] ?? '',
      bahan: json['bahan'] ?? '',
      caraMasak: json['cara_masak'] ?? '',
      fotoUrl: json['foto_url'] ?? '',
      kategoriId: json['kategori_id'],
      userId: json['user_id'] ??'',
      estimasiWaktu: json['estimasi_waktu'] ?? '30 Menit',
      createdAt: DateTime.parse(json['created_at']),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'judul': judul,
      'deskripsi': deskripsi,
      'bahan': bahan,
      'cara_masak': caraMasak,
      'foto_url': fotoUrl,
      'kategori_id': kategoriId,
      'estimasi_waktu': estimasiWaktu,
    };
  }
}