import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../data/story_overlay.dart';

/// A 9:16 story with draggable, pinchable text on top of [child]. Drag to
/// move, pinch to resize and rotate, tap to edit.
class StoryOverlayEditor extends StatefulWidget {
  const StoryOverlayEditor({
    super.key,
    required this.overlays,
    required this.onChanged,
    required this.child,
    this.hint,
  });

  final List<StoryOverlay> overlays;
  final ValueChanged<List<StoryOverlay>> onChanged;
  final Widget child;

  /// Shown in the middle while there is no text yet.
  final String? hint;

  @override
  State<StoryOverlayEditor> createState() => StoryOverlayEditorState();
}

class StoryOverlayEditorState extends State<StoryOverlayEditor> {
  int? _active;
  var _startScale = 1.0;
  var _startRotation = 0.0;

  List<StoryOverlay> get _items => widget.overlays;

  void _replace(int index, StoryOverlay value) {
    final next = [..._items]..[index] = value;
    widget.onChanged(next);
  }

  Future<void> _edit(int? index) async {
    final result = await showModalBottomSheet<_EditResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _TextSheet(
        initial: index == null ? null : _items[index],
        canDelete: index != null,
      ),
    );
    if (result == null || !mounted) return;
    if (result.delete && index != null) {
      widget.onChanged([..._items]..removeAt(index));
      return;
    }
    final text = result.text.trim();
    if (index == null) {
      if (text.isEmpty) return;
      widget.onChanged([
        ..._items,
        StoryOverlay(text: text, color: result.color),
      ]);
    } else if (text.isEmpty) {
      widget.onChanged([..._items]..removeAt(index));
    } else {
      _replace(index, _items[index].copyWith(text: text, color: result.color));
    }
  }

  /// Opens the editor for new text; called by the screen's "Aa" button.
  void addText() => _edit(null);

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;
            return Stack(
              fit: StackFit.expand,
              children: [
                widget.child,
                if (_items.isEmpty && widget.hint != null)
                  Center(
                    child: IgnorePointer(
                      child: Text(
                        widget.hint!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: w * 0.06,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ),
                for (final (i, item) in _items.indexed)
                  Positioned(
                    left: item.x * w,
                    top: item.y * h,
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, -0.5),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _edit(i),
                        onScaleStart: (_) {
                          _active = i;
                          _startScale = item.scale;
                          _startRotation = item.rotation;
                        },
                        onScaleUpdate: (d) {
                          if (_active != i) return;
                          final current = _items[i];
                          _replace(
                            i,
                            current.copyWith(
                              x: (current.x + d.focalPointDelta.dx / w).clamp(
                                0.0,
                                1.0,
                              ),
                              y: (current.y + d.focalPointDelta.dy / h).clamp(
                                0.0,
                                1.0,
                              ),
                              scale: (_startScale * d.scale).clamp(0.4, 6.0),
                              rotation: _startRotation + d.rotation,
                            ),
                          );
                        },
                        onScaleEnd: (_) => _active = null,
                        child: StoryOverlayText(item: item, stageWidth: w),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One piece of story text, drawn the same way in the editor and the viewer.
class StoryOverlayText extends StatelessWidget {
  const StoryOverlayText({
    super.key,
    required this.item,
    required this.stageWidth,
  });

  final StoryOverlay item;
  final double stageWidth;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: item.rotation,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: stageWidth * 0.9),
        child: Text(
          item.text,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: stageWidth * overlayBaseFontFraction * item.scale,
            fontWeight: FontWeight.w800,
            height: 1.2,
            color: item.color,
            shadows: const [Shadow(blurRadius: 6, color: Color(0x99000000))],
          ),
        ),
      ),
    );
  }
}

class _EditResult {
  const _EditResult(this.text, this.color, {this.delete = false});
  final String text;
  final Color color;
  final bool delete;
}

class _TextSheet extends StatefulWidget {
  const _TextSheet({this.initial, required this.canDelete});

  final StoryOverlay? initial;
  final bool canDelete;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _controller = TextEditingController(text: widget.initial?.text);
  late var _color = widget.initial?.color ?? Colors.white;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: 200,
              maxLines: 3,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Type something'),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final color in overlayColors)
                    GestureDetector(
                      onTap: () => setState(() => _color = color),
                      child: Container(
                        width: 36,
                        height: 36,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color == _color
                                ? AppColors.brandOrange
                                : AppColors.border,
                            width: color == _color ? 3 : 1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (widget.canDelete)
                  IconButton(
                    tooltip: 'Delete text',
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_EditResult('', _color, delete: true)),
                    icon: const Icon(
                      LucideIcons.trash2,
                      color: AppColors.error,
                    ),
                  ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandOrange,
                  ),
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(_EditResult(_controller.text, _color)),
                  child: const Text('Done'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
