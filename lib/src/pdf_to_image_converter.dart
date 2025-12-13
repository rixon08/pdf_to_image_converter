import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf_image_renderer/pdf_image_renderer.dart';

/// A class that handles converting PDF documents to images.
///
/// This class provides methods to open PDF files, render individual pages
/// as images, and save those images to the device gallery.
///
/// Example usage:
/// ```dart
/// final converter = PdfImageConverter();
/// await converter.openPdf('/path/to/file.pdf');
/// final imageBytes = await converter.renderPage(0);
/// await converter.saveImage(imageBytes, (success) {
///   print('Save successful: $success');
/// });
/// await converter.closePdf();
/// ```
class PdfImageConverter {
  PdfImageRenderer? _pdf;
  bool _open = false;
  int? _pageCount;
  PdfImageRendererPageSize? _size;
  int _pageIndex = 0;

  /// Returns `true` if a PDF document is currently open.
  bool get isOpen => _open;

  /// Returns the total number of pages in the currently open PDF.
  ///
  /// Returns 0 if no PDF is open.
  int get pageCount => _pageCount ?? 0;

  /// Returns the index of the currently rendered page.
  int get currentPage => _pageIndex;

  /// Opens a PDF document from the specified file path.
  ///
  /// If a PDF is already open, it will be closed before opening the new one.
  /// The [path] parameter should be an absolute file path to a valid PDF file.
  ///
  /// Throws an exception if the file cannot be opened or is not a valid PDF.
  Future<void> openPdf(String path) async {
    if (_pdf != null) {
      await _pdf!.close();
    }
    _pdf = PdfImageRenderer(path: path);
    await _pdf!.open();
    _open = true;
    _pageCount = await _pdf!.getPageCount();
  }

  /// Closes the currently open PDF document and releases resources.
  ///
  /// It's important to call this method when you're done with a PDF to free up memory.
  Future<void> closePdf() async {
    if (_pdf != null) {
      await _pdf!.close();
      _pdf = null;
      _open = false;
    }
  }

  /// Renders a specific page of the PDF as an image.
  ///
  /// The [pageIndex] is zero-based (0 for the first page).
  /// The [scale] parameter controls the rendering quality (default is 3).
  /// Higher scale values produce higher quality images but use more memory.
  ///
  /// Returns a [Uint8List] containing the rendered image data in PNG format,
  /// or `null` if the rendering fails.
  ///
  /// The image is rendered with a white background by default.
  Future<Uint8List?> renderPage(
    int pageIndex, {
    double scale = 3.0,
    Color background = Colors.white,
  }) async {
    _size = await _pdf!.getPageSize(pageIndex: pageIndex);
    final renderedImage = await _pdf!.renderPage(
      pageIndex: pageIndex,
      background: background,
      scale: scale,
      x: 0,
      y: 0,
      width: _size!.width,
      height: _size!.height,
    );
    _pageIndex = pageIndex;
    return renderedImage;
  }

  /// Renders all pages of the PDF as images.
  ///
  /// The [scale] parameter controls the rendering quality (default is 3).
  /// The [onProgress] callback is invoked after each page is rendered,
  /// passing the current page index and total page count.
  ///
  /// Returns a list of [Uint8List] containing all rendered pages,
  /// or an empty list if the PDF is not open.
  ///
  /// Example:
  /// ```dart
  /// final images = await converter.renderAllPages(
  ///   scale: 2.0,
  ///   onProgress: (current, total) {
  ///     print('Rendered $current of $total pages');
  ///   },
  /// );
  /// ```
  Future<List<Uint8List?>> renderAllPages({
    double scale = 3.0,
    Color background = Colors.white,
    Function(int current, int total)? onProgress,
  }) async {
    if (!_open || _pdf == null) return [];

    final List<Uint8List?> images = [];
    for (int i = 0; i < pageCount; i++) {
      final image = await renderPage(i, scale: scale, background: background);
      images.add(image);
      onProgress?.call(i + 1, pageCount);
    }
    return images;
  }

