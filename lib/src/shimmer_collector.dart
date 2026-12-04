import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'shimmer_shape.dart';

/// Walks a laid-out widget subtree starting at [rootContext] and extracts
/// leaf [ShimmerShape] bounds relative to the root [RenderBox].
class ShimmerCollector {
  const ShimmerCollector._();

  static const double _minDimension = 2.0;

  /// Collects leaf content shapes from [rootContext].
  ///
  /// Returns an empty list if the subtree is not attached or has no size.
  static List<ShimmerShape> collect(
    BuildContext rootContext, {
    bool splitMultiLineText = true,
    bool detectCircularShapes = true,
  }) {
    final RenderObject? rootRenderObject = rootContext.findRenderObject();
    if (rootRenderObject is! RenderBox ||
        !rootRenderObject.attached ||
        !rootRenderObject.hasSize ||
        rootRenderObject.size.isEmpty) {
      return const <ShimmerShape>[];
    }

    final Rect rootBounds = Offset.zero & rootRenderObject.size;
    final List<ShimmerShape> shapes = <ShimmerShape>[];

    if (rootContext is Element) {
      rootContext.visitChildren((Element child) {
        _visitElement(
          child,
          rootRenderObject,
          rootBounds,
          shapes,
          splitMultiLineText: splitMultiLineText,
          detectCircularShapes: detectCircularShapes,
        );
      });
    }

    return List<ShimmerShape>.unmodifiable(shapes);
  }

