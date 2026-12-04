import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'auto_shimmer_direction.dart';
import 'auto_shimmer_scope.dart';
import 'shimmer_collector.dart';
import 'shimmer_painter.dart';
import 'shimmer_shape.dart';

/// Wraps an optional [child] widget and automatically renders an animated
/// shimmer skeleton matching its laid-out leaf geometry while loading.
///
/// Every parameter and feature is optional and falls back to the nearest
/// [AutoShimmerScope] or sensible defaults.
class AutoShimmerItem extends StatefulWidget {
  /// Creates an [AutoShimmerItem].
  const AutoShimmerItem({
    super.key,
    this.isLoading,
    this.child,
    this.placeholderBuilder,
    this.baseColor,
    this.highlightColor,
    this.colors,
    this.stops,
    this.period,
    this.borderRadius,
    this.direction,
    this.transitionDuration,
    this.semanticLabel,
    this.shimmerEnabled,
    this.splitMultiLineText,
    this.detectCircularShapes,
    this.respectReduceMotion,
    this.excludeSemantics,
    this.cacheShapes,
    this.ignorePointer,
  });

  /// Whether to show the automatically measured shimmer skeleton instead of
  /// [child].
  ///
  /// When omitted, inherits from the nearest [AutoShimmerScope.isLoading] or
  /// defaults to `true`.
  final bool? isLoading;

  /// The real widget rendered when loading finishes, and measured for skeleton
  /// shapes while loading (unless [placeholderBuilder] is provided).
  ///
  /// Defaults to an empty [SizedBox.shrink] when omitted.
  final Widget? child;

  /// Optional builder used only while loading to supply realistic sample text
  /// or layout bounds before real data arrives.
  final WidgetBuilder? placeholderBuilder;

  /// Base fill color for the shimmer blocks.
  ///
  /// Defaults to a theme-aware grey derived from [ThemeData.brightness] (or
  /// the enclosing [AutoShimmerScope.baseColor]).
  final Color? baseColor;

  /// Moving highlight color for the shimmer sweep.
  ///
  /// Defaults to a theme-aware highlight derived from [ThemeData.brightness]
  /// (or the enclosing [AutoShimmerScope.highlightColor]).
  final Color? highlightColor;

  /// Optional custom gradient color list overriding [baseColor] and
  /// [highlightColor]. Falls back to [AutoShimmerScope.colors].
  final List<Color>? colors;

  /// Optional gradient stops corresponding to [colors]. Falls back to
  /// [AutoShimmerScope.stops].
  final List<double>? stops;

  /// Sweep duration when this item manages its own animation controller
  /// outside an [AutoShimmerScope]. Defaults to `1500ms`.
  final Duration? period;

  /// Default border radius for rectangular shimmer blocks.
  ///
  /// Falls back to [AutoShimmerScope.borderRadius] or
  /// `BorderRadius.all(Radius.circular(8))`.
  final BorderRadiusGeometry? borderRadius;

  /// Direction of the shimmer sweep gradient.
  ///
  /// Falls back to [AutoShimmerScope.direction] or [AutoShimmerDirection.ltr].
  final AutoShimmerDirection? direction;

  /// Optional fade transition duration when switching between loading and
  /// loaded states. Defaults to [Duration.zero].
  final Duration? transitionDuration;

  /// Optional accessibility label announced while loading.
  final String? semanticLabel;

  /// Whether to animate the highlight sweep (`true`) or paint static
  /// placeholders (`false`). Defaults to `true`.
  final bool? shimmerEnabled;

  /// Whether multi-line text is split into separate per-line shimmer bars.
  /// Defaults to `true`.
  final bool? splitMultiLineText;

  /// Whether circular widgets (`CircleAvatar`, `ClipOval`, circular
  /// `BoxDecoration`) are rendered as circles. Defaults to `true`.
  final bool? detectCircularShapes;

  /// Whether to disable the moving sweep when the system prefers reduced
  /// motion (`MediaQuery.disableAnimations`). Defaults to `true`.
  final bool? respectReduceMotion;

  /// Whether to exclude hidden skeleton child semantics from screen readers.
  /// Defaults to `true`.
  final bool? excludeSemantics;

  /// Whether to cache measured shapes across animation frames and only
  /// re-measure on layout/structure changes. Defaults to `true`.
  final bool? cacheShapes;

  /// Whether pointer events on the hidden skeleton child are ignored.
  /// Defaults to `true`.
  final bool? ignorePointer;

  @override
  State<AutoShimmerItem> createState() => _AutoShimmerItemState();
}

