import 'package:flutter/material.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_colors.dart';

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Enter your email';
  if (!_emailPattern.hasMatch(email)) return 'Enter a valid email address';
  return null;
}

class BrandMark extends StatelessWidget {
  final double size;

  const BrandMark({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          'assets/images/brand_mark.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            color: c.accent,
            child: Text(
              'S',
              style: TextStyle(
                fontSize: size * 0.5,
                fontWeight: FontWeight.w800,
                color: c.onAccent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthPage extends StatelessWidget {
  final bool busy;
  final IconData closeIcon;
  final String closeTooltip;
  final bool? closeResult;
  final List<Widget> children;

  const AuthPage({
    super.key,
    required this.busy,
    required this.children,
    this.closeIcon = Icons.close,
    this.closeTooltip = 'Close',
    this.closeResult,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: closeTooltip,
                        icon: Icon(closeIcon, color: c.ink),
                        onPressed: busy
                            ? null
                            : () => Navigator.of(context).pop(closeResult),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const BrandMark(size: 44),
                        const SizedBox(width: 12),
                        Text(
                          AppInfo.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 36),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(fontSize: 15, height: 1.4, color: c.muted),
        ),
        const SizedBox(height: 28),
      ],
    );
  }
}

class AuthErrorBox extends StatelessWidget {
  final String? message;

  const AuthErrorBox({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      width: double.infinity,
      child: message == null
          ? const SizedBox(height: 20)
          : Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: c.danger),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    message!,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: c.danger,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class AuthSubmitButton extends StatelessWidget {
  final String label;
  final String busyLabel;
  final bool busy;
  final bool showArrow;
  final VoidCallback? onPressed;

  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.busyLabel,
    required this.busy,
    required this.onPressed,
    this.showArrow = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        disabledBackgroundColor: c.accent,
        disabledForegroundColor: c.onAccent,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
      child: busy
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.onAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Text(busyLabel),
              ],
            )
          : showArrow
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward, size: 18),
              ],
            )
          : Text(label),
    );
  }
}

class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(child: Divider(height: 1, color: c.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('or', style: TextStyle(fontSize: 13, color: c.faint)),
        ),
        Expanded(child: Divider(height: 1, color: c.border)),
      ],
    );
  }
}

class AuthTabSwitch extends StatelessWidget {
  final List<String> labels;
  final int index;
  final bool enabled;
  final ValueChanged<int> onChanged;

  const AuthTabSwitch({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.field,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: enabled ? () => onChanged(i) : null,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == index ? c.surface : Colors.transparent,
                      border: Border.all(
                        color: i == index ? c.border : Colors.transparent,
                      ),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: i == index
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: i == index ? c.ink : c.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GoogleButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool busy;
  final String label;

  const GoogleButton({
    super.key,
    required this.onPressed,
    this.busy = false,
    this.label = 'Continue with Google',
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? const Color(0xFF131314) : const Color(0xFFFFFFFF);
    final stroke = dark ? const Color(0xFF8E918F) : const Color(0xFF747775);
    final text = dark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F);

    return OutlinedButton(
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: text,
        disabledBackgroundColor: fill,
        disabledForegroundColor: text,
        side: BorderSide(color: stroke),
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
      ),
      child: busy
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: text),
                ),
                const SizedBox(width: 12),
                const Text('Signing in...'),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _GoogleG(),
                const SizedBox(width: 10),
                Text(label),
              ],
            ),
    );
  }
}

class _GoogleG extends StatelessWidget {
  const _GoogleG();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Image.asset(
        'assets/images/google_g.png',
        width: 20,
        height: 20,
        errorBuilder: (_, _, _) => Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF9AA0A6)),
          ),
          child: const Text(
            'G',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5F6368),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Tone { field, track, surface, accent, highlight }

class _TileSpec {
  final double left;
  final double top;
  final double width;
  final double height;
  final _Tone tone;
  final IconData icon;
  final String? badge;
  final String? chip;

  const _TileSpec({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.tone,
    required this.icon,
    this.badge,
    this.chip,
  });
}

