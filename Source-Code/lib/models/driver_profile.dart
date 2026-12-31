/// Holds a driver's personal information and driving experience metrics
/// displayed on the Laneless driver profile screen.
class DriverProfile {
  const DriverProfile({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.city,
    required this.licenseNumber,
    required this.licenseClass,
    required this.bloodGroup,
    required this.emergencyContact,
    required this.yearsExperience,
    required this.totalDistanceKm,
    required this.safetyScore,
    required this.laneDisciplineRate,
    required this.highwayFocusRate,
    required this.nightConfidenceRate,
    required this.tripsCompleted,
    required this.preferredVehicle,
    required this.primaryRoutes,
  });

  final String fullName;
  final String email;
  final String phone;
  final String city;
  final String licenseNumber;
  final String licenseClass;
  final String bloodGroup;
  final String emergencyContact;
  final int yearsExperience;
  final int totalDistanceKm;
  final int safetyScore;
  final int laneDisciplineRate;
  final int highwayFocusRate;
  final int nightConfidenceRate;
  final int tripsCompleted;
  final String preferredVehicle;
  final List<String> primaryRoutes;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'LL';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String get experienceLevel {
    if (yearsExperience < 2) return 'New Driver';
    if (yearsExperience < 5) return 'Intermediate';
    if (yearsExperience < 10) return 'Experienced';
    return 'Veteran';
  }

  String get formattedDistance {
    final digits = totalDistanceKm.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return '$buffer km';
  }

  DriverProfile copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? city,
    String? emergencyContact,
  }) {
    return DriverProfile(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      licenseNumber: licenseNumber,
      licenseClass: licenseClass,
      bloodGroup: bloodGroup,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      yearsExperience: yearsExperience,
      totalDistanceKm: totalDistanceKm,
      safetyScore: safetyScore,
      laneDisciplineRate: laneDisciplineRate,
      highwayFocusRate: highwayFocusRate,
      nightConfidenceRate: nightConfidenceRate,
      tripsCompleted: tripsCompleted,
      preferredVehicle: preferredVehicle,
      primaryRoutes: primaryRoutes,
    );
  }

  /// Creates a sample driver profile populated with any details already
  /// captured during sign-in or registration.
  factory DriverProfile.sample({
    String? fullName,
    String? email,
    String? phone,
  }) {
    return DriverProfile(
      fullName: (fullName != null && fullName.trim().isNotEmpty)
          ? fullName.trim()
          : 'Alex Rivera',
      email: (email != null && email.trim().isNotEmpty)
          ? email.trim()
          : 'alex.rivera@laneless.app',
      phone: (phone != null && phone.trim().isNotEmpty)
          ? phone.trim()
          : '+1 555 010 2030',
      city: 'Bengaluru, IN',
      licenseNumber: 'KA03-2019-004821',
      licenseClass: 'LMV / Non-Transport',
      bloodGroup: 'O+',
      emergencyContact: 'Maya Rivera (+1 555 019 4480)',
      yearsExperience: 7,
      totalDistanceKm: 48200,
      safetyScore: 92,
      laneDisciplineRate: 94,
      highwayFocusRate: 89,
      nightConfidenceRate: 86,
      tripsCompleted: 318,
      preferredVehicle: 'Compact SUV',
      primaryRoutes: const ['City Commute', 'Expressways', 'Hill Roads'],
    );
  }
}
