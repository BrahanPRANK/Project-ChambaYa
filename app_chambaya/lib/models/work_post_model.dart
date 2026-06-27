class WorkPostModel {
  final String id;
  final String clientId;
  final String? clientName;
  final String title;
  final String description;
  final double? budget;
  final String urgency;
  final String status;
  final String? districtId;
  final String? districtName;
  final List<String> professionNames;
  final List<String> images;
  final int applicationCount;
  final DateTime createdAt;

  WorkPostModel({
    required this.id,
    required this.clientId,
    this.clientName,
    required this.title,
    required this.description,
    this.budget,
    required this.urgency,
    required this.status,
    this.districtId,
    this.districtName,
    this.professionNames = const [],
    this.images = const [],
    this.applicationCount = 0,
    required this.createdAt,
  });

  factory WorkPostModel.fromJson(Map<String, dynamic> json) {
    final professions = ((json['professions'] as List?) ?? [])
        .map(
          (item) =>
              ((item as Map)['profession'] as Map?)?['name']?.toString() ?? '',
        )
        .where((n) => n.isNotEmpty)
        .toList();

    final imagesList = ((json['images'] as List?) ?? [])
        .map((item) => ((item as Map)['imageUrl']?.toString()) ?? '')
        .where((url) => url.isNotEmpty)
        .toList();

    return WorkPostModel(
      id: json['id'].toString(),
      clientId: json['clientId']?.toString() ?? '',
      clientName: (json['client'] as Map?)?['name']?.toString(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      budget: json['budget'] != null
          ? double.tryParse(json['budget'].toString())
          : null,
      urgency: json['urgency']?.toString() ?? 'NORMAL',
      status: json['status']?.toString() ?? 'ACTIVE',
      districtId: json['districtId']?.toString(),
      districtName: (json['district'] as Map?)?['name']?.toString(),
      professionNames: professions,
      images: imagesList,
      applicationCount: (json['_count'] as Map?)?['applications'] as int? ?? 0,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
