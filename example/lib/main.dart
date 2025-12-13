import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf_to_image_converter/pdf_to_image_converter.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PDF to Image Converter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: const PdfToImageScreen(),
    );
  }
}

class PdfToImageScreen extends StatefulWidget {
  const PdfToImageScreen({super.key});

  @override
  State<PdfToImageScreen> createState() => _PdfToImageScreenState();
}

class _PdfToImageScreenState extends State<PdfToImageScreen> {
  final PdfImageConverter _converter = PdfImageConverter();
  Uint8List? _image;
  bool _isLoading = false;
  String? _pdfFileName;

  @override
  void dispose() {
    _converter.closePdf();
    super.dispose();
  }

  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red[700] : Colors.green[700],
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Future<void> _selectPdf() async {
    setState(() => _isLoading = true);
    try {
      final path = await PdfPicker.pickPdf();
      if (path != null) {
        await _converter.openPdf(path);
        _pdfFileName = path.split('/').last.split('\\').last;
        _image = await _converter.renderPage(0);
        _showSnackbar('PDF loaded successfully!');
        setState(() {});
      }
    } catch (e) {
      _showSnackbar('Error loading PDF: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _closePdf() async {
    await _converter.closePdf();
    setState(() {
      _image = null;
      _pdfFileName = null;
    });
    _showSnackbar('PDF closed');
  }

  Future<void> _saveImage() async {
    if (_image == null) return;
    setState(() => _isLoading = true);
    try {
      await _converter.saveImage(_image!, (bool isSuccess) {
        _showSnackbar(
          isSuccess ? 'Image saved to gallery!' : 'Failed to save image',
          isError: !isSuccess,
        );
      });
    } catch (e) {
      _showSnackbar('Error saving image: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _navigatePage(int pageIndex) async {
    setState(() => _isLoading = true);
    try {
      _image = await _converter.renderPage(pageIndex);
      setState(() {});
    } catch (e) {
      _showSnackbar('Error rendering page: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF to Image Converter'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Processing...'),
                  ],
                ),
              )
            : _converter.isOpen
                ? _buildPdfView()
                : _buildEmptyState(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.picture_as_pdf,
              size: 120,
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              'No PDF Selected',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              'Select a PDF file to convert pages to images',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _selectPdf,
              icon: const Icon(Icons.folder_open),
              label: const Text('Select PDF'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfView() {
    return Column(
      children: [
        // PDF Info Card
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.description,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _pdfFileName ?? 'PDF Document',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_converter.pageCount} pages',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _closePdf,
                      icon: const Icon(Icons.close),
                      tooltip: 'Close PDF',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Page Image
        Expanded(
          child: _image != null
              ? InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Center(
                    child: Card(
                      margin: const EdgeInsets.all(16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(
                          _image!,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                )
              : const Center(
                  child: CircularProgressIndicator(),
                ),
        ),

        // Page Navigation
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Column(
              children: [
                Text(
                  'Page ${_converter.currentPage + 1} of ${_converter.pageCount}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Previous Button
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _converter.currentPage > 0
                            ? () => _navigatePage(_converter.currentPage - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Previous'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Next Button
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _converter.currentPage <
                                (_converter.pageCount - 1)
                            ? () => _navigatePage(_converter.currentPage + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        label: const Text('Next'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Save Button
                FilledButton.icon(
                  onPressed: _image != null ? _saveImage : null,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Current Page to Gallery'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