  static void _visitElement(
    Element element,
    RenderBox rootRenderBox,
    Rect rootBounds,
    List<ShimmerShape> out, {
    required bool splitMultiLineText,
    required bool detectCircularShapes,
  }) {
    final Widget widget = element.widget;

    // Skip hidden subtrees and thin dividers.
    if (widget is Offstage && widget.offstage) {
      return;
    }
    if (widget is Opacity && widget.opacity == 0) {
      return;
    }
    if (widget is Divider || widget is VerticalDivider) {
      return;
    }

    // Handle CircleAvatar as a single shape and skip inner label/icon.
    if (widget is CircleAvatar) {
      final Rect? rect = _boundsRelativeToRoot(
        element.renderObject,
        rootRenderBox,
        rootBounds,
      );
      if (rect != null) {
        out.add(ShimmerShape(rect: rect, isCircle: detectCircularShapes));
      }
      return;
    }

    // Handle Icon directly if it has a non-null icon glyph.
    if (widget is Icon) {
      if (widget.icon == null) {
        return;
      }
      final Rect? rect = _boundsRelativeToRoot(
        element.renderObject,
        rootRenderBox,
        rootBounds,
      );
      if (rect != null) {
        out.add(ShimmerShape(rect: rect));
      }
      return;
    }

    // Handle explicit non-zero empty SizedBox placeholders while skipping
    // layout spacers like SizedBox(width: 12), SizedBox.shrink(), and Spacer().
    if (widget is SizedBox && element is SingleChildRenderObjectElement) {
      final List<ShimmerShape> childShapes = <ShimmerShape>[];
      element.visitChildren((Element child) {
        _visitElement(
          child,
          rootRenderBox,
          rootBounds,
          childShapes,
          splitMultiLineText: splitMultiLineText,
          detectCircularShapes: detectCircularShapes,
        );
      });
      if (childShapes.isNotEmpty) {
        out.addAll(childShapes);
        return;
      }

      final double? width = widget.width;
      final double? height = widget.height;
      final bool isExpand =
          (width?.isInfinite ?? false) && (height?.isInfinite ?? false);
      if (width != null &&
          height != null &&
          !isExpand &&
          width >= _minDimension &&
          height >= _minDimension) {
        final Rect? rect = _boundsRelativeToRoot(
          element.renderObject,
          rootRenderBox,
          rootBounds,
        );
        if (rect != null) {
          out.add(ShimmerShape(rect: rect));
        }
      }
      return;
    }

    // Handle AspectRatio: if child has not painted/sized yet (e.g. pending
    // network image), fall back to AspectRatio's laid-out bounds.
    if (widget is AspectRatio) {
      final List<ShimmerShape> childShapes = <ShimmerShape>[];
      element.visitChildren((Element child) {
        _visitElement(
          child,
          rootRenderBox,
          rootBounds,
          childShapes,
          splitMultiLineText: splitMultiLineText,
          detectCircularShapes: detectCircularShapes,
        );
      });
      if (childShapes.isNotEmpty) {
        out.addAll(childShapes);
      } else {
        final Rect? rect = _boundsRelativeToRoot(
          element.renderObject,
          rootRenderBox,
          rootBounds,
        );
        if (rect != null) {
          out.add(ShimmerShape(rect: rect));
        }
      }
      return;
    }

    // Handle ClipOval as a circular/oval shape.
    if (widget is ClipOval) {
      final Rect? rect = _boundsRelativeToRoot(
        element.renderObject,
        rootRenderBox,
        rootBounds,
      );
      if (rect != null) {
        out.add(ShimmerShape(rect: rect, isCircle: detectCircularShapes));
      }
      return;
    }

    // Handle ClipRRect: preserve borderRadius when it directly wraps a single leaf.
    if (widget is ClipRRect) {
      final List<ShimmerShape> childShapes = <ShimmerShape>[];
      element.visitChildren((Element child) {
        _visitElement(
          child,
          rootRenderBox,
          rootBounds,
          childShapes,
          splitMultiLineText: splitMultiLineText,
          detectCircularShapes: detectCircularShapes,
        );
      });
      if (childShapes.length == 1 && !childShapes.first.isCircle) {
        final Rect? clipRect = _boundsRelativeToRoot(
          element.renderObject,
          rootRenderBox,
          rootBounds,
        );
        final ShimmerShape single = childShapes.first;
        if (clipRect != null &&
            (single.rect.width - clipRect.width).abs() <= 2.0 &&
            (single.rect.height - clipRect.height).abs() <= 2.0) {
          out.add(
            ShimmerShape(
              rect: single.rect,
              borderRadius: single.borderRadius ?? widget.borderRadius,
            ),
          );
          return;
        }
      }
      out.addAll(childShapes);
      return;
    }

    // Handle DecoratedBox: circular decorations become circles; rectangular
    // wrappers are traversed through unless they are leaf boxes with visuals.
    if (widget is DecoratedBox) {
      final Decoration decoration = widget.decoration;
      if (decoration is BoxDecoration && decoration.shape == BoxShape.circle) {
        final Rect? rect = _boundsRelativeToRoot(
          element.renderObject,
          rootRenderBox,
          rootBounds,
        );
        if (rect != null) {
          out.add(ShimmerShape(rect: rect, isCircle: detectCircularShapes));
        }
        return;
      }

      final List<ShimmerShape> childShapes = <ShimmerShape>[];
      element.visitChildren((Element child) {
        _visitElement(
          child,
          rootRenderBox,
          rootBounds,
          childShapes,
          splitMultiLineText: splitMultiLineText,
          detectCircularShapes: detectCircularShapes,
        );
      });
      if (childShapes.isNotEmpty) {
        out.addAll(childShapes);
        return;
      }

      if (decoration is BoxDecoration &&
          (decoration.color != null ||
              decoration.gradient != null ||
              decoration.image != null ||
              decoration.border != null)) {
        final Rect? rect = _boundsRelativeToRoot(
          element.renderObject,
          rootRenderBox,
          rootBounds,
        );
        if (rect != null) {
          out.add(
            ShimmerShape(rect: rect, borderRadius: decoration.borderRadius),
          );
        }
      }
      return;
    }

    // Handle ColoredBox: traverse children; only emit if it is a visual leaf.
    if (widget is ColoredBox) {
      final List<ShimmerShape> childShapes = <ShimmerShape>[];
      element.visitChildren((Element child) {
        _visitElement(
          child,
          rootRenderBox,
          rootBounds,
          childShapes,
          splitMultiLineText: splitMultiLineText,
          detectCircularShapes: detectCircularShapes,
        );
      });
      if (childShapes.isNotEmpty) {
        out.addAll(childShapes);
        return;
      }

      final Rect? rect = _boundsRelativeToRoot(
        element.renderObject,
        rootRenderBox,
        rootBounds,
      );
      if (rect != null) {
        out.add(ShimmerShape(rect: rect));
      }
      return;
    }

    // Handle leaf RenderObjects.
    if (element is RenderObjectElement) {
      final RenderObject renderObject = element.renderObject;

      if (renderObject is RenderParagraph) {
        final List<Rect> lineRects = _extractParagraphLineRects(
          renderObject,
          rootRenderBox,
          rootBounds,
          splitMultiLineText: splitMultiLineText,
        );
        for (final Rect lineRect in lineRects) {
          out.add(ShimmerShape(rect: lineRect));
        }
        // Still visit inline WidgetSpan children if present.
        element.visitChildren((Element child) {
          _visitElement(
            child,
            rootRenderBox,
            rootBounds,
            out,
            splitMultiLineText: splitMultiLineText,
            detectCircularShapes: detectCircularShapes,
          );
        });
        return;
      }

      if (renderObject is RenderImage) {
        final Rect? rect = _boundsRelativeToRoot(
          renderObject,
          rootRenderBox,
          rootBounds,
        );
        if (rect != null) {
          out.add(ShimmerShape(rect: rect));
        }
        return;
      }

      if (renderObject is RenderCustomPaint) {
        final List<ShimmerShape> childShapes = <ShimmerShape>[];
        element.visitChildren((Element child) {
          _visitElement(
            child,
            rootRenderBox,
            rootBounds,
            childShapes,
            splitMultiLineText: splitMultiLineText,
            detectCircularShapes: detectCircularShapes,
          );
        });
        if (childShapes.isNotEmpty) {
          out.addAll(childShapes);
          return;
        }
        if (renderObject.painter != null ||
            renderObject.foregroundPainter != null) {
          final Rect? rect = _boundsRelativeToRoot(
            renderObject,
            rootRenderBox,
            rootBounds,
          );
          if (rect != null) {
            out.add(ShimmerShape(rect: rect));
          }
        }
        return;
      }
    }

    // Default: structural / wrapper element — traverse children.
    element.visitChildren((Element child) {
      _visitElement(
        child,
        rootRenderBox,
        rootBounds,
        out,
        splitMultiLineText: splitMultiLineText,
        detectCircularShapes: detectCircularShapes,
      );
    });
  }

