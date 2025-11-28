// lib/services/api_service.dart
//
// Central place for all HTTP calls to your Node.js + MongoDB backend.
//
// Backend base URL:
//   - For Web / Windows / macOS:  http://localhost:4000
//   - For Android emulator:       http://10.0.2.2:4000  (change _host below)

import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

import '../models/grievance_model.dart';

class ApiService {
  /// CHANGE THIS if you run on Android emulator:
  ///   Windows/Web -> 'http://localhost:4000'
  ///   Android     -> 'http://10.0.2.2:4000'
  static const String _host = 'http://localhost:4000';

  /// Base path for grievance APIs
  static String get _grievancesBase => '$_host/api/grievances';

  /// Helper to build full image URL from backend relative path
  /// Example from DB: "/uploads/1764235616012-716784291.jpg"
  static String buildImageUrl(String relativePath) {
    if (relativePath.startsWith('http')) return relativePath;
    return '$_host$relativePath';
  }

  // -------------------------------------------------------------
  // 1️⃣ CREATE grievance (citizen) with optional images
  //    Uses multipart/form-data to match multer config in Node:
  //    router.post('/', upload.array('images', 3), async (req, res) => ...)
  //
  // Call from GrievanceForm:
  //   final grievance = GrievanceModel(...);
  //   final imgs = images.whereType<Uint8List>().toList();
  //   await ApiService.createGrievance(grievance, imgs);
  // -------------------------------------------------------------
  static Future<GrievanceModel> createGrievance(
      GrievanceModel grievance,
      List<Uint8List> imageBytes,
      ) async {
    final uri = Uri.parse(_grievancesBase);
    final request = http.MultipartRequest('POST', uri);

    // ✅ Required text fields (must match what Node expects)
    request.fields['userName'] = grievance.userName;
    request.fields['title'] = grievance.title;
    request.fields['description'] = grievance.description;

    // ✅ Optional location fields
    request.fields['address'] = grievance.address ?? '';

    if (grievance.latitude != null) {
      request.fields['latitude'] = grievance.latitude!.toString();
    }
    if (grievance.longitude != null) {
      request.fields['longitude'] = grievance.longitude!.toString();
    }

    // ✅ Attach images if present
    for (int i = 0; i < imageBytes.length; i++) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'images', // MUST match multer field name in Node
          imageBytes[i],
          filename: 'img_$i.jpg',
        ),
      );
    }

    // Send request
    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();

    if (streamedResponse.statusCode != 200 &&
        streamedResponse.statusCode != 201) {
      throw Exception(
        'Error creating grievance '
            '[${streamedResponse.statusCode}]: $responseBody',
      );
    }

    final Map<String, dynamic> jsonMap =
    json.decode(responseBody) as Map<String, dynamic>;
    return GrievanceModel.fromJson(jsonMap);
  }

  // -------------------------------------------------------------
  // 2️⃣ GET all grievances (for admin dashboard)
  //    GET /api/grievances
  // -------------------------------------------------------------
  static Future<List<GrievanceModel>> fetchAllGrievances() async {
    final uri = Uri.parse(_grievancesBase);
    final res = await http.get(uri);

    if (res.statusCode != 200) {
      throw Exception(
        'Failed to load grievances: ${res.statusCode} ${res.body}',
      );
    }

    final List<dynamic> jsonList = json.decode(res.body) as List<dynamic>;
    return jsonList
        .map(
          (e) => GrievanceModel.fromJson(e as Map<String, dynamic>),
    )
        .toList();
  }

  // -------------------------------------------------------------
  // 3️⃣ (Optional) GET grievances for a specific user (client-side filter)
  // -------------------------------------------------------------
  static Future<List<GrievanceModel>> fetchGrievancesForUser(
      String userName,
      ) async {
    final all = await fetchAllGrievances();
    return all.where((g) => g.userName == userName).toList();
  }

  // -------------------------------------------------------------
  // 4️⃣ ADMIN – UPDATE grievance (status / department / remark)
  //    PUT /api/grievances/:id        (id = GRV-xxxx business id)
  // -------------------------------------------------------------
  static Future<GrievanceModel> updateGrievance({
    required String businessId, // "GRV-1764235616047"
    required String status,
    required String assignedDepartment,
    required String adminResolutionRemark,
  }) async {
    final uri = Uri.parse('$_grievancesBase/$businessId');

    final body = json.encode({
      'status': status,
      'assignedDepartment': assignedDepartment,
      'adminResolutionRemark': adminResolutionRemark,
    });

    final res = await http.put(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    if (res.statusCode != 200) {
      throw Exception(
        'Failed to update grievance: ${res.statusCode} ${res.body}',
      );
    }

    final Map<String, dynamic> jsonMap =
    json.decode(res.body) as Map<String, dynamic>;
    return GrievanceModel.fromJson(jsonMap);
  }

  // -------------------------------------------------------------
  // 5️⃣ DELETE grievance (if you add delete route in Node)
  // -------------------------------------------------------------
  static Future<bool> deleteGrievance(String businessId) async {
    final uri = Uri.parse('$_grievancesBase/$businessId');
    final res = await http.delete(uri);
    return res.statusCode == 200 || res.statusCode == 204;
  }
}
