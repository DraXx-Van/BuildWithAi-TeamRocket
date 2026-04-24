import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../shared/providers/incident_provider.dart';
import '../../../core/theme/aegis_theme.dart';
import '../../../core/models/incident.dart';

class IncidentProcessView extends ConsumerStatefulWidget {
  final Incident incident;
  final VoidCallback? onBack;

  const IncidentProcessView({
    super.key,
    required this.incident,
    this.onBack,
  });

  @override
  ConsumerState<IncidentProcessView> createState() => _IncidentProcessViewState();
}

class _IncidentProcessViewState extends ConsumerState<IncidentProcessView> {
  String? _fetchedForIncidentId;
  bool _isFetching = false;
  bool _dispatched = false;

  Future<void> _autoFetchSop(Incident incident) async {
    if (_fetchedForIncidentId == incident.id || _isFetching) return;
    
    // Check if we already have steps globally for this ID
    final currentSteps = ref.read(sopStepsProvider);
    // If not matching our ID, we probably need a fetch
    // Note: in a multi-incident world, we might want a map of SOPs,
    // but for now we follow the 'active' one.
    
    setState(() => _isFetching = true);
    _fetchedForIncidentId = incident.id;
    
    try {
      final sop = ref.read(sopServiceProvider);
      final steps = await sop.getSopSteps(incident.type.name, incident.location);
      if (mounted) ref.read(sopStepsProvider.notifier).state = steps;
    } catch (_) {}
    if (mounted) setState(() => _isFetching = false);
  }

