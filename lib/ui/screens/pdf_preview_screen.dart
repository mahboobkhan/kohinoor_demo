import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// Screen to preview and print PDF
/// Uses alternative methods for macOS printing
class PdfPreviewScreen extends StatelessWidget {
  final Future<Uint8List> Function() generatePdf;
  final String fileName;

  const PdfPreviewScreen({
    super.key,
    required this.generatePdf,
    required this.fileName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Preview'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print',
            onPressed: () => _printPDF(context),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share/Save',
            onPressed: () => _sharePDF(context),
          ),
          if (Platform.isMacOS)
            IconButton(
              icon: const Icon(Icons.open_in_new),
              tooltip: 'Open in Preview',
              onPressed: () => _openInPreview(context),
            ),
        ],
      ),
      body: PdfPreview(
        build: (format) => generatePdf(),
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        pdfFileName: fileName,
      ),
    );
  }

  Future<void> _printPDF(BuildContext context) async {
    try {
      if (Platform.isMacOS) {
        // For macOS, save PDF and open in Preview (which has native print)
        await _openInPreviewForPrint(context);
      } else {
        // For other platforms, use printing package
        await Printing.layoutPdf(
          onLayout: (format) => generatePdf(),
          name: fileName,
        );
      }
    } catch (e) {
      debugPrint('Print error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error printing: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _openInPreviewForPrint(BuildContext context) async {
    try {
      // Show loading
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preparing PDF for printing...'),
          duration: Duration(seconds: 1),
        ),
      );

      // Generate PDF
      final pdfBytes = await generatePdf();
      
      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(pdfBytes);

      // Open in Preview app (macOS native)
      final result = await OpenFilex.open(file.path);
      
      if (result.type != ResultType.done) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error opening PDF: ${result.message}'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PDF opened in Preview. Use Cmd+P to print.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error opening in Preview: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _openInPreview(BuildContext context) async {
    try {
      // Generate PDF
      final pdfBytes = await generatePdf();
      
      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(pdfBytes);

      // Open in Preview app
      final result = await OpenFilex.open(file.path);
      
      if (result.type != ResultType.done && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening PDF: ${result.message}'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error opening in Preview: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _sharePDF(BuildContext context) async {
    try {
      // Generate PDF
      final pdfBytes = await generatePdf();
      
      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(pdfBytes);

      // Share using share_plus
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        text: 'Daily Transactions Invoice',
        subject: fileName,
      );
    } catch (e) {
      debugPrint('Share error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}
