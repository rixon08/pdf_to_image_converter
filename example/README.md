# PDF to Image Converter - Example App

This example demonstrates all features of the `pdf_to_image_converter` package.

## Features Demonstrated

This comprehensive example showcases:

- **PDF File Selection** - Using `PdfPicker.pickPdf()` to select PDF files
- **Quality Presets** - Dropdown to select from 6 quality levels (thumbnail, low, medium, high, print, ultra)
- **Page Rotation** - Dropdown to rotate pages at 0°, 90°, 180°, or 270°
- **PDF Metadata** - Display document title and page count
- **Thumbnail Generation** - Automatic generation of thumbnails for all pages
- **Interactive Thumbnails** - Horizontal scrollable strip with tap-to-view functionality
- **Page Range Rendering** - Specify start and end pages to render only a subset
- **Custom Per-Page Settings** - Render different pages with different quality and rotation settings
- **Batch Rendering** - Render all pages at once with progress tracking
- **Cancellation Support** - Cancel button to stop long-running operations
- **Page Size Information** - View dimensions of all pages in a dialog
- **Real-time Progress** - Live updates during rendering and saving operations
- **Interactive Viewer** - Pinch-to-zoom on rendered images
- **Page Navigation** - Previous/Next buttons with page counter

## Running the Example

1. Navigate to the example directory:
```bash
cd example
```

2. Get dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

## Usage

1. **Open PDF**: Tap "Open PDF" button to select a PDF file
2. **Select Quality**: Choose from the quality dropdown (thumbnail to ultra)
3. **Rotate Pages**: Select rotation angle from the dropdown
4. **View Thumbnails**: Scroll through thumbnails and tap to view full-size
5. **Navigate Pages**: Use previous/next buttons or tap thumbnails
6. **Render Range**: Set start/end page numbers and tap "Render Range"
7. **Custom Settings**: Tap "Custom Settings" to render first 3 pages with different settings
8. **Render All**: Tap "Render All" to convert all pages
9. **View Page Sizes**: Tap "Page Sizes" to see dimensions of all pages
10. **Cancel Operations**: Tap cancel icon in app bar during long operations

## Platform Setup

### Android

Add permissions to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
```

### iOS

Add permission to `ios/Runner/Info.plist`:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>We need access to select PDF files</string>
```

## Output

All rendered images are saved to the app's documents directory:
- Page ranges: `/pdf_page_range/`
- Custom settings: `/pdf_custom_settings/`
- All pages: `/pdf_all_pages/`

You can access these files using the device's file manager or through your app's documents directory.
