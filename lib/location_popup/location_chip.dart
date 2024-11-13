import 'package:flutter/material.dart';

class LocationChip extends StatelessWidget {
  final String label;
  final bool isSelected;

  const LocationChip({
    Key? key,
    required this.label,
    this.isSelected = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Chip(
        label: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF302043),
          ),
        ),
        backgroundColor: isSelected
            ? const Color(0xFF7851A9)
            : const Color(0xFF7851A9).withOpacity(0.3),
        deleteIcon: isSelected ? null : const Icon(Icons.close, size: 16),
        onDeleted: isSelected ? null : () {},
      ),
    );
  }
}
