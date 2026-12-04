import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_ui/shimmer_ui.dart';
import 'package:shimmer_ui/src/shimmer_painter.dart';

ShimmerPainter _findShimmerPainter(WidgetTester tester) {
  final Iterable<CustomPaint> paints = tester.widgetList<CustomPaint>(
    find.byType(CustomPaint),
  );
  for (final CustomPaint paint in paints) {
    if (paint.painter is ShimmerPainter) {
      return paint.painter! as ShimmerPainter;
    }
  }
  throw StateError('No ShimmerPainter found in widget tree');
}

bool _hasShimmerPainter(WidgetTester tester) {
  return tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .any((CustomPaint p) => p.painter is ShimmerPainter);
}

void main() {
  group('AutoShimmerItem', () {
    testWidgets('transitions from loading shimmer to loaded content', (
      WidgetTester tester,
    ) async {
      bool isLoading = true;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Scaffold(
                body: Column(
                  children: <Widget>[
                    AutoShimmerItem(
                      isLoading: isLoading,
                      child: const Row(
                        children: <Widget>[
                          CircleAvatar(radius: 20, child: Icon(Icons.person)),
                          SizedBox(width: 12),
                          Text('Real Title'),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => isLoading = false),
                      child: const Text('Finish'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // Post-frame measurement runs after first frame.
      await tester.pump();
      expect(_hasShimmerPainter(tester), isTrue);

      final ShimmerPainter painter = _findShimmerPainter(tester);
      // Expect 1 circle (CircleAvatar) + 1 rect (Text). Spacer SizedBox(width: 12) ignored.
      expect(painter.shapes.length, 2);
      expect(painter.shapes.where((ShimmerShape s) => s.isCircle).length, 1);
      expect(painter.shapes.where((ShimmerShape s) => !s.isCircle).length, 1);

      await tester.tap(find.text('Finish'));
      await tester.pump();

      expect(_hasShimmerPainter(tester), isFalse);
      expect(find.text('Real Title'), findsOneWidget);
    });

    testWidgets('filters structural wrappers and detects leaf shapes only', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AutoShimmerItem(
              isLoading: true,
              child: Container(
                width: 300,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Headline'),
                    SizedBox(height: 8),
                    Text('Subtitle'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      final ShimmerPainter painter = _findShimmerPainter(tester);

      // Wrapper Container & Padding & SizedBox(height: 8) must NOT produce blocks.
      expect(painter.shapes.length, 2);
      for (final ShimmerShape shape in painter.shapes) {
        expect(shape.rect.width, lessThan(260));
      }
    });

    testWidgets('handles empty, short, and long text accurately', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AutoShimmerItem(
              isLoading: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(''),
                  Text('Hi'),
                  Text('A much longer placeholder title for testing width'),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      final ShimmerPainter painter = _findShimmerPainter(tester);

      // Empty string produces zero width -> omitted.
      expect(painter.shapes.length, 2);
      expect(
        painter.shapes[1].rect.width,
        greaterThan(painter.shapes[0].rect.width),
      );
    });

    testWidgets('splits multi-line text into per-line shimmer bars', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 140,
              child: AutoShimmerItem(
                isLoading: true,
                child: Text(
                  'This is a long sentence that wraps onto multiple lines',
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      final ShimmerPainter painter = _findShimmerPainter(tester);
      expect(painter.shapes.length, greaterThan(1));
    });

    testWidgets('uses placeholderBuilder while loading when provided', (
      WidgetTester tester,
    ) async {
      bool isLoading = true;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Scaffold(
                body: Column(
                  children: <Widget>[
                    AutoShimmerItem(
                      isLoading: isLoading,
                      placeholderBuilder: (_) =>
                          const Text('Placeholder sample text'),
                      child: const Text(''),
                    ),
                    TextButton(
                      onPressed: () => setState(() => isLoading = false),
                      child: const Text('Load'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      await tester.pump();
      final ShimmerPainter painter = _findShimmerPainter(tester);
      expect(painter.shapes.length, 1);
      expect(painter.shapes.first.rect.width, greaterThan(50));

      await tester.tap(find.text('Load'));
      await tester.pump();
      expect(_hasShimmerPainter(tester), isFalse);
    });

    testWidgets('detects ClipOval and leaf BoxDecoration avatars as circles', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AutoShimmerItem(
              isLoading: true,
              child: Row(
                children: <Widget>[
                  ClipOval(
                    child: Container(width: 40, height: 40, color: Colors.blue),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      final ShimmerPainter painter = _findShimmerPainter(tester);
      expect(painter.shapes.length, 2);
      expect(painter.shapes.every((ShimmerShape s) => s.isCircle), isTrue);
    });

    testWidgets('adapts default colors to light and dark themes', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: const Scaffold(
            body: AutoShimmerItem(isLoading: true, child: Text('Light theme')),
          ),
        ),
      );
      await tester.pump();
      final Color lightBase = _findShimmerPainter(tester).baseColor;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(
            body: AutoShimmerItem(isLoading: true, child: Text('Dark theme')),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      final Color darkBase = _findShimmerPainter(tester).baseColor;

      expect(lightBase, isNot(equals(darkBase)));
      expect(
        lightBase.computeLuminance(),
        greaterThan(darkBase.computeLuminance()),
      );
    });

    testWidgets('respects reduced motion and excludes skeleton semantics', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: AutoShimmerItem(
                isLoading: true,
                semanticLabel: 'Loading profile',
                child: Text('Secret placeholder text'),
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      final ShimmerPainter painter = _findShimmerPainter(tester);
      expect(painter.reduceMotion, isTrue);

      // Hidden placeholder text must not be exposed to screen readers.
      expect(find.bySemanticsLabel('Secret placeholder text'), findsNothing);
      expect(find.bySemanticsLabel('Loading profile'), findsOneWidget);

      semantics.dispose();
    });
  });

  group('AutoShimmerList & AutoShimmerScope', () {
    testWidgets('renders skeletonCount while loading and itemCount when loaded', (
      WidgetTester tester,
    ) async {
      bool isLoading = true;
      final List<String> items = <String>['Alpha', 'Beta', 'Gamma'];

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Scaffold(
                appBar: AppBar(
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => setState(() => isLoading = false),
                      child: const Text('Loaded'),
                    ),
                  ],
                ),
                body: AutoShimmerList(
                  isLoading: isLoading,
                  skeletonCount: 4,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  placeholderItemBuilder: (_, int i) => ListTile(
                    leading: const CircleAvatar(radius: 20),
                    title: Text('Loading item $i'),
                  ),
                  itemBuilder: (_, int i) => ListTile(
                    leading: const CircleAvatar(radius: 20),
                    title: Text(items[i]),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(AutoShimmerItem), findsNWidgets(4));

      // All AutoShimmerItems inside AutoShimmerList share one animation object.
      final List<ShimmerPainter> painters = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((CustomPaint p) => p.painter)
          .whereType<ShimmerPainter>()
          .toList();
      expect(painters.length, 4);
      for (final ShimmerPainter p in painters) {
        expect(identical(p.animation, painters.first.animation), isTrue);
      }

      await tester.tap(find.text('Loaded'));
      await tester.pumpAndSettle();

      expect(find.byType(AutoShimmerItem), findsNothing);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);
      expect(find.text('Gamma'), findsOneWidget);
    });

    testWidgets(
      'caches shapes across animation frames and re-measures on resize',
      (WidgetTester tester) async {
        double boxWidth = 260;

        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Scaffold(
                  body: Column(
                    children: <Widget>[
                      SizedBox(
                        width: boxWidth,
                        child: const AutoShimmerItem(
                          isLoading: true,
                          child: Text(
                            'Responsive headline text that wraps when constrained',
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => boxWidth = 110),
                        child: const Text('Shrink'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        await tester.pump();
        final List<ShimmerShape> initialShapes = _findShimmerPainter(
          tester,
        ).shapes;
        expect(initialShapes, isNotEmpty);

        // Advance animation several frames without changing layout.
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          identical(_findShimmerPainter(tester).shapes, initialShapes),
          isTrue,
        );

        // Shrink constraints -> triggers re-measurement and more wrapped lines.
        await tester.tap(find.text('Shrink'));
        await tester.pump();
        await tester.pump();

        final List<ShimmerShape> resizedShapes = _findShimmerPainter(
          tester,
        ).shapes;
        expect(resizedShapes.length, greaterThan(initialShapes.length));
      },
    );

    testWidgets('all features and parameters are optional with smart defaults', (
      WidgetTester tester,
    ) async {
      // Zero-required AutoShimmerList() & AutoShimmerItem() work out of the box.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                AutoShimmerItem(child: Text('Zero config item')),
                Expanded(child: AutoShimmerList()),
              ],
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(AutoShimmerItem), findsNWidgets(7));
    });

    testWidgets('supports disabling individual optional features', (
      WidgetTester tester,
    ) async {
      bool scopeLoading = true;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Scaffold(
                body: AutoShimmerScope(
                  isLoading: scopeLoading,
                  shimmerEnabled: false,
                  splitMultiLineText: false,
                  detectCircularShapes: false,
                  child: Column(
                    children: <Widget>[
                      const SizedBox(
                        width: 140,
                        child: AutoShimmerItem(
                          child: Row(
                            children: <Widget>[
                              CircleAvatar(radius: 16),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Multi line text treated as single block when disabled',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => scopeLoading = false),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.pump();
      final ShimmerPainter painter = _findShimmerPainter(tester);
      expect(painter.reduceMotion, isTrue);
      // CircleAvatar rendered as rectangle (isCircle: false) + single text block.
      expect(painter.shapes.length, 2);
      expect(painter.shapes.any((ShimmerShape s) => s.isCircle), isFalse);

      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(_hasShimmerPainter(tester), isFalse);
    });

    testWidgets(
      'supports diagonal, diagonalReverse, and centerExplode directions',
      (WidgetTester tester) async {
        for (final AutoShimmerDirection direction
            in AutoShimmerDirection.values) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: AutoShimmerItem(
                  isLoading: true,
                  direction: direction,
                  child: const Row(
                    children: <Widget>[
                      CircleAvatar(radius: 20),
                      SizedBox(width: 12),
                      Text('Testing shimmer direction'),
                    ],
                  ),
                ),
              ),
            ),
          );

          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          final ShimmerPainter painter = _findShimmerPainter(tester);
          expect(painter.direction, direction);
          expect(painter.shapes.length, 2);
        }
      },
    );

    testWidgets('supports optional custom gradient colors and stops', (
      WidgetTester tester,
    ) async {
      const List<Color> customColors = <Color>[
        Colors.blue,
        Colors.cyan,
        Colors.purple,
      ];
      const List<double> customStops = <double>[0.0, 0.5, 1.0];

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AutoShimmerScope(
              colors: customColors,
              stops: customStops,
              direction: AutoShimmerDirection.centerExplode,
              child: AutoShimmerItem(child: Text('Custom multi-color shimmer')),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final ShimmerPainter painter = _findShimmerPainter(tester);
      expect(painter.colors, customColors);
      expect(painter.stops, customStops);
      expect(painter.direction, AutoShimmerDirection.centerExplode);
    });
  });
}
