import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/incident.dart';
import '../../../core/api/gemini_service.dart';
import '../../../core/api/sop_service.dart';
import '../../../core/firebase/firebase_service.dart';

// --- Services ---
final geminiServiceProvider = Provider<GeminiService>((ref) =>
    GeminiService('AIzaSyAACsG4EqWHHRpBccfKA7PKIo8JQI7g-Jw'));

final sopServiceProvider = Provider<SopService>((ref) =>
    SopService('AIzaSyAACsG4EqWHHRpBccfKA7PKIo8JQI7g-Jw'));

final firebaseServiceProvider = Provider<FirebaseService>((ref) => FirebaseService());

// --- UI State Providers ---

/// Dispatch result string shown in banner/card: "Amit Sharma (Floor 1) — ETA ~45s"
final dispatchResultProvider = StateProvider<String?>((ref) => null);

/// Incident ID the dispatch result refers to
final dispatchIncidentIdProvider = StateProvider<String?>((ref) => null);

/// AI-generated SOP steps for the top incident
final sopStepsProvider = StateProvider<List<String>>((ref) => []);

/// Tracks which incident card is currently expanded in the History Page to auto-collapse others
final expandedIncidentIdProvider = StateProvider<String?>((ref) => null);

/// Tracks the specific incident being viewed in full-page detail mode on the Incidents Tab
final historyFocusedIncidentIdProvider = StateProvider<String?>((ref) => null);

/// The incident currently being processed in the "Incident Control Panel"
final selectedIncidentIdProvider = StateProvider<String?>((ref) => null);

// --- Live Incident Stream ---
final activeIncidentsProvider = StreamProvider<List<Incident>>((ref) =>
    ref.watch(firebaseServiceProvider).streamLiveIncidents());

class IncidentNotifier extends StateNotifier<AsyncValue<Incident?>> {
  final GeminiService _gemini;
  final SopService _sop;
  final FirebaseService _firebase;
  final Ref _ref;

  IncidentNotifier(this._gemini, this._sop, this._firebase, this._ref)
      : super(const AsyncValue.data(null)) {
    _firebase.seedStaffIfEmpty();
  }

  Future<void> processIncidentData(String transcript, {Uint8List? imageBytes}) async {
    state = const AsyncValue.loading();
    try {
      // 1. Multi-modal Gemini analysis
      final result = await _gemini.analyzeIncident(transcript, imageBytes: imageBytes);

      final location = result['location'] ?? 'Unknown Location';
      final incidentFloor = _extractFloor(location);
      final skills = List<String>.from(result['skills_needed'] ?? []);

      // 2. Build incoming incident object
      final incoming = Incident(
        type: IncidentType.values.firstWhere(
          (e) => e.name == result['hazard'],
          orElse: () => IncidentType.other,
        ),
        severity: result['severity'] ?? 5,
        location: location,
        description: result['description'] ?? transcript,
        requiredSkills: skills,
        evidenceLogs: [transcript],
      );

      // 3. Cluster: merge into existing or create new
      final finalIncident = await _firebase.mergeOrCreateIncident(incoming);

      // 4. Save to Firestore history
      await _firebase.saveIncidentToHistory(finalIncident);

      // 5. Dispatch engine
      final dispatchStr = await _firebase.findNearestResponder(skills, incidentFloor);
      if (dispatchStr != null) {
        _ref.read(dispatchResultProvider.notifier).state = dispatchStr;
        _ref.read(dispatchIncidentIdProvider.notifier).state = finalIncident.id;
      }

      // 6. SOP RAG
      final sopSteps = await _sop.getSopSteps(finalIncident.type.name, location);
      _ref.read(sopStepsProvider.notifier).state = sopSteps;

      state = AsyncValue.data(finalIncident);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// CONFIRM DISPATCH — writes status + assignedTo to RTDB.
  /// Also creates dispatches/{staffName} node for the Responder HUD to pick up.
  Future<void> confirmDispatch() async {
    final incidentId = _ref.read(dispatchIncidentIdProvider);
    final dispatchStr = _ref.read(dispatchResultProvider);
    if (incidentId == null || dispatchStr == null) return;

    // Extract name — format is "Name (Floor N) — ETA..."
    final name = dispatchStr.split(' (').first;
    await _firebase.confirmDispatch(incidentId, name);

    // Update local state to reflect dispatched
    _ref.read(dispatchResultProvider.notifier).state = dispatchStr; // keep banner
    print('[PROVIDER] Dispatch confirmed: $name for $incidentId');
  }

  Future<void> resolveIncident(String id) async {
    await _firebase.resolveLiveIncident(id);
    _ref.read(dispatchResultProvider.notifier).state = null;
    _ref.read(dispatchIncidentIdProvider.notifier).state = null;
    _ref.read(sopStepsProvider.notifier).state = [];
  }

  /// TRIGGERS A MOCK INCIDENT FOR TESTING
  /// If called multiple times quickly, it will trigger the clustering logic
  Future<void> triggerTestIncident() async {
    state = const AsyncValue.loading();
    try {
      final mock = Incident(
        type: IncidentType.fire,
        severity: 9,
        location: 'Sarvarish 1, 4th floor',
        description: 'MOCK ALERT: Detected heavy smoke and fire in Server Room B on the 4th floor.',
        requiredSkills: ['Fire Fighting', 'Electrical Safety', 'Rescue'],
        evidenceLogs: ['Initial smoke detector alarm triggered at 00:05'],
      );

      print('[TEST] Triggering mock incident at ${mock.location}');
      final finalIncident = await _firebase.mergeOrCreateIncident(mock);
      await _firebase.saveIncidentToHistory(finalIncident);

      // Auto-dispatch simulation for the mock
      final dispatchStr = await _firebase.findNearestResponder(mock.requiredSkills, 4);
      if (dispatchStr != null) {
        _ref.read(dispatchResultProvider.notifier).state = dispatchStr;
        _ref.read(dispatchIncidentIdProvider.notifier).state = finalIncident.id;
      }

      state = AsyncValue.data(finalIncident);
    } catch (e, stack) {
      print('[TEST] Error triggering mock: $e');
      state = AsyncValue.error(e, stack);
    }
  }

  int _extractFloor(String location) {
    final lower = location.toLowerCase();
    final match = RegExp(r'floor\s*(\d+)').firstMatch(lower);
    if (match != null) return int.tryParse(match.group(1) ?? '1') ?? 1;
    if (lower.contains('4th')) return 4;
    if (lower.contains('3rd')) return 3;
    if (lower.contains('2nd')) return 2;
    if (lower.contains('1st')) return 1;
    if (lower.contains('basement') || lower.contains('b1') || lower.contains('b2')) return 0;
    if (lower.contains('lobby') || lower.contains('ground') || lower.contains('kitchen')) return 1;
    return 1;
  }
}

final incidentControllerProvider =
    StateNotifierProvider<IncidentNotifier, AsyncValue<Incident?>>((ref) {
  return IncidentNotifier(
    ref.watch(geminiServiceProvider),
    ref.watch(sopServiceProvider),
    ref.watch(firebaseServiceProvider),
    ref,
  );
});
