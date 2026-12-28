import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vigo/API/foodChecklistRepository.dart';
import 'package:vigo/API/foodInspectionRepository.dart';

import 'package:vigo/Dashboard/Model/foodPermitModel.dart';
import 'package:vigo/Dashboard/ViewModel/foodPermitReposiratory.dart';
import 'package:vigo/Database/DBManager.dart';
import 'package:vigo/Storage/inspectionFiles.dart';
import 'package:vigo/Inspections/Food/Model/foodChecklistModel.dart';
import 'package:vigo/Inspections/Food/Model/foodFormat.dart';
import 'package:vigo/Inspections/Food/Model/foodInspectionModel.dart';

// ---------- Events: what happens on the screen ----------

sealed class FoodInspectionEvent {
  const FoodInspectionEvent();
}

/// Start a new inspection from a permit.
final class FoodInspectionStarted extends FoodInspectionEvent {
  const FoodInspectionStarted(this.permit);
  final FoodPermitModel permit;
}

/// Continue a saved inspection.
final class FoodInspectionResumed extends FoodInspectionEvent {
  const FoodInspectionResumed(this.inspectionId);
  final int inspectionId;
}

/// Download the checklist (when nothing is saved yet).
final class FoodChecklistRequested extends FoodInspectionEvent {
  const FoodChecklistRequested();
}

/// A field of the Basic Information or Final Submit tab changed.
/// Example: FoodInspectionEdited((i) => i.copyWith(comments: text))
final class FoodInspectionEdited extends FoodInspectionEvent {
  const FoodInspectionEdited(this.change);
  final FoodInspectionModel Function(FoodInspectionModel inspection) change;
}

/// A tab, Next or Back was tapped.
final class FoodStepRequested extends FoodInspectionEvent {
  const FoodStepRequested(this.step);
  final int step;
}

final class FoodSectionSelected extends FoodInspectionEvent {
  const FoodSectionSelected(this.index);
  final int index;
}

/// A sub-section was opened or closed.
final class FoodPartToggled extends FoodInspectionEvent {
  const FoodPartToggled(this.partId);
  final int partId;
}

/// IN, OUT, NA, NO, COS or R was tapped.
final class FoodResultPressed extends FoodInspectionEvent {
  const FoodResultPressed(this.itemId, this.button);
  final int itemId;
  final String button;
}

/// [code] is null when the food code was cleared.
final class FoodCodeSelected extends FoodInspectionEvent {
  const FoodCodeSelected(this.itemId, this.slot, this.code);
  final int itemId;
  final int slot;
  final FoodCodeModel? code;
}

final class FoodCodeCommentChanged extends FoodInspectionEvent {
  const FoodCodeCommentChanged(this.itemId, this.slot, this.comment);
  final int itemId;
  final int slot;
  final String comment;
}

final class FoodPhotoPicked extends FoodInspectionEvent {
  const FoodPhotoPicked(this.itemId, this.slot, this.sourcePath);
  final int itemId;
  final int slot;
  final String sourcePath;
}

final class FoodPhotoRemoved extends FoodInspectionEvent {
  const FoodPhotoRemoved(this.itemId, this.slot);
  final int itemId;
  final int slot;
}

final class FoodTemperatureAdded extends FoodInspectionEvent {
  const FoodTemperatureAdded();
}

final class FoodTemperatureChanged extends FoodInspectionEvent {
  const FoodTemperatureChanged(this.key, {this.location, this.temperature});
  final int key;
  final String? location;
  final String? temperature;
}

final class FoodTemperatureRemoved extends FoodInspectionEvent {
  const FoodTemperatureRemoved(this.key);
  final int key;
}

/// [png] is null when the signature was cleared.
final class FoodSignatureChanged extends FoodInspectionEvent {
  const FoodSignatureChanged({required this.isInspector, required this.png});
  final bool isInspector;
  final Uint8List? png;
}

/// The Submit button of the Final Submit tab.
final class FoodSubmitPressed extends FoodInspectionEvent {
  const FoodSubmitPressed();
}

// ---------- State: what the screen shows ----------

