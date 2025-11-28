// lib/models/grievance_model.dart

/// Dart model representing a Grievance document from MongoDB.
/// This maps directly to your Node.js Mongoose schema in models/Grievance.js.
///
/// Backend fields:
///  _id                  -> mongoId
///  id                   -> id (public GRV-xxxxx)
///  userName             -> userName
///  title                -> title
///  description          -> description
///  address              -> address
///  latitude             -> latitude (optional)
///  longitude            -> longitude (optional)
///  status               -> status (New / In Progress / Resolved / etc.)
///  assignedDepartment   -> assignedDepartment
///  adminResolutionRemark-> adminResolutionRemark
///  imageUrls            -> imageUrls (array of strings like "/uploads/....jpg")
///  dateSubmitted        -> dateSubmitted
///
/// We ALSO keep an optional userId in case you add auth later.
class GrievanceModel {
  /// MongoDB internal _id (ObjectId as string)
  final String? mongoId;

  /// Public grievance ID like "GRV-1764235616047"
  final String? id;

  /// Optional future use (Firebase auth / custom user collection, etc.)
  final String? userId;

  /// Citizen's name (from your login / registration)
  final String userName;

  /// Short title (we take first line of description or 80 chars)
  final String title;

  /// Full description of the grievance
  final String description;

  /// Geo location (optional)
  final double? latitude;
  final double? longitude;

  /// Human-readable address (optional)
  final String? address;

  /// Status: New / In Progress / Resolved / Closed (No Action) / etc.
  final String? status;

  /// Which department this grievance is assigned to
  final String? assignedDepartment;

  /// Remark visible to citizen from admin side
  final String? adminResolutionRemark;

  /// List of image URLs returned by backend. Example: ["/uploads/12345.jpg"]
  final List<String> imageUrls;

  /// Date when grievance was submitted
  final DateTime? dateSubmitted;

  GrievanceModel({
    this.mongoId,
    this.id,
    this.userId,
    required this.userName,
    required this.title,
    required this.description,
    this.latitude,
    this.longitude,
    this.address,
    this.status,
    this.assignedDepartment,
    this.adminResolutionRemark,
    List<String>? imageUrls,
    this.dateSubmitted,
  }) : imageUrls = imageUrls ?? [];

  /// Factory to parse JSON from your Node.js backend
  factory GrievanceModel.fromJson(Map<String, dynamic> json) {
    return GrievanceModel(
      mongoId: json['_id']?.toString(),
      id: json['id']?.toString(),
      userId: json['userId']?.toString(),
      userName: (json['userName'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      address: json['address']?.toString(),
      status: json['status']?.toString(),
      assignedDepartment: json['assignedDepartment']?.toString(),
      adminResolutionRemark: json['adminResolutionRemark']?.toString(),
      imageUrls: (json['imageUrls'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList() ??
          [],
      dateSubmitted: json['dateSubmitted'] != null
          ? DateTime.tryParse(json['dateSubmitted'].toString())
          : null,
    );
  }

  /// Optional: convert this model into JSON (useful if you ever send JSON body
  /// instead of multipart form-data)
  Map<String, dynamic> toJson() {
    return {
      '_id': mongoId,
      'id': id,
      'userId': userId,
      'userName': userName,
      'title': title,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'status': status,
      'assignedDepartment': assignedDepartment,
      'adminResolutionRemark': adminResolutionRemark,
      'imageUrls': imageUrls,
      'dateSubmitted': dateSubmitted?.toIso8601String(),
    };
  }

  /// Helper to create a modified copy (useful later if you want immutability)
  GrievanceModel copyWith({
    String? mongoId,
    String? id,
    String? userId,
    String? userName,
    String? title,
    String? description,
    double? latitude,
    double? longitude,
    String? address,
    String? status,
    String? assignedDepartment,
    String? adminResolutionRemark,
    List<String>? imageUrls,
    DateTime? dateSubmitted,
  }) {
    return GrievanceModel(
      mongoId: mongoId ?? this.mongoId,
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      title: title ?? this.title,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      status: status ?? this.status,
      assignedDepartment: assignedDepartment ?? this.assignedDepartment,
      adminResolutionRemark:
      adminResolutionRemark ?? this.adminResolutionRemark,
      imageUrls: imageUrls ?? this.imageUrls,
      dateSubmitted: dateSubmitted ?? this.dateSubmitted,
    );
  }
}
