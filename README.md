<h1 align="center">shimmer_ui</h1>

<div align="center">

[![pub package](https://img.shields.io/pub/v/shimmer_ui.svg)](https://pub.dev/packages/shimmer_ui)
[![license](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![platform](https://img.shields.io/badge/platform-flutter-02569B.svg)](https://flutter.dev)

Automatically generate animated shimmer skeleton placeholders directly from your existing Flutter widgets — no separate skeleton layouts required.

[Example](example/lib/main.dart) · [Changelog](CHANGELOG.md) · [License](LICENSE)

</div>

---

## Motivation

Maintaining a duplicate skeleton widget tree for every card, list item, and grid tile quickly becomes brittle as UI changes. **shimmer_ui** lets you build your real widget once: while loading is active, it lays out your widget invisibly, inspects the rendered leaf geometry (`Text`, multi-line paragraphs, `Icon`, `Image`, `CircleAvatar`, `ClipOval`, explicit leaf boxes), and paints matching rounded or circular shimmer blocks automatically.

---

## Features

- **Zero Required Boilerplate:** Every feature and parameter is optional with sensible defaults.
- **Single-Widget Workflow:** Wrap any item with `AutoShimmerItem` or build lists with `AutoShimmerList`.
- **Works With Any Layout:** Supports single cards, `ListView`, `ListView.builder`, `GridView.builder`, staggered columns, and horizontal carousels via `AutoShimmerScope`.
- **7 Shimmer Styles:** `ltr`, `rtl`, `ttb`, `btt`, `diagonal`, `diagonalReverse`, and radial `centerExplode`.
- **Custom or Theme Colors:** Automatically adapts to light/dark `ThemeData.brightness`, or accepts custom `baseColor`, `highlightColor`, or multi-stop `colors` + `stops`.
- **Smart Shape Caching:** Caches measured geometry across animation frames and re-measures only when loading starts, constraints/sizes change, or child widgets update.
- **Accessible & Motion-Friendly:** Respects `MediaQuery.disableAnimations` and excludes hidden placeholder text from screen readers.

---

## Installation

Run this command with Flutter:

```bash
flutter pub add shimmer_ui
```

Or add the package to your `pubspec.yaml` dependencies:

```yaml
dependencies:
  shimmer_ui: ^0.0.1
```

Import it in your Dart code:

```dart
import 'package:shimmer_ui/shimmer_ui.dart';
```

---

## Usage

### 1. Minimal (`AutoShimmerItem`)

Everything is optional — wrap any widget directly:

```dart
const AutoShimmerItem(
  child: ListTile(
    leading: CircleAvatar(radius: 22),
    title: Text('Placeholder title'),
    subtitle: Text('Placeholder subtitle description'),
  ),
)
```

### 2. Toggle Loading + Custom Colors & Direction

```dart
AutoShimmerItem(
  isLoading: isLoading,
  direction: AutoShimmerDirection.diagonal,
  baseColor: Colors.grey.shade300,
  highlightColor: Colors.grey.shade100,
  placeholderBuilder: (_) => const UserCard(
    name: 'Placeholder Name',
    bio: 'Sample two-line bio text for accurate bar widths.',
  ),
  child: UserCard(
    name: user.name,
    bio: user.bio,
  ),
)
```

### 3. Multi-Color Gradient & Center Explode

```dart
AutoShimmerItem(
  isLoading: isLoading,
  direction: AutoShimmerDirection.centerExplode,
  colors: const [
    Color(0xFFBBDEFB),
    Color(0xFFE3F2FD),
    Color(0xFFE1BEE7),
  ],
  child: const FeaturedBanner(),
)
```

### 4. Lists (`AutoShimmerList`)

Drives all visible skeleton rows from a single shared animation controller:

```dart
AutoShimmerList(
  isLoading: isLoading,
  skeletonCount: 6,
  itemCount: posts.length,
  separatorBuilder: (_, _) => const SizedBox(height: 12),
  placeholderItemBuilder: (_, _) => const PostCard(
    title: 'Sample post headline',
    subtitle: 'Two-line sample post summary text.',
  ),
  itemBuilder: (_, index) => PostCard(
    title: posts[index].title,
    subtitle: posts[index].subtitle,
  ),
)
```

### 5. Grids, Staggered Columns & Custom Layouts (`AutoShimmerScope`)

Share one animation clock and configuration across any `GridView`, `ListView`, or `Row`/`Column` layout:

```dart
AutoShimmerScope(
  isLoading: isLoading,
  direction: AutoShimmerDirection.ltr,
  child: GridView.builder(
    itemCount: isLoading ? 6 : items.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
    ),
    itemBuilder: (_, index) => AutoShimmerItem(
      child: AlbumCard(item: isLoading ? sampleItem : items[index]),
    ),
  ),
)
```

---

## Optional Parameters

All parameters below are optional on `AutoShimmerItem`, `AutoShimmerList`, and `AutoShimmerScope`:

| Parameter | Default | Description |
| --- | --- | --- |
| `isLoading` | `scope?.isLoading ?? true` | Shows shimmer skeleton when `true`, real widget when `false`. |
| `child` / `itemBuilder` | `SizedBox.shrink()` / default tile | Real content widget (and fallback template while loading). |
| `placeholderBuilder` / `placeholderItemBuilder` | `null` | Builds sample data only while loading. |
| `baseColor` / `highlightColor` | Theme light/dark greys | Customizes base and highlight sweep colors. |
| `colors` / `stops` | `null` | Optional multi-color gradient list and stops. |
| `period` | `1500ms` | Duration of one full shimmer cycle. |
| `borderRadius` | `Radius.circular(8)` | Corner radius for rectangular shimmer bars. |
| `direction` | `AutoShimmerDirection.ltr` | `ltr`, `rtl`, `ttb`, `btt`, `diagonal`, `diagonalReverse`, `centerExplode`. |
| `transitionDuration` | `0ms` (item) / `250ms` (list) | Cross-fade duration when switching loading states. |
| `skeletonCount` | `6` | Number of skeleton rows in `AutoShimmerList`. |
| `separatorBuilder` | `null` | Separator builder for `AutoShimmerList`. |
| `shimmerEnabled` | `true` | Set `false` for static `baseColor` placeholders without sweep. |
| `splitMultiLineText` | `true` | Splits multi-line `Text` into separate per-line bars. |
| `detectCircularShapes` | `true` | Paints `CircleAvatar`, `ClipOval`, and circular boxes as circles. |
| `respectReduceMotion` | `true` | Pauses sweep animation when `MediaQuery.disableAnimations` is true. |
| `excludeSemantics` | `true` | Hides placeholder text from screen readers. |
| `semanticLabel` | `null` | Optional accessibility label announced while loading. |
| `cacheShapes` | `true` | Caches measured geometry across animation frames. |
| `ignorePointer` | `true` | Ignores taps on hidden placeholder children while loading. |

---

## Tips for Best Results

- **Provide sample text while loading:** Empty strings (`Text('')`) have zero width. Use `placeholderBuilder` / `placeholderItemBuilder` or default sample strings so shimmer bars match realistic line lengths.
- **Size pending images:** Give network images a `SizedBox(height: ...)` or `AspectRatio` so image placeholders render immediately before bytes finish downloading.
- **Share clocks on scrollable screens:** Prefer `AutoShimmerList` or wrap custom `GridView` / `ListView` trees with `AutoShimmerScope`.

See [`example/lib/main.dart`](example/lib/main.dart) for a complete runnable example.
