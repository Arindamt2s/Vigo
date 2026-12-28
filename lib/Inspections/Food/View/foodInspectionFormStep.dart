import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:vigo/Constants/inspectionColors.dart';

import 'package:vigo/Inspections/Food/Model/foodChecklistModel.dart';
import 'package:vigo/Inspections/Food/Model/foodInspectionModel.dart';
import 'package:vigo/Inspections/Food/View/foodFormWidgets.dart';
import 'package:vigo/Inspections/Food/ViewModel/food_inspection_bloc.dart';

/// Tab 2: sections on top, sub-sections below. Tap a sub-section to see its
/// items.
class FoodInspectionFormStep extends StatelessWidget {
  const FoodInspectionFormStep({
    super.key,
    required this.bloc,
    required this.state,
  });

  final FoodInspectionBloc bloc;
  final FoodInspectionState state;

  @override
  Widget build(BuildContext context) {
    if (state.sections.isEmpty) return _buildEmpty();

    final section = state.sections[state.sectionIndex];
    return Column(
      children: [
        _buildSectionTabs(),
        Expanded(
          child: ListView(
            // A new key starts each section at the top.
            key: ValueKey('section_${section.section.id}'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [for (final part in section.parts) _buildPart(part)],
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_download_outlined,
              size: 48,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              state.downloading
                  ? 'Downloading the checklist...'
                  : 'The checklist is not downloaded yet.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (state.downloading)
              const CircularProgressIndicator()
            else
              ElevatedButton(
                onPressed: () => bloc.add(const FoodChecklistRequested()),
                child: const Text('Download now'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTabs() {
    return Container(
      color: Colors.white,
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, node) in state.sections.indexed)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _SectionTab(
                  name: node.section.name,
                  done: state.answeredIn(node.items),
                  total: node.items.length,
                  selected: index == state.sectionIndex,
                  onTap: () => bloc.add(FoodSectionSelected(index)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPart(FoodPartNode node) {
    final open = state.openParts.contains(node.part.id);
    final done = state.answeredIn(node.items);

    return Container(
      key: ValueKey('part_${node.part.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: open
              ? AppColors.primaryLight
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: open ? AppColors.tint : Colors.white,
            child: InkWell(
              onTap: () => bloc.add(FoodPartToggled(node.part.id)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        node.part.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    _ProgressBadge(done: done, total: node.items.length),
                    const SizedBox(width: 6),
                    Icon(
                      open
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: Column(
                children: [
                  for (final item in node.items)
                    _ItemCard(
                      key: ValueKey('item_${item.id}'),
                      bloc: bloc,
                      item: item,
                      answer: state.answerOf(item.id),
                      codes: state.codes[item.id] ?? const [],
                      filesRoot: state.filesRoot,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionTab extends StatelessWidget {
  const _SectionTab({
    required this.name,
    required this.done,
    required this.total,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final int done;
  final int total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.tint,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 300),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$done / $total answered',
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? Colors.white : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBadge extends StatelessWidget {
  const _ProgressBadge({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (done == total) {
      return const Icon(
        Icons.check_circle,
        size: 20,
        color: AppColors.success,
        semanticLabel: 'All answered',
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.stepInactive,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$done/$total',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

// ---------------- One item ----------------

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    super.key,
    required this.bloc,
    required this.item,
    required this.answer,
    required this.codes,
    required this.filesRoot,
  });

  final FoodInspectionBloc bloc;
  final FoodItemModel item;
  final FoodItemAnswer answer;
  final List<FoodCodeModel> codes;
  final String filesRoot;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: answer.result == 'OUT'
              ? AppColors.error
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.all(12),
            child: Text(
              '${item.id}. ${item.name}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final button in item.buttons) _buildButton(button),
                      ],
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (var slot = 0; slot < foodPhotoSlots; slot++)
                          _buildPhoto(context, slot),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                for (var slot = 0; slot < foodCodeSlots; slot++)
                  _buildCodeRow(context, slot),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- IN / OUT / NA / NO / COS / R ----------------

  Widget _buildButton(String name) {
    final selected = answer.isOn(name);
    final needsOut = name == 'COS' || name == 'R';
    final faded = needsOut && answer.result != 'OUT';
    final color = switch (name) {
      'IN' => AppColors.success,
      'OUT' => AppColors.error,
      'NA' => AppColors.notApplicable,
      'NO' => AppColors.primaryLight,
      _ => AppColors.cosRepeat,
    };
    final selectedText =
        name == 'NA' ? AppColors.textDark : Colors.white;

    return Semantics(
      button: true,
      selected: selected,
      child: Opacity(
        opacity: faded ? 0.45 : 1,
        child: Material(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => bloc.add(FoodResultPressed(item.id, name)),
            child: Container(
              constraints: const BoxConstraints(minWidth: 50, minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected ? color : AppColors.border,
                ),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? selectedText : AppColors.textDark,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- Photos ----------------

  Future<void> _pickPhoto(
    BuildContext context,
    int slot,
    ImageSource source,
  ) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 60,
      );
      if (file == null || bloc.isClosed) return;
      bloc.add(FoodPhotoPicked(item.id, slot, file.path));
    } catch (e) {
      debugPrint('Pick photo error: $e');
      if (!context.mounted) return;
      final name = source == ImageSource.camera ? 'camera' : 'gallery';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open the $name. Check its permission in '
              'Settings.'),
        ),
      );
    }
  }

  void _viewPhoto(BuildContext context, File file) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            InteractiveViewer(child: Image.file(file)),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                icon: const Icon(Icons.close),
                tooltip: 'Close',
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoto(BuildContext context, int slot) {
    final path = answer.photos[slot];

    if (path.isNotEmpty) {
      final file = File(p.join(filesRoot, path));
      return SizedBox(
        width: 104,
        height: 60,
        child: Row(
          children: [
            GestureDetector(
              onTap: () => _viewPhoto(context, file),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  file,
                  width: 60,
                  height: 60,
                  cacheWidth: 180,
                  fit: BoxFit.cover,
                  semanticLabel: 'Photo ${slot + 1} of item ${item.id}',
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    size: 60,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            Expanded(
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                tooltip: 'Remove photo',
                onPressed: () => bloc.add(FoodPhotoRemoved(item.id, slot)),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: 104,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: IconButton(
              icon: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.primary,
              ),
              tooltip: 'Camera',
              onPressed: () => _pickPhoto(context, slot, ImageSource.camera),
            ),
          ),
          Expanded(
            child: IconButton(
              icon: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.primary,
              ),
              tooltip: 'Gallery',
              onPressed: () => _pickPhoto(context, slot, ImageSource.gallery),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Food code, description, comments ----------------

  Future<void> _pickCode(BuildContext context, int slot) async {
    final current = answer.codes[slot].foodCodeId;
    final choice = await showFoodOptions<int>(
      context,
      title: 'Select Food Code',
      selected: current == 0 ? null : current,
      options: [
        for (final code in codes)
          FoodOption(
            value: code.id,
            title: code.code,
            subtitle: code.description,
          ),
      ],
    );
    if (choice == null || bloc.isClosed) return;

    final picked = codes.where((code) => code.id == choice.value).firstOrNull;
    bloc.add(FoodCodeSelected(item.id, slot, picked));
  }

  Widget _buildCodeRow(BuildContext context, int slot) {
    final entry = answer.codes[slot];

    final code = FoodTapField(
      text: entry.code,
      hint: codes.isEmpty ? 'No food codes' : 'Select Food Code',
      onTap: codes.isEmpty ? null : () => _pickCode(context, slot),
    );
    final description =
        FoodReadOnlyField(text: entry.description, hint: 'Description');
    final comment = FoodTextField(
      key: ValueKey('comment_${item.id}_$slot'),
      value: entry.comment,
      hint: 'Comments..',
      lines: 2,
      maxLength: 500,
      onChanged: (text) =>
          bloc.add(FoodCodeCommentChanged(item.id, slot, text)),
    );

    return FoodFieldRow(
      flex: const [3, 3, 5],
      children: [code, description, comment],
    );
  }
}
