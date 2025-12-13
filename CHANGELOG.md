## [0.0.4] - 2025-12-13
### Changed
- **BREAKING**: Removed deprecated `image_gallery_saver` dependency
- **BREAKING**: `saveImage()` now requires a `filePath` parameter to specify where to save the image
- **BREAKING**: `saveAllImages()` now requires an `outputDirectory` parameter and supports custom file naming patterns
- Updated save functionality to use native Dart file I/O instead of gallery saving
- Updated package description to reflect file-based saving instead of gallery saving

### Added
- Added `dart:io` import for file operations
- Added `fileNamePattern` parameter to `saveAllImages()` method with `{index}` placeholder support
- Automatic directory creation for batch save operations

### Fixed
- Fixed dependency issues with outdated `image_gallery_saver` package
- Updated example code to use new file-based saving API
- Updated README with corrected API documentation and examples

## [0.0.3] - 2025-12-13
### Added
- 🎨 **Custom quality control** - `renderPage()` now accepts optional `scale` and `background` parameters
- 📦 **Batch processing** - New `renderAllPages()` method to render all pages at once
- 📐 **Page dimensions** - New `getPageSize()` method to get page dimensions before rendering
- 💾 **Batch saving** - New `saveAllImages()` method to save multiple images
- 📊 **Progress callbacks** - Real-time progress tracking for batch operations
- Comprehensive dartdoc comments for all public API members (100% documentation coverage)
- Proper example application in `example/` directory following Dart conventions
- Example README with platform setup instructions and usage guide
- Enhanced example app with quality slider, batch operations, and progress indicators

### Changed
- Updated `file_picker` dependency constraint to support latest versions (^8.0.0)
- Moved `mockito` to dev_dependencies for proper package structure
- Enhanced package description to meet pub.dev requirements
- Improved example app UI with better user feedback and status updates

### Fixed
- Code formatting issues - all files now follow Dart style guidelines
- Package structure now follows Dart conventions with proper example placement

## [0.0.2] - 2024-07-21
### Added
- Added `onSave` callback in `saveImage` method to notify about save status.

### Fixed
- Fixed issue with rendering specific PDF pages.
