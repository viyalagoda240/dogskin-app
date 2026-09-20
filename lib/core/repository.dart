import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../models/dog.dart';
import '../models/misc.dart';
import '../models/scan.dart';
import 'api_client.dart';

/// Every API call the app makes (except login/register, see AuthProvider).
class Repository {
  final ApiClient api;
  Repository(this.api);

  static Future<MultipartFile> _file(File f) async =>
      MultipartFile.fromFile(f.path, filename: f.path.split(Platform.pathSeparator).last);

  // ---------------- dogs ----------------
  Future<List<Dog>> dogs() async {
    final r = await api.get('/dogs');
    return (r['dogs'] as List).map((j) => Dog.fromJson(j)).toList();
  }

  Future<Dog> saveDog({int? id, required Map<String, dynamic> fields, File? photo, bool removePhoto = false}) async {
    final map = <String, dynamic>{
      for (final e in fields.entries) e.key: e.value ?? '',
      if (removePhoto) 'remove_photo': 'true',
      if (photo != null) 'photo': await _file(photo),
    };
    final form = FormData.fromMap(map);
    final r = id == null ? await api.post('/dogs', data: form) : await api.patch('/dogs/$id', data: form);
    return Dog.fromJson(r['dog']);
  }

  Future<void> deleteDog(int id, {bool deleteHistory = false}) =>
      api.delete('/dogs/$id', query: {'delete_history': deleteHistory ? 'true' : null});

  Future<(Dog, List<TimelineRecord>)> timeline(int dogId) async {
    final r = await api.get('/dogs/$dogId/timeline');
    return (
      Dog.fromJson(r['dog']),
      (r['records'] as List).map((j) => TimelineRecord.fromJson(j)).toList(),
    );
  }

  // ---------------- scans ----------------
  Future<ScanDetail> createScan({
    required List<File> images,
    required String predictedCode,
    required double confidence,
    required List<Prediction> topPredictions,
    int? dogId,
    String? modelVersion,
    String? bodyArea,
    String? ownerNotes,
    String? severityLevel,
    bool vetReview = true,
  }) async {
    final form = FormData.fromMap({
      'predicted_code': predictedCode,
      'confidence': confidence.toStringAsFixed(4),
      'top_predictions': jsonEncode(topPredictions.map((p) => p.toJson()).toList()),
      'vet_review_requested': vetReview.toString(),
      if (dogId != null) 'dog_id': dogId.toString(),
      if (modelVersion != null) 'model_version': modelVersion,
      if (bodyArea != null && bodyArea.isNotEmpty) 'body_area': bodyArea,
      if (ownerNotes != null && ownerNotes.isNotEmpty) 'owner_notes': ownerNotes,
      if (severityLevel != null) 'severity_level': severityLevel,
      'images': [for (final f in images) await _file(f)],
    });
    return ScanDetail.fromJson(await api.post('/scans', data: form));
  }

  Future<List<ScanSummary>> scans({int? dogId, String? status, bool quick = false, int page = 1, int limit = 20}) async {
    final r = await api.get('/scans', query: {
      'dog_id': dogId,
      'status': status,
      'quick': quick ? 'true' : null,
      'page': page,
      'limit': limit,
    });
    return (r['scans'] as List).map((j) => ScanSummary.fromJson(j)).toList();
  }

  Future<ScanDetail> scan(int id) async => ScanDetail.fromJson(await api.get('/scans/$id'));

  Future<ScanDetail> assignScanToDog(int scanId, int dogId) async =>
      ScanDetail.fromJson(await api.patch('/scans/$scanId', data: {'dog_id': dogId}));

  Future<void> deleteScan(int id) => api.delete('/scans/$id');

  Future<ScanDetail> requestReview(int id) async => ScanDetail.fromJson(await api.post('/scans/$id/request-review'));

  Future<ScanDetail> uploadMoreImages(int scanId, List<File> images, {int? imageRequestId}) async {
    final form = FormData.fromMap({
      if (imageRequestId != null) 'image_request_id': imageRequestId.toString(),
      'images': [for (final f in images) await _file(f)],
    });
    return ScanDetail.fromJson(await api.post('/scans/$scanId/images', data: form));
  }

  Future<List<ChatMessage>> messages(int scanId) async {
    final r = await api.get('/scans/$scanId/messages');
    return (r['messages'] as List).map((j) => ChatMessage.fromJson(j)).toList();
  }

  Future<void> sendMessage(int scanId, String body) => api.post('/scans/$scanId/messages', data: {'body': body});

  // ---------------- notifications ----------------
  Future<(int, List<AppNotification>)> notifications({bool unreadOnly = false}) async {
    final r = await api.get('/notifications', query: {'unread': unreadOnly ? 'true' : null, 'limit': 50});
    return (
      (r['unread'] as num?)?.toInt() ?? 0,
      (r['notifications'] as List).map((j) => AppNotification.fromJson(j)).toList(),
    );
  }

  Future<void> markRead(int id) => api.post('/notifications/$id/read');
  Future<void> markAllRead() => api.post('/notifications/read-all');

  // ---------------- public ----------------
  Future<Map<String, dynamic>?> page(String slug) async => (await api.get('/public/pages/$slug'))['page'];

  Future<List<VetContact>> vets() async {
    final r = await api.get('/public/vets');
    return (r['vets'] as List).map((j) => VetContact.fromJson(j)).toList();
  }

  /// Active model on the server: {version, classes, confidence_threshold}
  Future<Map<String, dynamic>?> activeModel() async => (await api.get('/public/model'))['model'];
}
