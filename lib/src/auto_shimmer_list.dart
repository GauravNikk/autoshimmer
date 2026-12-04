import 'package:flutter/material.dart';

import 'auto_shimmer_direction.dart';
import 'auto_shimmer_item.dart';
import 'auto_shimmer_scope.dart';

/// A convenience list widget that wraps rows in [AutoShimmerItem] with a
/// single shared [AutoShimmerScope] clock while loading, and transitions
/// smoothly to real data when loading completes.
///
/// All parameters and features are optional and come with sensible defaults.
class AutoShimmerList extends StatelessWidget {
  /// Creates an [AutoShimmerList].
  const AutoShimmerList({
    super.key,
    this.isLoading,
    this.itemCount,
    this.itemBuilder,
    this.skeletonCount = 6,
    this.placeholderItemBuilder,
    this.separatorBuilder,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.scrollDirection = Axis.vertical,
    this.controller,
    this.primary,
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
  }) : assert(skeletonCount >= 0, 'skeletonCount cannot be negative'),
       assert(
         itemCount == null || itemCount >= 0,
         'itemCount cannot be negative',
       );

  /// Whether the list is currently in its loading skeleton state.
  ///
  /// Falls back to the nearest [AutoShimmerScope.isLoading] or defaults to `true`.
  final bool? isLoading;

  /// Number of real items to render when loading completes. Defaults to `0`.
  final int? itemCount;

  /// Builder for real list items (and fallback skeleton layout when
  /// [placeholderItemBuilder] is not provided).
  final IndexedWidgetBuilder? itemBuilder;

  /// Number of skeleton rows to render while loading. Defaults to `6`.
  final int skeletonCount;

  /// Optional builder used only while loading to generate rows with realistic
  /// sample text or constraints.
  final IndexedWidgetBuilder? placeholderItemBuilder;

  /// Optional separator builder used between items (both loading and loaded).
  final IndexedWidgetBuilder? separatorBuilder;

  /// Padding around the underlying [ListView].
  final EdgeInsetsGeometry? padding;

  /// Scroll physics for the underlying [ListView].
  final ScrollPhysics? physics;

  /// Whether the underlying [ListView] should shrink-wrap its contents.
  final bool shrinkWrap;

  /// Axis along which the list scrolls.
  final Axis scrollDirection;

  /// Scroll controller passed to the underlying [ListView].
  final ScrollController? controller;

  /// Whether this is the primary scroll view associated with the parent.
  final bool? primary;

  /// Optional base shimmer color shared across all skeleton rows.
  final Color? baseColor;

  /// Optional highlight shimmer color shared across all skeleton rows.
  final Color? highlightColor;

  /// Optional custom gradient color list overriding [baseColor] and
  /// [highlightColor].
  final List<Color>? colors;

  /// Optional gradient stops corresponding to [colors].
  final List<double>? stops;

  /// Duration of one full shimmer sweep cycle across the list.
  /// Defaults to `1500ms`.
  final Duration? period;

  /// Default border radius for rectangular shimmer shapes.
  /// Defaults to `BorderRadius.all(Radius.circular(8))`.
  final BorderRadiusGeometry? borderRadius;

  /// Sweep direction of the shimmer gradient.
  /// Defaults to [AutoShimmerDirection.ltr].
  final AutoShimmerDirection? direction;

  /// Duration of the transition between loading and loaded states.
  /// Defaults to `250ms`.
  final Duration? transitionDuration;

  /// Optional accessibility label applied to the loading list.
  final String? semanticLabel;

  /// Whether to animate the shimmer highlight sweep. Defaults to `true`.
  final bool? shimmerEnabled;

  /// Whether multi-line text is split into separate shimmer bars.
  /// Defaults to `true`.
  final bool? splitMultiLineText;

  /// Whether circular widgets are rendered as circles. Defaults to `true`.
  final bool? detectCircularShapes;

  /// Whether to respect system reduced-motion settings. Defaults to `true`.
  final bool? respectReduceMotion;

  /// Whether to exclude hidden skeleton semantics. Defaults to `true`.
  final bool? excludeSemantics;

  /// Whether to cache measured shapes across animation frames. Defaults to `true`.
  final bool? cacheShapes;

  /// Whether pointer events on hidden skeleton items are ignored. Defaults to `true`.
  final bool? ignorePointer;

