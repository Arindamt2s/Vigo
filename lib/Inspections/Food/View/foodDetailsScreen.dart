import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import 'package:vigo/Constants/inspectionColors.dart';
import 'package:vigo/Dashboard/Model/foodPermitModel.dart';
import 'package:vigo/Inspections/Food/PDF/foodReportPdf.dart';
import 'package:vigo/Inspections/Food/View/foodBasicInformationStep.dart';
import 'package:vigo/Inspections/Food/View/foodFinalSubmitStep.dart';
import 'package:vigo/Inspections/Food/View/foodInspectionFormStep.dart';
import 'package:vigo/Inspections/Food/View/foodReportStep.dart';
import 'package:vigo/Inspections/Food/View/foodTemperatureStep.dart';
import 'package:vigo/Inspections/Food/ViewModel/food_inspection_bloc.dart';

/// The food inspection form with its five tabs.
class FoodDetailsScreen extends StatefulWidget {
  /// Starts a new inspection from a permit.
  const FoodDetailsScreen.start({
    super.key,
    required FoodPermitModel this.permit,
  }) : inspectionId = null;

  /// Continues a saved inspection.
  const FoodDetailsScreen.resume({
    super.key,
    required int this.inspectionId,
  }) : permit = null;

  final FoodPermitModel? permit;
  final int? inspectionId;

  @override
  State<FoodDetailsScreen> createState() => _FoodDetailsScreenState();
}

class _FoodDetailsScreenState extends State<FoodDetailsScreen> {
  static const _submitStep = 3;
  static const _reportStep = 4;

  final _bloc = FoodInspectionBloc();

  /// The PDF of the Email tab. Made again each time the tab opens.
  Future<Uint8List>? _report;

  @override
  void initState() {
    super.initState();
    final permit = widget.permit;
    _bloc.add(
      permit != null
          ? FoodInspectionStarted(permit)
          : FoodInspectionResumed(widget.inspectionId!),
    );
  }

  @override
  void dispose() {
    _bloc.close(); // Also saves the last edits.
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    _bloc.add(FoodStepRequested(step));
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    _bloc.add(const FoodSubmitPressed());
  }

  Future<Uint8List> _createReport(FoodInspectionState state) =>
      FoodReportPdf.build(
        inspection: state.inspection,
        sections: state.sections,
        answers: state.answers,
        temperatures: state.temperatures,
      );

