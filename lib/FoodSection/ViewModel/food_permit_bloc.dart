import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vigo/Dashboard/Model/foodPermitModel.dart';
import 'package:vigo/Dashboard/ViewModel/foodPermitReposiratory.dart';
import 'package:vigo/Database/DBManager.dart';

// ---------- Events ----------

sealed class FoodPermitEvent {
  const FoodPermitEvent();
}

/// The screen opened: read the saved permits.
final class FoodPermitsOpened extends FoodPermitEvent {
  const FoodPermitsOpened();
}

/// The user typed in the search box.
final class FoodPermitSearchChanged extends FoodPermitEvent {
  const FoodPermitSearchChanged(this.query);
  final String query;
}

/// The user pulled down: download the permits again.
final class FoodPermitsRefreshed extends FoodPermitEvent {
  const FoodPermitsRefreshed();
}

// ---------- State ----------

final class FoodPermitState {
  const FoodPermitState({
    this.permits = const [],
    this.query = '',
    this.loading = true,
    this.refreshing = false,
    this.message,
  });

  /// Every saved permit.
  final List<FoodPermitModel> permits;
  final String query;
  final bool loading;
  final bool refreshing;

  /// Shown once at the bottom of the screen, then cleared.
  final String? message;

  /// Only the permits that match the search.
  List<FoodPermitModel> get filtered {
    final q = query.toLowerCase();
    if (q.isEmpty) return permits;
    return permits.where((p) {
      return [
        p.estName,
        p.permitNumber,
        p.estAddress,
        p.estCity,
        p.estZip,
        p.managerName,
        p.applicantName,
      ].any((value) => value.toLowerCase().contains(q));
    }).toList();
  }

  FoodPermitState copyWith({
    List<FoodPermitModel>? permits,
    String? query,
    bool? loading,
    bool? refreshing,
    String? message,
  }) {
    return FoodPermitState(
      permits: permits ?? this.permits,
      query: query ?? this.query,
      loading: loading ?? this.loading,
      refreshing: refreshing ?? this.refreshing,
      message: message,
    );
  }
}

// ---------- Bloc ----------

class FoodPermitBloc extends Bloc<FoodPermitEvent, FoodPermitState> {
  FoodPermitBloc({FoodPermitRepository repository = const FoodPermitRepository()})
      : _repository = repository,
        super(const FoodPermitState()) {
    on<FoodPermitsOpened>(_onOpened);
    on<FoodPermitSearchChanged>(
      (event, emit) => emit(state.copyWith(query: event.query.trim())),
    );
    on<FoodPermitsRefreshed>(_onRefreshed);
  }

  final FoodPermitRepository _repository;

  Future<void> _onOpened(
    FoodPermitsOpened event,
    Emitter<FoodPermitState> emit,
  ) async {
    try {
      final permits = await DBManager.instance.getFoodPermits();
      emit(state.copyWith(permits: permits, loading: false));
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(state.copyWith(
        loading: false,
        message: 'Could not read the saved permits.',
      ));
    }
  }

  Future<void> _onRefreshed(
    FoodPermitsRefreshed event,
    Emitter<FoodPermitState> emit,
  ) async {
    if (state.refreshing) return;
    emit(state.copyWith(refreshing: true));
    try {
      await _repository.syncPermits();
      final permits = await DBManager.instance.getFoodPermits();
      emit(state.copyWith(permits: permits, refreshing: false));
    } on SyncException catch (e) {
      emit(state.copyWith(refreshing: false, message: e.message));
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(state.copyWith(
        refreshing: false,
        message: 'Could not update. Showing the saved permits.',
      ));
    }
  }
}