  static List<Rect> _extractParagraphLineRects(
    RenderParagraph paragraph,
    RenderBox rootRenderBox,
    Rect rootBounds, {
    required bool splitMultiLineText,
  }) {
    if (!paragraph.attached || !paragraph.hasSize || paragraph.size.isEmpty) {
      return const <Rect>[];
    }

    final String plainText = paragraph.text.toPlainText();
    if (plainText.trim().isEmpty) {
      return const <Rect>[];
    }

    if (!splitMultiLineText) {
      final Rect? singleRect = _boundsRelativeToRoot(
        paragraph,
        rootRenderBox,
        rootBounds,
      );
      return singleRect != null ? <Rect>[singleRect] : const <Rect>[];
    }

    final List<TextBox> boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: plainText.length),
    );

    final List<Rect> localLines = <Rect>[];
    if (boxes.isEmpty) {
      localLines.add(Offset.zero & paragraph.size);
    } else {
      for (final TextBox box in boxes) {
        final Rect boxRect = box.toRect();
        if (boxRect.width < 1.0 || boxRect.height < 1.0) {
          continue;
        }
        if (localLines.isEmpty) {
          localLines.add(boxRect);
          continue;
        }
        final Rect previous = localLines.last;
        final double overlap =
            math.min(previous.bottom, boxRect.bottom) -
            math.max(previous.top, boxRect.top);
        final double minHeight = math.min(previous.height, boxRect.height);
        if (overlap > minHeight * 0.4) {
          localLines[localLines.length - 1] = previous.expandToInclude(boxRect);
        } else {
          localLines.add(boxRect);
        }
      }
    }

    if (localLines.isEmpty) {
      return const <Rect>[];
    }

    final bool multiLine = localLines.length > 1;
    final Matrix4 transform = paragraph.getTransformTo(rootRenderBox);
    final List<Rect> result = <Rect>[];

    for (final Rect line in localLines) {
      Rect adjusted = line;
      if (multiLine) {
        final double inset = math.min(2.0, line.height * 0.14);
        if (line.height - inset * 2 >= _minDimension) {
          adjusted = Rect.fromLTRB(
            line.left,
            line.top + inset,
            line.right,
            line.bottom - inset,
          );
        }
      }
      final Rect transformed = MatrixUtils.transformRect(transform, adjusted);
      final Rect clipped = transformed.intersect(rootBounds);
      if (!clipped.isEmpty &&
          clipped.width >= _minDimension &&
          clipped.height >= _minDimension) {
        result.add(clipped);
      }
    }

    return result;
  }

  static Rect? _boundsRelativeToRoot(
    RenderObject? renderObject,
    RenderBox rootRenderBox,
    Rect rootBounds,
  ) {
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize ||
        renderObject.size.isEmpty) {
      return null;
    }

    final Matrix4 transform = renderObject.getTransformTo(rootRenderBox);
    final Rect rect = MatrixUtils.transformRect(
      transform,
      Offset.zero & renderObject.size,
    );
    final Rect clipped = rect.intersect(rootBounds);
    if (clipped.isEmpty ||
        clipped.width < _minDimension ||
        clipped.height < _minDimension) {
      return null;
    }
    return clipped;
  }
}
