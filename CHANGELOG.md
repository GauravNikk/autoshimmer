## 0.0.1

* Initial release of `shimmer_ui`:
  * Added `AutoShimmerItem` for automatic layout-driven shimmer skeleton placeholders.
  * Added `AutoShimmerList` with shared list animation, `skeletonCount`, `separatorBuilder`, `placeholderItemBuilder`, and `AnimatedSwitcher` transitions.
  * Added `AutoShimmerScope` to share one `AnimationController` and configuration defaults across custom layouts.
  * Made all parameters and features optional (`isLoading`, `child`, `itemCount`, `itemBuilder`, `shimmerEnabled`, `splitMultiLineText`, `detectCircularShapes`, `respectReduceMotion`, `excludeSemantics`, `cacheShapes`, `ignorePointer`, `baseColor`, `highlightColor`, `colors`, `stops`, `period`, `borderRadius`, `direction`, `transitionDuration`).
  * Added automatic light/dark theme color defaults, multi-line text splitting, circular avatar detection, and shape caching.
  * Added `AutoShimmerDirection` options: `ltr`, `rtl`, `ttb`, `btt`, `diagonal`, `diagonalReverse`, and `centerExplode`.
