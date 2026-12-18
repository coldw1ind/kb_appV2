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
  const ClubBanner(this.title, this.subtitle, {super.key, this.action});
  final String title, subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(19, 18, 12, 18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xff51436b), Color(0xff3d3451)],
      ),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.accent,
                    size: 15,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'КОНТАКТ БАР',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accentSoft,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.05,
                  letterSpacing: -.7,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.3,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Column(
          children: [
            ?action,
            Shaker(width: MediaQuery.sizeOf(context).width < 380 ? 82 : 108),
          ],
        ),
      ],
    ),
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
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(icon, color: AppColors.background, size: 23),
      ),
      const SizedBox(width: 11),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: AppColors.text,
          ),
        ),
      ),
    ],
  );
}