final class FoodInspectionState {
  const FoodInspectionState({
    this.loading = true,
    this.loadError = '',
    this.inspection = const FoodInspectionModel(),
    this.sections = const [],
    this.codes = const {},
    this.purposes = const [],
    this.downloading = false,
    this.answers = const {},
    this.temperatures = const [FoodTemperatureEntry(key: 0)],
    this.filesRoot = '',
    this.step = 0,
    this.sectionIndex = 0,
    this.openParts = const {},
    this.checkedSteps = const {},
    this.submitting = false,
    this.submitProgress = '',
    this.submitted = false,
    this.message,
  });

  static const steps = [
    'Basic Information',
    'Inspection',
    'Temperature Observation',
    'Final Submit',
    'Email',
  ];

  final bool loading;

  /// Not empty when the inspection could not be opened.
  final String loadError;
  final FoodInspectionModel inspection;

  final List<FoodSectionNode> sections;

  /// Item id > food codes to choose from.
  final Map<int, List<FoodCodeModel>> codes;
  final List<FoodPurposeModel> purposes;
  final bool downloading;

  /// Item id > what was entered.
  final Map<int, FoodItemAnswer> answers;
  final List<FoodTemperatureEntry> temperatures;

  /// Folder that holds the photos and signatures.
  final String filesRoot;

  final int step;
  final int sectionIndex;
  final Set<int> openParts;

  /// Tabs where Next was tapped with fields missing: show the errors there.
  final Set<int> checkedSteps;

  /// True while Submit is running.
  final bool submitting;

  /// For example "Sending item 3 of 56".
  final String submitProgress;

  /// True when everything is on the server.
  final bool submitted;

  /// Submit started but did not finish. The form can't be changed any more,
  /// because a part of it is already on the server.
  bool get partlySent => inspection.serverId != 0;

  /// Shown once at the bottom of the screen, then cleared.
  final String? message;

  FoodItemAnswer answerOf(int itemId) =>
      answers[itemId] ?? const FoodItemAnswer();

  int answeredIn(Iterable<FoodItemModel> items) =>
      items.where((item) => answerOf(item.id).result.isNotEmpty).length;

  /// Missing or wrong fields of a tab: field > error text.
  Map<String, String> errorsOf(int step) {
    final i = inspection;
    bool blank(String text) => text.trim().isEmpty;

    switch (step) {
      case 0:
        return {
          if (blank(i.inspectionDate)) 'date': 'Inspection Date is required',
          if (blank(i.timeIn)) 'timeIn': 'Time In is required',
          if (blank(i.personInCharge))
            'personInCharge': 'Person-in-charge is required',
          if (blank(i.inspectorName)) 'inspector': 'Inspector is required',
          if (i.purposeId == 0) 'purpose': 'Inspection Purpose is required',
        };
      case 3:
        final start = FoodFormat.minutes(i.timeIn);
        final end = FoodFormat.minutes(i.timeOut);
        return {
          if (blank(i.picSignDate)) 'picDate': 'Received By date is required',
          if (blank(i.picName)) 'picName': 'Received By name is required',
          if (blank(i.inspectorSignDate))
            'inspectorDate': 'Inspected By date is required',
          if (end == null)
            'timeOut': 'Time Out is required'
          else if (start != null && end <= start)
            'timeOut': 'Time Out must be after Time In',
        };
      default:
        return const {};
    }
  }

  /// Errors to show now: only after Next was tapped on this tab.
  Map<String, String> get visibleErrors =>
      checkedSteps.contains(step) ? errorsOf(step) : const {};

