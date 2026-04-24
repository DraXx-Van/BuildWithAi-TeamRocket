import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/aegis_theme.dart';

class PttButton extends StatefulWidget {
  final bool isListening;
  final VoidCallback onTapDown;
  final VoidCallback onTapUp;

  const PttButton({
    super.key,
    required this.isListening,
    required this.onTapDown,
    required this.onTapUp,
  });

  @override
  State<PttButton> createState() => _PttButtonState();
}

class _PttButtonState extends State<PttButton> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void didUpdateWidget(PttButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening) {
      _pulseController.repeat();
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.heavyImpact();
        widget.onTapDown();
      },
      onTapUp: (_) {
        HapticFeedback.mediumImpact();
        widget.onTapUp();
      },
      onTapCancel: () {
        HapticFeedback.mediumImpact();
        widget.onTapUp();
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulse Effect
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Container(
                width: 200 + (widget.isListening ? 40 * _pulseController.value : 0),
                height: 200 + (widget.isListening ? 40 * _pulseController.value : 0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (widget.isListening ? AegisTheme.errorRed : AegisTheme.primaryBlue).withOpacity(0.2 * (1 - _pulseController.value)),
                ),
              );
            },
          ),
          // Main Button (SaaS Orb)
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.isListening ? AegisTheme.errorRed : AegisTheme.primaryBlue,
              gradient: RadialGradient(
                colors: widget.isListening 
                    ? [Colors.redAccent, AegisTheme.errorRed, Colors.red.shade900]
                    : [Colors.blueAccent, AegisTheme.primaryBlue, Colors.blue.shade900],
                center: const Alignment(-0.2, -0.2),
                radius: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (widget.isListening ? AegisTheme.errorRed : AegisTheme.primaryBlue).withOpacity(0.4),
                  blurRadius: widget.isListening ? 40 : 25,
                  spreadRadius: widget.isListening ? 10 : 0,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: AegisTheme.slate950.withOpacity(0.5),
                  blurRadius: 10,
                  spreadRadius: 2,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.isListening ? Icons.graphic_eq : Icons.mic_rounded,
                  size: 56,
                  color: Colors.white,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.isListening ? 'TRANSMITTING' : 'PUSH TO TALK',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
