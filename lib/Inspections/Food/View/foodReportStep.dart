import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:vigo/Constants/inspectionColors.dart';


/// Tab 5: shows the PDF report. "Email PDF" is in the bottom bar.
class FoodReportStep extends StatelessWidget {
  const FoodReportStep({
    super.key,
    required this.report,
    required this.fileName,
  });

  final Future<Uint8List> report;
  final String fileName;

  @override
  Widget build(BuildContext context) {
    return PdfPreview(
      build: (_) => report,
      pdfFileName: fileName,
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      loadingWidget:
          const CircularProgressIndicator(color: AppColors.primary),
      onError: (context, error) {
        // The plugin is in the project but not in the installed app.
        final needsRebuild = error is MissingPluginException;
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              needsRebuild
                  ? 'The PDF plugin is not installed in this build. Stop the '
                      'app completely and run it again.'
                  // The real reason, only while developing.
                  : kDebugMode
                      ? 'Could not create the PDF.\n\n$error'
                      : 'Could not create the PDF.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        );
      },
    );
  }
}
