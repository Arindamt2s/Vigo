import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import 'package:vigo/API/foodInspectionRepository.dart';
import 'package:vigo/Constants/inspectionColors.dart';
import 'package:vigo/Inspections/Food/View/foodFormWidgets.dart';
import 'package:vigo/Inspections/Food/View/foodSignaturePad.dart';
import 'package:vigo/Inspections/Food/ViewModel/food_inspection_bloc.dart';

/// Tab 4: follow-up date, general comment, two signatures and time out.
class FoodFinalSubmitStep extends StatelessWidget {
  const FoodFinalSubmitStep({
    super.key,
    required this.bloc,
    required this.state,
  });

  final FoodInspectionBloc bloc;
  final FoodInspectionState state;

  @override
  Widget build(BuildContext context) {
    final i = state.inspection;
    if (state.submitting || state.partlySent) return _buildSending();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        FoodCard(
          title: 'Follow-Up and Comment',
          icon: Icons.event_repeat_outlined,
          child: FoodFieldRow(
            flex: const [1, 3],
            children: [
              FoodLabeled(
                label: 'Follow-Up',
                child: FoodDateField(
                  value: i.followUpDate,
                  onChanged: (date) => bloc.add(
                    FoodInspectionEdited(
                      (i) => i.copyWith(followUpDate: date),
                    ),
                  ),
                ),
              ),
              FoodLabeled(
                label: 'General Comment',
                child: FoodTextField(
                  value: i.comments,
                  lines: 4,
                  maxLength: 1500,
                  onChanged: (text) => bloc.add(
                    FoodInspectionEdited((i) => i.copyWith(comments: text)),
                  ),
                ),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [_buildReceivedBy(), _buildInspectedBy()];
            if (constraints.maxWidth < 640) return Column(children: cards);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 16),
                Expanded(child: cards[1]),
              ],
            );
          },
        ),
        // Only while developing. A released app does not show this button.
        // if (kDebugMode)
        //   OutlinedButton.icon(
        //     onPressed: () => _showRequestBody(context),
        //     icon: const Icon(Icons.data_object),
        //     label: const Text('View request body'),
        //   ),
      ],
    );
  }

  /// Shows what Submit 1, 2 and 3 will send. Nothing is sent here.
  Future<void> _showRequestBody(BuildContext context) async {
    final String body;
    try {
      body = await const FoodInspectionRepository().previewBodies(
        inspection: state.inspection,
        itemNames: {
          for (final section in state.sections)
            for (final item in section.items) item.id: item.name,
        },
        answers: state.answers,
        temperatures: state.temperatures,
      );
    } catch (e) {
      debugPrint('Request body error: $e');
      return;
    }
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Request body'),
        content: SizedBox(
          width: 700,
          child: SingleChildScrollView(
            child: SelectableText(
              body,
              style: const TextStyle(fontFamily: 'Courier', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: body)),
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Shown instead of the form while sending, and after a half-finished
  /// Submit.
  Widget _buildSending() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.submitting)
              const CircularProgressIndicator(color: AppColors.primary)
            else
              const Icon(
                Icons.cloud_upload_outlined,
                size: 48,
                color: AppColors.primary,
              ),
            const SizedBox(height: 16),
            Text(
              state.submitting
                  ? state.submitProgress
                  : state.submitted
                  ? 'Inspection submitted.'
                  : 'A part of this inspection is already sent.\n'
                      'Tap Submit to send the rest.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceivedBy() {
    final i = state.inspection;
    final errors = state.visibleErrors;

    return FoodCard(
      title: 'Signature of Received By',
      icon: Icons.draw_outlined,
      child: Column(
        children: [
          _buildPad(isInspector: false, path: i.picSignature),
          FoodLabeled(
            label: 'Date',
            required: true,
            child: FoodDateField(
              value: i.picSignDate,
              errorText: errors['picDate'],
              onChanged: (date) => bloc.add(
                FoodInspectionEdited((i) => i.copyWith(picSignDate: date)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          FoodLabeled(
            label: 'Received By',
            required: true,
            child: FoodTextField(
              value: i.picName,
              hint: 'Enter name',
              words: true,
              errorText: errors['picName'],
              onChanged: (text) => bloc.add(
                FoodInspectionEdited((i) => i.copyWith(picName: text)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInspectedBy() {
    final i = state.inspection;
    final errors = state.visibleErrors;

    return FoodCard(
      title: 'Signature of Inspected By',
      icon: Icons.draw_outlined,
      child: Column(
        children: [
          _buildPad(isInspector: true, path: i.inspectorSignature),
          FoodLabeled(
            label: 'Date',
            required: true,
            child: FoodDateField(
              value: i.inspectorSignDate,
              errorText: errors['inspectorDate'],
              onChanged: (date) => bloc.add(
                FoodInspectionEdited(
                  (i) => i.copyWith(inspectorSignDate: date),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          FoodLabeled(
            label: 'Inspected By',
            child: FoodReadOnlyField(text: i.inspectedBy),
          ),
          const SizedBox(height: 14),
          FoodLabeled(
            label: 'Time Out',
            required: true,
            child: FoodTimeField(
              value: i.timeOut,
              errorText: errors['timeOut'],
              onChanged: (time) => bloc.add(
                FoodInspectionEdited((i) => i.copyWith(timeOut: time)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPad({required bool isInspector, required String path}) {
    return FoodSignaturePad(
      key: ValueKey(isInspector ? 'sign_inspector' : 'sign_pic'),
      savedFile: path.isEmpty ? null : File(p.join(state.filesRoot, path)),
      onChanged: (png) {
        if (bloc.isClosed) return;
        bloc.add(FoodSignatureChanged(isInspector: isInspector, png: png));
      },
    );
  }
}