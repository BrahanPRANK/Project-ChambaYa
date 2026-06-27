class UserModel {
  final String id;
  final String name;
  final String email;
  final String? profilePicture;
  final String? description;
  final int? yearsExperience;
  final String? districtId;
  final String? districtName;
  final String? mainProfessionId;
  final String? mainProfessionName;
  final bool isPremium;
  final double averageRating;
  final int totalReviews;
  final bool isEmailVerified;
  final bool isActive;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.profilePicture,
    this.description,
    this.yearsExperience,
    this.districtId,
    this.districtName,
    this.mainProfessionId,
    this.mainProfessionName,
    this.isPremium = false,
    this.averageRating = 0,
    this.totalReviews = 0,
    this.isEmailVerified = false,
    this.isActive = true,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'].toString(),
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    profilePicture: json['profilePicture']?.toString(),
    description: json['description']?.toString(),
    yearsExperience: json['yearsExperience'] is int
        ? json['yearsExperience'] as int
        : int.tryParse(json['yearsExperience']?.toString() ?? ''),
    districtId: json['districtId']?.toString(),
    districtName: (json['district'] as Map?)?['name']?.toString(),
    mainProfessionId: json['mainProfessionId']?.toString(),
    mainProfessionName: (json['mainProfession'] as Map?)?['name']?.toString(),
    isPremium: json['isPremium'] == true,
    averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0,
    totalReviews: json['totalReviews'] as int? ?? 0,
    isEmailVerified: json['isEmailVerified'] == true,
    isActive: json['isActive'] != false,
  );
}
