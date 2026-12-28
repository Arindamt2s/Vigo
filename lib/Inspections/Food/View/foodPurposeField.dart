import 'package:flutter/material.dart';
import 'package:vigo/Inspections/Food/View/foodFormWidgets.dart';
import 'package:vigo/Inspections/Food/ViewModel/food_inspection_bloc.dart';

/// "Inspection Purpose" dropdown, filled from the food/purpose API.
class FoodPurposeField extends StatelessWidget {
  const FoodPurposeField({
    super.key,
    required this.bloc,
    required this.state,
    this.errorText,
  });

  final FoodInspectionBloc bloc;
  final FoodInspectionState state;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final current = state.inspection.purposeId;
    final choice = await showFoodOptions<int>(
      context,
      title: 'Inspection Purpose',
      selected: current == 0 ? null : current,
      options: [
        for (final purpose in state.purposes)
          FoodOption(value: purpose.id, title: purpose.name),
      ],
    );
    if (choice == null || bloc.isClosed) return;

    final picked = state.purposes
        .where((purpose) => purpose.id == choice.value)
        .firstOrNull;
    bloc.add(
      FoodInspectionEdited(
        (i) => i.copyWith(
          purposeId: picked?.id ?? 0,
          purposeName: picked?.name ?? '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final empty = state.purposes.isEmpty;
    return FoodTapField(
      text: state.inspection.purposeName,
      hint: state.downloading
          ? 'Downloading...'
          : empty
              ? 'Tap to download'
              : 'Select purpose',
      errorText: errorText,
      onTap: empty
          ? () => bloc.add(const FoodChecklistRequested())
          : () => _pick(context),
    );
  }
}
