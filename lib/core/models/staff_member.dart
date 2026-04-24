class StaffMember {
  final String id;
  final String name;
  final String role;
  final int floor; // Current floor number (1-indexed)
  final List<String> skills; // e.g., 'CPR', 'Fire Marshal', 'Electrician'
  final bool isAvailable;

  StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.floor,
    required this.skills,
    this.isAvailable = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'floor': floor,
        'skills': skills,
        'isAvailable': isAvailable,
      };

  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
        id: json['id'],
        name: json['name'],
        role: json['role'],
        floor: json['floor'] ?? 1,
        skills: List<String>.from(json['skills'] ?? []),
        isAvailable: json['isAvailable'] ?? true,
      );

  String get etaString {
    // ETA is a rough estimation based on floor difference
    return 'ETA ~${floor * 15 + 30}s';
  }
}

/// Seeded staff roster for the hotel simulation.
final List<Map<String, dynamic>> kSeedStaff = [
  {
    'id': 'staff_01',
    'name': 'Amit Sharma',
    'role': 'Head Chef',
    'floor': 1,
    'skills': ['Fire Fighting', 'Fire Marshal', 'Kitchen Safety'],
    'isAvailable': true,
  },
  {
    'id': 'staff_02',
    'name': 'Rahul Kumar',
    'role': 'Security Officer',
    'floor': 3,
    'skills': ['Fire Marshal', 'Emergency Evacuation', 'First Aid'],
    'isAvailable': true,
  },
  {
    'id': 'staff_03',
    'name': 'Priya Singh',
    'role': 'Hotel Nurse',
    'floor': 2,
    'skills': ['CPR', 'First Aid', 'Medical Emergency', 'AED'],
    'isAvailable': true,
  },
  {
    'id': 'staff_04',
    'name': 'Deepak Verma',
    'role': 'Maintenance Engineer',
    'floor': 0,
    'skills': ['Electrician', 'Gas Safety', 'Hazmat', 'Leak Control'],
    'isAvailable': true,
  },
  {
    'id': 'staff_05',
    'name': 'Sneha Patel',
    'role': 'Front Desk Manager',
    'floor': 1,
    'skills': ['Emergency Evacuation', 'Guest Coordination', 'First Aid'],
    'isAvailable': true,
  },
  {
    'id': 'staff_06',
    'name': 'Vikram Nair',
    'role': 'Duty Manager',
    'floor': 4,
    'skills': ['Fire Marshal', 'Emergency Evacuation', 'Security'],
    'isAvailable': true,
  },
  {
    'id': 'staff_07',
    'name': 'Anjali Mehta',
    'role': 'Security Guard',
    'floor': 2,
    'skills': ['Security', 'Emergency Evacuation', 'CPR'],
    'isAvailable': true,
  },
  {
    'id': 'staff_08',
    'name': 'Rohit Joshi',
    'role': 'Electrician',
    'floor': 3,
    'skills': ['Electrician', 'Hazmat', 'Fire Fighting'],
    'isAvailable': true,
  },
  {
    'id': 'staff_09',
    'name': 'Kavya Reddy',
    'role': 'Housekeeping Supervisor',
    'floor': 4,
    'skills': ['First Aid', 'Emergency Evacuation', 'Leak Control'],
    'isAvailable': true,
  },
  {
    'id': 'staff_10',
    'name': 'Manish Gupta',
    'role': 'F&B Supervisor',
    'floor': 1,
    'skills': ['Kitchen Safety', 'Fire Fighting', 'First Aid'],
    'isAvailable': true,
  },
];
