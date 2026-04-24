import 'package:uuid/uuid.dart';

enum IncidentStatus { active, dispatched, resolved, cancelled }

enum IncidentType { fire, medical, security, leak, other }

class Incident {
  final String id;
  final IncidentType type;
  final int severity; // 1-10
  final String location;
  final String description;
  final IncidentStatus status;
  final DateTime timestamp;
  final List<String> requiredSkills;
  final String? sopUrl;
  final String? imageUrl;
  final Map<String, dynamic>? metaData;

  // Action Engine fields
  final String? assignedTo;        // Name of dispatched staff member
  final DateTime? dispatchedAt;    // When dispatch was confirmed
  final List<String> evidenceLogs; // Clustered signals from multiple reporters
  final int signalCount;           // How many signals merged into this incident

  Incident({
    String? id,
    required this.type,
    required this.severity,
    required this.location,
    required this.description,
    this.status = IncidentStatus.active,
    DateTime? timestamp,
    this.requiredSkills = const [],
    this.sopUrl,
    this.imageUrl,
    this.metaData,
    this.assignedTo,
    this.dispatchedAt,
    this.evidenceLogs = const [],
    this.signalCount = 1,
  })  : id = id ?? const Uuid().v4(),
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'severity': severity,
        'location': location,
        'description': description,
        'status': status.name,
        'timestamp': timestamp.toIso8601String(),
        'requiredSkills': requiredSkills,
        'sopUrl': sopUrl,
        'imageUrl': imageUrl,
        'metaData': metaData,
        'assignedTo': assignedTo,
        'dispatchedAt': dispatchedAt?.toIso8601String(),
        'evidenceLogs': evidenceLogs,
        'signalCount': signalCount,
      };

  factory Incident.fromJson(Map<String, dynamic> json) => Incident(
        id: json['id'],
        type: IncidentType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => IncidentType.other,
        ),
        severity: json['severity'] ?? 5,
        location: json['location'] ?? 'Unknown',
        description: json['description'] ?? '',
        status: IncidentStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => IncidentStatus.active,
        ),
        timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
        requiredSkills: List<String>.from(json['requiredSkills'] ?? []),
        sopUrl: json['sopUrl'],
        imageUrl: json['imageUrl'],
        metaData: json['metaData'] != null ? Map<String, dynamic>.from(json['metaData']) : null,
        assignedTo: json['assignedTo'],
        dispatchedAt: json['dispatchedAt'] != null ? DateTime.tryParse(json['dispatchedAt']) : null,
        evidenceLogs: List<String>.from(json['evidenceLogs'] ?? []),
        signalCount: json['signalCount'] ?? 1,
      );

  Incident copyWith({
    IncidentStatus? status,
    String? sopUrl,
    String? imageUrl,
    List<String>? requiredSkills,
    int? severity,
    String? assignedTo,
    DateTime? dispatchedAt,
    List<String>? evidenceLogs,
    int? signalCount,
    String? description,
  }) =>
      Incident(
        id: id,
        type: type,
        severity: severity ?? this.severity,
        location: location,
        description: description ?? this.description,
        status: status ?? this.status,
        timestamp: timestamp,
        requiredSkills: requiredSkills ?? this.requiredSkills,
        sopUrl: sopUrl ?? this.sopUrl,
        imageUrl: imageUrl ?? this.imageUrl,
        metaData: metaData,
        assignedTo: assignedTo ?? this.assignedTo,
        dispatchedAt: dispatchedAt ?? this.dispatchedAt,
        evidenceLogs: evidenceLogs ?? this.evidenceLogs,
        signalCount: signalCount ?? this.signalCount,
      );

  // ── Time helpers ──────────────────────────────────────────────────────────
  String get formattedTime {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    final s = timestamp.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String get elapsedLabel {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  String get fullTimestamp => '$formattedTime  ($elapsedLabel)';
}