class _AutoShimmerItemState extends State<AutoShimmerItem>
    with TickerProviderStateMixin {
  final GlobalKey _contentKey = GlobalKey();

  AnimationController? _ownController;
  List<ShimmerShape> _cachedShapes = const <ShimmerShape>[];
  BoxConstraints? _lastConstraints;
  Size? _lastMeasuredSize;
  bool _needsMeasurement = true;
  bool _measurementScheduled = false;
  bool _wasLoading = true;

  bool _resolveIsLoading(AutoShimmerScopeData? scope) {
    return widget.isLoading ?? scope?.isLoading ?? true;
  }

  Duration _resolvePeriod(AutoShimmerScopeData? scope) {
    return widget.period ?? scope?.period ?? const Duration(milliseconds: 1500);
  }

  bool _resolveShimmerEnabled(AutoShimmerScopeData? scope) {
    return widget.shimmerEnabled ?? scope?.shimmerEnabled ?? true;
  }

  bool _resolveSplitMultiLineText(AutoShimmerScopeData? scope) {
    return widget.splitMultiLineText ?? scope?.splitMultiLineText ?? true;
  }

  bool _resolveDetectCircularShapes(AutoShimmerScopeData? scope) {
    return widget.detectCircularShapes ?? scope?.detectCircularShapes ?? true;
  }

  bool _resolveRespectReduceMotion(AutoShimmerScopeData? scope) {
    return widget.respectReduceMotion ?? scope?.respectReduceMotion ?? true;
  }

  bool _resolveExcludeSemantics(AutoShimmerScopeData? scope) {
    return widget.excludeSemantics ?? scope?.excludeSemantics ?? true;
  }

  bool _resolveCacheShapes(AutoShimmerScopeData? scope) {
    return widget.cacheShapes ?? scope?.cacheShapes ?? true;
  }

  @override
  void initState() {
    super.initState();
    _wasLoading = widget.isLoading ?? true;
    _needsMeasurement = _wasLoading;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AutoShimmerScopeData? scope = AutoShimmerScope.maybeOf(context);
    final bool isLoading = _resolveIsLoading(scope);
    if (isLoading && !_wasLoading) {
      _needsMeasurement = true;
    }
    _wasLoading = isLoading;
    _syncController(scope);
  }

  @override
  void didUpdateWidget(covariant AutoShimmerItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    final AutoShimmerScopeData? scope = AutoShimmerScope.maybeOf(context);
    final bool isLoading = _resolveIsLoading(scope);

    if (_ownController != null) {
      final Duration resolvedPeriod = _resolvePeriod(scope);
      if (_ownController!.duration != resolvedPeriod) {
        _ownController!.duration = resolvedPeriod;
      }
    }

    if (isLoading && !_wasLoading) {
      _needsMeasurement = true;
    } else if (isLoading &&
        (oldWidget.child != widget.child ||
            oldWidget.placeholderBuilder != widget.placeholderBuilder ||
            oldWidget.splitMultiLineText != widget.splitMultiLineText ||
            oldWidget.detectCircularShapes != widget.detectCircularShapes)) {
      _needsMeasurement = true;
    } else if (!isLoading && _wasLoading) {
      _needsMeasurement = false;
    }

    _wasLoading = isLoading;
    _syncController(scope);
  }

  void _syncController(AutoShimmerScopeData? scope) {
    final bool isLoading = _resolveIsLoading(scope);
    final bool shimmerEnabled = _resolveShimmerEnabled(scope);
    final bool respectReduceMotion = _resolveRespectReduceMotion(scope);
    final bool systemReduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bool disableMotion =
        !shimmerEnabled || (respectReduceMotion && systemReduceMotion);

    if (scope != null) {
      _ownController?.dispose();
      _ownController = null;
      return;
    }

    _ownController ??= AnimationController(
      vsync: this,
      duration: _resolvePeriod(scope),
    );

    if (isLoading && !disableMotion) {
      if (!_ownController!.isAnimating) {
        _ownController!.repeat();
      }
    } else {
      if (_ownController!.isAnimating) {
        _ownController!.stop();
      }
    }
  }

  void _scheduleMeasurement(AutoShimmerScopeData? scope) {
    if (!_resolveIsLoading(scope) || _measurementScheduled) {
      return;
    }
    _measurementScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementScheduled = false;
      if (!mounted) {
        return;
      }
      final AutoShimmerScopeData? currentScope = AutoShimmerScope.maybeOf(
        context,
      );
      if (!_resolveIsLoading(currentScope)) {
        return;
      }
      _performMeasurement(currentScope);
    });
  }

  void _performMeasurement(AutoShimmerScopeData? scope) {
    final BuildContext? measureContext = _contentKey.currentContext;
    if (measureContext == null) {
      return;
    }

    final RenderObject? rootRenderObject = measureContext.findRenderObject();
    final Size? currentSize =
        rootRenderObject is RenderBox && rootRenderObject.hasSize
        ? rootRenderObject.size
        : null;

    final List<ShimmerShape> collected = ShimmerCollector.collect(
      measureContext,
      splitMultiLineText: _resolveSplitMultiLineText(scope),
      detectCircularShapes: _resolveDetectCircularShapes(scope),
    );
    _needsMeasurement = !_resolveCacheShapes(scope);

    if (!listEquals(collected, _cachedShapes) ||
        currentSize != _lastMeasuredSize) {
      setState(() {
        _cachedShapes = collected;
        _lastMeasuredSize = currentSize;
      });
    }
  }

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AutoShimmerScopeData? scope = AutoShimmerScope.maybeOf(context);
    final bool isLoading = _resolveIsLoading(scope);
    final bool respectReduceMotion = _resolveRespectReduceMotion(scope);
    final bool systemReduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bool reduceMotion = respectReduceMotion && systemReduceMotion;

    final Duration requestedTransition =
        widget.transitionDuration ?? Duration.zero;
    final Duration effectiveTransition = reduceMotion
        ? Duration.zero
        : requestedTransition;

    final Widget content = isLoading
        ? _buildLoadingContent(context, scope, reduceMotion)
        : KeyedSubtree(
            key: const ValueKey<String>('autoshimmer_loaded_item'),
            child: widget.child ?? const SizedBox.shrink(),
          );

    if (effectiveTransition <= Duration.zero) {
      return content;
    }

    return AnimatedSwitcher(duration: effectiveTransition, child: content);
  }

  Widget _buildLoadingContent(
    BuildContext context,
    AutoShimmerScopeData? scope,
    bool systemReduceMotion,
  ) {
    final Animation<double> animation =
        scope?.animation ?? _ownController ?? kAlwaysDismissedAnimation;
    final bool shimmerEnabled = _resolveShimmerEnabled(scope);
    final bool staticPaint = !shimmerEnabled || systemReduceMotion;
    final bool excludeSemantics = _resolveExcludeSemantics(scope);
    final bool cacheShapes = _resolveCacheShapes(scope);
    final bool ignorePointer = widget.ignorePointer ?? true;

    final Brightness brightness = Theme.of(context).brightness;
    final bool isDark = brightness == Brightness.dark;

    final Color effectiveBaseColor =
        widget.baseColor ??
        scope?.baseColor ??
        (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE0E0E0));
    final Color effectiveHighlightColor =
        widget.highlightColor ??
        scope?.highlightColor ??
        (isDark ? const Color(0xFF3E3E3E) : const Color(0xFFF5F5F5));
    final List<Color>? effectiveColors = widget.colors ?? scope?.colors;
    final List<double>? effectiveStops = widget.stops ?? scope?.stops;
    final BorderRadiusGeometry effectiveBorderRadius =
        widget.borderRadius ??
        scope?.borderRadius ??
        const BorderRadius.all(Radius.circular(8));
    final AutoShimmerDirection effectiveDirection =
        widget.direction ?? scope?.direction ?? AutoShimmerDirection.ltr;

    final Widget measuredChild = widget.placeholderBuilder != null
        ? widget.placeholderBuilder!(context)
        : (widget.child ?? const SizedBox.shrink());

    return LayoutBuilder(
      key: const ValueKey<String>('autoshimmer_loading_item'),
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!cacheShapes || _lastConstraints != constraints) {
          _lastConstraints = constraints;
          _needsMeasurement = true;
        }
        if (_needsMeasurement) {
          _scheduleMeasurement(scope);
        }

        Widget hiddenSubtree = Opacity(
          opacity: 0.0,
          child: SizeChangedLayoutNotifier(
            child: KeyedSubtree(key: _contentKey, child: measuredChild),
          ),
        );

        if (ignorePointer) {
          hiddenSubtree = IgnorePointer(child: hiddenSubtree);
        }
        if (excludeSemantics) {
          hiddenSubtree = ExcludeSemantics(child: hiddenSubtree);
        }

        return NotificationListener<SizeChangedLayoutNotification>(
          onNotification: (SizeChangedLayoutNotification notification) {
            _needsMeasurement = true;
            _scheduleMeasurement(scope);
            return false;
          },
          child: Stack(
            fit: StackFit.passthrough,
            children: <Widget>[
              hiddenSubtree,
              Positioned.fill(
                child: Semantics(
                  label: widget.semanticLabel,
                  excludeSemantics: excludeSemantics,
                  child: CustomPaint(
                    painter: ShimmerPainter(
                      shapes: _cachedShapes,
                      animation: animation,
                      baseColor: effectiveBaseColor,
                      highlightColor: effectiveHighlightColor,
                      colors: effectiveColors,
                      stops: effectiveStops,
                      borderRadius: effectiveBorderRadius,
                      direction: effectiveDirection,
                      textDirection:
                          Directionality.maybeOf(context) ?? TextDirection.ltr,
                      reduceMotion: staticPaint,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
