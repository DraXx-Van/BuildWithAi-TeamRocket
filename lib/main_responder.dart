import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/aegis_theme.dart';
import 'core/services/audio_service.dart';
import 'core/models/incident.dart';
import 'features/shared/providers/incident_provider.dart';
import 'features/responder/widgets/ptt_button.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: ResponderApp()));
}

class ResponderApp extends StatelessWidget {
  const ResponderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aegis Responder',
      theme: AegisTheme.darkTheme,
      home: const ResponderHUD(),
    );
  }
}

class ResponderHUD extends ConsumerStatefulWidget {
  const ResponderHUD({super.key});

  @override
  ConsumerState<ResponderHUD> createState() => _ResponderHUDState();
}

class _ResponderHUDState extends ConsumerState<ResponderHUD> {
  late AudioService _audioService;
  String _currentTranscript = "";
  bool _isListening = false;

  // Dispatch alert
  Map<String, dynamic>? _dispatchAlert;

  // For demo: responder name (in production would come from auth)
  static const String _myName = 'Amit Sharma';

  @override
  void initState() {
    super.initState();
    try {
      _audioService = AudioService(
        onResult: (text) {
          setState(() => _currentTranscript = text);
        },
        onStatusChanged: (listening) {
          setState(() => _isListening = listening);
        },
      );
      _audioService.initialize();
    } catch (e) {
      debugPrint("Speech Service not available: $e");
    }

    // Listen for dispatch alerts from Firebase
    final firebase = ref.read(firebaseServiceProvider);
    firebase.streamDispatchForStaff(_myName).listen((data) {
      if (data != null && mounted) {
        setState(() => _dispatchAlert = data);
      }
    });
  } // end initState

  Uint8List? _capturedImage;
  final ImagePicker _picker = ImagePicker();

