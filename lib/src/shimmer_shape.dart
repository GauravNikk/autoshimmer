import 'package:flutter/widgets.dart';

/// Represents a measured leaf placeholder shape relative to an [AutoShimmerItem].
@immutable
class ShimmerShape {
  /// Creates a [ShimmerShape] with the given [rect] and shape metadata.
  const ShimmerShape({
    required this.rect,
    this.isCircle = false,
    this.borderRadius,
  });

  /// The bounding rectangle relative to the shimmer container's origin.
  final Rect rect;

  /// Whether this shape should be painted as an oval/circle (e.g., an avatar).
  final bool isCircle;

  /// An optional explicit border radius captured from the widget's decoration
  /// or clip, overriding the default shimmer border radius.
  final BorderRadiusGeometry? borderRadius;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShimmerShape &&
          runtimeType == other.runtimeType &&
          rect == other.rect &&
          isCircle == other.isCircle &&
          borderRadius == other.borderRadius;

  @override
  int get hashCode => Object.hash(rect, isCircle, borderRadius);
}
