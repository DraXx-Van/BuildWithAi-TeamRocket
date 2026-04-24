import 'dart:convert';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/incident.dart';

class GeminiService {
  final GenerativeModel _model;
  
  GeminiService(String apiKey) : _model = GenerativeModel(
    model: 'gemini-flash-latest',
    apiKey: apiKey,
  );

  /// Analyzes a crisis transcript and optional image to return structured Incident data.
  Future<Map<String, dynamic>> analyzeIncident(String transcript, {Uint8List? imageBytes}) async {
    final prompt = '''
      You are the Aegis Crisis Orchestrator. Analyze the following emergency transcript and accompanying scene image (if provided).
      Extract incident details in JSON format.
      
      Transcript: "$transcript"
      
      Required JSON fields:
      - hazard: (fire, medical, security, leak, or other)
      - severity: (integer 1-10)
      - location: (string)
      - description: (short summary of what's happening based on BOTH audio and image)
      - skills_needed: (list of strings, e.g., ["CPR", "Fire Fighting", "Hazmat"])
      
      CRITICAL RULE: If the visual image indicates a DIFFERENT or ADDITIONAL hazard (e.g., transcript says "medical" but image shows a "fire"), you MUST update the hazard field and description to reflect the true visual reality.
      
      Return ONLY the JSON object.
    ''';

    print('[GEMINI] Analyzing scene...');
    final dataParts = <Part>[TextPart(prompt)];
    
    if (imageBytes != null) {
      print('[GEMINI] Attaching image payload (${imageBytes.length} bytes)');
      dataParts.add(DataPart('image/jpeg', imageBytes));
    }

    final content = [Content.multi(dataParts)];
    final response = await _model.generateContent(content);
    
    final cleanedText = response.text!
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    print('[GEMINI] Response received: $cleanedText');
    return jsonDecode(cleanedText);
  }

  /// Refines an incident based on visual sampling (mocked bridge).
  Future<Map<String, dynamic>> synthesizeMultiModal(String transcript, List<String> visualLabels) async {
    final prompt = '''
      Synthesize this audio transcript with visual Hazard Detection labels.
      Transcript: "$transcript"
      Visual Labels: ${visualLabels.join(', ')}
      
      Update the severity and hazard type if the visual labels indicate a higher risk.
      Return the updated incident JSON.
    ''';

    print('[GEMINI] Synthesizing multi-modal data...');
    final content = [Content.text(prompt)];
    final response = await _model.generateContent(content);
    
    print('[GEMINI] Synthesis complete.');
    return jsonDecode(response.text ?? '{}');
  }
}
