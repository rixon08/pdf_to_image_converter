
# pdf_to_image_converter

A Flutter package that provides easy-to-use utilities for converting PDF documents to images. Perfect for apps that need to display, edit, or share PDF content as images.

## Features

- 📁 **PDF File Selection** - Built-in file picker for easy PDF selection
- 🖼️ **Page-by-Page Rendering** - Convert individual PDF pages to high-quality images
- 🎨 **Custom Quality Control** - Adjustable scale/quality settings (1x to 5x)
- 📦 **Batch Processing** - Render and save all pages at once with progress tracking
- 🔄 **Page Navigation** - Navigate through multi-page PDFs with ease
- 📐 **Page Dimensions** - Get page size and dimensions before rendering
- 💾 **File Export** - Save rendered images to files with custom paths and naming
- ⚡ **High Performance** - Optimized rendering with customizable scale
- 📊 **Progress Callbacks** - Track rendering and saving progress in real-time
- 📚 **Fully Documented** - 100% dartdoc coverage for all public APIs

## Installation 

1. Add the latest version of package to your pubspec.yaml (and run `dart pub get`):
```yaml
dependencies:
  pdf_to_image_converter: ^0.0.5
```
2. Import the package and use it in your Flutter App.
```dart
import 'package:pdf_to_image_converter/pdf_to_image_converter.dart';
```

## Example
The pdf_to_image_converter package allows you to select a PDF file, render its pages as images, and save them to the gallery.

<hr>

<table>
<tr>
<td>

```dart
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf_to_image_converter/pdf_to_image_converter.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PDF to Image Converter',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const PdfToImageScreen(),
    );
  }
}

class PdfToImageScreen extends StatefulWidget {
  const PdfToImageScreen({Key? key}) : super(key: key);

  @override
  State<PdfToImageScreen> createState() => _PdfToImageScreenState();
}

class _PdfToImageScreenState extends State<PdfToImageScreen> {
  final PdfImageConverter _converter = PdfImageConverter();
  Uint8List? _image;

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF to Image Converter'),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: <Widget>[
              ElevatedButton(
                child: const Text('Select PDF'),
                onPressed: () async {
                  final path = await PdfPicker.pickPdf();
                  if (path != null) {
                    await _converter.openPdf(path);
                    _image = await _converter.renderPage(0);
                    setState(() {});
                  }
                },
              ),
              if (_converter.isOpen)
                ElevatedButton(
                  child: const Text('Close PDF'),
                  onPressed: () async {
                    await _converter.closePdf();
                    setState(() {});
                  },
                ),
              if (_image != null) ...[
                const Text('Image area:'),
                Image(image: MemoryImage(_image!)),
                ElevatedButton(
                  child: const Text('Save Image'),
                  onPressed: () async {
                    if (_image != null) {
                      final directory = await getApplicationDocumentsDirectory();
                      final filePath = '${directory.path}/page_${_converter.currentPage + 1}.png';
                      
                      await _converter.saveImage(_image!, filePath, (bool isSuccess) {
                        _showSnackbar(
                          isSuccess
                              ? 'Image saved to: $filePath'
                              : 'Failed to save image.',
                        );
                      });
                    }
                  },
                ),
              ],
              if (_converter.isOpen) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    TextButton.icon(
                      onPressed: _converter.currentPage > 0
                          ? () async {
                              _image = await _converter.renderPage(
                                  _converter.currentPage - 1);
                              setState(() {});
                            }
                          : null,
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Previous'),
                    ),
                    TextButton.icon(
                      onPressed: _converter.currentPage < (_converter.pageCount - 1)
                          ? () async {
                              _image = await _converter.renderPage(
                                  _converter.currentPage + 1);
                              setState(() {});
                            }
                          : null,
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Next'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}


```

</td>
</tr>
</table>

## Quick Start

Here's a minimal example to get you started:

