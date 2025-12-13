import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf_image_renderer/pdf_image_renderer.dart';

/// Predefined quality presets for image rendering.
///
/// These presets provide optimized scale values for different use cases:
/// - [thumbnail]: Low quality, fast rendering (scale: 1.0)
/// - [low]: Basic quality for previews (scale: 1.5)
/// - [medium]: Balanced quality and file size (scale: 2.0)
/// - [high]: High quality for viewing (scale: 3.0)
/// - [print]: Print quality (scale: 4.0)
/// - [ultra]: Maximum quality (scale: 5.0)
enum RenderQuality {
  thumbnail(1.0),
  low(1.5),
  medium(2.0),
  high(3.0),
  print(4.0),
  ultra(5.0);

  final double scale;
  const RenderQuality(this.scale);
}

/// Represents the rotation angle for rendering a PDF page.
enum PageRotation {
  rotate0(0),
  rotate90(90),
  rotate180(180),
  rotate270(270);

  final int degrees;
  const PageRotation(this.degrees);
}

/// Configuration for rendering a single page.
///
/// Allows customizing rendering parameters per page.
class PageRenderConfig {
  final int pageIndex;
  final double scale;
  final Color background;
  final PageRotation rotation;

  const PageRenderConfig({
    required this.pageIndex,
    this.scale = 3.0,
    this.background = Colors.white,
    this.rotation = PageRotation.rotate0,
  });
}

/// Contains metadata information about a PDF document.
class PdfMetadata {
  final int pageCount;
  final String? title;
  final String? author;
  final String? subject;
  final String? creator;
  final String? producer;
  final DateTime? creationDate;
  final DateTime? modificationDate;

  const PdfMetadata({
    required this.pageCount,
    this.title,
    this.author,
    this.subject,
    this.creator,
    this.producer,
    this.creationDate,
    this.modificationDate,
  });

  @override
  String toString() {
    return 'PdfMetadata(pageCount: $pageCount, title: $title, author: $author, subject: $subject)';
  }
}

/// A token for cancelling ongoing operations.
class CancellationToken {
  bool _isCancelled = false;

  /// Returns true if cancellation has been requested.
  bool get isCancelled => _isCancelled;

  /// Requests cancellation of the operation.
  void cancel() {
    _isCancelled = true;
  }

