import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/incident.dart';
import '../models/staff_member.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;

  // ── Firestore: Historical Data ────────────────────────────────────────────

  Future<void> saveIncidentToHistory(Incident incident) async {
    await _firestore.collection('incidents').doc(incident.id).set(incident.toJson());
  }

  Stream<List<Incident>> streamIncidentHistory() {
    return _firestore
        .collection('incidents')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => Incident.fromJson(d.data())).toList());
  }

  // ── Signal Clustering: Merge-or-Create ───────────────────────────────────
  //
  // Before writing a new incident, checks if there's already an active one
  // on the same floor within the last 5 minutes. If so, merges the signal.

  Future<Incident> mergeOrCreateIncident(Incident incoming) async {
    try {
      final cutoff = DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String();

      // Query RTDB live_incidents for a match on same floor location
      final snapshot = await _rtdb.ref('live_incidents').get();
      if (snapshot.exists) {
        final data = Map<dynamic, dynamic>.from(snapshot.value as Map);
        for (final entry in data.entries) {
          final existing = Incident.fromJson(Map<String, dynamic>.from(entry.value));

          // Match: same floor/location keyword + within 5 minutes + not resolved
          final sameLocation = _locationMatch(existing.location, incoming.location);
          final recent = existing.timestamp.toIso8601String().compareTo(cutoff) >= 0;
          final notResolved = existing.status == IncidentStatus.active ||
              existing.status == IncidentStatus.dispatched;

          if (sameLocation && recent && notResolved) {
            print('[CLUSTER] Merging signal into existing incident ${existing.id}');
            // Merge: escalate severity, add to evidenceLogs
            final merged = existing.copyWith(
              severity: incoming.severity > existing.severity
                  ? incoming.severity
                  : existing.severity,
              evidenceLogs: [...existing.evidenceLogs, incoming.description],
              signalCount: existing.signalCount + 1,
              description: incoming.description, // Latest description wins
            );
            await _rtdb
                .ref('live_incidents/${merged.id}')
                .set(merged.toJson());
            return merged;
          }
        }
      }
    } catch (e) {
      print('[CLUSTER] Error during merge check: $e');
    }

    // No existing match → create new incident
    print('[CLUSTER] No match found. Creating new incident ${incoming.id}');
    await _rtdb.ref('live_incidents/${incoming.id}').set(incoming.toJson());
    return incoming;
  }

  /// Fuzzy location match: two locations are considered the "same zone" if
  /// they share a significant keyword (floor number, room name, etc.)
  bool _locationMatch(String a, String b) {
    final la = a.toLowerCase();
    final lb = b.toLowerCase();
    if (la == lb) return true;
    // Extract keywords longer than 3 chars and check overlap
    final wordsA = la.split(RegExp(r'\W+')).where((w) => w.length > 3).toSet();
    final wordsB = lb.split(RegExp(r'\W+')).where((w) => w.length > 3).toSet();
    return wordsA.intersection(wordsB).isNotEmpty;
  }

  // ── Active Dispatch: Confirm and Notify ──────────────────────────────────

  /// Marks an incident as dispatched and writes the assigned staff name.
  /// The Responder HUD watches 'dispatches/{staffName}' for push alerts.
  Future<void> confirmDispatch(String incidentId, String staffName) async {
    try {
      final now = DateTime.now().toIso8601String();
      // Update in RTDB (live)
      await _rtdb.ref('live_incidents/$incidentId').update({
        'status': IncidentStatus.dispatched.name,
        'assignedTo': staffName,
        'dispatchedAt': now,
      });
      // Write a dispatch record that the Responder HUD can listen to
      await _rtdb.ref('dispatches/$staffName').set({
        'incidentId': incidentId,
        'dispatchedAt': now,
        'staffName': staffName,
      });
      print('[DISPATCH] Confirmed: $staffName assigned to $incidentId');
    } catch (e) {
      print('[DISPATCH] Confirm error: $e');
    }
  }

  // ── Staff: Seeding & Skill Match ─────────────────────────────────────────

  Future<void> seedStaffIfEmpty() async {
    try {
      final snapshot = await _firestore.collection('staff').limit(1).get();
      if (snapshot.docs.isEmpty) {
        print('[FIREBASE] Seeding staff roster...');
        final batch = _firestore.batch();
        for (final s in kSeedStaff) {
          batch.set(_firestore.collection('staff').doc(s['id'] as String), s);
        }
        await batch.commit();
        print('[FIREBASE] Staff seeded: ${kSeedStaff.length} members.');
      }
    } catch (e) {
      print('[FIREBASE] Seed error (non-critical): $e');
    }
  }

  Future<String?> findNearestResponder(
      List<String> requiredSkills, int incidentFloor) async {
    if (requiredSkills.isEmpty) return null;
    try {
      print('[DISPATCH] Finding responder for $requiredSkills near floor $incidentFloor');
      final snapshot = await _firestore
          .collection('staff')
          .where('isAvailable', isEqualTo: true)
          .get();
      if (snapshot.docs.isEmpty) return null;

      final all = snapshot.docs.map((d) => StaffMember.fromJson(d.data())).toList();
      final normalised = requiredSkills.map((s) => s.toLowerCase()).toList();

      var matched = all.where((staff) {
        final staffSkills = staff.skills.map((s) => s.toLowerCase()).toList();
        return normalised.any((needed) =>
            staffSkills.any((have) => have.contains(needed) || needed.contains(have)));
      }).toList();

      if (matched.isEmpty) {
        final fallback = all.first;
        return '${fallback.name} (${fallback.role}, Floor ${fallback.floor}) — ${fallback.etaString}';
      }

      matched.sort((a, b) =>
          (a.floor - incidentFloor).abs().compareTo((b.floor - incidentFloor).abs()));

      final best = matched.first;
      print('[DISPATCH] Best match: ${best.name} on Floor ${best.floor}');
      return '${best.name} (Floor ${best.floor}) — ${best.etaString}';
    } catch (e) {
      print('[DISPATCH] Error: $e');
      return null;
    }
  }

  // ── RTDB Live Sync ────────────────────────────────────────────────────────

  Future<void> updateLiveIncident(Incident incident) async {
    try {
      print('[FIREBASE] Updating live_incidents/${incident.id}...');
      await _rtdb.ref('live_incidents/${incident.id}').set(incident.toJson());
      print('[FIREBASE] Success.');
    } catch (e) {
      print('[FIREBASE] ERROR: $e');
      rethrow;
    }
  }

  Future<void> resolveLiveIncident(String incidentId) async {
    await _rtdb.ref('live_incidents/$incidentId').remove();
  }

  Stream<List<Incident>> streamLiveIncidents() {
    return _rtdb.ref('live_incidents').onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return [];
      return data.entries
          .map((e) => Incident.fromJson(Map<String, dynamic>.from(e.value)))
          .toList()
        ..sort((a, b) => b.severity.compareTo(a.severity));
    });
  }

  // ── Dispatch Notification Stream (for Responder HUD) ─────────────────────

  /// Responder listens to this for their name and shows a HUD alert.
  Stream<Map<String, dynamic>?> streamDispatchForStaff(String staffName) {
    return _rtdb.ref('dispatches/$staffName').onValue.map((event) {
      if (!event.snapshot.exists) return null;
      return Map<String, dynamic>.from(event.snapshot.value as Map);
    });
  }
}
