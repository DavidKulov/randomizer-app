import 'package:flutter/material.dart';

class ResultWheelCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isSpinning;
  final IconData icon;

  const ResultWheelCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isSpinning,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isSpinning
              ? const [Color(0xFF2F2566), Color(0xFF192040)]
              : const [Color(0xFF1C2340), Color(0xFF12172B)],
        ),
        border: Border.all(
          color: isSpinning
              ? const Color(0xFFFFC837)
              : const Color(0xFFFFC837).withValues(alpha: 0.45),
          width: isSpinning ? 2.4 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC837)
                .withValues(alpha: isSpinning ? 0.25 : 0.10),
            blurRadius: isSpinning ? 26 : 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 34,
            color: const Color(0xFFFFC837),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 140),
            child: Text(
              title,
              key: ValueKey<String>(title),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
