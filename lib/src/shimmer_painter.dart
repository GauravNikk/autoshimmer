import 'package:flutter/widgets.dart';

import 'auto_shimmer_direction.dart';
import 'shimmer_shape.dart';

/// Paints cached [ShimmerShape] placeholders with an animated shimmer gradient.
///
/// Listens directly to [animation] via `repaint` so animation frames do not
/// trigger widget rebuilds.
class ShimmerPainter extends CustomPainter {
  /// Creates a [ShimmerPainter].
  ShimmerPainter({
    required this.shapes,
    required this.animation,
    required this.baseColor,
    required this.highlightColor,
    required this.borderRadius,
    required this.direction,
    required this.textDirection,
    required this.reduceMotion,
    this.colors,
    this.stops,
  }) : super(repaint: animation);

  /// The cached shapes to draw.
  final List<ShimmerShape> shapes;

  /// Driving animation with normalized progress in `[0.0, 1.0]`.
  final Animation<double> animation;

  /// The base placeholder fill color.
  final Color baseColor;

  /// The highlight sweep color.
  final Color highlightColor;

  /// Optional custom gradient color list overriding [baseColor] and
  /// [highlightColor].
  final List<Color>? colors;

  /// Optional gradient stops corresponding to [colors].
  final List<double>? stops;

  /// Default border radius applied to rectangular shapes without an explicit radius.
  final BorderRadiusGeometry borderRadius;

  /// Sweep direction or pattern of the highlight band.
  final AutoShimmerDirection direction;

  /// Text direction used to resolve [BorderRadiusGeometry].
  final TextDirection textDirection;

  /// When true, renders static base-colored blocks without moving highlights.
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || shapes.isEmpty) {
      return;
    }

    final Paint paint = Paint()..style = PaintingStyle.fill;
    final bool hasCustomColors = colors != null && colors!.length >= 2;

    if (reduceMotion) {
      paint.color = hasCustomColors ? colors!.first : baseColor;
    } else {
      final Gradient gradient = _buildGradient(animation.value);
      paint.shader = gradient.createShader(Offset.zero & size);
    }

    final BorderRadius resolvedDefaultRadius = borderRadius.resolve(
      textDirection,
    );

    for (final ShimmerShape shape in shapes) {
      if (shape.rect.isEmpty) {
        continue;
      }

      if (shape.isCircle) {
        canvas.drawOval(shape.rect, paint);
      } else {
        final BorderRadius radius =
            shape.borderRadius?.resolve(textDirection) ?? resolvedDefaultRadius;
        canvas.drawRRect(radius.toRRect(shape.rect), paint);
      }
    }
  }

  Gradient _buildGradient(double progress) {
    final bool hasCustomColors = colors != null && colors!.length >= 2;
    final List<Color> linearColors = hasCustomColors
        ? colors!
        : <Color>[baseColor, highlightColor, baseColor];
    final List<double>? linearStops = hasCustomColors
        ? (stops != null && stops!.length == linearColors.length ? stops : null)
        : const <double>[0.0, 0.5, 1.0];

    if (direction == AutoShimmerDirection.centerExplode) {
      final double p = -0.3 + (progress * 1.6);
      final double s1 = (p - 0.3).clamp(0.0, 1.0);
      final double s3 = (p + 0.3).clamp(0.0, 1.0);

      if (!hasCustomColors) {
        final double s2 = p.clamp(0.0, 1.0);
        return RadialGradient(
          center: Alignment.center,
          radius: 1.35,
          colors: <Color>[
            baseColor,
            baseColor,
            highlightColor,
            baseColor,
            baseColor,
          ],
          stops: <double>[0.0, s1, s2, s3, 1.0],
          tileMode: TileMode.clamp,
        );
      }

      final Color edgeColor = linearColors.first;
      final List<Color> radialColors = <Color>[
        edgeColor,
        ...linearColors,
        edgeColor,
      ];
      final List<double> radialStops = <double>[
        0.0,
        for (int i = 0; i < linearColors.length; i++)
          s1 + ((s3 - s1) * (i / (linearColors.length - 1))),
        1.0,
      ];
      return RadialGradient(
        center: Alignment.center,
        radius: 1.35,
        colors: radialColors,
        stops: radialStops,
        tileMode: TileMode.clamp,
      );
    }

    final Alignment begin;
    final Alignment end;

    switch (direction) {
      case AutoShimmerDirection.ltr:
        final double center = -1.6 + (progress * 3.2);
        begin = Alignment(center - 0.65, -0.2);
        end = Alignment(center + 0.65, 0.2);
      case AutoShimmerDirection.rtl:
        final double center = 1.6 - (progress * 3.2);
        begin = Alignment(center + 0.65, -0.2);
        end = Alignment(center - 0.65, 0.2);
      case AutoShimmerDirection.ttb:
        final double center = -1.6 + (progress * 3.2);
        begin = Alignment(-0.2, center - 0.65);
        end = Alignment(0.2, center + 0.65);
      case AutoShimmerDirection.btt:
        final double center = 1.6 - (progress * 3.2);
        begin = Alignment(-0.2, center + 0.65);
        end = Alignment(0.2, center - 0.65);
      case AutoShimmerDirection.diagonal:
        final double center = -1.6 + (progress * 3.2);
        begin = Alignment(center - 0.65, center - 0.65);
        end = Alignment(center + 0.65, center + 0.65);
      case AutoShimmerDirection.diagonalReverse:
        final double center = -1.6 + (progress * 3.2);
        begin = Alignment(-(center - 0.65), center - 0.65);
        end = Alignment(-(center + 0.65), center + 0.65);
      case AutoShimmerDirection.centerExplode:
        throw StateError('Handled above');
    }

    return LinearGradient(
      begin: begin,
      end: end,
      colors: linearColors,
      stops: linearStops,
      tileMode: TileMode.clamp,
    );
  }

  @override
  bool shouldRepaint(covariant ShimmerPainter oldDelegate) {
    return oldDelegate.animation != animation ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.colors != colors ||
        oldDelegate.stops != stops ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.direction != direction ||
        oldDelegate.textDirection != textDirection ||
        oldDelegate.reduceMotion != reduceMotion ||
        oldDelegate.shapes != shapes;
  }
}
