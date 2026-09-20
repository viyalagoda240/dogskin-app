import '../core/formatters.dart';

/// Row in scan lists / dog timeline
class ScanSummary {
  final int id;
  final int? dogId;
  final String? dogName;
  final DateTime? createdAt;
  final String status;
  final double? confidence;
  final bool isUncertain;
  final double? affectedAreaPercent;
  final String? severityLevel;
  final String? disease;
  final String? thumbnailUrl;
  final int openImageRequests;

  ScanSummary({
    required this.id,
    this.dogId,
    this.dogName,
    this.createdAt,
    required this.status,
    this.confidence,
    this.isUncertain = false,
    this.affectedAreaPercent,
    this.severityLevel,
    this.disease,
    this.thumbnailUrl,
    this.openImageRequests = 0,
  });

  factory ScanSummary.fromJson(Map<String, dynamic> j) => ScanSummary(
        id: asInt(j['id'] ?? j['scan_id'])!,
        dogId: asInt(j['dog_id']),
        dogName: j['dog_name'],
        createdAt: asDate(j['created_at']),
        status: j['status'] ?? 'closed',
        confidence: asDouble(j['confidence']),
        isUncertain: asBool(j['is_uncertain']),
        affectedAreaPercent: asDouble(j['affected_area_percent']),
        severityLevel: j['severity_level'],
        disease: j['disease'] ?? j['final_disease'] ?? j['predicted_disease'],
        thumbnailUrl: j['thumbnail_url'],
        openImageRequests: asInt(j['open_image_requests']) ?? 0,
      );
}

class ScanImage {
  final int id;
  final String url;
  final bool isPrimary;
  final int? imageRequestId;
  ScanImage({required this.id, required this.url, this.isPrimary = false, this.imageRequestId});
  factory ScanImage.fromJson(Map<String, dynamic> j) => ScanImage(
        id: asInt(j['id'])!,
        url: j['image_url'],
        isPrimary: asBool(j['is_primary']),
        imageRequestId: asInt(j['image_request_id']),
      );
}

class ScanInstruction {
  final int id;
  final String source; // 'app' | 'vet'
  final String title;
  final String content;
  final bool isWithdrawn;
  ScanInstruction({required this.id, required this.source, required this.title, required this.content, this.isWithdrawn = false});
  factory ScanInstruction.fromJson(Map<String, dynamic> j) => ScanInstruction(
        id: asInt(j['id'])!,
        source: j['source'] ?? 'app',
        title: j['title'] ?? '',
        content: j['content'] ?? '',
        isWithdrawn: asBool(j['is_withdrawn']),
      );
}

class VetReview {
  final int id;
  final String decision;
  final String? correctedDisease;
  final double? affectedAreaPercent;
  final String? severityLevel;
  final String urgency;
  final String opinion;
  final String? customInstructions;
  final DateTime? createdAt;
  final String vetName;
  final String? clinicName;
  final String? clinicPhone;
  final String? clinicAddress;

  VetReview({
    required this.id,
    required this.decision,
    this.correctedDisease,
    this.affectedAreaPercent,
    this.severityLevel,
    this.urgency = 'routine',
    required this.opinion,
    this.customInstructions,
    this.createdAt,
    required this.vetName,
    this.clinicName,
    this.clinicPhone,
    this.clinicAddress,
  });

  factory VetReview.fromJson(Map<String, dynamic> j) => VetReview(
        id: asInt(j['id'])!,
        decision: j['decision'],
        correctedDisease: j['corrected_disease'],
        affectedAreaPercent: asDouble(j['affected_area_percent']),
        severityLevel: j['severity_level'],
        urgency: j['urgency'] ?? 'routine',
        opinion: j['opinion'] ?? '',
        customInstructions: j['custom_instructions'],
        createdAt: asDate(j['created_at']),
        vetName: j['vet_name'] ?? 'Vet',
        clinicName: j['clinic_name'],
        clinicPhone: j['clinic_phone'],
        clinicAddress: j['clinic_address'],
      );
}