  String _fileName(FoodInspectionState state) {
    final name = state.inspection.businessName
        .replaceAll(RegExp('[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return '${name.isEmpty ? 'Food_Inspection' : name}.pdf';
  }

  /// Opens the share sheet. Choose Mail there to send the PDF.
  Future<void> _emailReport(FoodInspectionState state) async {
    try {
      final bytes = await (_report ??= _createReport(state));
      await Printing.sharePdf(
        bytes: bytes,
        filename: _fileName(state),
        subject: 'Food Inspection Report - ${state.inspection.businessName}',
      );
    } catch (e) {
      debugPrint('Share report error: $e');
      if (mounted) _showMessage('Could not share the PDF.');
    }
  }

  /// True while Back is saving, so a second tap can't close two screens.
  bool _leaving = false;

  Future<void> _onBack() async {
    if (_leaving) return;
    _leaving = true;
    if (await _canLeave() && mounted) {
      Navigator.of(context).pop();
    } else {
      _leaving = false;
    }
  }

  Future<bool> _canLeave() async {
    final state = _bloc.state;

    if (state.submitting) {
      _showMessage('Please wait until the inspection is sent.');
      return false;
    }

    if (state.inspection.id != 0) {
      // Already in the database: save the last edits and leave.
      final saved = await _bloc.saveNow();
      if (saved || !mounted) return saved;
      return _confirmLeave('Your last changes could not be saved.');
    }

    if (state.loadError.isNotEmpty) return true;
    return _confirmLeave('A new inspection is saved after you tap Next.');
  }

  Future<bool> _confirmLeave(String message) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave inspection?'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: BlocConsumer<FoodInspectionBloc, FoodInspectionState>(
        bloc: _bloc,
        listener: (context, state) {
          if (state.message != null) _showMessage(state.message!);
          if (state.submitted) {
            // Back to the Dashboard.
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        builder: (context, state) {
          // Make a fresh PDF each time the Email tab opens.
          if (state.step == _reportStep) {
            _report ??= _createReport(state);
          } else {
            _report = null;
          }

          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: _buildAppBar(state),
            body: _buildBody(state),
            bottomNavigationBar: state.loading || state.loadError.isNotEmpty
                ? null
                : _buildBottomBar(state),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(FoodInspectionState state) {
    final i = state.inspection;
    return AppBar(
      foregroundColor: Colors.white,
      backgroundColor: AppColors.primary,
      flexibleSpace: const DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.headerGradient),
        child: SizedBox.expand(),
      ),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Food Inspection',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            [i.permitNumber, i.businessName]
                .where((part) => part.isNotEmpty)
                .join(' • '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(FoodInspectionState state) {
    if (state.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.loadError.isNotEmpty) {
      return Center(child: Text(state.loadError));
    }

    return Column(
      children: [
        _StepTabs(
          current: state.step,
          furthest: state.inspection.currentStep,
          onTap: _goTo,
        ),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey(state.step),
            child: switch (state.step) {
              0 => FoodBasicInformationStep(bloc: _bloc, state: state),
              1 => FoodInspectionFormStep(bloc: _bloc, state: state),
              2 => FoodTemperatureStep(bloc: _bloc, state: state),
              3 => FoodFinalSubmitStep(bloc: _bloc, state: state),
              _ => FoodReportStep(
                  report: _report!,
                  fileName: _fileName(state),
                ),
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(FoodInspectionState state) {
    const steps = FoodInspectionState.steps;
    final step = state.step;
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              if (step > 0) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: state.submitting || state.partlySent
                        ? null
                        : () => _goTo(step - 1),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      minimumSize: const Size.fromHeight(50),
                      shape: shape,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: state.submitting || state.submitted
                      ? null
                      : switch (step) {
                          _submitStep => _submit,
                          _reportStep => () => _emailReport(state),
                          _ => () => _goTo(step + 1),
                        },
                  icon: Icon(
                    switch (step) {
                      _submitStep => Icons.check_circle_outline,
                      _reportStep => Icons.email_outlined,
                      _ => Icons.arrow_forward,
                    },
                  ),
                  label: Text(
                    switch (step) {
                      _submitStep =>
                        state.submitting ? 'Submitting...' : 'Submit',
                      _reportStep => 'Email PDF',
                      _ => 'Next: ${steps[step + 1]}',
                    },
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: shape,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The numbered tabs below the header.
class _StepTabs extends StatelessWidget {
  const _StepTabs({
    required this.current,
    required this.furthest,
    required this.onTap,
  });

  final int current;
  final int furthest;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            for (final (index, title) in FoodInspectionState.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _StepTab(
                  number: index + 1,
                  title: title,
                  selected: index == current,
                  done: index != current && index < furthest,
                  onTap: () => onTap(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StepTab extends StatefulWidget {
  const _StepTab({
    required this.number,
    required this.title,
    required this.selected,
    required this.done,
    required this.onTap,
  });

  final int number;
  final String title;
  final bool selected;
  final bool done;
  final VoidCallback onTap;

  @override
  State<_StepTab> createState() => _StepTabState();
}

class _StepTabState extends State<_StepTab> {
  @override
  void didUpdateWidget(_StepTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Scroll the newly selected tab into view.
    if (widget.selected && !oldWidget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Scrollable.ensureVisible(
          context,
          alignment: 0.5,
          duration: const Duration(milliseconds: 300),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    return Material(
      color:
          selected ? AppColors.primary : AppColors.stepInactive,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor:
                    widget.done ? AppColors.primaryLight : Colors.white,
                child: widget.done
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text(
                        '${widget.number}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
