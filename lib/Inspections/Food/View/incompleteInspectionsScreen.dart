import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vigo/Constants/inspectionColors.dart';

import 'package:vigo/Inspections/Food/Model/foodFormat.dart';
import 'package:vigo/Inspections/Food/Model/foodInspectionModel.dart';
import 'package:vigo/Inspections/Food/View/foodDetailsScreen.dart';
import 'package:vigo/Inspections/Food/ViewModel/food_inspection_bloc.dart';
import 'package:vigo/Inspections/Food/ViewModel/incomplete_inspections_bloc.dart';

/// Saved inspections, opened from Dashboard > Food Inspection > Incomplete.
class IncompleteInspectionsScreen extends StatefulWidget {
  const IncompleteInspectionsScreen({super.key});

  @override
  State<IncompleteInspectionsScreen> createState() =>
      _IncompleteInspectionsScreenState();
}

class _IncompleteInspectionsScreenState
    extends State<IncompleteInspectionsScreen> {
  final _bloc = IncompleteInspectionsBloc()
    ..add(const IncompleteInspectionsLoaded());

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  Future<void> _open(FoodInspectionModel inspection) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodDetailsScreen.resume(inspectionId: inspection.id),
      ),
    );
    if (mounted) _bloc.add(const IncompleteInspectionsLoaded());
  }

  Future<void> _confirmDelete(FoodInspectionModel inspection) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete inspection?'),
        content: Text(
          'The answers, photos and signatures for '
          '${inspection.businessName} will be deleted from this device. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _bloc.add(IncompleteInspectionDeleted(inspection.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Incomplete Inspections'),
        foregroundColor: Colors.white,
        backgroundColor: AppColors.primary,
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
          child: SizedBox.expand(),
        ),
      ),
      body: BlocConsumer<IncompleteInspectionsBloc, IncompleteInspectionsState>(
        bloc: _bloc,
        listener: (context, state) {
          if (state.message == null) return;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message!)));
        },
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.inspections.isEmpty) {
            return const Center(child: Text('No incomplete inspections'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.inspections.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _buildCard(state.inspections[index]),
          );
        },
      ),
    );
  }

  Widget _buildCard(FoodInspectionModel inspection) {
    const steps = FoodInspectionState.steps;
    final name = inspection.businessName;

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
        leading: const Icon(Icons.restaurant, color: AppColors.primary),
        title: Text(
          name.isEmpty ? 'Unnamed business' : name,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        subtitle: Text(
          '${inspection.permitNumber} • '
          '${FoodFormat.date(inspection.inspectionDate)}\n'
          'Step ${inspection.currentStep + 1} of ${steps.length}: '
          '${steps[inspection.currentStep]}',
        ),
        isThreeLine: true,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: AppColors.error),
          tooltip: 'Delete',
          onPressed: () => _confirmDelete(inspection),
        ),
        onTap: () => _open(inspection),
      ),
    );
  }
}
