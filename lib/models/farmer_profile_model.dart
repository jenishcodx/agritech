class FarmerProfileModel {
  final String fullName;
  final String email;
  final String phoneNumber;
  final String village;
  final String district;
  final double totalLandArea;
  final String landUnit; // 'Acres', 'Bigha', 'Hectares'
  final String farmingType; // 'Organic Farming', 'Conventional', 'Mixed Farming'
  final String primaryCrops;
  final String kisanId;
  final int avatarIndex;
  final String password;

  const FarmerProfileModel({
    required this.fullName,
    this.email = '',
    required this.phoneNumber,
    required this.village,
    required this.district,
    required this.totalLandArea,
    required this.landUnit,
    required this.farmingType,
    required this.primaryCrops,
    required this.kisanId,
    required this.avatarIndex,
    this.password = 'farmer123',
  });

  String get formattedLocation => '$village, $district';
  String get formattedLandArea =>
      '${totalLandArea.toStringAsFixed(totalLandArea.truncateToDouble() == totalLandArea ? 0 : 1)} $landUnit';

  FarmerProfileModel copyWith({
    String? fullName,
    String? email,
    String? phoneNumber,
    String? village,
    String? district,
    double? totalLandArea,
    String? landUnit,
    String? farmingType,
    String? primaryCrops,
    String? kisanId,
    int? avatarIndex,
    String? password,
  }) {
    return FarmerProfileModel(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      village: village ?? this.village,
      district: district ?? this.district,
      totalLandArea: totalLandArea ?? this.totalLandArea,
      landUnit: landUnit ?? this.landUnit,
      farmingType: farmingType ?? this.farmingType,
      primaryCrops: primaryCrops ?? this.primaryCrops,
      kisanId: kisanId ?? this.kisanId,
      avatarIndex: avatarIndex ?? this.avatarIndex,
      password: password ?? this.password,
    );
  }

  /// Converts profile to Firestore map. Passwords are NEVER stored.
  /// 
  /// Converts profile to Firestore map. Passwords are NEVER stored.
  /// 
  /// Converts profile to Firestore map. Passwords are NEVER stored.
  Map<String, dynamic> toFirestore() {
    return {
      'name': fullName,
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'village': village,
      'district': district,
      'totalLandArea': totalLandArea,
      'landUnit': landUnit,
      'farmingType': farmingType,
      'primaryCrops': primaryCrops,
      'kisanId': kisanId,
      'avatarIndex': avatarIndex,
    };
  }

  /// Constructs profile from Cloud Firestore document data.
  factory FarmerProfileModel.fromFirestore(
    Map<String, dynamic> data, {
    String? defaultEmail,
  }) {
    final double landArea =
        (data['totalLandArea'] as num?)?.toDouble() ?? 5.0;
    final int avatarIdx = (data['avatarIndex'] as num?)?.toInt() ?? 0;

    // Use name or fullName from Firestore, falling back to empty string
    final name = (data['name'] as String?)?.trim() ??
        (data['fullName'] as String?)?.trim() ??
        'Farmer';

    final email = (data['email'] as String?)?.trim() ?? defaultEmail ?? '';
    final phone = (data['phoneNumber'] as String?)?.trim() ?? '';
    final village = (data['village'] as String?)?.trim() ??
        (data['city'] as String?)?.trim() ??
        (data['address'] as String?)?.trim() ??
        'Anand';
    final district = (data['district'] as String?)?.trim() ??
        (data['state'] as String?)?.trim() ??
        'Gujarat';

    final landUnit = (data['landUnit'] as String?)?.trim() ?? 'Acres';
    final farmingType = (data['farmingType'] as String?)?.trim() ??
        'Organic & Modern Farming';
    final crops = (data['primaryCrops'] as String?)?.trim() ??
        'Cotton, Wheat';
    final kisanId = (data['kisanId'] as String?)?.trim() ??
        'GJ-AND-2024-8849';

    return FarmerProfileModel(
      fullName: name,
      email: email,
      phoneNumber: phone,
      village: village,
      district: district,
      totalLandArea: landArea,
      landUnit: landUnit,
      farmingType: farmingType,
      primaryCrops: crops,
      kisanId: kisanId,
      avatarIndex: avatarIdx,
    );
  }

  static const FarmerProfileModel defaultProfile = FarmerProfileModel(
    fullName: 'Ramesh Patel',
    email: 'farmer@agritech.com',
    phoneNumber: '+91 98765 43210',
    village: 'Boriavi',
    district: 'Anand, Gujarat',
    totalLandArea: 8.5,
    landUnit: 'Acres',
    farmingType: 'Organic & Modern Farming',
    primaryCrops: 'Cotton, Wheat, Tobacco',
    kisanId: 'GJ-AND-2024-8849',
    avatarIndex: 0,
    password: 'farmer123',
  );
}
