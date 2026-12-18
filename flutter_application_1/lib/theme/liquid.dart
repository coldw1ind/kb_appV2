import 'package:flutter/material.dart';

// The Material button keeps its hit area, focus and keyboard semantics.
Widget liquidSurface(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) {
  final down = states.contains(WidgetState.pressed);
  final active =
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.focused);
  if (states.contains(WidgetState.disabled)) {
    return child ?? const SizedBox.shrink();
  }
  final time = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: down ? 100 : 320);
  return AnimatedContainer(
    duration: time,
    curve: Curves.easeOutCubic,
    transformAlignment: Alignment.center,
    transform: Matrix4.diagonal3Values(down ? 0.966 : 1, down ? 0.91 : 1, 1),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(80),
      border: Border.all(
        color: states.contains(WidgetState.focused)
            ? Colors.white
            : const Color(0x99ffe5cb),
      ),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: down
            ? const [Color(0xffff984e), Color(0xffff772e)]
            : const [Color(0xffffb36f), Color(0xffff8636), Color(0xffff9756)],
      ),
      boxShadow: [
        BoxShadow(
          color: Color(active ? 0x4dff8031 : 0x26ff8031),
          blurRadius: down ? 3 : 14,
          offset: Offset(0, down ? 1 : 5),
        ),
      ],
    ),
    child: AnimatedContainer(
      duration: time,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(80),
        gradient: RadialGradient(
          center: Alignment(
            down
                ? 0.72
                : active
                ? 0.25
                : -.55,
            -1.15,
          ),
          radius: 1.55,
          colors: const [Color(0x99fff7df), Color(0x00fff7df)],
        ),
      ),
      child: child,
    ),
  );
}
