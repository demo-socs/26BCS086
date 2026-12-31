/// Holds vehicle identity, specifications, and registration details
/// displayed on the Laneless vehicle information screen.
class VehicleInfo {
  const VehicleInfo({
    required this.vehicleName,
    required this.make,
    required this.model,
    required this.year,
    required this.registrationNumber,
    required this.ownerName,
    required this.registrationDate,
    required this.validUntil,
    required this.issuingAuthority,
    required this.chassisNumber,
    required this.engineNumber,
    required this.fuelType,
    required this.transmission,
    required this.color,
    required this.insuranceStatus,
    required this.pucStatus,
    required this.laneAssistEquipped,
  });

  final String vehicleName;
  final String make;
  final String model;
  final int year;
  final String registrationNumber;
  final String ownerName;
  final String registrationDate;
  final String validUntil;
  final String issuingAuthority;
  final String chassisNumber;
  final String engineNumber;
  final String fuelType;
  final String transmission;
  final String color;
  final String insuranceStatus;
  final String pucStatus;
  final bool laneAssistEquipped;

  String get makeAndModel => '$make $model';

  VehicleInfo copyWith({
    String? vehicleName,
    String? make,
    String? model,
    int? year,
    String? registrationNumber,
    String? ownerName,
    String? fuelType,
    String? color,
  }) {
    return VehicleInfo(
      vehicleName: vehicleName ?? this.vehicleName,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      ownerName: ownerName ?? this.ownerName,
      registrationDate: registrationDate,
      validUntil: validUntil,
      issuingAuthority: issuingAuthority,
      chassisNumber: chassisNumber,
      engineNumber: engineNumber,
      fuelType: fuelType ?? this.fuelType,
      transmission: transmission,
      color: color ?? this.color,
      insuranceStatus: insuranceStatus,
      pucStatus: pucStatus,
      laneAssistEquipped: laneAssistEquipped,
    );
  }

  /// Creates sample vehicle information prefilled with the driver's name.
  factory VehicleInfo.sample({String? ownerName}) {
    return VehicleInfo(
      vehicleName: 'Trailblazer SUV',
      make: 'Toyota',
      model: 'Hyryder V Hybrid',
      year: 2024,
      registrationNumber: 'KA-03-MN-4821',
      ownerName: (ownerName != null && ownerName.trim().isNotEmpty)
          ? ownerName.trim()
          : 'Alex Rivera',
      registrationDate: '14 Mar 2024',
      validUntil: '13 Mar 2039',
      issuingAuthority: 'RTO Bengaluru East (KA-03)',
      chassisNumber: 'MBJXX4821N019472',
      engineNumber: 'M15A-FXE-88410',
      fuelType: 'Hybrid',
      transmission: 'e-CVT',
      color: 'Stealth Slate',
      insuranceStatus: 'Active • Valid until Mar 2027',
      pucStatus: 'Verified • Valid until Sep 2027',
      laneAssistEquipped: true,
    );
  }
}
