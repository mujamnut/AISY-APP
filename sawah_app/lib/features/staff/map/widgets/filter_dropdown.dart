import 'package:flutter/material.dart';

class MapFilterDropdown extends StatelessWidget {
  final String selectedFilter;
  final Function(String?) onChanged;

  const MapFilterDropdown({
    super.key,
    required this.selectedFilter,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButton<String>(
        value: selectedFilter,
        underline: const SizedBox(),
        items: ['All', 'Leased', 'Available'].map((filter) {
          return DropdownMenuItem(value: filter, child: Text(filter));
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
}
