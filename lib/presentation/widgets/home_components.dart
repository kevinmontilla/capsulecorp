import 'package:flutter/material.dart';

class StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color unitColor;

  const StatBox({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.unitColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final bgColor = isDark ? Colors.black.withOpacity(0.3) : theme.cardColor;
    final borderColor = isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.1);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
        boxShadow: [
           if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[600], fontSize: 10, letterSpacing: 1)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              Text(unit, style: TextStyle(color: unitColor, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

class ActionButton extends StatelessWidget {
  final String label;
  final String title;
  final IconData icon;
  final Color color;
  final bool isPrimary;
  final VoidCallback onTap;

  const ActionButton({
    super.key,
    required this.label,
    required this.title,
    required this.icon,
    required this.color,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.2), shape: BoxShape.circle),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color.withOpacity(0.5), size: 14),
          ],
        ),
      ),
    );
  }
}

class LargeActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color baseColor;
  final Color accentColor;
  final bool isFilled;
  final VoidCallback onTap;
  final double height;
  final double titleFontSize;

  const LargeActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.baseColor,
    required this.accentColor,
    required this.isFilled,
    required this.onTap,
    this.height = 100,
    this.titleFontSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: isFilled ? baseColor : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: isFilled 
            ? null 
            : Border(left: BorderSide(color: accentColor, width: 6)),
          boxShadow: [
            BoxShadow(
              color: isFilled ? baseColor.withOpacity(0.4) : Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Stack(
          children: [
            // Background decoration for filled card
            if (isFilled)
              Positioned(
                right: -20,
                bottom: -20,
                child: Icon(icon, size: 150, color: Colors.white.withOpacity(0.1)),
              ),
              
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Subtitle Badge/Text
                      Container(
                        padding: isFilled ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4) : EdgeInsets.zero,
                        decoration: isFilled ? BoxDecoration(color: Colors.black.withOpacity(0.1), borderRadius: BorderRadius.circular(4)) : null,
                        child: Text(
                          subtitle.toUpperCase(),
                          style: TextStyle(
                            color: isFilled ? Colors.black.withOpacity(0.6) : accentColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Main Title
                      Text(
                        title,
                        style: TextStyle(
                          color: isFilled ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color,
                          fontSize: titleFontSize,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  
                  // Right Icon
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFilled ? Colors.white.withOpacity(0.2) : Colors.transparent,
                      border: isFilled ? null : Border.all(color: accentColor.withOpacity(0.3)),
                    ),
                    child: Icon(icon, color: isFilled ? Colors.white : accentColor),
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
