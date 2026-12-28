import 'package:flutter/material.dart';
import 'package:vigo/Inspections/Food/View/foodFormWidgets.dart';
import 'package:vigo/Inspections/Food/View/foodPurposeField.dart';
import 'package:vigo/Inspections/Food/ViewModel/food_inspection_bloc.dart';

/// Tab 1: details from the permit, then date, time in, inspector, purpose.
class FoodBasicInformationStep extends StatelessWidget {
  const FoodBasicInformationStep({
    super.key,
    required this.bloc,
    required this.state,
  });

  final FoodInspectionBloc bloc;
  final FoodInspectionState state;

  Widget _permitField(String label, String text) =>
      FoodLabeled(label: label, child: FoodReadOnlyField(text: text));

  @override
  Widget build(BuildContext context) {
    final i = state.inspection;
    final errors = state.visibleErrors;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        FoodCard(
          title: 'Basic Information',
          subtitle: 'Grey fields are filled in for you',
          icon: Icons.storefront_outlined,
          child: Column(
            children: [
              FoodFieldRow(
                flex: const [5, 5, 3],
                children: [
                  _permitField('Establishment Name', i.businessName),
                  _permitField('Contact/Owner Name', i.permitHolder),
                  _permitField('Permit Number', i.permitNumber),
                ],
              ),
              FoodFieldRow(
                flex: const [2, 1],
                children: [
                  _permitField('Address', i.address),
                  _permitField('Telephone', i.phone),
                ],
              ),
              FoodFieldRow(
                children: [
                  FoodLabeled(
                    label: 'Inspection Date',
                    required: true,
                    child: FoodDateField(
                      value: i.inspectionDate,
                      errorText: errors['date'],
                      onChanged: (date) => bloc.add(
                        FoodInspectionEdited(
                          (i) => i.copyWith(inspectionDate: date),
                        ),
                      ),
                    ),
                  ),
                  FoodLabeled(
                    label: 'Time In',
                    required: true,
                    child: FoodTimeField(
                      value: i.timeIn,
                      errorText: errors['timeIn'],
                      onChanged: (time) => bloc.add(
                        FoodInspectionEdited((i) => i.copyWith(timeIn: time)),
                      ),
                    ),
                  ),
                ],
              ),
              FoodFieldRow(
                children: [
                  FoodLabeled(
                    label: 'Person-in-charge',
                    required: true,
                    child: FoodTextField(
                      value: i.personInCharge,
                      hint: 'Enter person in charge',
                      words: true,
                      errorText: errors['personInCharge'],
                      // "Received By" follows this name until it is changed.
                      onChanged: (text) => bloc.add(
                        FoodInspectionEdited(
                          (i) => i.copyWith(
                            personInCharge: text,
                            picName:
                                i.picName == i.personInCharge ? text : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // The logged-in user: Submit sends this user's id.
                  // TODO: change to a dropdown when there is an inspector
                  // list API.
                  _permitField('Inspector', i.inspectorName),
                  FoodLabeled(
                    label: 'Inspection Purpose',
                    required: true,
                    child: FoodPurposeField(
                      bloc: bloc,
                      state: state,
                      errorText: errors['purpose'],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
