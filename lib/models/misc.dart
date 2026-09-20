import '../core/formatters.dart';

class ChatMessage {
  final int id;
  final String body;
  final DateTime? createdAt;
  final int senderId;
  final String senderName;
  final String senderRole;
  ChatMessage({required this.id, required this.body, this.createdAt, required this.senderId, required this.senderName, required this.senderRole});
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: asInt(j['id'])!,
        body: j['body'] ?? '',
        createdAt: asDate(j['created_at']),
        senderId: asInt(j['sender_id']) ?? 0,
        senderName: j['sender_name'] ?? '',
        senderRole: j['sender_role'] ?? '',
      );
}

class AppNotification {
  final int id;
  final String type;
  final String title;
  final String? body;
  final Map<String, dynamic>? data;
  final bool isRead;
  final DateTime? createdAt;
  AppNotification({required this.id, required this.type, required this.title, this.body, this.data, this.isRead = false, this.createdAt});
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: asInt(j['id'])!,
        type: j['type'] ?? '',
        title: j['title'] ?? '',
        body: j['body'],
        data: j['data'] is Map ? Map<String, dynamic>.from(j['data']) : null,
        isRead: j['read_at'] != null,
        createdAt: asDate(j['created_at']),
      );
  int? get scanId => asInt(data?['scan_id']);
}

class VetContact {
  final int id;
  final String name;
  final String? clinicName;
  final String? clinicAddress;
  final String? clinicPhone;
  final String? specialization;
  final String? bio;
  VetContact({required this.id, required this.name, this.clinicName, this.clinicAddress, this.clinicPhone, this.specialization, this.bio});
  factory VetContact.fromJson(Map<String, dynamic> j) => VetContact(
        id: asInt(j['id'])!,
        name: j['full_name'] ?? '',
        clinicName: j['clinic_name'],
        clinicAddress: j['clinic_address'],
        clinicPhone: j['clinic_phone'],
        specialization: j['specialization'],
        bio: j['bio'],
      );
}

class TimelineRecord {
  final int scanId;
  final DateTime? createdAt;
  final String status;
  final double? confidence;
  final double? affectedAreaPercent;
  final String? severityLevel;
  final String? disease;
  final String? thumbnailUrl;
  TimelineRecord({required this.scanId, this.createdAt, required this.status, this.confidence, this.affectedAreaPercent, this.severityLevel, this.disease, this.thumbnailUrl});
  factory TimelineRecord.fromJson(Map<String, dynamic> j) => TimelineRecord(
        scanId: asInt(j['scan_id'])!,
        createdAt: asDate(j['created_at']),
        status: j['status'] ?? '',
        confidence: asDouble(j['confidence']),
        affectedAreaPercent: asDouble(j['affected_area_percent']),
        severityLevel: j['severity_level'],
        disease: j['final_disease'] ?? j['predicted_disease'],
        thumbnailUrl: j['thumbnail_url'],
      );
}