  Future<void> _captureImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery); // Fallback to gallery for web/emulator testing natively, or camera.
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _capturedImage = bytes;
      });
    }
  }

  void _handlePttRelease() async {
    if (_currentTranscript.isNotEmpty) {
      // Trigger MULTI-MODAL AI Analysis and Firebase Sync
      ref.read(incidentControllerProvider.notifier).processIncidentData(
        _currentTranscript,
        imageBytes: _capturedImage,
      );
    }
    _audioService.stopListening();
  }

  @override
  Widget build(BuildContext context) {
    final aiState = ref.watch(incidentControllerProvider);
    return Stack(
      children: [
        _buildHUD(context, aiState),
        if (_dispatchAlert != null) _buildDispatchOverlay(),
      ],
    );
  }

  Widget _buildDispatchOverlay() {
    return AnimatedOpacity(
      opacity: 1.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        color: Colors.black.withOpacity(0.85),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pulsing alert icon
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: AegisTheme.errorRed.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: AegisTheme.errorRed, width: 2),
                    boxShadow: [
                      BoxShadow(color: AegisTheme.errorRed.withOpacity(0.4), blurRadius: 24, spreadRadius: 4),
                    ],
                  ),
                  child: const Icon(Icons.notification_important, color: AegisTheme.errorRed, size: 40),
                ),
                const SizedBox(height: 24),
                const Text('YOU HAVE BEEN DISPATCHED', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 0.5)),
                const SizedBox(height: 8),
                Text(
                  'Incident ID: ${(_dispatchAlert!['incidentId'] as String).substring(0, 8).toUpperCase()}',
                  style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  'Dispatched at: ${DateTime.tryParse(_dispatchAlert!['dispatchedAt'] ?? '')?.toLocal().toString().substring(11, 19) ?? 'Now'}',
                  style: const TextStyle(color: AegisTheme.amberWarning, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AegisTheme.slate800.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AegisTheme.errorRed.withOpacity(0.3)),
                  ),
                  child: const Column(
                    children: [
                      Text('PROCEED TO INCIDENT LOCATION', style: TextStyle(color: AegisTheme.errorRed, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1)),
                      SizedBox(height: 8),
                      Text('Follow the floor plan and SOP protocol.\nAcknowledge to clear this alert.', textAlign: TextAlign.center, style: TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 12, height: 1.6)),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => setState(() => _dispatchAlert = null),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('ACKNOWLEDGE & PROCEED', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHUD(BuildContext context, AsyncValue<Incident?> aiState) {
    return Scaffold(
      backgroundColor: AegisTheme.slate900,
      body: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 60),
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AEGIS FIELD UNIT', 
                      style: TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
                    Text('Operator 72', 
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AegisTheme.primaryBlue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AegisTheme.primaryBlue.withOpacity(0.5)),
                  ),
                  child: Row(
                    children: [
                      Container(width: 6, height: 6, decoration: const BoxDecoration(color: AegisTheme.primaryBlue, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      const Text('LINKED', style: TextStyle(color: AegisTheme.primaryBlue, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            // Tactical Intelligence Card
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _isListening ? AegisTheme.errorRed.withOpacity(0.1) : AegisTheme.slate800.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _isListening ? AegisTheme.errorRed.withOpacity(0.5) : Colors.white.withOpacity(0.05),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, spreadRadius: 5)
                    ],
                  ),
                  child: aiState.when(
                    data: (incident) {
                      if (_isListening || incident == null) {
                        return Center(
                          child: Text(
                            _isListening 
                                ? (_currentTranscript.isNotEmpty ? '"$_currentTranscript"' : 'RECORDING REPORT...') 
                                : 'STANDBY. HOLD TO REPORT.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _isListening ? AegisTheme.errorRed : AegisTheme.textMediumEmphasis,
                              fontWeight: FontWeight.bold,
                              fontSize: _isListening && _currentTranscript.isNotEmpty ? 22 : 14,
                              letterSpacing: _isListening && _currentTranscript.isNotEmpty ? 0.5 : 2,
                              height: 1.5,
                            ),
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.auto_awesome, color: AegisTheme.primaryBlue, size: 16),
                              const SizedBox(width: 8),
                              Text('AI INTELLIGENCE REPORT', style: TextStyle(color: AegisTheme.primaryBlue, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(height: 1, color: Colors.white.withOpacity(0.1)),
                          const SizedBox(height: 16),
                          Text('HAZARD: ${incident.type.name.toUpperCase()}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 8),
                          Text('LOCATION: ${incident.location.toUpperCase()}', style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 14)),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Container(width: 8, height: 8, decoration: const BoxDecoration(color: AegisTheme.amberWarning, shape: BoxShape.circle)),
                              const SizedBox(width: 8),
                              const Text('STATUS: ASSESSED', style: TextStyle(color: AegisTheme.amberWarning, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                            ],
                          )
                        ],
                      );
                    },
                    loading: () => const Center(
                      child: Column(
                        children: [
                           CircularProgressIndicator(color: AegisTheme.primaryBlue),
                           SizedBox(height: 16),
                           Text('EXTRACTING ACTIONABLE DATA...', style: TextStyle(color: AegisTheme.primaryBlue, fontWeight: FontWeight.bold, letterSpacing: 2)),
                        ],
                      ),
                    ),
                    error: (e, _) => Center(child: Text('LINK FAILED: $e', style: const TextStyle(color: AegisTheme.errorRed))),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 60),
            // Multi-Modal Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Scene Capture Preview/Button
                GestureDetector(
                  onTap: _captureImage,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _capturedImage != null ? Colors.green.withOpacity(0.2) : AegisTheme.slate800,
                      border: Border.all(color: _capturedImage != null ? Colors.greenAccent : AegisTheme.slate700),
                    ),
                    child: _capturedImage != null
                        ? ClipOval(child: Image.memory(_capturedImage!, fit: BoxFit.cover))
                        : const Icon(Icons.camera_alt, color: AegisTheme.textMediumEmphasis),
                  ),
                ),
                const SizedBox(width: 24),
                // Core PTT Button
                PttButton(
                  isListening: _isListening,
                  onTapDown: () {
                    setState(() => _currentTranscript = "");
                    _audioService.startListening();
                  },
                  onTapUp: _handlePttRelease,
                ),
                const SizedBox(width: 24),
                // SOS Button
                GestureDetector(
                  onTap: () {
                    // Placeholder for SOS action
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('EMERGENCY SOS TRIGGERED'), backgroundColor: AegisTheme.errorRed));
                  },
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AegisTheme.errorRed.withOpacity(0.1),
                      border: Border.all(color: AegisTheme.errorRed.withOpacity(0.5), width: 2),
                    ),
                    child: const Icon(Icons.warning_rounded, color: AegisTheme.errorRed),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('HOLD TO TRANSMIT // TAP CAMERA FOR SCENE CAPTURE', style: TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.bold)),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