```dart
import 'dart:io';
import 'package:pdf_to_image_converter/pdf_to_image_converter.dart';
import 'package:path_provider/path_provider.dart';

// Pick a PDF file
final path = await PdfPicker.pickPdf();

if (path != null) {
  // Create converter instance
  final converter = PdfImageConverter();
  
  // Open the PDF
  await converter.openPdf(path);
  
  // Get page dimensions
  final size = await converter.getPageSize(0);
  print('Page size: ${size?.width} x ${size?.height}');
  
  // Render with custom quality (scale: 1.0 to 5.0)
  final imageBytes = await converter.renderPage(0, scale: 3.0);
  
  // Get directory to save image
  final directory = await getApplicationDocumentsDirectory();
  final filePath = '${directory.path}/page_1.png';
  
  // Save to file
  await converter.saveImage(imageBytes, filePath, (success) {
    print('Saved: $success');
  });
  
  // Clean up
  await converter.closePdf();
}
```

### Batch Processing

Convert all pages at once with progress tracking:

```dart
import 'dart:io';
import 'package:path_provider/path_provider.dart';

final path = await PdfPicker.pickPdf();
if (path != null) {
  final converter = PdfImageConverter();
  await converter.openPdf(path);
  
  // Render all pages with progress
  final images = await converter.renderAllPages(
    scale: 2.5,
    onProgress: (current, total) {
      print('Rendering: $current/$total');
    },
  );
  
  // Get output directory
  final directory = await getApplicationDocumentsDirectory();
  final outputDir = '${directory.path}/pdf_images';
  
  // Save all images with progress
  final saved = await converter.saveAllImages(
    images,
    outputDir,
    fileNamePattern: 'page_{index}.png',
    onProgress: (current, total, success) {
      print('Saving: $current/$total - Success: $success');
    },
  );
  
  print('Saved $saved images to $outputDir');
  await converter.closePdf();
}
```

## API Documentation

### PdfImageConverter

Main class for handling PDF to image conversion.

#### Properties

- `bool isOpen` - Returns true if a PDF is currently open
- `int pageCount` - Total number of pages in the open PDF
- `int currentPage` - Index of the currently rendered page

#### Methods

- `Future<void> openPdf(String path)` - Opens a PDF from file path
- `Future<void> closePdf()` - Closes the PDF and releases resources
- `Future<Uint8List?> renderPage(int pageIndex, {double scale, Color background})` - Renders a page as image with custom quality
- `Future<List<Uint8List?>> renderAllPages({double scale, Color background, Function(int, int)? onProgress})` - Renders all pages with progress tracking
- `Future<Size?> getPageSize(int pageIndex)` - Gets the dimensions of a specific page
- `Future<void> saveImage(Uint8List imageBytes, String filePath, Function(bool) onSave)` - Saves image to specified file path
- `Future<int> saveAllImages(List<Uint8List?> imagesList, String outputDirectory, {String fileNamePattern, Function(int, int, bool)? onProgress})` - Saves multiple images to directory with custom naming pattern

### PdfPicker

Utility class for PDF file selection.

#### Methods

- `static Future<String?> pickPdf()` - Opens file picker for PDF selection

## Platform Configuration

### Android

Add file access permissions to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
```

For Android 13+ (API 33+), also add:
```xml
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
```

### iOS

Add file picker permission to `ios/Runner/Info.plist`:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>We need access to select PDF files</string>
```

## Note on Saving Images

This package saves images to files on the device. To save to the gallery, use additional packages like `gallery_saver` or `image_gallery_saver` in combination with this package.

## Example App

For a complete working example, check the [example](example/) directory. It demonstrates:

- PDF file selection
- Adjustable quality/scale settings with slider
- Page rendering with custom quality
- Page navigation with page counter
- Batch rendering and saving all pages
- Progress tracking for batch operations
- Image preview
- Status updates and loading indicators

Run the example:
```bash
cd example
flutter pub get
flutter run
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Issues and Feedback

Please file issues, bugs, or feature requests in our [issue tracker](https://github.com/v1j4yk/pdf_to_image_converter/issues).

## Next Goals

 - Add support for more PDF functionalities like text extraction
 
 - [ ] Add more containers to the package.