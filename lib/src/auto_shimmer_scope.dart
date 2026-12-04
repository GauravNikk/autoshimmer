import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'auto_shimmer_direction.dart';

/// Shared shimmer configuration and animation clock provided by [AutoShimmerScope].
@immutable
class AutoShimmerScopeData {
  /// Creates an [AutoShimmerScopeData].
  const AutoShimmerScopeData({
    required this.animation,
    this.isLoading = true,
    this.baseColor,
    this.highlightColor,
    this.colors,
    this.stops,
    this.period,
    this.borderRadius,
    this.direction,
    this.shimmerEnabled,
    this.splitMultiLineText,
    this.detectCircularShapes,
    this.respectReduceMotion,
    this.excludeSemantics,
    this.cacheShapes,
  });

  /// Shared normalized animation driving shimmer sweeps for descendant items.
  final Animation<double> animation;

  /// Default loading flag inherited by descendant [AutoShimmerItem]s when
  /// they omit `isLoading`.
  final bool isLoading;

  /// Optional default base color inherited by descendant [AutoShimmerItem]s.
  final Color? baseColor;

  /// Optional default highlight color inherited by descendant [AutoShimmerItem]s.
  final Color? highlightColor;

  /// Optional custom gradient color list inherited by descendant items.
  final List<Color>? colors;

  /// Optional gradient stops corresponding to [colors].
  final List<double>? stops;

  /// Optional default sweep period inherited by descendant items.
  final Duration? period;

  /// Optional default border radius inherited by descendant [AutoShimmerItem]s.
  final BorderRadiusGeometry? borderRadius;

  /// Optional default sweep direction inherited by descendant [AutoShimmerItem]s.
  final AutoShimmerDirection? direction;

  /// Optional toggle to animate the highlight sweep (`true`) or paint static
  /// placeholders (`false`).
  final bool? shimmerEnabled;

  /// Optional toggle for splitting multi-line text into separate shimmer bars.
  final bool? splitMultiLineText;

  /// Optional toggle for rendering circular avatars/ovals as circles.
  final bool? detectCircularShapes;

  /// Optional toggle for respecting system reduced-motion accessibility settings.
  final bool? respectReduceMotion;

  /// Optional toggle for excluding hidden placeholder semantics.
  final bool? excludeSemantics;

  /// Optional toggle for caching measured shapes across animation frames.
  final bool? cacheShapes;
}

/// Coordinates a single shimmer [AnimationController] and optional defaults
/// across multiple descendant [AutoShimmerItem] widgets.
class AutoShimmerScope extends StatefulWidget {
  /// Creates an [AutoShimmerScope].
  const AutoShimmerScope({
    super.key,
    required this.child,
    this.isLoading = true,
    this.period = const Duration(milliseconds: 1500),
    this.baseColor,
    this.highlightColor,
    this.colors,
    this.stops,
    this.borderRadius,
    this.direction,
    this.shimmerEnabled = true,
    this.splitMultiLineText = true,
    this.detectCircularShapes = true,
    this.respectReduceMotion = true,
    this.excludeSemantics = true,
    this.cacheShapes = true,
  });

  /// The subtree containing [AutoShimmerItem] widgets.
  final Widget child;

  /// Whether descendant shimmer items and animations are loading.
  final bool isLoading;

  /// Duration of one full shimmer sweep cycle.
  final Duration period;

  /// Optional default base placeholder color for descendant items.
  final Color? baseColor;

  /// Optional default highlight sweep color for descendant items.
  final Color? highlightColor;

  /// Optional custom gradient colors overriding [baseColor] and [highlightColor].
  final List<Color>? colors;

  /// Optional gradient stops corresponding to [colors].
  final List<double>? stops;

  /// Optional default border radius for descendant items.
  final BorderRadiusGeometry? borderRadius;

  /// Optional default sweep direction for descendant items.
  final AutoShimmerDirection? direction;

  /// Whether to animate the shimmer highlight sweep. When `false`, renders
  /// static base-colored shapes.
  final bool shimmerEnabled;

  /// Whether multi-line text is split into per-line shimmer bars.
  final bool splitMultiLineText;

  /// Whether circular widgets (`CircleAvatar`, `ClipOval`, circular
  /// `BoxDecoration`) are painted as circles.
  final bool detectCircularShapes;

  /// Whether to pause shimmer sweep when `MediaQuery.disableAnimations` is true.
  final bool respectReduceMotion;

  /// Whether to hide placeholder child semantics from screen readers.
  final bool excludeSemantics;

  /// Whether to cache measured shapes across animation frames.
  final bool cacheShapes;

  /// Returns the nearest [AutoShimmerScopeData] above [context], if any.
  static AutoShimmerScopeData? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_InheritedAutoShimmerScope>()
        ?.data;
  }

  @override
  State<AutoShimmerScope> createState() => _AutoShimmerScopeState();
}

class _AutoShimmerScopeState extends State<AutoShimmerScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.period);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant AutoShimmerScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) {
      _controller.duration = widget.period;
    }
    _syncAnimationState();
  }

  void _syncAnimationState() {
    final bool disableAnimations =
        widget.respectReduceMotion &&
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (widget.isLoading && widget.shimmerEnabled && !disableAnimations) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _InheritedAutoShimmerScope(
      data: AutoShimmerScopeData(
        animation: _controller,
        isLoading: widget.isLoading,
        baseColor: widget.baseColor,
        highlightColor: widget.highlightColor,
        colors: widget.colors,
        stops: widget.stops,
        period: widget.period,
        borderRadius: widget.borderRadius,
        direction: widget.direction,
        shimmerEnabled: widget.shimmerEnabled,
        splitMultiLineText: widget.splitMultiLineText,
        detectCircularShapes: widget.detectCircularShapes,
        respectReduceMotion: widget.respectReduceMotion,
        excludeSemantics: widget.excludeSemantics,
        cacheShapes: widget.cacheShapes,
      ),
      child: widget.child,
    );
  }
}

class _InheritedAutoShimmerScope extends InheritedWidget {
  const _InheritedAutoShimmerScope({required this.data, required super.child});

  final AutoShimmerScopeData data;

  @override
  bool updateShouldNotify(covariant _InheritedAutoShimmerScope oldWidget) {
    return oldWidget.data.animation != data.animation ||
        oldWidget.data.isLoading != data.isLoading ||
        oldWidget.data.baseColor != data.baseColor ||
        oldWidget.data.highlightColor != data.highlightColor ||
        !listEquals(oldWidget.data.colors, data.colors) ||
        !listEquals(oldWidget.data.stops, data.stops) ||
        oldWidget.data.period != data.period ||
        oldWidget.data.borderRadius != data.borderRadius ||
        oldWidget.data.direction != data.direction ||
        oldWidget.data.shimmerEnabled != data.shimmerEnabled ||
        oldWidget.data.splitMultiLineText != data.splitMultiLineText ||
        oldWidget.data.detectCircularShapes != data.detectCircularShapes ||
        oldWidget.data.respectReduceMotion != data.respectReduceMotion ||
        oldWidget.data.excludeSemantics != data.excludeSemantics ||
        oldWidget.data.cacheShapes != data.cacheShapes;
  }
}