const List<_TileSpec> _mosaicTiles = [
  _TileSpec(
    left: -16,
    top: 6,
    width: 104,
    height: 122,
    tone: _Tone.field,
    icon: Icons.smartphone_outlined,
  ),
  _TileSpec(
    left: -16,
    top: 138,
    width: 104,
    height: 120,
    tone: _Tone.accent,
    icon: Icons.headphones_outlined,
  ),
  _TileSpec(
    left: 98,
    top: -28,
    width: 112,
    height: 96,
    tone: _Tone.track,
    icon: Icons.chair_outlined,
  ),
  _TileSpec(
    left: 98,
    top: 78,
    width: 112,
    height: 150,
    tone: _Tone.surface,
    icon: Icons.checkroom_outlined,
    badge: '20% off',
  ),
  _TileSpec(
    left: 220,
    top: 10,
    width: 112,
    height: 128,
    tone: _Tone.highlight,
    icon: Icons.watch_outlined,
  ),
  _TileSpec(
    left: 220,
    top: 148,
    width: 112,
    height: 110,
    tone: _Tone.field,
    icon: Icons.sports_tennis_outlined,
    chip: 'Free shipping',
  ),
];

const List<_TileSpec> _stripTiles = [
  _TileSpec(
    left: -22,
    top: 16,
    width: 84,
    height: 90,
    tone: _Tone.field,
    icon: Icons.smartphone_outlined,
  ),
  _TileSpec(
    left: 72,
    top: 16,
    width: 84,
    height: 90,
    tone: _Tone.track,
    icon: Icons.chair_outlined,
  ),
  _TileSpec(
    left: 166,
    top: 16,
    width: 84,
    height: 90,
    tone: _Tone.accent,
    icon: Icons.checkroom_outlined,
  ),
  _TileSpec(
    left: 260,
    top: 16,
    width: 84,
    height: 90,
    tone: _Tone.field,
    icon: Icons.headphones_outlined,
  ),
];

class TileMosaic extends StatelessWidget {
  final double width;

  const TileMosaic({super.key, required this.width});

  @override
  Widget build(BuildContext context) =>
      _TileLayer(width: width, designHeight: 240, tiles: _mosaicTiles);
}

class TileStrip extends StatelessWidget {
  final double width;

  const TileStrip({super.key, required this.width});

  @override
  Widget build(BuildContext context) => _TileLayer(
    width: width,
    designHeight: 84,
    tiles: _stripTiles,
    iconSize: 26,
  );
}

class _TileLayer extends StatelessWidget {
  static const double _designWidth = 316;

  final double width;
  final double designHeight;
  final List<_TileSpec> tiles;
  final double iconSize;

  const _TileLayer({
    required this.width,
    required this.designHeight,
    required this.tiles,
    this.iconSize = 34,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = width / _designWidth;

    Color fillOf(_Tone tone) {
      switch (tone) {
        case _Tone.field:
          return c.field;
        case _Tone.track:
          return c.track;
        case _Tone.surface:
          return c.surface;
        case _Tone.accent:
          return c.accent;
        case _Tone.highlight:
          return c.highlight;
      }
    }

    Color iconOf(_Tone tone) =>
        (tone == _Tone.accent || tone == _Tone.highlight)
        ? c.onAccent
        : c.accentFg;

    Widget tile(_TileSpec t) {
      return Container(
        decoration: BoxDecoration(
          color: fillOf(t.tone),
          borderRadius: BorderRadius.circular(14 * s),
          border: t.tone == _Tone.surface ? Border.all(color: c.border) : null,
        ),
        child: Stack(
          children: [
            Center(
              child: Icon(t.icon, size: iconSize * s, color: iconOf(t.tone)),
            ),
            if (t.badge != null)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: c.accent,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    t.badge!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: c.onAccent,
                    ),
                  ),
                ),
              ),
            if (t.chip != null)
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.border),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    t.chip!,
                    style: TextStyle(fontSize: 11, color: c.ink),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: designHeight * s,
        child: Stack(
          children: [
            for (final t in tiles)
              Positioned(
                left: t.left * s,
                top: t.top * s,
                width: t.width * s,
                height: t.height * s,
                child: tile(t),
              ),
          ],
        ),
      ),
    );
  }
}
