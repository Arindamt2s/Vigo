import 'package:flutter/material.dart';

/// The options shown under each inspection type.
enum InspectionStatus {
  newInspection('New', 'Start a new inspection', Icons.add),
  incomplete(
    'Incomplete',
    'Continue where you left off',
    Icons.pending_actions_outlined,
  );

  const InspectionStatus(this.label, this.description, this.icon);
  final String label;
  final String description;
  final IconData icon;
}

/// One row in the dashboard list.
class InspectionType {
  const InspectionType({required this.title, required this.icon});
  final String title;
  final IconData icon;

  // Add more inspection types here and they appear in the list.
  static const all = [
    InspectionType(title: 'Food Inspection', icon: Icons.restaurant_outlined),
  ];
}