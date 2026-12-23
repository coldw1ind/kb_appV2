import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';

Duration motion(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

/// Frosted surfaces share one quiet rim. Only floating controls blur the scene.
BoxDecoration glass(
  BuildContext context, {
  double radius = 24,
  bool floating = false,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: dark ? const Color(0x24ffffff) : const Color(0xecffffff),
    ),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark
          ? (floating
                ? const [Color(0xe3504667), Color(0xeb302940)]
                : const [Color(0xb24e4563), Color(0x993b334d)])
          : (floating
                ? const [Color(0xfaffffff), Color(0xe4f6efff)]
                : const [Color(0xfaffffff), Color(0xc9fffaff)]),
    ),
    boxShadow: [
      BoxShadow(
        color: Color(dark ? 0x160d091c : 0x0e513970),
        blurRadius: floating ? 24 : 16,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

class FloatingGlass extends StatelessWidget {
  const FloatingGlass({super.key, required this.child, this.radius = 32});
  final Widget child;
  final double radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: DecoratedBox(
        decoration: glass(context, radius: radius, floating: true),
        child: child,
      ),
    ),
  );
}

enum Gel { orange, iris, mint, clear }

/// A moving reflection with a softer lower lip. Material still owns taps, focus
/// and semantics. Popup anchors use the same surface with pointer feedback.
class LiquidPill extends StatefulWidget {
  const LiquidPill({
    super.key,
    required this.child,
    this.tone = Gel.orange,
    this.pressed = false,
    this.focused = false,
    this.interactive = true,
  });
  final Widget child;
  final Gel tone;
  final bool pressed, focused, interactive;
  @override
  State<LiquidPill> createState() => _LiquidPillState();
}

class _LiquidPillState extends State<LiquidPill> {
  double? hover;
  bool down = false;
  void release(PointerEvent e) {
    if (down) setState(() => down = false);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final press = down || widget.pressed;
    final lit = hover != null || widget.focused;
    final colors = switch (widget.tone) {
      Gel.orange => const [
        Color(0xffffb16d),
        Color(0xffff883c),
        Color(0xfffc7830),
      ],
      Gel.iris => const [
        Color(0xff7965ef),
        Color(0xff684fe2),
        Color(0xff563ad0),
      ],
      Gel.mint => const [
        Color(0xff118862),
        Color(0xff087954),
        Color(0xff046a50),
      ],
      Gel.clear =>
        dark
            ? const [Color(0x2ffffffF), Color(0x14e4d7ff), Color(0x20c7b4ff)]
            : const [Color(0xedffffff), Color(0x8cf5f0ff), Color(0xb4e4dcff)],
    };
    final clear = widget.tone == Gel.clear;
    final speed = motion(context, press ? 85 : 310);
    final surface = AnimatedContainer(
      duration: speed,
      curve: press ? Curves.easeOut : Curves.easeOutBack,
      transformAlignment: Alignment.center,
      transform: Matrix4.diagonal3Values(
        press ? 0.97 : 1,
        press
            ? 0.91
            : lit
            ? 1.025
            : 1,
        1,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(80),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          if (!clear)
            BoxShadow(
              color: colors[1].withValues(
                alpha: press
                    ? 0.07
                    : lit
                    ? 0.34
                    : .17,
              ),
              blurRadius: press
                  ? 4
                  : lit
                  ? 22
                  : 14,
              offset: Offset(0, press ? 1 : 4),
            ),
        ],
      ),
      child: AnimatedContainer(
        duration: motion(context, 190),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(80),
          gradient: RadialGradient(
            center: Alignment(press ? 0.48 : hover ?? -.52, -1.34),
            radius: 1.55,
            colors: [
              Colors.white.withValues(
                alpha: clear
                    ? 0.115
                    : lit
                    ? 0.37
                    : .22,
              ),
              const Color(0x00ffffff),
            ],
          ),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(80),
          border: Border.all(
            color: widget.focused
                ? Theme.of(context).colorScheme.onSurface
                : Colors.white.withValues(alpha: clear && dark ? 0.17 : .38),
            width: widget.focused ? 1.5 : 1,
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, .16, .71, 1],
            colors: [
              Colors.white.withValues(alpha: clear ? 0.12 : .29),
              const Color(0x00ffffff),
              const Color(0x00ffffff),
              Colors.white.withValues(alpha: clear ? 0.045 : .14),
            ],
          ),
        ),
        child: widget.child,
      ),
    );
    if (!widget.interactive) return surface;
    return MouseRegion(
      onHover: (e) {
        final width = context.size?.width ?? 0;
        if (width > 0) {
          setState(
            () => hover = (2 * e.localPosition.dx / width - 1).clamp(-1.0, 1.0),
          );
        }
      },
      onExit: (_) => setState(() => hover = null),
      child: Listener(
        onPointerDown: (_) => setState(() => down = true),
        onPointerUp: release,
        onPointerCancel: release,
        child: surface,
      ),
    );
  }
}

ButtonStyle gelButton({
  Gel tone = Gel.orange,
  double height = 46,
  String? family,
}) {
  final clear = tone == Gel.clear;
  return FilledButton.styleFrom(
    backgroundColor: Colors.transparent,
    foregroundColor: clear
        ? null
        : tone == Gel.orange
        ? const Color(0xff281f34)
        : Colors.white,
    minimumSize: Size(48, height),
    padding: const EdgeInsets.symmetric(horizontal: 19),
    textStyle: TextStyle(
      fontFamily: family,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
    shape: const StadiumBorder(),
    elevation: 0,
  ).copyWith(
    backgroundBuilder: (context, states, child) {
      if (states.contains(WidgetState.disabled)) {
        return child ?? const SizedBox.shrink();
      }
      return LiquidPill(
        tone: tone,
        pressed: states.contains(WidgetState.pressed),
        focused: states.contains(WidgetState.focused),
        child: child ?? const SizedBox.shrink(),
      );
    },
    side: const WidgetStatePropertyAll(BorderSide.none),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
  );
}

/// Entrance only. A changed key restarts the motion without keeping the old
/// page and its controllers alive for a second frame.
class Rise extends StatelessWidget {
  const Rise({
    super.key,
    required this.child,
    this.distance = 12,
    this.ms = 300,
  });
  final Widget child;
  final double distance;
  final int ms;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    duration: motion(context, ms),
    curve: Curves.easeOutCubic,
    tween: Tween(begin: 0, end: 1),
    child: child,
    builder: (c, x, child) => Transform.translate(
      offset: Offset(0, distance * (1 - x)),
      child: Opacity(opacity: .25 + .75 * x, child: child),
    ),
  );
}

class ClubTransitions extends PageTransitionsBuilder {
  const ClubTransitions();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final t = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: t,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(.035, .025),
          end: Offset.zero,
        ).animate(t),
        child: child,
      ),
    );
  }
}

const clubTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: ClubTransitions(),
    TargetPlatform.windows: ClubTransitions(),
    TargetPlatform.linux: ClubTransitions(),
    TargetPlatform.fuchsia: ClubTransitions(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  },
);
