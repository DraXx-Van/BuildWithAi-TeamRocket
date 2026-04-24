import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';

/// SopService uses Gemini to generate a concrete 3-step action plan
/// based on the hazard type and location string.
/// This is the "RAG" layer — Gemini acts as the safety manual.
class SopService {
  final GenerativeModel _model;

  SopService(String apiKey)
      : _model = GenerativeModel(
          model: 'gemini-flash-latest',
          apiKey: apiKey,
        );

  /// Returns a list of 3–5 actionable SOP steps for the given hazard and location.
  Future<List<String>> getSopSteps(String hazardType, String location) async {
    final prompt = '''
You are the Safety Officer for a 5-star luxury hotel. A crisis has just been reported.
Hazard Type: $hazardType
Location: $location

Generate EXACTLY 3 to 5 concise, actionable Standard Operating Procedure (SOP) steps that 
hotel staff must execute RIGHT NOW. Each step must be specific, directive, and use imperative language.
Examples of good steps:
- "Activate the manual fire alarm pull station on Floor 3 North."
- "Cut the main gas line via the red emergency valve in Basement Utility Room B2."
- "Direct all guests to the North Parking evacuation point via Stairwell C."

Return ONLY a valid JSON array of strings. No markdown, no extra text.
Example: ["Step 1.", "Step 2.", "Step 3."]
''';

    try {
      print('[SOP] Fetching protocol for $hazardType at $location...');
      final response = await _model.generateContent([Content.text(prompt)]);
      final raw = response.text ?? '[]';
      final cleaned = raw
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final steps = List<String>.from(jsonDecode(cleaned));
      print('[SOP] Protocol received: ${steps.length} steps.');
      return steps;
    } catch (e) {
      print('[SOP] Error fetching SOP: $e');
      // Graceful fallback
      return [
        'Immediately notify the Duty Manager and all floor supervisors.',
        'Initiate evacuation of the affected area using nearest stairwells.',
        'Call emergency services (Fire/Medical/Police as appropriate).',
      ];
    }
  }
}
