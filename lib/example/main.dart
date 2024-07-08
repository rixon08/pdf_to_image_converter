import 'package:flutter/material.dart';
import 'package:pdf_to_image_converter/pdf_to_image_converter.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PDF to Image Converter Example',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const PdfToImageConverter(),
    );
  }
}