  FoodInspectionState copyWith({
    bool? loading,
    String? loadError,
    FoodInspectionModel? inspection,
    List<FoodSectionNode>? sections,
    Map<int, List<FoodCodeModel>>? codes,
    List<FoodPurposeModel>? purposes,
    bool? downloading,
    Map<int, FoodItemAnswer>? answers,
    List<FoodTemperatureEntry>? temperatures,
    String? filesRoot,
    int? step,
    int? sectionIndex,
    Set<int>? openParts,
    Set<int>? checkedSteps,
    bool? submitting,
    String? submitProgress,
    bool? submitted,
    String? message,
  }) {
    return FoodInspectionState(
      loading: loading ?? this.loading,
      loadError: loadError ?? this.loadError,
      inspection: inspection ?? this.inspection,
      sections: sections ?? this.sections,
      codes: codes ?? this.codes,
      purposes: purposes ?? this.purposes,
      downloading: downloading ?? this.downloading,
      answers: answers ?? this.answers,
      temperatures: temperatures ?? this.temperatures,
      filesRoot: filesRoot ?? this.filesRoot,
      step: step ?? this.step,
      sectionIndex: sectionIndex ?? this.sectionIndex,
      openParts: openParts ?? this.openParts,
      checkedSteps: checkedSteps ?? this.checkedSteps,
      submitting: submitting ?? this.submitting,
      submitProgress: submitProgress ?? this.submitProgress,
      submitted: submitted ?? this.submitted,
      message: message,
    );
  }
}

// ---------- Bloc ----------