  @override
  Widget build(BuildContext context) {
    final sopSteps = ref.watch(sopStepsProvider);
    final dispatchResult = ref.watch(dispatchResultProvider);
    final isLoading = _isFetching && sopSteps.isEmpty;

    // Trigger SOP fetch automatically for this specific incident
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !isLoading && sopSteps.isEmpty) {
        _autoFetchSop(widget.incident);
      }
    });

    // Sync local dispatched state
    if (widget.incident.assignedTo != null && !_dispatched) {
      _dispatched = true;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ────────────────────────────────────────────────────────
        _buildHeader(widget.incident),

        // ── Stepper ───────────────────────────────────────────────────────
        _buildWorkflowStepper(widget.incident),

        // ── Grid Content Area ─────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // COLUMN 1: INTELLIGENCE
                  Expanded(
                    flex: 70,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // NEW: CASE SUMMARY
                        _buildCaseSummary(widget.incident),
                        const SizedBox(height: 32),
                        
                        _buildProcessSection(
                          stepNumber: 1,
                          title: 'SIGNAL INTELLIGENCE',
                          isActive: true,
                          child: _buildSignalIntel(widget.incident),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(width: 32),
                  
                  // Vertical Divider Line
                  Container(
                    width: 1,
                    color: AegisTheme.slate800.withOpacity(0.5),
                  ),
                  
                  const SizedBox(width: 32),
                  
                  // COLUMN 2: RESOLUTION & ACTION
                  Expanded(
                    flex: 30,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // STEP 2: AI PROTOCOL
                        _buildProcessSection(
                          stepNumber: 2,
                          title: 'AI RESPONSE PROTOCOL',
                          isActive: sopSteps.isNotEmpty || isLoading,
                          child: isLoading ? _buildLoadingSkeleton() : _buildSopList(sopSteps),
                        ),
                        const SizedBox(height: 32),
  
                        // STEP 3: TACTICAL DISPATCH
                        _buildProcessSection(
                          stepNumber: 3,
                          title: 'TACTICAL DISPATCH',
                          isActive: dispatchResult != null || _dispatched,
                          child: _buildDispatchSection(widget.incident, dispatchResult),
                        ),
                        const SizedBox(height: 40),
                        
                        // Final Action: RESOLVE
                        if (_dispatched)
                           _buildResolveButton(widget.incident),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(Incident incident) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
      decoration: BoxDecoration(
        color: AegisTheme.slate900,
        border: Border(bottom: BorderSide(color: AegisTheme.slate800.withOpacity(0.8))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (widget.onBack != null) 
            Container(
              margin: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(
                color: AegisTheme.slate800,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AegisTheme.slate700),
              ),
              child: IconButton(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white60, size: 14),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INCIDENT COMMAND',
                  style: GoogleFonts.jetBrainsMono(
                    color: AegisTheme.primaryBlue,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${incident.type.name.toUpperCase()} — ${incident.location.toUpperCase()}',
                  style: GoogleFonts.spaceGrotesk(
                    color: AegisTheme.textHighEmphasis,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'TIMESTAMP',
                style: GoogleFonts.jetBrainsMono(
                  color: AegisTheme.textMediumEmphasis,
                  fontSize: 8,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                incident.fullTimestamp,
                style: GoogleFonts.jetBrainsMono(
                  color: AegisTheme.textHighEmphasis,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCaseSummary(Incident incident) {
    return Container(
      decoration: BoxDecoration(
        color: AegisTheme.slate900,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AegisTheme.slate800),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AegisTheme.primaryBlue,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text('CASE BRIEFING', style: GoogleFonts.jetBrainsMono(color: AegisTheme.primaryBlue, fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: 2)),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            incident.description,
            style: GoogleFonts.inter(color: AegisTheme.textHighEmphasis, fontSize: 14, height: 1.65),
          ),
          const SizedBox(height: 24),
          const Text('REQUIRED SKILLS', style: TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: incident.requiredSkills.map((skill) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AegisTheme.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AegisTheme.primaryBlue.withOpacity(0.3)),
              ),
              child: Text(
                skill.toUpperCase(),
                style: const TextStyle(color: AegisTheme.primaryBlue, fontSize: 9, fontWeight: FontWeight.bold),
              ),
            )).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkflowStepper(Incident incident) {
    final bool hasSop = ref.watch(sopStepsProvider).isNotEmpty;
    final bool isDispatched = incident.assignedTo != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AegisTheme.slate800.withOpacity(0.5))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildStepIndicator('ANALYZE', true, true),
          _buildStepDivider(hasSop),
          _buildStepIndicator('PROTOCOL', hasSop, hasSop),
          _buildStepDivider(isDispatched),
          _buildStepIndicator('DISPATCH', isDispatched, isDispatched),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(String label, bool isComplete, bool isActive) {
    return Column(
      children: [
        Container(
          width: 24, height: 24,
          decoration: BoxDecoration(
            color: isComplete ? Colors.green : (isActive ? AegisTheme.primaryBlue : AegisTheme.slate800),
            shape: BoxShape.circle,
          ),
          child: Icon(isComplete ? Icons.check : Icons.circle, size: 12, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(label, style: TextStyle(color: isActive ? Colors.white : AegisTheme.textMediumEmphasis, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
      ],
    );
  }

  Widget _buildStepDivider(bool isActive) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(left: 8, right: 8, bottom: 15),
        color: isActive ? AegisTheme.primaryBlue.withOpacity(0.5) : AegisTheme.slate800,
      ),
    );
  }

  Widget _buildProcessSection({required int stepNumber, required String title, required bool isActive, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isActive ? AegisTheme.primaryBlue.withOpacity(0.1) : AegisTheme.slate800,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text('STEP 0$stepNumber', style: TextStyle(color: isActive ? AegisTheme.primaryBlue : AegisTheme.textMediumEmphasis, fontSize: 9, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Text(title, style: TextStyle(color: isActive ? Colors.white : AegisTheme.textMediumEmphasis, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AegisTheme.slate800.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isActive ? AegisTheme.slate700 : AegisTheme.slate800),
          ),
          child: Opacity(
            opacity: isActive ? 1.0 : 0.4,
            child: child,
          ),
        ),
      ],
    );
  }

  Widget _buildSignalIntel(Incident incident) {
    if (incident.evidenceLogs.isEmpty) {
      return Text(incident.description, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.6));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.hub_outlined, color: AegisTheme.amberWarning, size: 16),
            const SizedBox(width: 8),
            Text('${incident.signalCount} Reports Clustered', style: const TextStyle(color: AegisTheme.amberWarning, fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 16),
        // Timeline of Signals
        ...incident.evidenceLogs.asMap().entries.map((entry) {
          final idx = entry.key;
          final log = entry.value;
          final isLast = idx == incident.evidenceLogs.length - 1;
          
          // Simulated time offsets to make it look like a real timeline
          final offsets = ['T+0s', 'T+12s', 'T+45s', 'T+1m', 'T+2m'];
          final offset = idx < offsets.length ? offsets[idx] : 'T+...';

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Timeline Connector
                Column(
                  children: [
                    Container(
                      width: 12, height: 12,
                      decoration: BoxDecoration(
                        color: idx == 0 ? AegisTheme.amberWarning : AegisTheme.slate700,
                        shape: BoxShape.circle,
                        border: Border.all(color: idx == 0 ? Colors.white24 : Colors.transparent),
                        boxShadow: idx == 0 ? [BoxShadow(color: AegisTheme.amberWarning.withOpacity(0.3), blurRadius: 8)] : null,
                      ),
                      child: Center(child: Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(width: 2, color: AegisTheme.slate700.withOpacity(0.5), margin: const EdgeInsets.symmetric(vertical: 4)),
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(idx == 0 ? 'INITIAL DETECTION' : 'CLUSTERED SIGNAL', 
                              style: TextStyle(color: idx == 0 ? Colors.white : AegisTheme.textMediumEmphasis, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
                            const Spacer(),
                            Text(offset, style: TextStyle(color: AegisTheme.amberWarning.withOpacity(0.6), fontSize: 9, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          log,
                          style: TextStyle(
                            color: idx == 0 ? Colors.white.withOpacity(0.9) : AegisTheme.textMediumEmphasis,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildLoadingSkeleton() {
    return const Center(
      child: Column(
        children: [
          CircularProgressIndicator(strokeWidth: 2, color: AegisTheme.primaryBlue),
          SizedBox(height: 12),
          Text('CONSULTING AI PROTOCOLS...', style: TextStyle(color: AegisTheme.primaryBlue, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
        ],
      ),
    );
  }

  Widget _buildSopList(List<String> steps) {
    if (steps.isEmpty) return const Text('Waiting for protocol generation...', style: TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 12));
    return Column(
      children: steps.asMap().entries.map((e) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 18, height: 18,
              decoration: BoxDecoration(color: AegisTheme.primaryBlue.withOpacity(0.2), shape: BoxShape.circle),
              child: Center(child: Text('${e.key + 1}', style: const TextStyle(color: AegisTheme.primaryBlue, fontSize: 10, fontWeight: FontWeight.bold))),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(e.value, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.5))),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildDispatchSection(Incident incident, String? dispatchResult) {
    if (incident.assignedTo != null) {
      return Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 24),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(incident.assignedTo!, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const Text('DISPATCHED AND EN ROUTE', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
            ],
          ),
        ],
      );
    }

    if (dispatchResult == null) {
      return const Text('Analyzing nearest available staff...', style: TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 12));
    }

    return Column(
      children: [
        Row(
          children: [
            const Icon(Icons.person_pin_circle, color: AegisTheme.primaryBlue, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(dispatchResult, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () async {
              await ref.read(incidentControllerProvider.notifier).confirmDispatch();
              setState(() => _dispatched = true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AegisTheme.errorRed, padding: const EdgeInsets.symmetric(vertical: 16)),
            child: const Text('CONFIRM DISPATCH & NOTIFY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ),
      ],
    );
  }

  Widget _buildResolveButton(Incident incident) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: OutlinedButton(
        onPressed: () {
          ref.read(incidentControllerProvider.notifier).resolveIncident(incident.id);
          if (widget.onBack != null) widget.onBack!();
        },
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.green),
          padding: const EdgeInsets.symmetric(vertical: 16),
          foregroundColor: Colors.green,
        ),
        child: const Text('MARK AS RESOLVED', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 12)),
      ),
    );
  }
}
