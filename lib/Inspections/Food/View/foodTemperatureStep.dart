import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:vigo/Constants/inspectionColors.dart';
import 'package:vigo/Inspections/Food/Model/foodInspectionModel.dart';
import 'package:vigo/Inspections/Food/View/foodFormWidgets.dart';
import 'package:vigo/Inspections/Food/ViewModel/food_inspection_bloc.dart';

/// Tab 3: one numbered box for each item or location.
class FoodTemperatureStep extends StatelessWidget {
  const FoodTemperatureStep({
    super.key,
    required this.bloc,
    required this.state,
  });

  final FoodInspectionBloc bloc;
  final FoodInspectionState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        for (final (index, row) in state.temperatures.indexed)
          _buildBox(index, row),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: () => bloc.add(const FoodTemperatureAdded()),
            icon: const Icon(Icons.add_circle),
            label: const Text('Add Temperature'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.primary),
              minimumSize: const Size(160, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBox(int index, FoodTemperatureEntry row) {
    return Container(
      key: ValueKey('temperature_${row.key}'),
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: AppColors.primary,
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Temperature ${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  // The first box always stays.
                  if (index > 0)
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.white,
                      ),
                      tooltip: 'Delete',
                      onPressed: () =>
                          bloc.add(FoodTemperatureRemoved(row.key)),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: FoodFieldRow(
              children: [
                FoodLabeled(
                  label: 'Item / Location',
                  child: FoodTextField(
                    value: row.location,
                    onChanged: (text) => bloc.add(
                      FoodTemperatureChanged(row.key, location: text),
                    ),
                  ),
                ),
                FoodLabeled(
                  label: 'Temp (°F)',
                  child: TextFormField(
                    initialValue: row.temperature,
                    keyboardType: TextInputType.number,
                    // Whole numbers only, the same as the old app.
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                    decoration: foodInputDecoration(),
                    onChanged: (text) => bloc.add(
                      FoodTemperatureChanged(row.key, temperature: text),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
