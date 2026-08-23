import 'package:flutter/material.dart';

class StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color unitColor;
  final VoidCallback? onTap;

  const StatBox({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.unitColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final bgColor = isDark ? Colors.black.withOpacity(0.3) : theme.cardColor;
    final borderColor = isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.1);

    Widget container = Container(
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

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: container,
      );
    }
    return container;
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
    this.height = 115,
    this.titleFontSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: height,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isFilled ? baseColor : null,
          gradient: isFilled 
            ? null 
            : RadialGradient(
                center: Alignment.center,
                radius: 1.2,
                colors: [
                  Theme.of(context).brightness == Brightness.dark 
                      ? Colors.grey[800]! 
                      : Colors.white,
                  Theme.of(context).cardColor,
                ]
              ),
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
          clipBehavior: Clip.none,
          children: [
            // Background decoration for filled card
            if (isFilled)
              Positioned(
                right: -20,
                top: -30,
                bottom: -30,
                child: Center(
                  child: Icon(icon, size: 150, color: Colors.white.withOpacity(0.15)),
                ),
              ),
              
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isFilled ? 16 : 12, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Subtitle Badge/Text
                        Container(
                          padding: isFilled ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4) : EdgeInsets.zero,
                          decoration: isFilled ? BoxDecoration(color: Colors.black.withOpacity(0.1), borderRadius: BorderRadius.circular(4)) : null,
                          child: Text(
                            subtitle.toUpperCase(),
                            style: TextStyle(
                              color: isFilled ? Colors.black.withOpacity(0.6) : accentColor,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                              height: 1.1,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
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
                            height: 1.1,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(width: isFilled ? 8 : 4),
                  
                  // Right Icon
                  Container(
                    width: isFilled ? 48 : 36, height: isFilled ? 48 : 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFilled ? Colors.white.withOpacity(0.2) : Colors.transparent,
                      border: isFilled ? null : Border.all(color: accentColor.withOpacity(0.3)),
                    ),
                    child: Icon(icon, color: isFilled ? Colors.white : accentColor, size: isFilled ? 24 : 18),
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
