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
          style: TextStyle(color: context.club.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          textAlign: TextAlign.center,
          textInputAction: controller == start
              ? TextInputAction.next
              : TextInputAction.done,
          onSubmitted: controller == end ? (_) => save() : null,
          style: TextStyle(
            color: context.club.text,
            fontSize: 23,
            fontWeight: FontWeight.w600,
            letterSpacing: .2,
          ),
          decoration: InputDecoration(
            isDense: true,
            semanticCounterText: label,
            fillColor: context.club.dark ? const Color(0x460f0b20) : context.club.surface,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 15,
              horizontal: 4,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: context.club.line),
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
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: context.club.dark ? const [Color(0xf24b425f), Color(0xf52e293d)] : const [Color(0xfffcf8ff),Color(0xffeee4fa)],
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 22,
                        color: context.club.accentSoft,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Время смены',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -.5,
                            color: context.club.text,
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
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 19,
                          horizontal: 8,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: context.club.accentSoft,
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
                            foregroundColor: context.club.text,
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
