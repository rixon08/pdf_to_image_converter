import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf_image_renderer/pdf_image_renderer.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';

class PdfToImageConverter extends StatefulWidget {
  const PdfToImageConverter({Key? key}) : super(key: key);

  @override
  State<PdfToImageConverter> createState() => _PdfToImageConverterState();
}

class _PdfToImageConverterState extends State<PdfToImageConverter> {
  int pageIndex = 0;
  Uint8List? image;
  bool open = false;
  PdfImageRendererPdf? pdf;
  int? pageCount;
  PdfImageRendererPageSize? size;

  @override
  void initState() {
    super.initState();
  }

  Future<void> renderPage(int pageIndex) async {
    size = await pdf!.getPageSize(pageIndex: pageIndex);
    final renderedImage = await pdf!.renderPage(
      pageIndex: pageIndex,
      background: Colors.white,
      scale: 3,
      x: 0,
      y: 0,
      width: size!.width,
      height: size!.height,
    );

    setState(() {
      image = renderedImage;
    });
  }

  Future<void> openPdf({required String path}) async {
    if (pdf != null) {
      await pdf!.close();
    }
    pdf = PdfImageRendererPdf(path: path);
    await pdf!.open();
    setState(() {
      open = true;
    });
    pageCount = await pdf!.getPageCount();
  }

  Future<void> closePdf() async {
    if (pdf != null) {
      await pdf!.close();
      setState(() {
        pdf = null;
        open = false;
      });
    }
  }

  Future<void> saveImage(Uint8List imageBytes) async {
    final result = await ImageGallerySaver.saveImage(imageBytes);
    if (result['isSuccess']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Image successfully saved to gallery.'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save image.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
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
                  final result = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['pdf'],
                  );

                  if (result != null) {
                    await openPdf(path: result.files.first.path!);
                    pageIndex = 0;
                    await renderPage(pageIndex);
                  }
                },
              ),
              if (open)
                ElevatedButton(
                  child: const Text('Close PDF'),
                  onPressed: () async {
                    await closePdf();
                  },
                ),
              if (image != null) ...[
                const Text('Image area:'),
                Image(image: MemoryImage(image!)),
                ElevatedButton(
                  child: const Text('Save Image'),
                  onPressed: () async {
                    if (image != null) {
                      await saveImage(image!);
                    }
                  },
                ),
              ],
              if (open) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    TextButton.icon(
                      onPressed: pageIndex > 0
                          ? () async {
                              pageIndex -= 1;
                              await renderPage(pageIndex);
                            }
                          : null,
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Previous'),
                    ),
                    TextButton.icon(
                      onPressed: pageIndex < (pageCount! - 1)
                          ? () async {
                              pageIndex += 1;
                              await renderPage(pageIndex);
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
