import 'dart:ui' as ui;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'core/theme/aegis_theme.dart';
import 'features/shared/providers/incident_provider.dart';
import 'core/models/incident.dart';
import 'core/models/staff_member.dart';
import 'features/orchestrator/widgets/floor_plan_canvas.dart';
import 'features/orchestrator/widgets/incident_process_view.dart';
import 'features/orchestrator/widgets/incident_control_panel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: OrchestratorApp()));
}

class OrchestratorApp extends StatelessWidget {
  const OrchestratorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aegis Orchestrator',
      theme: AegisTheme.darkTheme,
      home: const DashboardCore(),
    );
  }
}

// --- Nav State ---
enum NavPage { dashboard, incidents, resources }

final navPageProvider = StateProvider<NavPage>((ref) => NavPage.dashboard);

class DashboardCore extends StatelessWidget {
  const DashboardCore({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AegisTheme.slate900,
      body: _DashboardBody(),
    );
  }
}

class _DashboardBody extends ConsumerStatefulWidget {
  const _DashboardBody();

  @override
  ConsumerState<_DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends ConsumerState<_DashboardBody>
    with SingleTickerProviderStateMixin {
  late AnimationController _bannerController;
  late Animation<Offset> _bannerSlide;
  late Animation<double> _bannerFade;
  String? _lastDispatch;

  @override
  void initState() {
    super.initState();
    _bannerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _bannerSlide = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _bannerController, curve: Curves.easeOut));
    _bannerFade = CurvedAnimation(parent: _bannerController, curve: Curves.easeIn);
  }

  @override
  void dispose() {
    _bannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final liveIncidents = ref.watch(activeIncidentsProvider);
    final dispatchResult = ref.watch(dispatchResultProvider);
    final currentPage = ref.watch(navPageProvider);

    if (dispatchResult != null && dispatchResult != _lastDispatch) {
      _lastDispatch = dispatchResult;
      _bannerController.forward(from: 0);
    } else if (dispatchResult == null) {
      _bannerController.reverse();
      _lastDispatch = null;
    }

    return Row(
      children: [
        // Left Sidebar
        Container(
          width: 256,
          decoration: const BoxDecoration(
            color: AegisTheme.slate950,
            border: Border(right: BorderSide(color: AegisTheme.slate800)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6, height: 22,
                          decoration: BoxDecoration(
                            gradient: AegisTheme.violetGradient,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'ORCHESTRATOR',
                          style: GoogleFonts.spaceGrotesk(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'DISTRICT 04',
                      style: GoogleFonts.jetBrainsMono(
                        color: AegisTheme.textMediumEmphasis,
                        fontSize: 9,
                        letterSpacing: 2.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              _NavItem(icon: Icons.dashboard, label: 'Dashboard', page: NavPage.dashboard, current: currentPage),
              _NavItem(icon: Icons.warning_amber_rounded, label: 'Incidents', page: NavPage.incidents, current: currentPage),
              _NavItem(icon: Icons.people_alt, label: 'Resources', page: NavPage.resources, current: currentPage),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AegisTheme.slate900.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: AegisTheme.slate800,
                        child: Icon(Icons.person, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Operator 72', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          Text('Active Duty', style: TextStyle(color: AegisTheme.textMediumEmphasis.withOpacity(0.7), fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        // Trigger mock incident
                        ref.read(incidentControllerProvider.notifier).triggerTestIncident();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AegisTheme.errorRed,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 4,
                        shadowColor: AegisTheme.errorRed.withOpacity(0.4),
                      ),
                      child: const Text('SIMULATE EMERGENCY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5)),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AegisTheme.primaryBlue,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 4,
                        shadowColor: AegisTheme.primaryBlue.withOpacity(0.4),
                      ),
                      child: const Text('DEPLOY ASSETS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Main Content Area — switches based on nav
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: currentPage == NavPage.dashboard
                ? _DashboardView(
                    key: const ValueKey('dashboard'),
                    liveIncidents: liveIncidents,
                    dispatchResult: dispatchResult,
                    bannerSlide: _bannerSlide,
                    bannerFade: _bannerFade,
                  )
                : currentPage == NavPage.incidents
                    ? const IncidentsPage(key: ValueKey('incidents'))
                    : const ResourcesPage(key: ValueKey('resources')),
          ),
        ),
      ],
    );
  }
}

// ── Sidebar nav item with tap support ────────────────────────────────────────
class _NavItem extends ConsumerWidget {
  final IconData icon;
  final String label;
  final NavPage page;
  final NavPage current;
  const _NavItem({required this.icon, required this.label, required this.page, required this.current});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActive = page == current;
    return GestureDetector(
      onTap: () {
        ref.read(navPageProvider.notifier).state = page;
        if (page == NavPage.incidents) {
          ref.read(historyFocusedIncidentIdProvider.notifier).state = null;
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: isActive ? AegisTheme.slate900.withOpacity(0.5) : Colors.transparent,
          border: isActive
              ? const Border(right: BorderSide(color: AegisTheme.primaryBlue, width: 2))
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: isActive ? AegisTheme.primaryBlue : AegisTheme.textMediumEmphasis, size: 20),
            const SizedBox(width: 16),
            Text(label, style: TextStyle(color: isActive ? Colors.white : AegisTheme.textMediumEmphasis, fontSize: 14, fontWeight: isActive ? FontWeight.w600 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

// ── Dashboard view (map + feed) ───────────────────────────────────────────────
class _DashboardView extends StatelessWidget {
  final AsyncValue<List<Incident>> liveIncidents;
  final String? dispatchResult;
  final Animation<Offset> bannerSlide;
  final Animation<double> bannerFade;

  const _DashboardView({
    super.key,
    required this.liveIncidents,
    required this.dispatchResult,
    required this.bannerSlide,
    required this.bannerFade,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Center Main: Map Area
        Expanded(
          flex: 5,
          child: Container(
            color: AegisTheme.slate950,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: Opacity(opacity: 0.9, child: FloorPlanCanvas()),
                ),
                Positioned(
                  top: 24,
                  left: 24,
                  child: Row(
                    children: [
                      _buildMetricCard('ACTIVE ALERTS', liveIncidents.asData?.value.length.toString().padLeft(2, '0') ?? '00', AegisTheme.primaryBlue),
                      const SizedBox(width: 16),
                      _buildMetricCard('ASSETS DEPLOYED', '12', Colors.white),
                    ],
                  ),
                ),
                const Positioned(
                  bottom: 24,
                  left: 24,
                  child: SizedBox.shrink(), // Removed floating panel, now in sidebar
                ),
              ],
            ),
          ),
        ),

        // Right: Feed
        Expanded(
          flex: 3,
          child: Container(
            decoration: BoxDecoration(
              color: AegisTheme.slate900.withOpacity(0.4),
              border: const Border(left: BorderSide(color: AegisTheme.slate800)),
            ),
            child: Consumer(
              builder: (context, ref, child) {
                final selectedId = ref.watch(selectedIncidentIdProvider);
                if (selectedId != null) {
                  return const IncidentControlPanel();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Dispatch Banner (Legacy, kept for transition if needed)
                          SlideTransition(
                            position: bannerSlide,
                            child: FadeTransition(
                              opacity: bannerFade,
                              child: dispatchResult != null
                                  ? Container(
                                      margin: const EdgeInsets.only(bottom: 16),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(colors: [AegisTheme.primaryBlue.withOpacity(0.9), AegisTheme.primaryBlue.withOpacity(0.6)]),
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: [BoxShadow(color: AegisTheme.primaryBlue.withOpacity(0.3), blurRadius: 12, spreadRadius: 2)],
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.directions_run_rounded, color: Colors.white, size: 20),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text('DISPATCHING', style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
                                                Text(dispatchResult!, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900), overflow: TextOverflow.ellipsis),
                                              ],
                                            ),
                                          ),
                                          const Icon(Icons.check_circle_outline, color: Colors.white70, size: 16),
                                        ],
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),
                          Text(
                            'LIVE INCIDENT FEED',
                            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _buildFilterChip('All', isActive: true),
                              const SizedBox(width: 8),
                              _buildFilterChip('Critical', isActive: false),
                              const SizedBox(width: 8),
                              _buildFilterChip('Warning', isActive: false),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: liveIncidents.when(
                        data: (incidents) => incidents.isEmpty
                            ? const Center(child: Text('STANDBY...', style: TextStyle(color: Colors.white24, letterSpacing: 4)))
                            : ListView.builder(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                itemCount: incidents.length,
                                itemBuilder: (context, index) => _IncidentTile(incident: incidents[index]),
                              ),
                        loading: () => const Center(child: CircularProgressIndicator(color: AegisTheme.primaryBlue)),
                        error: (e, __) => Center(child: Text('CRITICAL LINK ERROR: $e', style: const TextStyle(color: AegisTheme.errorRed))),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, Color valueColor) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AegisTheme.slate800.withOpacity(0.7),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const SizedBox(height: 4),
              Text(value, style: TextStyle(color: valueColor, fontSize: 32, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, {required bool isActive}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isActive ? AegisTheme.primaryBlue : AegisTheme.slate800,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(color: isActive ? Colors.white : AegisTheme.textMediumEmphasis, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

// ── INCIDENTS PAGE ────────────────────────────────────────────────────────────
class IncidentsPage extends ConsumerWidget {
  const IncidentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liveIncidents = ref.watch(activeIncidentsProvider);
    final focusedId = ref.watch(historyFocusedIncidentIdProvider);

    return Container(
      color: AegisTheme.slate900,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(32),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AegisTheme.slate800)),
            ),
            child: Row(
              children: [
                if (focusedId != null) 
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: IconButton(
                      onPressed: () => ref.read(historyFocusedIncidentIdProvider.notifier).state = null,
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      style: IconButton.styleFrom(backgroundColor: AegisTheme.slate800),
                    ),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(focusedId == null ? 'INCIDENT LOG' : 'INCIDENT DETAILS', 
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                    const SizedBox(height: 4),
                    Text(focusedId == null ? 'All active and historical incidents' : 'Deep dive and orchestration context', 
                      style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 13)),
                  ],
                ),
                const Spacer(),
                // Live indicator
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AegisTheme.errorRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AegisTheme.errorRed.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(width: 8, height: 8, decoration: const BoxDecoration(color: AegisTheme.errorRed, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      const Text('LIVE', style: TextStyle(color: AegisTheme.errorRed, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Content Area
          Expanded(
            child: liveIncidents.when(
              data: (incidents) {
                if (focusedId != null) {
                  final incident = incidents.firstWhere((i) => i.id == focusedId, orElse: () => incidents.first);
                  return IncidentProcessView(incident: incident);
                }

                if (incidents.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_outline, color: Colors.white24, size: 48),
                        SizedBox(height: 16),
                        Text('NO ACTIVE INCIDENTS', style: TextStyle(color: Colors.white24, fontSize: 14, letterSpacing: 2, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('System on Standby', style: TextStyle(color: Colors.white12, fontSize: 12)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: incidents.length,
                  itemBuilder: (ctx, i) => _IncidentDetailCard(incident: incidents[i]),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AegisTheme.primaryBlue)),
              error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AegisTheme.errorRed))),
            ),
          ),
        ],
      ),
    );
  }
}

class _IncidentDetailCard extends ConsumerWidget {
  final Incident incident;
  const _IncidentDetailCard({required this.incident});

  Color get _severityColor {
    if (incident.severity >= 8) return AegisTheme.errorRed;
    if (incident.severity >= 5) return AegisTheme.amberWarning;
    return AegisTheme.primaryBlue;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => ref.read(historyFocusedIncidentIdProvider.notifier).state = incident.id,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AegisTheme.slate800.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _severityColor.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: _severityColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _severityColor.withOpacity(0.3)),
              ),
              child: Center(
                child: Text(
                  incident.severity.toString(),
                  style: TextStyle(color: _severityColor, fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${incident.type.name.toUpperCase()} — ${incident.location}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    incident.description,
                    style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            _StatusBadge(status: incident.status),
            const SizedBox(width: 16),
            const Icon(Icons.arrow_forward_ios, color: AegisTheme.textMediumEmphasis, size: 14),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AegisTheme.textMediumEmphasis, size: 14),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(), style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final IncidentStatus status;
  const _StatusBadge({required this.status});

  Color get color {
    switch (status) {
      case IncidentStatus.active: return AegisTheme.errorRed;
      case IncidentStatus.dispatched: return AegisTheme.amberWarning;
      case IncidentStatus.resolved: return Colors.green;
      case IncidentStatus.cancelled: return AegisTheme.textMediumEmphasis;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(status.name.toUpperCase(), style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
    );
  }
}

// ── RESOURCES PAGE ────────────────────────────────────────────────────────────
class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key});

  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  List<StaffMember> _staff = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchStaff();
  }

  Future<void> _fetchStaff() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('staff').get();
      setState(() {
        _staff = snap.docs.map((d) => StaffMember.fromJson(d.data())).toList()
          ..sort((a, b) => a.floor.compareTo(b.floor));
        _loading = false;
      });
    } catch (e) {
      // If firestore fails, show seeded data
      setState(() {
        _staff = kSeedStaff.map((d) => StaffMember.fromJson(d)).toList();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AegisTheme.slate900,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(32),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AegisTheme.slate800)),
            ),
            child: Row(
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('STAFF RESOURCES', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                    SizedBox(height: 4),
                    Text('Hotel staff roster and skill assignments', style: TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 13)),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text('${_staff.where((s) => s.isAvailable).length} AVAILABLE', style: const TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: () { setState(() { _loading = true; }); _fetchStaff(); },
                  icon: const Icon(Icons.refresh, color: AegisTheme.textMediumEmphasis),
                  tooltip: 'Refresh',
                ),
              ],
            ),
          ),

          // Grid of staff cards
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AegisTheme.primaryBlue))
                : GridView.builder(
                    padding: const EdgeInsets.all(24),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.6,
                    ),
                    itemCount: _staff.length,
                    itemBuilder: (ctx, i) => _StaffCard(member: _staff[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  final StaffMember member;
  const _StaffCard({required this.member});

  @override
  Widget build(BuildContext context) {
    final isAvailable = member.isAvailable;
    final statusColor = isAvailable ? Colors.green : AegisTheme.amberWarning;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AegisTheme.slate800.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AegisTheme.slate700.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AegisTheme.primaryBlue.withOpacity(0.15),
                child: Text(
                  member.name.substring(0, 1),
                  style: const TextStyle(color: AegisTheme.primaryBlue, fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis),
                    Text(member.role, style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 11), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: statusColor.withOpacity(0.4), blurRadius: 6, spreadRadius: 1)],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, color: AegisTheme.textMediumEmphasis, size: 12),
              const SizedBox(width: 4),
              Text('Floor ${member.floor}', style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 11)),
              const Spacer(),
              Text(isAvailable ? 'ON DUTY' : 'BUSY', style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 4, runSpacing: 4,
            children: member.skills.take(3).map((s) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AegisTheme.slate700.withOpacity(0.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(s, style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 9, fontWeight: FontWeight.bold)),
            )).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Incident Feed Tile (on Dashboard) ─────────────────────────────────────────
class _IncidentTile extends ConsumerWidget {
  final Incident incident;
  const _IncidentTile({required this.incident});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(selectedIncidentIdProvider);
    final isSelected = selectedId == incident.id;
    final isCritical = incident.severity >= 8;
    final accentColor = isCritical ? AegisTheme.errorRed : AegisTheme.amberWarning;

    return GestureDetector(
      onTap: () {
        ref.read(selectedIncidentIdProvider.notifier).state = incident.id;
        // Also clear previous SOP/Dispatch if switching
        ref.read(sopStepsProvider.notifier).state = [];
        ref.read(dispatchResultProvider.notifier).state = null;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isSelected ? AegisTheme.slate700.withOpacity(0.4) : AegisTheme.slate800.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AegisTheme.primaryBlue : AegisTheme.slate700.withOpacity(0.5),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Stack(
          children: [
          Positioned(
            left: 0, top: 0, bottom: 0,
            child: Container(width: 4, decoration: BoxDecoration(color: accentColor, borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)))),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                          child: Text('PRIORITY ${incident.severity.toString().padLeft(2, '0')}', style: TextStyle(color: accentColor, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
                        ),
                        const SizedBox(width: 8),
                        Text(incident.fullTimestamp, style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 10, fontWeight: FontWeight.w500)),
                        if (incident.signalCount > 1) ...
                          [
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: AegisTheme.amberWarning.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AegisTheme.amberWarning.withOpacity(0.3)),
                              ),
                              child: Text('×${incident.signalCount}', style: const TextStyle(color: AegisTheme.amberWarning, fontSize: 9, fontWeight: FontWeight.w900)),
                            ),
                          ],
                      ],
                    ),
                    Row(
                      children: [
                        if (incident.assignedTo != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.green.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.directions_run, color: Colors.green, size: 10),
                                const SizedBox(width: 4),
                                Text(incident.assignedTo!, style: const TextStyle(color: Colors.green, fontSize: 9, fontWeight: FontWeight.w900)),
                              ],
                            ),
                          ),
                        const SizedBox(width: 8),
                        Icon(isCritical ? Icons.warning_amber_rounded : Icons.info_outline, color: accentColor, size: 18),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${incident.type.name.toUpperCase()} — ${incident.description.split(" ").take(4).join(" ")}...',
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  incident.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 12, height: 1.5),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.maps_home_work_outlined, color: AegisTheme.textMediumEmphasis, size: 14),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        incident.location.toUpperCase(),
                        style: const TextStyle(color: AegisTheme.textMediumEmphasis, fontSize: 10, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isCritical)
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AegisTheme.slate700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('OPEN SOP', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 4),
                            Icon(Icons.open_in_new, size: 12, color: Colors.white.withOpacity(0.8)),
                          ],
                        ),
                      )
                    else
                      TextButton(
                        onPressed: () => ref.read(navPageProvider.notifier).state = NavPage.incidents,
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                        child: const Text('VIEW DETAILS', style: TextStyle(color: AegisTheme.primaryBlue, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
 }
}
