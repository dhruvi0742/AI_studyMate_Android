
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../services/pdf_service.dart';

class PdfSummaryScreen extends StatefulWidget {
  const PdfSummaryScreen({super.key});

  @override
  State<PdfSummaryScreen> createState() => _PdfSummaryScreenState();
}

class _PdfSummaryScreenState extends State<PdfSummaryScreen> {
  PlatformFile? selectedPdf;
  int selectedPdfSize = 0;

  String summary = '';
  String pdfFileName = '';
  int totalPages = 0;

  List<Map<String, dynamic>> topicSummaries = [];
  List<String> importantPoints = [];
  List<String> keyTopics = [];

  bool isSummarizing = false;
  bool hasSummary = false;

  final Color primaryColor = const Color(0xFF7047EB);

  // SELECT PDF
  Future<void> pickPdf() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (file == null) return;

      final int fileSize = (await file.length()) ?? 0;

      if (fileSize == 0) {
        showMessage('Unable to read PDF file.');
        return;
      }

      if (fileSize > 10 * 1024 * 1024) {
        showMessage('PDF size must be less than 10 MB.');
        return;
      }

      if (!mounted) return;

      setState(() {
        selectedPdf = file;
        selectedPdfSize = fileSize;
        summary = '';
        pdfFileName = '';
        totalPages = 0;
        topicSummaries = [];
        importantPoints = [];
        keyTopics = [];
        hasSummary = false;
      });
    } catch (e) {
      showMessage('Unable to select PDF: $e');
    }
  }

  // REMOVE PDF
  void removePdf() {
    setState(() {
      selectedPdf = null;
      selectedPdfSize = 0;
      summary = '';
      pdfFileName = '';
      totalPages = 0;
      topicSummaries = [];
      importantPoints = [];
      keyTopics = [];
      hasSummary = false;
    });
  }

  // FILE SIZE
  String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  // PARSE STRING LIST
  List<String> parseStringList(dynamic value) {
    if (value is! List) return [];

    return value
        .where((item) => item != null)
        .map((item) => item.toString())
        .where((item) => item.trim().isNotEmpty)
        .toList();
  }

  // SUMMARIZE PDF
  Future<void> summarizePdf() async {
    if (selectedPdf == null) {
      showMessage('Please select a PDF file first.');
      return;
    }

    setState(() {
      isSummarizing = true;
      summary = '';
      topicSummaries = [];
      importantPoints = [];
      keyTopics = [];
      hasSummary = false;
    });

    try {
      final result = await PDFService.summarizePDF(selectedPdf!);

      if (!mounted) return;

      final topics = result['topicSummaries'];
      final parsedTopics = <Map<String, dynamic>>[];

      if (topics is List) {
        for (final topic in topics) {
          if (topic is Map) {
            parsedTopics.add(
              Map<String, dynamic>.from(topic),
            );
          }
        }
      }

      final generatedSummary =
          result['summary']?.toString() ?? '';

      setState(() {
        summary = generatedSummary.isNotEmpty
            ? generatedSummary
            : 'No complete summary generated.';

        pdfFileName =
            result['fileName']?.toString() ?? selectedPdf!.name;

        totalPages = int.tryParse(
              result['totalPages']?.toString() ??
                  result['pages']?.toString() ??
                  '0',
            ) ??
            0;

        topicSummaries = parsedTopics;

        importantPoints = parseStringList(
          result['importantPoints'],
        );

        keyTopics = parseStringList(
          result['keyTopics'],
        );

        isSummarizing = false;
        hasSummary = true;
      });

      if (parsedTopics.isEmpty) {
        showMessage(
          'Summary received, but topic-wise data was not received.',
        );
      } else {
        showMessage('Topic-wise PDF notes generated successfully!');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSummarizing = false;
        hasSummary = false;
      });

      showMessage('Unable to summarize PDF: $e');
    }
  }

  // BUILD COMPLETE NOTES
  String buildCompleteNotes() {
    final buffer = StringBuffer();

    buffer.writeln('# AI StudyMate PDF Notes');
    buffer.writeln();
    buffer.writeln('**PDF:** $pdfFileName');

    if (totalPages > 0) {
      buffer.writeln('**Total Pages:** $totalPages');
    }

    buffer.writeln();
    buffer.writeln('# Topic-wise Study Notes');
    buffer.writeln();

    for (final topic in topicSummaries) {
      final number = topic['topicNumber']?.toString() ?? '';
      final title =
          topic['topicTitle']?.toString() ?? 'Topic';

      buffer.writeln('## $number. $title');
      buffer.writeln();

      buffer.writeln(topic['summary']?.toString() ?? '');
      buffer.writeln();

      final points = parseStringList(
        topic['importantPoints'],
      );

      if (points.isNotEmpty) {
        buffer.writeln('### Important Points');

        for (int i = 0; i < points.length; i++) {
          buffer.writeln('${i + 1}. ${points[i]}');
        }

        buffer.writeln();
      }

      final topics = parseStringList(topic['keyTopics']);

      if (topics.isNotEmpty) {
        buffer.writeln('### Key Topics');

        for (int i = 0; i < topics.length; i++) {
          buffer.writeln('${i + 1}. ${topics[i]}');
        }

        buffer.writeln();
      }
    }

    buffer.writeln('# Complete Detailed Summary');
    buffer.writeln();
    buffer.writeln(summary);
    buffer.writeln();

    if (importantPoints.isNotEmpty) {
      buffer.writeln('# Important Points');
      buffer.writeln();

      for (int i = 0; i < importantPoints.length; i++) {
        buffer.writeln('${i + 1}. ${importantPoints[i]}');
      }

      buffer.writeln();
    }

    if (keyTopics.isNotEmpty) {
      buffer.writeln('# Key Topics');
      buffer.writeln();

      for (int i = 0; i < keyTopics.length; i++) {
        buffer.writeln('${i + 1}. ${keyTopics[i]}');
      }
    }

    return buffer.toString();
  }

  // COPY NOTES
  Future<void> copySummary() async {
    if (!hasSummary) return;

    await Clipboard.setData(
      ClipboardData(text: buildCompleteNotes()),
    );

    if (!mounted) return;
    showMessage('Complete PDF notes copied successfully!');
  }

  // DOWNLOAD NOTES
  Future<void> downloadSummary() async {
    if (!hasSummary) return;

    try {
      final Uint8List bytes = Uint8List.fromList(
        utf8.encode(buildCompleteNotes()),
      );

      final savedPath = await FilePicker.saveFile(
        fileName: 'AI_StudyMate_Topic_Notes.txt',
        bytes: bytes,
      );

      if (!mounted) return;

      if (savedPath != null) {
        showMessage('PDF notes saved successfully!');
      } else {
        showMessage('Save cancelled.');
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to save notes: $e');
    }
  }

  // MARKDOWN STYLE
  MarkdownStyleSheet markdownStyle() {
    return MarkdownStyleSheet(
      h1: const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.bold,
        color: Color(0xFF3D287D),
        height: 1.5,
      ),
      h2: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: Color(0xFF7047EB),
        height: 1.6,
      ),
      h3: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(0xFF4C3A75),
        height: 1.5,
      ),
      p: const TextStyle(
        fontSize: 14,
        color: Colors.black87,
        height: 1.8,
      ),
      strong: const TextStyle(
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
      listBullet: const TextStyle(
        fontSize: 14,
        color: Color(0xFF7047EB),
      ),
      blockSpacing: 12,
      listIndent: 22,
    );
  }

  Widget markdownContent(String content) {
    if (content.trim().isEmpty) {
      return const Text(
        'No content available.',
        style: TextStyle(color: Colors.grey),
      );
    }

    return MarkdownBody(
      data: content,
      selectable: true,
      styleSheet: markdownStyle(),
    );
  }

  // TOPIC CARD
  Widget topicCard(
    Map<String, dynamic> topic,
    int index,
  ) {
    final title =
        topic['topicTitle']?.toString() ?? 'Topic ${index + 1}';

    final number =
        topic['topicNumber']?.toString() ?? '${index + 1}';

    final topicText = topic['summary']?.toString() ?? '';

    final points = parseStringList(
      topic['importantPoints'],
    );

    final topics = parseStringList(
      topic['keyTopics'],
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 5,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            16,
            0,
            16,
            18,
          ),
          iconColor: primaryColor,
          collapsedIconColor: Colors.grey,
          leading: CircleAvatar(
            backgroundColor: primaryColor.withValues(alpha: 0.1),
            child: Text(
              number,
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            '${points.length} important points • ${topics.length} key topics',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          children: [
            const Divider(),
            markdownContent(topicText),

            if (points.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Important Points',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              numberedList(points),
            ],

            if (topics.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Key Topics',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              numberedList(topics),
            ],
          ],
        ),
      ),
    );
  }

  // NUMBERED LIST
  Widget numberedList(List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(items.length, (index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 25,
                height: 25,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  items[index],
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // SECTION CARD
  Widget sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryColor, size: 23),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }

  // MESSAGE
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // BUILD UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        title: const Text(
          'PDF Summarizer',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    primaryColor,
                    const Color(0xFF9B7AF5),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.picture_as_pdf,
                    color: Colors.white,
                    size: 42,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'AI PDF Study Assistant',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Upload your PDF and get easy topic-wise study notes with important points.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            const Text(
              'Upload PDF Document',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            // UPLOAD AREA
            InkWell(
              onTap: isSummarizing ? null : pickPdf,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 30,
                  horizontal: 18,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.cloud_upload_outlined,
                      size: 55,
                      color: primaryColor,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Choose PDF File',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap here to browse your files',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'PDF files only (Max 10 MB)',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),

            // SELECTED PDF
            if (selectedPdf != null) ...[
              const Text(
                'Selected Document',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf,
                        color: Colors.red,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedPdf!.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            formatFileSize(selectedPdfSize),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: isSummarizing ? null : removePdf,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      tooltip: 'Remove PDF',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // SUMMARIZE BUTTON
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: isSummarizing ? null : summarizePdf,
                  icon: isSummarizing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(
                    isSummarizing
                        ? 'Generating Study Notes...'
                        : 'Generate Topic-wise Notes',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 25),

            // LOADING
            if (isSummarizing)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    CircularProgressIndicator(color: primaryColor),
                    const SizedBox(height: 15),
                    const Text(
                      'Preparing your topic-wise study notes...',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Large PDFs may take some time. Please do not close this screen.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

            // RESULTS
            if (hasSummary) ...[
              const SizedBox(height: 5),

              // RESULT HEADER
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your PDF Study Notes',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pdfFileName,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                    if (totalPages > 0) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Total Pages: $totalPages',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: copySummary,
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy Notes'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: downloadSummary,
                            icon: const Icon(Icons.download),
                            label: const Text('Download'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // TOPIC-WISE NOTES
              sectionCard(
                title: 'Topic-wise Study Notes',
                icon: Icons.menu_book,
                child: topicSummaries.isEmpty
                    ? const Text(
                        'Topic-wise notes were not received from the server. Please check the backend response.',
                        style: TextStyle(
                          color: Colors.orange,
                          height: 1.5,
                        ),
                      )
                    : Column(
                        children: List.generate(
                          topicSummaries.length,
                          (index) => topicCard(
                            topicSummaries[index],
                            index,
                          ),
                        ),
                      ),
              ),

              // COMPLETE SUMMARY
              sectionCard(
                title: 'Complete Detailed Summary',
                icon: Icons.description_outlined,
                child: markdownContent(summary),
              ),

              // IMPORTANT POINTS
              if (importantPoints.isNotEmpty)
                sectionCard(
                  title: 'Important Points',
                  icon: Icons.star_outline,
                  child: numberedList(importantPoints),
                ),

              // KEY TOPICS
              if (keyTopics.isNotEmpty)
                sectionCard(
                  title: 'Key Topics',
                  icon: Icons.topic_outlined,
                  child: numberedList(keyTopics),
                ),

              // SUCCESS MESSAGE
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green.shade700,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Your AI-generated topic-wise PDF study notes are ready.',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
