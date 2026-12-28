import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vigo/Database/DBManager.dart';

import 'package:vigo/Inspections/Food/Model/foodInspectionModel.dart';
import 'package:vigo/Storage/inspectionFiles.dart';

// ---------- Events ----------

sealed class IncompleteInspectionsEvent {
  const IncompleteInspectionsEvent();
}

/// The screen opened, or the user came back from an inspection.
final class IncompleteInspectionsLoaded extends IncompleteInspectionsEvent {
  const IncompleteInspectionsLoaded();
}

final class IncompleteInspectionDeleted extends IncompleteInspectionsEvent {
  const IncompleteInspectionDeleted(this.inspectionId);
  final int inspectionId;
}

// ---------- State ----------

final class IncompleteInspectionsState {
  const IncompleteInspectionsState({
    this.loading = true,
    this.inspections = const [],
    this.message,
  });

  final bool loading;
  final List<FoodInspectionModel> inspections;

  /// Shown once at the bottom of the screen.
  final String? message;
}

// ---------- Bloc ----------

class IncompleteInspectionsBloc
    extends Bloc<IncompleteInspectionsEvent, IncompleteInspectionsState> {
  IncompleteInspectionsBloc() : super(const IncompleteInspectionsState()) {
    on<IncompleteInspectionsLoaded>((event, emit) => _load(emit));
    on<IncompleteInspectionDeleted>(_onDeleted);
  }

  Future<void> _load(Emitter<IncompleteInspectionsState> emit) async {
    try {
      final user = await DBManager.instance.getUser();
      final inspections = user == null
          ? const <FoodInspectionModel>[]
          : await DBManager.instance.getFoodInspections(user.id);
      emit(IncompleteInspectionsState(
        loading: false,
        inspections: inspections,
      ));
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(IncompleteInspectionsState(
        loading: false,
        inspections: state.inspections,
        message: 'Could not load the inspections.',
      ));
    }
  }

  Future<void> _onDeleted(
    IncompleteInspectionDeleted event,
    Emitter<IncompleteInspectionsState> emit,
  ) async {
    try {
      await DBManager.instance.deleteFoodInspection(event.inspectionId);
      await InspectionFiles.deleteAll(event.inspectionId);
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(IncompleteInspectionsState(
        loading: false,
        inspections: state.inspections,
        message: 'Could not delete the inspection.',
      ));
    }
    await _load(emit);
  }
}
