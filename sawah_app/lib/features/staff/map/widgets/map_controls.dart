import 'package:flutter/material.dart';

class MapControlColumn extends StatelessWidget {
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final Future<void> Function() onLocate;

  const MapControlColumn({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onLocate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _RoundIconButton(icon: Icons.add, onTap: onZoomIn),
        const SizedBox(height: 8),
        _RoundIconButton(icon: Icons.remove, onTap: onZoomOut),
        const SizedBox(height: 8),
        _RoundIconButton(icon: Icons.navigation, onTap: onLocate),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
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
        onPressed: onTap,
        icon: Icon(icon, color: Colors.grey[700]),
        iconSize: 20,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      ),
    );
  }
}

class ActionFabColumn extends StatelessWidget {
  final bool locating;
  final VoidCallback onAdd;
  final VoidCallback onFilter;
  final VoidCallback onList;

  const ActionFabColumn({
    super.key,
    required this.locating,
    required this.onAdd,
    required this.onFilter,
    required this.onList,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _LargeFab(icon: Icons.add, onTap: onAdd),
        const SizedBox(height: 12),
        _LargeFab(icon: Icons.filter_alt, onTap: onFilter),
        const SizedBox(height: 12),
        _LargeFab(icon: Icons.list, onTap: onList),
      ],
    );
  }
}

class _LargeFab extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _LargeFab({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: onTap,
      backgroundColor: Colors.white,
      foregroundColor: Colors.grey[700],
      elevation: 4,
      mini: true,
      child: Icon(icon, size: 20),
    );
  }
}
