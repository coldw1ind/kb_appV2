import '../theme/liquid.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class Shaker extends StatelessWidget {
  const Shaker({super.key, this.width = 120});
  final double width;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/shaker.png',
    width: width,
    height: width * .7,
    cacheWidth: 520,
    excludeFromSemantics: true,
  );
}

class ClubBanner extends StatelessWidget {
  const ClubBanner(
    this.title,
    this.subtitle, {
    super.key,
    this.action,
    this.openKnowledge,
  });
  final String title, subtitle;
  final Widget? action;
  final VoidCallback? openKnowledge;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      final dark = context.club.dark;
      final artWidth = (b.maxWidth * .45).clamp(98.0, 190.0);
      return DecoratedBox(
        decoration: glass(context, radius: 30).copyWith(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [
                    Color(0xe65e4d7b),
                    Color(0xc7493c62),
                    Color(0xe1734c56),
                  ]
                : const [
                    Color(0xeeefe6ff),
                    Color(0xeae3d5ff),
                    Color(0xedffd4b9),
                  ],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned(
                right: -artWidth * .33,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -.48,
                    child: Container(
                      width: artWidth * 1.53,
                      height: artWidth * .73,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(150),
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: .02),
                            Colors.white.withValues(alpha: .13),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: dark ? 0.17 : .5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 6,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: motion(context, 630),
                  curve: Curves.easeOutBack,
                  child: Shaker(width: artWidth),
                  builder: (c, t, child) => Transform.translate(
                    offset: Offset(0, 14 * (1 - t)),
                    child: Transform.rotate(angle: (t - 1) * .12, child: child),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(21, 22, artWidth * .99, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: b.maxWidth < 330 ? 22 : 25,
                        height: 1.08,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.95,
                        color: context.club.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.club.textMuted,
                      ),
                    ),
                    if (openKnowledge != null) ...[
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: openKnowledge,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'База знаний',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(LucideIcons.arrow_up_right, size: 17),
                          ],
                        ),
                      ),
                    ],
                    ?action,
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.label, this.icon, {super.key});
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: context.club.accentSoft.withValues(alpha: .13),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(icon, color: context.club.accentSoft, size: 22),
      ),
      const SizedBox(width: 11),
      Flexible(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: context.club.text,
          ),
        ),
      ),
    ],
  );
}
