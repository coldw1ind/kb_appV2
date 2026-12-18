import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

class ShiftTimeDialog extends StatefulWidget {
  const ShiftTimeDialog({
    super.key,
    this.initialStart = '10:00',
    this.initialEnd = '18:00',
  });
  final String initialStart, initialEnd;
  @override
  State<ShiftTimeDialog> createState() => _ShiftTimeDialogState();
}

class _ShiftTimeDialogState extends State<ShiftTimeDialog> {
  late final start = TextEditingController(text: widget.initialStart);
  late final end = TextEditingController(text: widget.initialEnd);
  @override
  void dispose() {
    start.dispose();
    end.dispose();
    super.dispose();
  }

  void save() => Navigator.pop(context, {
    'start': start.text.trim(),
    'end': end.text.trim(),
  });
  Widget field(String label, TextEditingController controller) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          textAlign: TextAlign.center,
          textInputAction: controller == start
              ? TextInputAction.next
              : TextInputAction.done,
          onSubmitted: controller == end ? (_) => save() : null,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 23,
            fontWeight: FontWeight.w600,
            letterSpacing: .2,
          ),
          decoration: InputDecoration(
            isDense: true,
            semanticCounterText: label,
            fillColor: const Color(0x460f0b20),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 15,
              horizontal: 4,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0x25ffffff)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(32));
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      constraints: const BoxConstraints(maxWidth: 356),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: const Color(0x44ffffff)),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xf24b425f), Color(0xf52e293d)],
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 22,
                        color: AppColors.accentSoft,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Время смены',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -.5,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: field('Начало', start)),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 19,
                          horizontal: 8,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: AppColors.accentSoft,
                        ),
                      ),
                      Expanded(child: field('Конец', end)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: const Color(0x0dffffff),
                            side: const BorderSide(color: Color(0x38ffffff)),
                            foregroundColor: AppColors.text,
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Отмена'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 6,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                          onPressed: save,
                          child: const Text('Поставить'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
