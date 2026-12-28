import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:vigo/Constants/inspectionColors.dart';


/// Box to sign in with a finger. Saves by itself after every stroke.
class FoodSignaturePad extends StatefulWidget {
  const FoodSignaturePad({
    super.key,
    required this.savedFile,
    required this.onChanged,
  });

  /// The saved signature, or null when nobody signed yet.
  final File? savedFile;

  /// Gets the signature as a PNG picture, or null when it was cleared.
  final ValueChanged<Uint8List?> onChanged;

  @override
  State<FoodSignaturePad> createState() => _FoodSignaturePadState();
}

class _FoodSignaturePadState extends State<FoodSignaturePad> {
  static const _height = 150.0;

  final List<List<Offset>> _strokes = [];
  int? _pointer;
  double _width = 0;
  int _version = 0;

  /// The saved picture is shown until the user draws something new.
  File? get _image => _strokes.isEmpty ? widget.savedFile : null;

  void _down(PointerDownEvent event) {
    // A saved signature must be cleared before signing again.
    if (_pointer != null || _image != null) return;
    _pointer = event.pointer;
    setState(() => _strokes.add([event.localPosition]));
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    setState(() => _strokes.last.add(event.localPosition));
  }

  void _up(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _save();
  }

  Future<void> _save() async {
    final version = ++_version;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(2);
    _SignaturePainter(_strokes).paint(canvas, Size(_width, _height));

    final picture = recorder.endRecording();
    final image =
        await picture.toImage((_width * 2).ceil(), (_height * 2).ceil());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();

    // Skip it when a newer stroke or Clear came meanwhile.
    if (data != null && version == _version) {
      widget.onChanged(data.buffer.asUint8List());
    }
  }

  void _clear() {
    _version++;
    setState(_strokes.clear);
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final isEmpty = image == null && _strokes.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            _width = constraints.maxWidth;
            return Container(
              height: _height,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: image != null
                  ? Image.file(image, fit: BoxFit.contain)
                  // Stops the page from scrolling while signing.
                  : RawGestureDetector(
                      behavior: HitTestBehavior.opaque,
                      gestures: {
                        EagerGestureRecognizer:
                            GestureRecognizerFactoryWithHandlers<
                                EagerGestureRecognizer>(
                          EagerGestureRecognizer.new,
                          (_) {},
                        ),
                      },
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: _down,
                        onPointerMove: _move,
                        onPointerUp: _up,
                        onPointerCancel: _up,
                        child: CustomPaint(
                          painter: _SignaturePainter(_strokes),
                          child: Center(
                            child: isEmpty
                                ? const Text(
                                    'Sign here',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
            );
          },
        ),
        TextButton.icon(
          onPressed: isEmpty ? null : _clear,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Clear'),
        ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length == 1) {
        canvas.drawPoints(ui.PointMode.points, stroke, paint);
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (final point in stroke.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  // The list changes in place, so always paint again.
  @override
  bool shouldRepaint(_SignaturePainter oldDelegate) => true;
}
