enum ResponderStatus {
  onShift,
  onBreak,
  offShift,
  responding
}

class Responder {
  final String id;
  final String name;
  final String role; // e.g., 'Security', 'Medical', 'Housekeeping'
  final List<String> skills; // e.g., 'CPR', 'Fire Fighting', 'Locksmith'
  final ResponderStatus status;
  final String? currentIncidentId;
  final Map<String, double>? lastLocation; // {'lat': 0.0, 'lng': 0.0}

  Responder({
    required this.id,
    required this.name,
    required this.role,
    required this.skills,
    this.status = ResponderStatus.offShift,
    this.currentIncidentId,
    this.lastLocation,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'skills': skills,
      'status': status.name,
      'currentIncidentId': currentIncidentId,
      'lastLocation': lastLocation,
    };
  }

  factory Responder.fromJson(Map<String, dynamic> json) {
    return Responder(
      id: json['id'],
      name: json['name'],
      role: json['role'],
      skills: List<String>.from(json['skills'] ?? []),
      status: ResponderStatus.values.firstWhere((e) => e.name == json['status']),
      currentIncidentId: json['currentIncidentId'],
      lastLocation: json['lastLocation'] != null 
          ? Map<String, double>.from(json['lastLocation']) 
          : null,
    );
  }
}
