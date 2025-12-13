import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf_to_image_converter/pdf_to_image_converter.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PDF to Image Converter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const PdfConverterDemo(),
    );
  }
}

class PdfConverterDemo extends StatefulWidget {
  const PdfConverterDemo({super.key});

  @override
  State<PdfConverterDemo> createState() => _PdfConverterDemoState();
}

class _PdfConverterDemoState extends State<PdfConverterDemo> {
  final PdfImageConverter _converter = PdfImageConverter();
  List<Uint8List?> _renderedImages = [];
  bool _isLoading = false;
  String _statusMessage = 'No PDF loaded';
  double _renderQuality = 3.0;
  int _currentPage = 0;
  Uint8List? _currentImage;

  @override
  void dispose() {
    _converter.closePdf();
    super.dispose();
  }

  Future<void> _pickAndOpenPdf() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Opening file picker...';
    });

    try {
      final pdfPath = await PdfPicker.pickPdf();

      if (pdfPath != null) {
        setState(() => _statusMessage = 'Opening PDF...');
        await _converter.openPdf(pdfPath);

        setState(() {
          _statusMessage =
              'PDF loaded: ${_converter.pageCount} pages available';
          _currentPage = 0;
          _renderedImages = [];
          _currentImage = null;
        });
      } else {
        setState(() => _statusMessage = 'No file selected');
      }
    } catch (e) {
      setState(() => _statusMessage = 'Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _renderCurrentPage() async {
    if (!_converter.isOpen) {
      setState(() => _statusMessage = 'Please open a PDF first');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Rendering page ${_currentPage + 1}...';
    });

    try {
      final image = await _converter.renderPage(
        _currentPage,
        scale: _renderQuality,
      );

      if (image != null) {
        setState(() {
          _currentImage = image;
          _statusMessage =
              'Page ${_currentPage + 1} rendered (${image.lengthInBytes ~/ 1024} KB)';
        });
      }
    } catch (e) {
      setState(() => _statusMessage = 'Error rendering: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _renderAllPages() async {
    if (!_converter.isOpen) {
      setState(() => _statusMessage = 'Please open a PDF first');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Starting batch render...';
    });

    try {
      final images = await _converter.renderAllPages(
        scale: _renderQuality,
        onProgress: (current, total) {
          setState(() {
            _statusMessage = 'Rendering page $current of $total...';
          });
        },
      );

      setState(() {
        _renderedImages = images;
        _statusMessage = 'All ${images.length} pages rendered successfully';
      });
    } catch (e) {
      setState(() => _statusMessage = 'Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveCurrentImage() async {
    if (_currentImage == null) {
      setState(() => _statusMessage = 'Please render a page first');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Saving image...';
    });

    try {
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/page_${_currentPage + 1}.png';
      
      await _converter.saveImage(_currentImage!, filePath, (success) {
        setState(() {
          _statusMessage = success 
              ? 'Image saved to: $filePath' 
              : 'Failed to save image';
        });
      });
    } catch (e) {
      setState(() => _statusMessage = 'Error saving: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAllImages() async {
    if (_renderedImages.isEmpty) {
      setState(() => _statusMessage = 'Please render all pages first');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Starting batch save...';
    });

    try {
      final directory = await getApplicationDocumentsDirectory();
      final outputDir = '${directory.path}/pdf_images';
      
      final savedCount = await _converter.saveAllImages(
        _renderedImages,
        outputDir,
        fileNamePattern: 'page_{index}.png',
        onProgress: (current, total, success) {
          setState(() {
            _statusMessage =
                'Saving $current/$total... (${success ? "✓" : "✗"})';
          });
        },
      );

      setState(() {
        _statusMessage =
            'Saved $savedCount of ${_renderedImages.length} images to: $outputDir';
      });
    } catch (e) {
      setState(() => _statusMessage = 'Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _nextPage() {
    if (_converter.isOpen && _currentPage < _converter.pageCount - 1) {
      setState(() {
        _currentPage++;
        _currentImage = null;
      });
    }
  }

  void _previousPage() {
    if (_converter.isOpen && _currentPage > 0) {
      setState(() {
        _currentPage--;
        _currentImage = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('PDF to Image Converter Demo'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Card
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(_statusMessage),
                    if (_isLoading) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // PDF Controls
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _pickAndOpenPdf,
              icon: const Icon(Icons.folder_open),
              label: const Text('Open PDF File'),
            ),
            const SizedBox(height: 8),

            if (_converter.isOpen) ...[
              const Divider(),
              const SizedBox(height: 8),

              // Quality Control
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Render Quality: ${_renderQuality.toStringAsFixed(1)}x',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Slider(
                        value: _renderQuality,
                        min: 1.0,
                        max: 5.0,
                        divisions: 8,
                        label: '${_renderQuality.toStringAsFixed(1)}x',
                        onChanged: (value) {
                          setState(() => _renderQuality = value);
                        },
                      ),
                      const Text(
                        'Higher quality = larger file size',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Page Navigation
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: _currentPage > 0 ? _previousPage : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(
                        'Page ${_currentPage + 1} of ${_converter.pageCount}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      IconButton(
                        onPressed: _currentPage < _converter.pageCount - 1
                            ? _nextPage
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Single Page Operations
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _renderCurrentPage,
                      icon: const Icon(Icons.photo),
                      label: const Text('Render Page'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _currentImage != null && !_isLoading
                          ? _saveCurrentImage
                          : null,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Image'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Batch Operations
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Batch Operations',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _renderAllPages,
                      icon: const Icon(Icons.collections),
                      label: const Text('Render All'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _renderedImages.isNotEmpty && !_isLoading
                          ? _saveAllImages
                          : null,
                      icon: const Icon(Icons.save_alt),
                      label: const Text('Save All'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Preview
              if (_currentImage != null) ...[
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Preview',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _currentImage!,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
