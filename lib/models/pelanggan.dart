// Model entitas pelanggan (member) beserta koordinat lokasi GPS
class Pelanggan {
  final int? id;
  final String kodePelanggan;
  final String namaPelanggan;
  final String nomorWa;
  final String alamat;
  final double? latitude;
  final double? longitude;
  final String createdAt;

  const Pelanggan({
    this.id,
    required this.kodePelanggan,
    required this.namaPelanggan,
    required this.nomorWa,
    required this.alamat,
    this.latitude,
    this.longitude,
    required this.createdAt,
  });

  bool get punyaLokasi => latitude != null && longitude != null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kode_pelanggan': kodePelanggan,
      'nama_pelanggan': namaPelanggan,
      'nomor_wa': nomorWa,
      'alamat': alamat,
      'latitude': latitude,
      'longitude': longitude,
      'created_at': createdAt,
    };
  }

  factory Pelanggan.fromMap(Map<String, dynamic> map) {
    return Pelanggan(
      id: map['id'] as int?,
      kodePelanggan: map['kode_pelanggan'] as String,
      namaPelanggan: map['nama_pelanggan'] as String,
      nomorWa: map['nomor_wa'] as String,
      alamat: map['alamat'] as String,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      createdAt: map['created_at'] as String? ?? '',
    );
  }

  // Dua pelanggan dianggap sama jika ID-nya sama (untuk dropdown di kasir)
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Pelanggan && id != null && other.id == id);

  @override
  int get hashCode => id?.hashCode ?? identityHashCode(this);
}