  static Widget _defaultSkeletonRow(BuildContext context, int index) {
    return const ListTile(
      leading: CircleAvatar(radius: 20),
      title: Text('Loading placeholder title'),
      subtitle: Text('Loading placeholder subtitle text'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AutoShimmerScopeData? scope = AutoShimmerScope.maybeOf(context);
    final bool effectiveLoading = isLoading ?? scope?.isLoading ?? true;
    final bool effectiveRespectReduceMotion =
        respectReduceMotion ?? scope?.respectReduceMotion ?? true;
    final bool disableAnimations =
        effectiveRespectReduceMotion &&
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final Duration effectiveTransition = disableAnimations
        ? Duration.zero
        : (transitionDuration ?? const Duration(milliseconds: 250));

    final Widget list = effectiveLoading
        ? _buildLoadingList(scope)
        : _buildLoadedList();

    if (effectiveTransition <= Duration.zero) {
      return list;
    }

    return AnimatedSwitcher(duration: effectiveTransition, child: list);
  }

  Widget _buildLoadingList(AutoShimmerScopeData? scope) {
    final IndexedWidgetBuilder effectiveBuilder =
        placeholderItemBuilder ?? itemBuilder ?? _defaultSkeletonRow;
    final Duration effectivePeriod =
        period ?? scope?.period ?? const Duration(milliseconds: 1500);
    final BorderRadiusGeometry effectiveRadius =
        borderRadius ??
        scope?.borderRadius ??
        const BorderRadius.all(Radius.circular(8));
    final AutoShimmerDirection effectiveDirection =
        direction ?? scope?.direction ?? AutoShimmerDirection.ltr;
    final bool effectiveShimmerEnabled =
        shimmerEnabled ?? scope?.shimmerEnabled ?? true;
    final bool effectiveSplitMultiLine =
        splitMultiLineText ?? scope?.splitMultiLineText ?? true;
    final bool effectiveDetectCircular =
        detectCircularShapes ?? scope?.detectCircularShapes ?? true;
    final bool effectiveRespectReduceMotion =
        respectReduceMotion ?? scope?.respectReduceMotion ?? true;
    final bool effectiveExcludeSemantics =
        excludeSemantics ?? scope?.excludeSemantics ?? true;
    final bool effectiveCacheShapes = cacheShapes ?? scope?.cacheShapes ?? true;

    final Widget listView = separatorBuilder != null
        ? ListView.separated(
            key: const ValueKey<String>('autoshimmer_list_loading'),
            padding: padding,
            physics: physics,
            shrinkWrap: shrinkWrap,
            scrollDirection: scrollDirection,
            controller: controller,
            primary: primary,
            itemCount: skeletonCount,
            separatorBuilder: separatorBuilder!,
            itemBuilder: (BuildContext context, int index) {
              return AutoShimmerItem(
                isLoading: true,
                borderRadius: effectiveRadius,
                direction: effectiveDirection,
                shimmerEnabled: effectiveShimmerEnabled,
                splitMultiLineText: effectiveSplitMultiLine,
                detectCircularShapes: effectiveDetectCircular,
                respectReduceMotion: effectiveRespectReduceMotion,
                excludeSemantics: effectiveExcludeSemantics,
                cacheShapes: effectiveCacheShapes,
                ignorePointer: ignorePointer,
                child: effectiveBuilder(context, index),
              );
            },
          )
        : ListView.builder(
            key: const ValueKey<String>('autoshimmer_list_loading'),
            padding: padding,
            physics: physics,
            shrinkWrap: shrinkWrap,
            scrollDirection: scrollDirection,
            controller: controller,
            primary: primary,
            itemCount: skeletonCount,
            itemBuilder: (BuildContext context, int index) {
              return AutoShimmerItem(
                isLoading: true,
                borderRadius: effectiveRadius,
                direction: effectiveDirection,
                shimmerEnabled: effectiveShimmerEnabled,
                splitMultiLineText: effectiveSplitMultiLine,
                detectCircularShapes: effectiveDetectCircular,
                respectReduceMotion: effectiveRespectReduceMotion,
                excludeSemantics: effectiveExcludeSemantics,
                cacheShapes: effectiveCacheShapes,
                ignorePointer: ignorePointer,
                child: effectiveBuilder(context, index),
              );
            },
          );

    return AutoShimmerScope(
      key: const ValueKey<String>('autoshimmer_list_scope'),
      isLoading: true,
      period: effectivePeriod,
      baseColor: baseColor ?? scope?.baseColor,
      highlightColor: highlightColor ?? scope?.highlightColor,
      colors: colors ?? scope?.colors,
      stops: stops ?? scope?.stops,
      borderRadius: effectiveRadius,
      direction: effectiveDirection,
      shimmerEnabled: effectiveShimmerEnabled,
      splitMultiLineText: effectiveSplitMultiLine,
      detectCircularShapes: effectiveDetectCircular,
      respectReduceMotion: effectiveRespectReduceMotion,
      excludeSemantics: effectiveExcludeSemantics,
      cacheShapes: effectiveCacheShapes,
      child: semanticLabel != null
          ? Semantics(label: semanticLabel, container: true, child: listView)
          : listView,
    );
  }

  Widget _buildLoadedList() {
    final IndexedWidgetBuilder? builder = itemBuilder;
    final int count = builder == null ? 0 : (itemCount ?? 0);

    if (separatorBuilder != null) {
      return ListView.separated(
        key: const ValueKey<String>('autoshimmer_list_loaded'),
        padding: padding,
        physics: physics,
        shrinkWrap: shrinkWrap,
        scrollDirection: scrollDirection,
        controller: controller,
        primary: primary,
        itemCount: count,
        separatorBuilder: separatorBuilder!,
        itemBuilder: builder ?? _defaultSkeletonRow,
      );
    }

    return ListView.builder(
      key: const ValueKey<String>('autoshimmer_list_loaded'),
      padding: padding,
      physics: physics,
      shrinkWrap: shrinkWrap,
      scrollDirection: scrollDirection,
      controller: controller,
      primary: primary,
      itemCount: count,
      itemBuilder: builder ?? _defaultSkeletonRow,
    );
  }
}