class FoodInspectionBloc
    extends Bloc<FoodInspectionEvent, FoodInspectionState> {
  FoodInspectionBloc({
    FoodChecklistRepository repository = const FoodChecklistRepository(),
    FoodInspectionRepository submitRepository =
        const FoodInspectionRepository(),
  })  : _repository = repository,
        _submitRepository = submitRepository,
        super(const FoodInspectionState()) {
    on<FoodInspectionStarted>(_onStarted);
    on<FoodInspectionResumed>(_onResumed);
    on<FoodChecklistRequested>((event, emit) => _downloadChecklist(emit));
    on<FoodInspectionEdited>(
      (event, emit) =>
          emit(state.copyWith(inspection: event.change(state.inspection))),
    );
    on<FoodStepRequested>(_onStepRequested);
    on<FoodSectionSelected>(_onSectionSelected);
    on<FoodPartToggled>(_onPartToggled);
    on<FoodResultPressed>(_onResultPressed);
    on<FoodCodeSelected>(_onCodeSelected);
    on<FoodCodeCommentChanged>(_onCodeCommentChanged);
    on<FoodPhotoPicked>(_onPhotoPicked);
    on<FoodPhotoRemoved>(_onPhotoRemoved);
    on<FoodTemperatureAdded>(_onTemperatureAdded);
    on<FoodTemperatureChanged>(_onTemperatureChanged);
    on<FoodTemperatureRemoved>(_onTemperatureRemoved);
    on<FoodSignatureChanged>(_onSignatureChanged);
    on<FoodSubmitPressed>(_onSubmitPressed);
  }

  final FoodChecklistRepository _repository;
  final FoodInspectionRepository _submitRepository;

  // ---------------- Open ----------------

  Future<void> _onStarted(
    FoodInspectionStarted event,
    Emitter<FoodInspectionState> emit,
  ) async {
    try {
      final user = await DBManager.instance.getUser();
      if (user == null) {
        emit(state.copyWith(
          loading: false,
          loadError: 'Please log out and log in again.',
        ));
        return;
      }
      await _show(
        emit,
        inspection: FoodInspectionModel.fromPermit(
          event.permit,
          userId: user.id,
          userName: user.name.trim().isEmpty ? user.email : user.name.trim(),
        ),
      );
    } catch (e, stackTrace) {
      _openFailed(emit, e, stackTrace);
    }
  }

  Future<void> _onResumed(
    FoodInspectionResumed event,
    Emitter<FoodInspectionState> emit,
  ) async {
    try {
      final id = event.inspectionId;
      final inspection = await DBManager.instance.getFoodInspection(id);
      if (inspection == null) {
        emit(state.copyWith(
          loading: false,
          loadError: 'This inspection was not found.',
        ));
        return;
      }
      _savedId = id;
      await _show(
        emit,
        inspection: inspection,
        answers: await DBManager.instance.getFoodAnswers(id),
        temperatures: await DBManager.instance.getFoodTemperatures(id),
      );
    } catch (e, stackTrace) {
      _openFailed(emit, e, stackTrace);
    }
  }

  void _openFailed(
    Emitter<FoodInspectionState> emit,
    Object error,
    StackTrace stackTrace,
  ) {
    addError(error, stackTrace);
    emit(state.copyWith(
      loading: false,
      loadError: 'Could not open the inspection.',
    ));
  }

  Future<void> _show(
    Emitter<FoodInspectionState> emit, {
    required FoodInspectionModel inspection,
    Map<int, FoodItemAnswer> answers = const {},
    List<FoodTemperatureEntry> temperatures = const [],
  }) async {
    final filesRoot = await InspectionFiles.root();
    final checklist = await DBManager.instance.getFoodChecklist();
    emit(_withChecklist(checklist).copyWith(
      loading: false,
      inspection: inspection,
      answers: answers,
      temperatures: temperatures.isEmpty
          ? const [FoodTemperatureEntry(key: 0)]
          : temperatures,
      filesRoot: filesRoot,
      // A half-sent inspection can only be sent again.
      step: inspection.serverId != 0 ? 3 : 0,
    ));
    // Nothing saved yet: try to download it now.
    if (checklist.isEmpty) await _downloadChecklist(emit);
  }

  FoodInspectionState _withChecklist(FoodChecklist checklist) {
    final sections = checklist.buildTree();
    return state.copyWith(
      sections: sections,
      codes: checklist.codesByItem(),
      purposes: checklist.purposes,
      sectionIndex: 0,
      openParts: {if (sections.isNotEmpty) sections.first.parts.first.part.id},
    );
  }

  Future<void> _downloadChecklist(Emitter<FoodInspectionState> emit) async {
    if (state.downloading) return;
    emit(state.copyWith(downloading: true));
    try {
      await _repository.syncChecklist();
      final checklist = await DBManager.instance.getFoodChecklist();
      emit(_withChecklist(checklist).copyWith(downloading: false));
    } on SyncException catch (e) {
      emit(state.copyWith(downloading: false, message: e.message));
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(state.copyWith(
        downloading: false,
        message: 'Could not download the checklist. Check your connection.',
      ));
    }
  }

  // ---------------- Tabs ----------------

  Future<void> _onStepRequested(
    FoodStepRequested event,
    Emitter<FoodInspectionState> emit,
  ) async {
    final target = event.step;
    if (state.loading || state.submitting || target == state.step) return;

    if (state.partlySent && target < 3) {
      emit(state.copyWith(
        message: 'A part of this inspection is already sent, so it cannot be '
            'changed. Tap Submit to send the rest.',
      ));
      return;
    }

    // Going forward: every tab before the target must be complete.
    for (var step = state.step; step < target; step++) {
      final errors = state.errorsOf(step);
      if (errors.isEmpty) continue;
      emit(state.copyWith(
        step: step,
        checkedSteps: {...state.checkedSteps, step},
        message: '${errors.values.join('. ')}.',
      ));
      return;
    }

    // The first Next creates the inspection in the database.
    final saved = await saveNow(create: true);
    if (emit.isDone) return;
    if (!saved) {
      emit(state.copyWith(message: 'Could not save the inspection.'));
      return;
    }

    emit(state.copyWith(
      step: target,
      inspection: state.inspection.copyWith(
        id: _savedId,
        currentStep: math.max(state.inspection.currentStep, target),
      ),
    ));
  }

  void _onSectionSelected(
    FoodSectionSelected event,
    Emitter<FoodInspectionState> emit,
  ) {
    if (event.index == state.sectionIndex) return;
    emit(state.copyWith(
      sectionIndex: event.index,
      openParts: {state.sections[event.index].parts.first.part.id},
    ));
  }

  void _onPartToggled(
    FoodPartToggled event,
    Emitter<FoodInspectionState> emit,
  ) {
    final open = {...state.openParts};
    if (!open.remove(event.partId)) open.add(event.partId);
    emit(state.copyWith(openParts: open));
  }

  // ---------------- Inspection items ----------------

  FoodInspectionState _withAnswer(int itemId, FoodItemAnswer answer) =>
      state.copyWith(answers: {...state.answers, itemId: answer});

  /// Same rules as the old app:
  /// * IN, OUT, NA and NO are one choice. Tap again to clear it.
  /// * COS and R need OUT, and only one of them can be on.
  void _onResultPressed(
    FoodResultPressed event,
    Emitter<FoodInspectionState> emit,
  ) {
    final answer = state.answerOf(event.itemId);
    final button = event.button;

    if (button == 'COS' || button == 'R') {
      if (answer.result != 'OUT') {
        emit(state.copyWith(message: 'Select OUT first to mark $button.'));
        return;
      }
      final turnOn = !answer.isOn(button);
      emit(_withAnswer(
        event.itemId,
        answer.copyWith(
          cos: button == 'COS' && turnOn,
          repeat: button == 'R' && turnOn,
        ),
      ));
      return;
    }

    final result = answer.result == button ? '' : button;
    emit(_withAnswer(
      event.itemId,
      answer.copyWith(
        result: result,
        cos: result == 'OUT' && answer.cos,
        repeat: result == 'OUT' && answer.repeat,
      ),
    ));
  }

  void _onCodeSelected(
    FoodCodeSelected event,
    Emitter<FoodInspectionState> emit,
  ) {
    final answer = state.answerOf(event.itemId);
    final code = event.code;
    emit(_withAnswer(
      event.itemId,
      answer.withCode(
        event.slot,
        FoodCodeEntry(
          foodCodeId: code?.id ?? 0,
          code: code?.code ?? '',
          description: code?.description ?? '',
          comment: answer.codes[event.slot].comment,
        ),
      ),
    ));
  }

  void _onCodeCommentChanged(
    FoodCodeCommentChanged event,
    Emitter<FoodInspectionState> emit,
  ) {
    final answer = state.answerOf(event.itemId);
    final entry = answer.codes[event.slot];
    emit(_withAnswer(
      event.itemId,
      answer.withCode(
        event.slot,
        FoodCodeEntry(
          foodCodeId: entry.foodCodeId,
          code: entry.code,
          description: entry.description,
          comment: event.comment,
        ),
      ),
    ));
  }

  Future<void> _onPhotoPicked(
    FoodPhotoPicked event,
    Emitter<FoodInspectionState> emit,
  ) async {
    try {
      final path = await InspectionFiles.savePhoto(
        inspectionId: _savedId,
        itemId: event.itemId,
        slot: event.slot,
        sourcePath: event.sourcePath,
      );
      if (emit.isDone) return;
      await _replacePhoto(emit, event.itemId, event.slot, path);
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(state.copyWith(message: 'Could not save the photo.'));
    }
  }

  Future<void> _onPhotoRemoved(
    FoodPhotoRemoved event,
    Emitter<FoodInspectionState> emit,
  ) =>
      _replacePhoto(emit, event.itemId, event.slot, '');

  Future<void> _replacePhoto(
    Emitter<FoodInspectionState> emit,
    int itemId,
    int slot,
    String path,
  ) async {
    final answer = state.answerOf(itemId);
    final oldPath = answer.photos[slot];
    emit(_withAnswer(itemId, answer.withPhoto(slot, path)));
    // Delete the old file only after the database stops using it.
    if (await saveNow()) await _deleteFile(oldPath);
  }

  Future<void> _deleteFile(String path) async {
    try {
      await InspectionFiles.delete(path);
    } catch (e, stackTrace) {
      addError(e, stackTrace);
    }
  }

  // ---------------- Temperature Observations ----------------

  void _onTemperatureAdded(
    FoodTemperatureAdded event,
    Emitter<FoodInspectionState> emit,
  ) {
    final rows = state.temperatures;
    final nextKey = rows.map((row) => row.key).reduce(math.max) + 1;
    emit(state.copyWith(
      temperatures: [...rows, FoodTemperatureEntry(key: nextKey)],
    ));
  }

  void _onTemperatureChanged(
    FoodTemperatureChanged event,
    Emitter<FoodInspectionState> emit,
  ) {
    emit(state.copyWith(
      temperatures: [
        for (final row in state.temperatures)
          if (row.key == event.key)
            FoodTemperatureEntry(
              key: row.key,
              location: event.location ?? row.location,
              temperature: event.temperature ?? row.temperature,
            )
          else
            row,
      ],
    ));
  }

  void _onTemperatureRemoved(
    FoodTemperatureRemoved event,
    Emitter<FoodInspectionState> emit,
  ) {
    if (state.temperatures.length == 1) return; // Always keep one row.
    emit(state.copyWith(
      temperatures: [
        for (final row in state.temperatures)
          if (row.key != event.key) row,
      ],
    ));
  }

  // ---------------- Final Submit ----------------

  Future<void> _onSignatureChanged(
    FoodSignatureChanged event,
    Emitter<FoodInspectionState> emit,
  ) async {
    try {
      final png = event.png;
      final path = png == null
          ? ''
          : await InspectionFiles.saveSignature(
              inspectionId: _savedId,
              who: event.isInspector ? 'inspector' : 'pic',
              png: png,
            );
      if (emit.isDone) return;

      final old = state.inspection;
      final today = FoodFormat.dbDate(DateTime.now());
      // Signing fills in today's date when it is still empty.
      String signDate(String current) =>
          path.isNotEmpty && current.isEmpty ? today : current;

      emit(state.copyWith(
        inspection: event.isInspector
            ? old.copyWith(
                inspectorSignature: path,
                inspectorSignDate: signDate(old.inspectorSignDate),
              )
            : old.copyWith(
                picSignature: path,
                picSignDate: signDate(old.picSignDate),
              ),
      ));
      if (await saveNow()) {
        await _deleteFile(
          event.isInspector ? old.inspectorSignature : old.picSignature,
        );
      }
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(state.copyWith(message: 'Could not save the signature.'));
    }
  }

  // ---------------- Submit ----------------

  /// Submit 1, then Submit 2 for each item, then Submit 3.
  /// After an error, the next Submit continues where it stopped.
  Future<void> _onSubmitPressed(
    FoodSubmitPressed event,
    Emitter<FoodInspectionState> emit,
  ) async {
    if (state.submitting || state.submitted) return;

    if (!state.partlySent) {
      for (final step in const [0, 3]) {
        final errors = state.errorsOf(step);
        if (errors.isEmpty) continue;
        emit(state.copyWith(
          step: step,
          checkedSteps: {...state.checkedSteps, step},
          message: '${errors.values.join('. ')}.',
        ));
        return;
      }
    }

    emit(state.copyWith(submitting: true, submitProgress: 'Checking...'));
    try {
      if (!state.partlySent) {
        final problem = await _findProblem();
        if (problem != null) throw SyncException(problem);
      }
      if (!await saveNow(create: true)) {
        throw const SyncException('Could not save the inspection.');
      }

      await _sendInspection(emit);
      await _sendItems(emit);
      await _sendTemperatures(emit);
    } on SyncException catch (e) {
      emit(state.copyWith(
        submitting: false,
        // Say which part failed, for example "Sending item 5 (3 of 12)".
        message: state.partlySent
            ? '${state.submitProgress}: ${e.message}'
            : e.message,
      ));
      return;
    } on TimeoutException {
      emit(state.copyWith(
        submitting: false,
        message: state.partlySent
            ? '${state.submitProgress}: the server is too slow. Tap Submit to '
                'send the rest.'
            : 'The server did not reply. Check if this inspection is already '
                'there before you tap Submit again.',
      ));
      return;
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(state.copyWith(
        submitting: false,
        message: '${state.submitProgress}: could not send. Check your '
            'connection and tap Submit again.',
      ));
      return;
    }

    // Everything is on the server: remove it from Incomplete.
    _completed = true;
    _saveTimer?.cancel();
    try {
      await DBManager.instance.deleteFoodInspection(_savedId);
      await InspectionFiles.deleteAll(_savedId);
    } catch (e, stackTrace) {
      addError(e, stackTrace);
    }
    emit(state.copyWith(
      submitting: false,
      submitted: true,
      message: 'Inspection submitted successfully.',
    ));
  }

  /// Things the server can't accept or would lose. Null when all is fine.
  Future<String?> _findProblem() async {
    final i = state.inspection;
    if (!await InspectionFiles.exists(i.picSignature)) {
      return 'Signature of Received By is required.';
    }
    if (!await InspectionFiles.exists(i.inspectorSignature)) {
      return 'Signature of Inspected By is required.';
    }

    for (final MapEntry(key: itemId, value: answer) in state.answers.entries) {
      for (final code in answer.codes) {
        if (!code.isEmpty && code.foodCodeId == 0) {
          return 'Item $itemId has a comment without a food code. '
              'Select its food code.';
        }
      }
      for (final photo in answer.photos) {
        if (photo.isNotEmpty && !await InspectionFiles.exists(photo)) {
          return 'A photo of item $itemId is missing. Remove it or add it '
              'again.';
        }
      }
    }

    for (final (index, row) in state.temperatures.indexed) {
      if (row.isEmpty) continue;
      if (row.location.trim().isEmpty || row.temperature.trim().isEmpty) {
        return 'Temperature ${index + 1} needs both the location and the '
            'temperature.';
      }
    }
    return null;
  }

  Future<void> _sendInspection(Emitter<FoodInspectionState> emit) async {
    if (state.partlySent) return;
    emit(state.copyWith(submitProgress: 'Sending inspection...'));
    final serverId = await _submitRepository.submitInspection(state.inspection);
    emit(state.copyWith(
      inspection: state.inspection.copyWith(id: _savedId, serverId: serverId),
    ));
    await saveNow();
  }

  Future<void> _sendItems(Emitter<FoodInspectionState> emit) async {
    final names = {
      for (final section in state.sections)
        for (final item in section.items) item.id: item.name,
    };
    final sent = await DBManager.instance.getFoodSentItems(_savedId);
    final itemIds = [
      for (final MapEntry(key: itemId, value: answer) in state.answers.entries)
        if (!answer.isEmpty) itemId,
    ]..sort();

    for (final (index, itemId) in itemIds.indexed) {
      if (sent.contains(itemId)) continue;
      emit(state.copyWith(
        submitProgress:
            'Sending item $itemId (${index + 1} of ${itemIds.length})',
      ));
      await _submitRepository.submitItem(
        serverId: state.inspection.serverId,
        itemId: itemId,
        itemName: names[itemId] ?? '',
        answer: state.answerOf(itemId),
      );
      await DBManager.instance.addFoodSentItem(_savedId, itemId);
    }
  }

  Future<void> _sendTemperatures(Emitter<FoodInspectionState> emit) async {
    final rows = state.temperatures.where((row) => !row.isEmpty).toList();
    if (rows.isEmpty) return;
    final sent = await DBManager.instance.getFoodSentItems(_savedId);
    if (sent.contains(foodTemperaturesSentId)) return;

    emit(state.copyWith(submitProgress: 'Sending temperatures...'));
    await _submitRepository.submitTemperatures(state.inspection.serverId, rows);
    await DBManager.instance.addFoodSentItem(_savedId, foodTemperaturesSentId);
  }

  // ---------------- Automatic save ----------------

  /// True after a successful Submit: nothing is saved here any more.
  bool _completed = false;

  /// Id in the database. 0 until the first Next.
  int _savedId = 0;
  bool _dirty = false;
  Timer? _saveTimer;
  Future<bool> _saveQueue = Future.value(true);

  /// Runs on every new state: saves shortly after the last edit.
  @override
  void onChange(Change<FoodInspectionState> change) {
    super.onChange(change);
    final before = change.currentState;
    final after = change.nextState;
    if (before.loading) return;

    final edited = !identical(before.inspection, after.inspection) ||
        !identical(before.answers, after.answers) ||
        !identical(before.temperatures, after.temperatures);
    if (!edited) return;

    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), saveNow);
  }

  /// Saves everything now. Gives false when the save failed.
  Future<bool> saveNow({bool create = false}) {
    _saveTimer?.cancel();
    // One save at a time, always with the latest values.
    return _saveQueue = _saveQueue.then((_) => _write(create));
  }

  Future<bool> _write(bool create) async {
    if (_completed) return true;
    final isNew = _savedId == 0;
    if (isNew ? !create : !_dirty) return true;

    final current = state;
    _dirty = false;
    try {
      _savedId = await DBManager.instance.saveFoodInspection(
        current.inspection.copyWith(id: _savedId),
        current.answers,
        current.temperatures,
      );
      return true;
    } catch (e, stackTrace) {
      _dirty = true;
      if (!isClosed) addError(e, stackTrace);
      return false;
    }
  }

  @override
  Future<void> close() async {
    await saveNow();
    return super.close();
  }
}