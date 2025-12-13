library pdf_to_image_converter;

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf_image_renderer/pdf_image_renderer.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';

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
  PdfImageRendererPdf? _pdf;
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
    _pdf = PdfImageRendererPdf(path: path);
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
  /// Returns a [Uint8List] containing the rendered image data in PNG format,
  /// or `null` if the rendering fails.
  ///
  /// The image is rendered at 3x scale for better quality with a white background.
  Future<Uint8List?> renderPage(int pageIndex) async {
    _size = await _pdf!.getPageSize(pageIndex: pageIndex);
    final renderedImage = await _pdf!.renderPage(
      pageIndex: pageIndex,
      background: Colors.white,
      scale: 3,
      x: 0,
      y: 0,
      width: _size!.width,
      height: _size!.height,
    );
    _pageIndex = pageIndex;
    return renderedImage;
  }

  /// Saves the rendered image to the device gallery.
  ///
  /// The [imageBytes] should contain the image data (typically from [renderPage]).
  /// The [onSave] callback is invoked with `true` if the save was successful,
  /// or `false` if it failed.
  Future<void> saveImage(Uint8List imageBytes, Function(bool) onSave) async {
    final result = await ImageGallerySaver.saveImage(imageBytes);
    onSave(result['isSuccess']);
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
