# PDF to Image Converter Example

This example demonstrates how to use the `pdf_to_image_converter` package to convert PDF documents to images in a Flutter application.

## Features Demonstrated

- **PDF Selection**: Use the file picker to select a PDF document
- **Page Rendering**: Convert PDF pages to images
- **Navigation**: Navigate between different pages of the PDF
- **Image Saving**: Save rendered images to the device gallery

## Getting Started

1. Install dependencies:
   ```bash
   flutter pub get
   ```

2. Run the app:
   ```bash
   flutter run
   ```

## Usage

### Basic Usage

```dart
import 'package:pdf_to_image_converter/pdf_to_image_converter.dart';

// Create a converter instance
final converter = PdfImageConverter();

// Pick and open a PDF
final path = await PdfPicker.pickPdf();
if (path != null) {
  await converter.openPdf(path);
  
  // Render the first page
  final imageBytes = await converter.renderPage(0);
  
  // Save the image
  await converter.saveImage(imageBytes, (success) {
    print('Image saved: $success');
  });
  
  // Close when done
  await converter.closePdf();
}
```

## Platform Setup

### Android

Add the following permissions to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
```

### iOS

Add the following keys to `ios/Runner/Info.plist`:

```xml
<key>NSPhotoLibraryAddUsageDescription</key>
<string>We need access to save images to your photo library</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>We need access to your photo library</string>
```
