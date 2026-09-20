import '../core/formatters.dart';

class Dog {
  final int id;
  final String name;
  final String? breed;
  final String sex;
  final bool? isNeutered;
  final DateTime? dateOfBirth;
  final double? weightKg;
  final String? coatColor;
  final String? photoUrl;
  final String? notes;
  // summary fields from GET /dogs
  final int scanCount;
  final DateTime? lastScanAt;
  final String? lastScanStatus;
  final String? lastDisease;

  Dog({
    required this.id,
    required this.name,
    this.breed,
    this.sex = 'unknown',
    this.isNeutered,
    this.dateOfBirth,
    this.weightKg,
    this.coatColor,
    this.photoUrl,
    this.notes,
    this.scanCount = 0,
    this.lastScanAt,
    this.lastScanStatus,
    this.lastDisease,
  });

  factory Dog.fromJson(Map<String, dynamic> j) => Dog(
        id: asInt(j['id'])!,
        name: j['name'] ?? '',
        breed: j['breed'],
        sex: j['sex'] ?? 'unknown',
        isNeutered: j['is_neutered'] == null ? null : asBool(j['is_neutered']),
        dateOfBirth: asDate(j['date_of_birth']),
        weightKg: asDouble(j['weight_kg']),
        coatColor: j['coat_color'],
        photoUrl: j['photo_url'],
        notes: j['notes'],
        scanCount: asInt(j['scan_count']) ?? 0,
        lastScanAt: asDate(j['last_scan_at']),
        lastScanStatus: j['last_scan_status'],
        lastDisease: j['last_disease'],
      );

  String get subtitle => [
        if (breed != null && breed!.isNotEmpty) breed!,
        if (dateOfBirth != null) ageFrom(dateOfBirth),
        if (sex != 'unknown') sex,
      ].join(' · ');
}
