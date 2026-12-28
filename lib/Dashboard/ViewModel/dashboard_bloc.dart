import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vigo/API/foodChecklistRepository.dart';

import 'package:vigo/Dashboard/ViewModel/foodPermitReposiratory.dart';
import 'package:vigo/Database/DBManager.dart';

// ---------- Events: what happens on the screen ----------

sealed class DashboardEvent {
  const DashboardEvent();
}

/// The dashboard opened.
final class DashboardStarted extends DashboardEvent {
  const DashboardStarted();
}

/// The user tapped the Sync button.
final class DashboardSyncPressed extends DashboardEvent {
  const DashboardSyncPressed();
}

// ---------- State: what the screen shows ----------

final class DashboardState {
  const DashboardState({
    this.userName = '',
    this.foodPermitCount = 0,
    this.syncing = false,
    this.syncStep = 0,
    this.syncName = '',
    this.message,
  });

  final String userName;
  final int foodPermitCount;
  final bool syncing;

  /// Food permits, sections, sub-sections, items, food codes, purposes.
  /// Raise this number when you add an API to the sync.
  static const syncStepCount = 6;

  /// What is downloading now, for example step 5, "Food codes".
  final int syncStep;
  final String syncName;

  /// Shown once at the bottom of the screen, then cleared.
  final String? message;

  DashboardState copyWith({
    String? userName,
    int? foodPermitCount,
    bool? syncing,
    int? syncStep,
    String? syncName,
    String? message,
  }) {
    return DashboardState(
      userName: userName ?? this.userName,
      foodPermitCount: foodPermitCount ?? this.foodPermitCount,
      syncing: syncing ?? this.syncing,
      syncStep: syncStep ?? this.syncStep,
      syncName: syncName ?? this.syncName,
      message: message,
    );
  }
}

// ---------- Bloc ----------

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({
    FoodPermitRepository repository = const FoodPermitRepository(),
    FoodChecklistRepository checklistRepository =
        const FoodChecklistRepository(),
  })  : _repository = repository,
        _checklistRepository = checklistRepository,
        super(const DashboardState()) {
    on<DashboardStarted>(_onStarted);
    on<DashboardSyncPressed>(
      (event, emit) => _sync(emit, showSuccess: true),
    );
  }

  final FoodPermitRepository _repository;
  final FoodChecklistRepository _checklistRepository;

  Future<void> _onStarted(
    DashboardStarted event,
    Emitter<DashboardState> emit,
  ) async {
    // Show what is already saved first, so the screen also works offline.
    try {
      final user = await DBManager.instance.getUser();
      final count = await DBManager.instance.getFoodPermitCount();
      emit(state.copyWith(
        userName: user?.name.trim() ?? '',
        foodPermitCount: count,
      ));
    } catch (e, stackTrace) {
      addError(e, stackTrace);
    }
    await _sync(emit, showSuccess: false);
  }

  Future<void> _sync(
    Emitter<DashboardState> emit, {
    required bool showSuccess,
  }) async {
    if (state.syncing) return;
    emit(state.copyWith(syncing: true, syncStep: 0, syncName: ''));

    void showStep(String name) => emit(
          state.copyWith(syncStep: state.syncStep + 1, syncName: name),
        );

    try {
      showStep('Food permits');
      await _repository.syncPermits();
      final count = await DBManager.instance.getFoodPermitCount();
      emit(state.copyWith(foodPermitCount: count));

      // Sections, sub-sections, items, food codes and purposes.
      final checklist =
          await _checklistRepository.syncChecklist(onStep: showStep);

      // Add your next APIs here.
      emit(state.copyWith(
        syncing: false,
        message: showSuccess
            ? 'Sync complete: $count food permits, '
                '${checklist.items.length} inspection items, '
                '${checklist.codes.length} food codes'
            : null,
      ));
    } on SyncException catch (e) {
      emit(state.copyWith(
        syncing: false,
        message: '${state.syncName}: ${e.message}',
      ));
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(state.copyWith(
        syncing: false,
        message: '${state.syncName}: sync failed. Check your connection and '
            'try again.',
      ));
    }
  }
}