  /// Gets the dimensions of a specific page.
  ///
  /// The [pageIndex] is zero-based (0 for the first page).
  /// Returns a [Size] object containing the page width and height in points,
  /// or null if the page cannot be accessed.
  ///
  /// This is useful for determining the aspect ratio or dimensions
  /// before rendering the page.
  Future<Size?> getPageSize(int pageIndex) async {
    if (!_open || _pdf == null) return null;
    final size = await _pdf!.getPageSize(pageIndex: pageIndex);
    return Size(size.width.toDouble(), size.height.toDouble());
  }

  /// Saves the rendered image to a file.
  ///
  /// The [imageBytes] should contain the image data (typically from [renderPage]).
  /// The [filePath] specifies where to save the image (must include filename).
  /// The [onSave] callback is invoked with `true` if the save was successful,
  /// or `false` if it failed.
  ///
  /// Example:
  /// ```dart
  /// await converter.saveImage(
  ///   imageBytes, 
  ///   '/path/to/output/page_1.png',
  ///   (success) => print('Saved: $success')
  /// );
  /// ```
  Future<void> saveImage(
    Uint8List imageBytes,
    String filePath,
    Function(bool) onSave,
  ) async {
    try {
      final file = File(filePath);
      await file.create(recursive: true);
      await file.writeAsBytes(imageBytes);
      onSave(true);
    } catch (e) {
      onSave(false);
    }
  }

  /// Saves multiple images to files.
  ///
  /// The [imagesList] should contain multiple image data bytes.
  /// The [outputDirectory] specifies where to save the images.
  /// The [fileNamePattern] is a pattern for naming files. Use {index} for page number.
  /// Default pattern is 'page_{index}.png'.
  /// The [onProgress] callback is invoked after each image is saved,
  /// passing the current index, total count, and success status.
  ///
  /// Returns the number of successfully saved images.
  ///
  /// Example:
  /// ```dart
  /// final images = await converter.renderAllPages();
  /// final saved = await converter.saveAllImages(
  ///   images,
  ///   '/path/to/output',
  ///   fileNamePattern: 'page_{index}.png',
  ///   onProgress: (current, total, success) {
  ///     print('Saved $current/$total - Success: $success');
  ///   },
  /// );
  /// ```
  Future<int> saveAllImages(
    List<Uint8List?> imagesList,
    String outputDirectory, {
    String fileNamePattern = 'page_{index}.png',
    Function(int current, int total, bool success)? onProgress,
  }) async {
    int successCount = 0;
    final dir = Directory(outputDirectory);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    
    for (int i = 0; i < imagesList.length; i++) {
      final imageBytes = imagesList[i];
      if (imageBytes != null) {
        try {
          final fileName = fileNamePattern.replaceAll('{index}', '${i + 1}');
          final filePath = '${outputDirectory}${Platform.pathSeparator}$fileName';
          final file = File(filePath);
          await file.writeAsBytes(imageBytes);
          successCount++;
          onProgress?.call(i + 1, imagesList.length, true);
        } catch (e) {
          onProgress?.call(i + 1, imagesList.length, false);
        }
      }
    }
    return successCount;
  }
}

/// A utility class for selecting PDF files from the device.
///
/// This class provides a simple interface for opening a file picker
/// that allows users to select PDF documents.
class PdfPicker {
  /// Opens a file picker dialog filtered to show only PDF files.
  ///
  /// Returns the absolute path to the selected PDF file, or `null`
  /// if the user cancels the selection.
  ///
  /// Example:
  /// ```dart
  /// final path = await PdfPicker.pickPdf();
  /// if (path != null) {
  ///   // Use the selected PDF file
  /// }
  /// ```
  static Future<String?> pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    return result?.files.first.path;
  }
}