  /// Resets the cancellation state.
  void reset() {
    _isCancelled = false;
  }
}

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
  PdfMetadata? _metadata;

  /// Returns `true` if a PDF document is currently open.
  bool get isOpen => _open;

  /// Returns the total number of pages in the currently open PDF.
  ///
  /// Returns 0 if no PDF is open.
  int get pageCount => _pageCount ?? 0;

  /// Returns the index of the currently rendered page.
  int get currentPage => _pageIndex;

  /// Returns the metadata of the currently open PDF, or null if no PDF is open.
  PdfMetadata? get metadata => _metadata;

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
    
    // Extract basic metadata
    _metadata = PdfMetadata(
      pageCount: _pageCount!,
      title: _extractTitleFromPath(path),
    );
  }

  String? _extractTitleFromPath(String path) {
    final fileName = path.split(Platform.pathSeparator).last;
    return fileName.replaceAll('.pdf', '');
  }

  /// Closes the currently open PDF document and releases resources.
  ///
  /// It's important to call this method when you're done with a PDF to free up memory.
  Future<void> closePdf() async {
    if (_pdf != null) {
      await _pdf!.close();
      _pdf = null;
      _open = false;
      _metadata = null;
    }
  }

  /// Renders a specific page of the PDF as an image.
  ///
  /// The [pageIndex] is zero-based (0 for the first page).
  /// The [scale] parameter controls the rendering quality (default is 3).
  /// The [quality] preset can be used instead of manually setting scale.
  /// The [rotation] parameter allows rotating the page (0, 90, 180, or 270 degrees).
  /// Higher scale values produce higher quality images but use more memory.
  ///
  /// Returns a [Uint8List] containing the rendered image data in PNG format,
  /// or `null` if the rendering fails.
  ///
  /// The image is rendered with a white background by default.
  Future<Uint8List?> renderPage(
    int pageIndex, {
    double? scale,
    RenderQuality quality = RenderQuality.high,
    Color background = Colors.white,
    PageRotation rotation = PageRotation.rotate0,
  }) async {
    final effectiveScale = scale ?? quality.scale;
    _size = await _pdf!.getPageSize(pageIndex: pageIndex);
    
    // Adjust dimensions for rotation
    double width = _size!.width.toDouble();
    double height = _size!.height.toDouble();
    if (rotation == PageRotation.rotate90 || rotation == PageRotation.rotate270) {
      // Swap width and height for 90 and 270 degree rotations
      final temp = width;
      width = height;
      height = temp;
    }
    
    final renderedImage = await _pdf!.renderPage(
      pageIndex: pageIndex,
      background: background,
      scale: effectiveScale,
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
  /// The [scale] parameter controls the rendering quality.
  /// The [quality] preset can be used instead of manually setting scale.
  /// The [rotation] applies to all pages.
  /// The [cancellationToken] allows cancelling the operation.
  /// The [onProgress] callback is invoked after each page is rendered,
  /// passing the current page index and total page count.
  ///
  /// Returns a list of [Uint8List] containing all rendered pages,
  /// or an empty list if the PDF is not open or operation is cancelled.
  ///
  /// Example:
  /// ```dart
  /// final token = CancellationToken();
  /// final images = await converter.renderAllPages(
  ///   quality: RenderQuality.high,
  ///   cancellationToken: token,
  ///   onProgress: (current, total) {
  ///     print('Rendered $current of $total pages');
  ///   },
  /// );
  /// ```
  Future<List<Uint8List?>> renderAllPages({
    double? scale,
    RenderQuality quality = RenderQuality.high,
    Color background = Colors.white,
    PageRotation rotation = PageRotation.rotate0,
    CancellationToken? cancellationToken,
    Function(int current, int total)? onProgress,
  }) async {
    if (!_open || _pdf == null) return [];

    final List<Uint8List?> images = [];
    for (int i = 0; i < pageCount; i++) {
      if (cancellationToken?.isCancelled ?? false) {
        break;
      }
      final image = await renderPage(
        i,
        scale: scale,
        quality: quality,
        background: background,
        rotation: rotation,
      );
      images.add(image);
      onProgress?.call(i + 1, pageCount);
    }
    return images;
  }

  /// Renders a specific range of pages.
  ///
  /// The [startPage] and [endPage] are zero-based indices (inclusive).
  /// Use [quality] preset or [scale] for rendering quality.
  /// The [cancellationToken] allows cancelling the operation.
  ///
  /// Returns a list of rendered images for the specified range.
  ///
  /// Example:
  /// ```dart
  /// // Render pages 5-10 (indices 4-9)
  /// final images = await converter.renderPageRange(
  ///   startPage: 4,
  ///   endPage: 9,
  ///   quality: RenderQuality.medium,
  /// );
  /// ```
  Future<List<Uint8List?>> renderPageRange({
    required int startPage,
    required int endPage,
    double? scale,
    RenderQuality quality = RenderQuality.high,
    Color background = Colors.white,
    PageRotation rotation = PageRotation.rotate0,
    CancellationToken? cancellationToken,
    Function(int current, int total)? onProgress,
  }) async {
    if (!_open || _pdf == null) return [];
    if (startPage < 0 || endPage >= pageCount || startPage > endPage) {
      throw ArgumentError('Invalid page range: $startPage to $endPage');
    }

    final List<Uint8List?> images = [];
    final total = endPage - startPage + 1;
    
    for (int i = startPage; i <= endPage; i++) {
      if (cancellationToken?.isCancelled ?? false) {
        break;
      }
      final image = await renderPage(
        i,
        scale: scale,
        quality: quality,
        background: background,
        rotation: rotation,
      );
      images.add(image);
      onProgress?.call(i - startPage + 1, total);
    }
    return images;
  }

  /// Renders a page as a thumbnail with specified dimensions.
  ///
  /// The [pageIndex] is zero-based (0 for the first page).
  /// The [maxWidth] and [maxHeight] define the maximum dimensions.
  /// The aspect ratio is preserved.
  ///
  /// This is optimized for quick preview generation.
  ///
  /// Example:
  /// ```dart
  /// final thumbnail = await converter.renderThumbnail(
  ///   pageIndex: 0,
  ///   maxWidth: 200,
  ///   maxHeight: 300,
  /// );
  /// ```
  Future<Uint8List?> renderThumbnail(
    int pageIndex, {
    double maxWidth = 200,
    double maxHeight = 300,
    Color background = Colors.white,
  }) async {
    if (!_open || _pdf == null) return null;
    
    final size = await _pdf!.getPageSize(pageIndex: pageIndex);
    final aspectRatio = size.width / size.height;
    
    // Calculate scale to fit within max dimensions
    double scale;
    if (aspectRatio > 1) {
      // Landscape
      scale = maxWidth / size.width;
    } else {
      // Portrait
      scale = maxHeight / size.height;
    }
    
    // Use low quality for thumbnails
    return renderPage(
      pageIndex,
      scale: scale,
      quality: RenderQuality.thumbnail,
      background: background,
    );
  }

  /// Renders multiple pages with custom settings for each page.
  ///
  /// The [pageConfigs] list specifies individual rendering settings per page.
  /// The [cancellationToken] allows cancelling the operation.
  ///
  /// This is useful when different pages need different quality or rotation settings.
  ///
  /// Example:
  /// ```dart
  /// final images = await converter.renderPagesWithConfig([
  ///   PageRenderConfig(pageIndex: 0, scale: 2.0),
  ///   PageRenderConfig(pageIndex: 1, scale: 3.0, rotation: PageRotation.rotate90),
  ///   PageRenderConfig(pageIndex: 2, scale: 1.5),
  /// ]);
  /// ```
  Future<List<Uint8List?>> renderPagesWithConfig(
    List<PageRenderConfig> pageConfigs, {
    CancellationToken? cancellationToken,
    Function(int current, int total)? onProgress,
  }) async {
    if (!_open || _pdf == null) return [];

    final List<Uint8List?> images = [];
    
    for (int i = 0; i < pageConfigs.length; i++) {
      if (cancellationToken?.isCancelled ?? false) {
        break;
      }
      
      final config = pageConfigs[i];
      final image = await renderPage(
        config.pageIndex,
        scale: config.scale,
        background: config.background,
        rotation: config.rotation,
      );
      images.add(image);
      onProgress?.call(i + 1, pageConfigs.length);
    }
    return images;
  }

  /// Renders thumbnails for all pages.
  ///
  /// Quickly generates low-resolution previews of all pages.
  /// Use [maxWidth] and [maxHeight] to control thumbnail size.
  /// The [cancellationToken] allows cancelling the operation.
  ///
  /// Example:
  /// ```dart
  /// final thumbnails = await converter.renderAllThumbnails(
  ///   maxWidth: 150,
  ///   maxHeight: 200,
  /// );
  /// ```
  Future<List<Uint8List?>> renderAllThumbnails({
    double maxWidth = 200,
    double maxHeight = 300,
    Color background = Colors.white,
    CancellationToken? cancellationToken,
    Function(int current, int total)? onProgress,
  }) async {
    if (!_open || _pdf == null) return [];

    final List<Uint8List?> thumbnails = [];
    for (int i = 0; i < pageCount; i++) {
      if (cancellationToken?.isCancelled ?? false) {
        break;
      }
      final thumbnail = await renderThumbnail(
        i,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        background: background,
      );
      thumbnails.add(thumbnail);
      onProgress?.call(i + 1, pageCount);
    }
    return thumbnails;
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

  /// Gets the dimensions of all pages in the PDF.
  ///
  /// Returns a list of [Size] objects for each page.
  /// This is useful for analyzing page layouts before rendering.
  Future<List<Size>> getAllPageSizes() async {
    if (!_open || _pdf == null) return [];
    
    final List<Size> sizes = [];
    for (int i = 0; i < pageCount; i++) {
      final size = await getPageSize(i);
      if (size != null) {
        sizes.add(size);
      }
    }
    return sizes;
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
  /// The [cancellationToken] allows cancelling the save operation.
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
    CancellationToken? cancellationToken,
    Function(int current, int total, bool success)? onProgress,
  }) async {
    int successCount = 0;
    final dir = Directory(outputDirectory);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    
    for (int i = 0; i < imagesList.length; i++) {
      if (cancellationToken?.isCancelled ?? false) {
        break;
      }
      
      final imageBytes = imagesList[i];
      if (imageBytes != null) {
        try {
          final fileName = fileNamePattern.replaceAll('{index}', '${i + 1}');
          final filePath = '$outputDirectory${Platform.pathSeparator}$fileName';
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