class ImageRequest {
  final int id;
  final String message;
  final String status; // open | fulfilled | cancelled
  final DateTime? createdAt;
  ImageRequest({required this.id, required this.message, required this.status, this.createdAt});
  factory ImageRequest.fromJson(Map<String, dynamic> j) => ImageRequest(
        id: asInt(j['id'])!,
        message: j['message'] ?? '',
        status: j['status'] ?? 'open',
        createdAt: asDate(j['created_at']),
      );
  bool get isOpen => status == 'open';
}

class Prediction {
  final String code;
  final double p;
  Prediction(this.code, this.p);
  factory Prediction.fromJson(Map<String, dynamic> j) => Prediction(j['code'].toString(), asDouble(j['p']) ?? 0);
  Map<String, dynamic> toJson() => {'code': code, 'p': double.parse(p.toStringAsFixed(4))};
}

/// Full report from GET /scans/:id
class ScanDetail {
  final int id;
  final int? dogId;
  final String? dogName;
  final String status;
  final DateTime? createdAt;
  final String? predictedCode;
  final String? predictedDisease;
  final String? finalCode;
  final String? finalDisease;
  final double? confidence;
  final bool isUncertain;
  final bool isContagious;
  final bool isZoonotic;
  final double? affectedAreaPercent;
  final String? severityLevel;
  final String? severitySource;
  final String? bodyArea;
  final String? ownerNotes;
  final bool vetReviewRequested;
  final List<Prediction> topPredictions;
  final List<ScanImage> images;
  final List<ScanInstruction> instructions;
  final List<VetReview> reviews;
  final List<ImageRequest> imageRequests;

  ScanDetail({
    required this.id,
    this.dogId,
    this.dogName,
    required this.status,
    this.createdAt,
    this.predictedCode,
    this.predictedDisease,
    this.finalCode,
    this.finalDisease,
    this.confidence,
    this.isUncertain = false,
    this.isContagious = false,
    this.isZoonotic = false,
    this.affectedAreaPercent,
    this.severityLevel,
    this.severitySource,
    this.bodyArea,
    this.ownerNotes,
    this.vetReviewRequested = true,
    this.topPredictions = const [],
    this.images = const [],
    this.instructions = const [],
    this.reviews = const [],
    this.imageRequests = const [],
  });

  factory ScanDetail.fromJson(Map<String, dynamic> j) {
    final s = Map<String, dynamic>.from(j['scan'] as Map);
    final dog = j['dog'] as Map?;
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
        ((j[key] as List?) ?? []).whereType<Map>().map((m) => f(Map<String, dynamic>.from(m))).toList();
    return ScanDetail(
      id: asInt(s['id'])!,
      dogId: asInt(s['dog_id']),
      dogName: dog?['name'],
      status: s['status'] ?? 'closed',
      createdAt: asDate(s['created_at']),
      predictedCode: s['predicted_code'],
      predictedDisease: s['predicted_disease'],
      finalCode: s['final_code'],
      finalDisease: s['final_disease'],
      confidence: asDouble(s['confidence']),
      isUncertain: asBool(s['is_uncertain']),
      isContagious: asBool(s['is_contagious']),
      isZoonotic: asBool(s['is_zoonotic']),
      affectedAreaPercent: asDouble(s['affected_area_percent']),
      severityLevel: s['severity_level'],
      severitySource: s['severity_source'],
      bodyArea: s['body_area'],
      ownerNotes: s['owner_notes'],
      vetReviewRequested: asBool(s['vet_review_requested']),
      topPredictions: ((s['top_predictions'] as List?) ?? [])
          .whereType<Map>()
          .map((m) => Prediction.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      images: list('images', ScanImage.fromJson),
      instructions: list('instructions', ScanInstruction.fromJson),
      reviews: list('reviews', VetReview.fromJson),
      imageRequests: list('image_requests', ImageRequest.fromJson),
    );
  }

  /// What to show as "the" result: vet's answer if there is one
  String get displayDisease => finalDisease ?? predictedDisease ?? prettyCode(predictedCode ?? 'unknown');
  bool get isHealthy => (finalCode ?? predictedCode) == 'healthy';
  bool get isVetChecked => status == 'confirmed' || status == 'corrected' || reviews.isNotEmpty;
  List<ImageRequest> get openImageRequests => imageRequests.where((r) => r.isOpen).toList();
}
