import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/providers/incident_provider.dart';
import '../../../core/theme/aegis_theme.dart';
import '../../../core/models/incident.dart';

class FloorPlanCanvas extends ConsumerWidget {
  const FloorPlanCanvas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liveIncidentsAsync = ref.watch(activeIncidentsProvider);
    final dispatchResult = ref.watch(dispatchResultProvider);

    return Container(
      color: AegisTheme.slate950,
      child: liveIncidentsAsync.when(
        data: (incidents) => _TacticalBlueprint(
          incidents: incidents,
          dispatchResult: dispatchResult,
        ),
        loading: () => const Center(child: CircularProgressIndicator(color: AegisTheme.primaryBlue)),
        error: (e, __) => Center(child: Text('Error loading map: $e', style: const TextStyle(color: AegisTheme.errorRed))),
      ),
    );
  }
}

class _TacticalBlueprint extends StatefulWidget {
  final List<Incident> incidents;
  final String? dispatchResult;

  const _TacticalBlueprint({required this.incidents, this.dispatchResult});

  @override
  State<_TacticalBlueprint> createState() => _TacticalBlueprintState();
}

class _TacticalBlueprintState extends State<_TacticalBlueprint>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  // Enhanced zone definitions with floor mapping
  static const List<Map<String, dynamic>> zones = [
    {
      'id': 'lobby',
      'label': 'MAIN LOBBY',
      'subtitle': 'Floor 1 · Ground',
      'icon': Icons.meeting_room,
      'top': 60.0,
      'left': 60.0,
      'width': 240.0,
      'height': 160.0,
    },
    {
      'id': 'front_desk',
      'label': 'FRONT DESK',
      'subtitle': 'Floor 1 · Ground',
      'icon': Icons.local_hotel,
      'top': 60.0,
      'left': 340.0,
      'width': 180.0,
      'height': 160.0,
    },
    {
      'id': 'kitchen',
      'label': 'KITCHEN',
      'subtitle': 'Floor 1 · Basement',
      'icon': Icons.restaurant,
      'top': 270.0,
      'left': 60.0,
      'width': 200.0,
      'height': 180.0,
    },
    {
      'id': 'server_room',
      'label': 'SERVER ROOM',
      'subtitle': 'Basement · B2',
      'icon': Icons.dns,
      'top': 270.0,
      'left': 300.0,
      'width': 220.0,
      'height': 180.0,
    },
    {
      'id': 'pool',
      'label': 'POOL & SPA',
      'subtitle': 'Floor 2 · East Wing',
      'icon': Icons.pool,
      'top': 500.0,
      'left': 60.0,
      'width': 200.0,
      'height': 180.0,
    },
    {
      'id': 'corridor',
      'label': 'CORRIDOR A',
      'subtitle': 'Floors 1–4',
      'icon': Icons.linear_scale,
      'top': 500.0,
      'left': 300.0,
      'width': 220.0,
      'height': 80.0,
    },
    {
      'id': 'carpark',
      'label': 'CARPARK',
      'subtitle': 'Basement · B1',
      'icon': Icons.local_parking,
      'top': 620.0,
      'left': 300.0,
      'width': 220.0,
      'height': 100.0,
    },
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  bool _isFuzzyMatch(String location, String zoneId) {
    if (location.isEmpty) return false;
    final loc = location.toLowerCase();
    final zid = zoneId.toLowerCase().replaceAll('_', ' ');
    if (loc.contains(zid) || zid.contains(loc)) return true;
    // Word-level fuzzy match
    for (final word in zid.split(' ')) {
      if (word.length > 3 && loc.contains(word)) return true;
    }
    // Alias matching
    final aliases = {
      'kitchen': ['kitchen', 'cook', 'chef', 'food', 'basement kitchen'],
      'lobby': ['lobby', 'reception', 'entrance', 'ground floor', 'main'],
      'server_room': ['server', 'data center', 'it room', 'computer', 'rack'],
      'pool': ['pool', 'spa', 'swim', 'aqua'],
      'carpark': ['car park', 'parking', 'garage', 'carpark', 'basement'],
      'corridor': ['corridor', 'hallway', 'passage', 'floor 1', 'floor 2', 'floor 3', 'floor 4'],
      'front_desk': ['front desk', 'reception desk', 'check-in', 'concierge'],
    };
    final zoneAliases = aliases[zoneId] ?? [];
    return zoneAliases.any((alias) => loc.contains(alias));
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InteractiveViewer(
        boundaryMargin: const EdgeInsets.all(300),
        minScale: 0.3,
        maxScale: 3.0,
        child: SizedBox(
          width: 600,
          height: 800,
          child: Stack(
            children: [
              // Blueprint grid
              CustomPaint(
                painter: _BlueprintGridPainter(),
                size: const Size(600, 800),
              ),
              // Zones
              ...zones.map((zone) {
                final activeIncident = widget.incidents
                    .where((i) => _isFuzzyMatch(i.location, zone['id'] as String))
                    .fold<Incident?>(null, (prev, i) =>
                        prev == null || i.severity > prev.severity ? i : prev);

                final isAlert = activeIncident != null;
                final isCritical = isAlert && activeIncident.severity >= 8;
                final accentColor = isCritical ? AegisTheme.errorRed : AegisTheme.amberWarning;

                return Positioned(
                  top: zone['top'] as double,
                  left: zone['left'] as double,
                  width: zone['width'] as double,
                  height: zone['height'] as double,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Zone base
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeInOut,
                        decoration: BoxDecoration(
                          color: isAlert
                              ? accentColor.withOpacity(0.12)
                              : AegisTheme.slate800.withOpacity(0.3),
                          border: Border.all(
                            color: isAlert
                                ? accentColor.withOpacity(0.8)
                                : AegisTheme.slate700.withOpacity(0.4),
                            width: isAlert ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              zone['icon'] as IconData,
                              color: isAlert ? accentColor : AegisTheme.primaryBlue.withOpacity(0.5),
                              size: 24,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              zone['label'] as String,
                              style: TextStyle(
                                color: isAlert ? Colors.white : AegisTheme.textMediumEmphasis,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                                letterSpacing: 1.5,
                              ),
                            ),
                            Text(
                              zone['subtitle'] as String,
                              style: TextStyle(
                                color: isAlert ? accentColor.withOpacity(0.7) : AegisTheme.slate700,
                                fontSize: 8,
                                letterSpacing: 0.5,
                              ),
                            ),
                            if (isAlert) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  activeIncident.type.name.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 9,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Pulse ring overlay — rendered outside the zone box
                      if (isAlert)
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, _) {
                              return CustomPaint(
                                painter: _PulsePainter(
                                  progress: _pulseController.value,
                                  color: accentColor,
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              }),

              // Dispatch overlay badge
              if (widget.dispatchResult != null)
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AegisTheme.primaryBlue.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: AegisTheme.primaryBlue.withOpacity(0.4),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.directions_run, color: Colors.white, size: 16),
                        const SizedBox(width: 8),
                        const Text('DISPATCHING  ', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                        Expanded(
                          child: Text(
                            widget.dispatchResult!,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Draws an expanding pulse ring from the center of the zone.
class _PulsePainter extends CustomPainter {
  final double progress;
  final Color color;
  _PulsePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.sqrt(size.width * size.width + size.height * size.height) / 2 + 20;
    final radius = progress * maxRadius;
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color.withOpacity(opacity * 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(center, radius, paint);

    // Second ring offset slightly behind
    final radius2 = (progress - 0.2).clamp(0.0, 1.0) * maxRadius;
    final opacity2 = ((1.0 - (progress - 0.2)).clamp(0.0, 1.0));
    paint.color = color.withOpacity(opacity2 * 0.3);
    canvas.drawCircle(center, radius2, paint);
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.progress != progress;
}

/// Blueprint-style grid with subtle dot markers at intersections.
class _BlueprintGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const step = 40.0;
    final linePaint = Paint()
      ..color = AegisTheme.slate800.withOpacity(0.6)
      ..strokeWidth = 0.5;
    final dotPaint = Paint()
      ..color = AegisTheme.primaryBlue.withOpacity(0.12)
      ..style = PaintingStyle.fill;

    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.5, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
