import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/providers/incident_provider.dart';
import '../../../core/theme/aegis_theme.dart';
import 'incident_process_view.dart';

class IncidentControlPanel extends ConsumerWidget {
  const IncidentControlPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(selectedIncidentIdProvider);
    final liveIncidentsAsync = ref.watch(activeIncidentsProvider);
    
    if (selectedId == null) {
      return _buildEmptyState();
    }

    return liveIncidentsAsync.when(
      data: (incidents) {
        final incident = incidents.firstWhere((e) => e.id == selectedId, orElse: () => incidents.first);
        
        return IncidentProcessView(
          incident: incident,
          onBack: () => ref.read(selectedIncidentIdProvider.notifier).state = null,
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AegisTheme.primaryBlue)),
      error: (_, __) => _buildEmptyState(),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.touch_app_outlined, color: Colors.white.withOpacity(0.1), size: 64),
          const SizedBox(height: 24),
          Text(
            'SELECT AN INCIDENT TO START PROCESSING',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2),
          ),
        ],
      ),
    );
  }
}
