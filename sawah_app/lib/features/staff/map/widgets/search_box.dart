import 'package:flutter/material.dart';
 
class MapSearchBox extends StatefulWidget {
  final TextEditingController controller;
  final Function(String) onSubmitted;
  final ValueChanged<String>? onChanged;

  const MapSearchBox({
    super.key,
    required this.controller,
    required this.onSubmitted,
    this.onChanged,
  });

  @override
  State<MapSearchBox> createState() => _MapSearchBoxState();
}

class _MapSearchBoxState extends State<MapSearchBox> {
  final FocusNode _focusNode = FocusNode();
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus && (widget.controller.text.isEmpty)) {
      setState(() => _expanded = false);
    }
  }

  void _expand() {
    if (!_expanded) {
      setState(() => _expanded = true);
      // Delay to ensure widget tree updates before requesting focus
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _expanded
          ? Material(
              key: const ValueKey('expanded'),
              elevation: 2,
              borderRadius: BorderRadius.circular(28),
              child: TextField(
                focusNode: _focusNode,
                controller: widget.controller,
                decoration: InputDecoration(
                  hintText: 'Search for a location',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.controller.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              widget.controller.clear();
                            });
                            _focusNode.requestFocus();
                            widget.onChanged?.call('');
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.keyboard_hide_rounded),
                        onPressed: () {
                          _focusNode.unfocus();
                          if (widget.controller.text.isEmpty) {
                            setState(() => _expanded = false);
                          }
                        },
                      ),
                    ],
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 0,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (v) {
                  // Trigger rebuild so suffix icons reflect current text state
                  setState(() {});
                  widget.onChanged?.call(v);
                },
                onSubmitted: (v) {
                  widget.onSubmitted(v);
                  // Optionally keep expanded; collapse if empty after submit
                  if (widget.controller.text.isEmpty) {
                    setState(() => _expanded = false);
                  }
                },
                textInputAction: TextInputAction.search,
              ),
            )
          : Material(
              key: const ValueKey('collapsed'),
              elevation: 0,
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  onPressed: _expand,
                  icon: Icon(Icons.search, color: Colors.grey[700]),
                  iconSize: 20,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                ),
              ),
            ),
    );
  }
}
