import 'package:flutter/material.dart';
import '../../theme/dnf_theme.dart';

class StatBar extends StatefulWidget {
  final int current;
  final int max;
  final Color color;
  final double height;
  final bool showText;

  const StatBar({
    super.key,
    required this.current,
    required this.max,
    required this.color,
    this.height = 10,
    this.showText = false,
  });

  @override
  State<StatBar> createState() => _StatBarState();
}

class _StatBarState extends State<StatBar> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _targetPercent = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _targetPercent = widget.max > 0 ? widget.current / widget.max : 0;
    _animation = Tween<double>(begin: _targetPercent, end: _targetPercent)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(StatBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current != widget.current || oldWidget.max != widget.max) {
      final newPercent = widget.max > 0 ? widget.current / widget.max : 0.0;
      _animation = Tween<double>(
        begin: _animation.value,
        end: newPercent,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
      _controller.forward(from: 0);
      _targetPercent = newPercent;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Stack(
          children: [
            Container(
              height: widget.height,
              width: double.infinity,
              decoration: BoxDecoration(
                color: DNFTheme.surface,
                borderRadius: BorderRadius.circular(widget.height / 2),
                border: Border.all(color: DNFTheme.borderDark, width: 0.5),
              ),
            ),
            FractionallySizedBox(
              widthFactor: _animation.value.clamp(0.0, 1.0),
              child: Container(
                height: widget.height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.height / 2),
                  color: widget.color,
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withOpacity(0.5),
                      blurRadius: 4,
                      spreadRadius: 0,
                    ),
                  ],
                  gradient: LinearGradient(
                    colors: [
                      widget.color.withOpacity(0.9),
                      widget.color,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// Widget composto HP + Mana
class CharacterVitalBars extends StatelessWidget {
  final int currentHp;
  final int maxHp;
  final int currentMana;
  final int maxMana;
  final int level;
  final String classString;
  final Color hpColor;

  const CharacterVitalBars({
    super.key,
    required this.currentHp,
    required this.maxHp,
    required this.currentMana,
    required this.maxMana,
    required this.level,
    required this.classString,
    required this.hpColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // HP Row
        Row(
          children: [
            const Text('HP', style: TextStyle(
              color: DNFTheme.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            )),
            const SizedBox(width: 6),
            Text(
              '$currentHp/$maxHp',
              style: const TextStyle(
                color: DNFTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            Text(
              'Lv.$level $classString',
              style: const TextStyle(
                color: DNFTheme.textGold,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        StatBar(
          current: currentHp,
          max: maxHp,
          color: hpColor,
          height: 10,
        ),
        if (maxMana > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('MP', style: TextStyle(
                color: DNFTheme.accentBlue,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              )),
              const SizedBox(width: 6),
              Text(
                '$currentMana/$maxMana',
                style: const TextStyle(
                  color: DNFTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          StatBar(
            current: currentMana,
            max: maxMana,
            color: DNFTheme.manaColor,
            height: 8,
          ),
        ],
      ],
    );
  }
}