class Shoe {
  final String id;
  final String name;
  final String brand;
  double mileageKm;
  final double maxMileageKm;
  bool isActive;

  Shoe({
    required this.id,
    required this.name,
    required this.brand,
    this.mileageKm = 0.0,
    required this.maxMileageKm,
    this.isActive = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'brand': brand,
        'mileageKm': mileageKm,
        'maxMileageKm': maxMileageKm,
        'isActive': isActive,
      };

  factory Shoe.fromJson(Map<String, dynamic> json) => Shoe(
        id: json['id'],
        name: json['name'],
        brand: json['brand'],
        mileageKm: (json['mileageKm'] as num).toDouble(),
        maxMileageKm: (json['maxMileageKm'] as num).toDouble(),
        isActive: json['isActive'] ?? false,
      );
}
