import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf_thumbnail/pdf_thumbnail.dart';
import 'package:pdftron_flutter/pdftron_flutter.dart';
import 'package:rica/tools/AppBarComponent.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class MergePdf extends StatefulWidget {
  final Color bgColor;
  final Color cardColor;
  final Color textColor;

  const MergePdf({
    required this.bgColor,
    required this.cardColor,
    required this.textColor,
    super.key,
  });

  @override
  State<MergePdf> createState() => _MergePdfState();
}

class _MergePdfState extends State<MergePdf> {
  List<PdfFileModel> pdfFiles = [];
  Box pdfBox = Hive.box('rica-history');

  @override
  void initState() {
    super.initState();
    PdftronFlutter.initialize(); // If using no license
  }

  String formatBytes(int bytes, [int decimals = 2]) {
    if (bytes == 0) return "0 Bytes";

    const k = 1024;
    const sizes = ["Bytes", "KB", "MB", "GB", "TB"];

    int i = (bytes == 0) ? 0 : (log(bytes) / log(k)).floor();

    double value = bytes / pow(k, i);

    return "${value.toStringAsFixed(decimals)} ${sizes[i]}";
  }

  // ---------- PICK MULTIPLE PDF FILES ----------
  Future<void> pickPdfFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
    );

    if (result == null) return;

    for (var file in result.files) {
      // int? pages = await PdftronFlutter.getPageCount();
      int? pages = 0;
      setState(() {
        pdfFiles.add(
          PdfFileModel(
            path: file.path!,
            name: file.name,
            page: pages,
            size: formatBytes(file.size),
          ),
        );
      });
    }
  }

  void argumentFiles(List recievedFiles) async {
    for (String path in recievedFiles) {
      // File file = File(path);
      // int size = await file.length();
      int size = 0;
      String filename = path.split("/").last;
      int? pages = 0;
      setState(() {
        pdfFiles.add(
          PdfFileModel(
            path: path,
            name: filename,
            page: pages,
            size: formatBytes(size),
          ),
        );
      });
    }
  }

  void saveFileHistory(String path, {int? size = 0, int? pageCount = 0}) async {
    // Store in Hive
    final String fileName = path.split("/").last;
    final String exten = fileName.split(".").last;
    DateTime now = DateTime.now();

    await pdfBox.put(fileName, {
      "date": now.day,
      "month": now.month,
      "hour": now.hour,
      "minute": now.minute,
      "edited": "pdf-merged",
      "type": "converted",
      "ext": exten,
      "page": pageCount,
      "path": path,
      "size": formatBytes(size!),
    });
  }

  // ---------- MERGE PDF (you can add logic here) ----------
  void mergePdfs() async {
    // TODO: Add your merge logic
    print("Merging: ${pdfFiles.map((e) => e.name).toList()}");
    final (path, size) = await pickMergeAndSavePdf();
    if (path != null) {
      print("Merged PDF saved at: $path");
    } else {
      print("User cancelled saving.");
    }
    if (path != null) {
      saveFileHistory(path, size: size);
    }
    setState(() {
      pdfFiles.clear();
    });
  }

  Future<(String?, int)> pickMergeAndSavePdf() async {
    // 1️⃣ Pick multiple PDFs

    // 2️⃣ Create final merged document
    final PdfDocument finalDoc = PdfDocument();

    for (PdfFileModel pdf in pdfFiles) {
      final bytes = File(pdf.path).readAsBytesSync();
      final PdfDocument doc = PdfDocument(inputBytes: bytes);

      // Add all pages of doc to finalDoc
      for (int i = 0; i < doc.pages.count; i++) {
        final page = doc.pages[i];
        final newPage = finalDoc.pages.add();
        newPage.graphics.drawPdfTemplate(page.createTemplate(), Offset(0, 0));
      }

      doc.dispose();
    }

    final List<int> mergedBytes = await finalDoc.save();
    finalDoc.dispose();
    final Directory dir = await getTemporaryDirectory();
    // 3️⃣ Save file (prompt user)
    final String tempPath = "${dir.path}/${pdfFiles[0].name}-rica-merged.pdf";
    final File tempFile = File(tempPath);
    await tempFile.writeAsBytes(mergedBytes, flush: true);

    final params = SaveFileDialogParams(
      fileName: "${pdfFiles[0].name}-rica-merged.pdf",
      sourceFilePath: tempFile.path,
      mimeTypesFilter: ["application/pdf"],
    );

    final String? savedPath = await FlutterFileDialog.saveFile(params: params);
    pdfFiles.clear();
    int size = await tempFile.length();
    if (savedPath == null) {
      return (null, size); // null if user cancelled
    } else {
      return (tempFile.path, size); // null if user cancelled
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final List? recievedFiles =
        ModalRoute.of(context)!.settings.arguments as List?;
    if (recievedFiles != null) {
      argumentFiles(recievedFiles);
    }
    return Scaffold(
      backgroundColor: widget.bgColor,
      appBar: toolsAppbar(
        widget.bgColor,
        widget.textColor,
        widget.cardColor,
        context,
        "pdf",
        0,
      ),
      body: pdfFiles.isEmpty
          ? SizedBox(
              width: size.width,
              height: size.height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 180,
                    width: 180,
                    child: Image.asset("assets/tools/merge.png"),
                  ),
                  Text(
                    "Merge PDF files",
                    style: TextStyle(fontSize: 30, color: widget.textColor),
                  ),
                  // Center(child: Text("Select PDF files to merge"))
                  IntrinsicWidth(
                    child: GestureDetector(
                      onTap: pickPdfFiles,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        margin: EdgeInsets.symmetric(vertical: 40),
                        decoration: BoxDecoration(
                          color: Color(0xffE5322D),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Select PDF files",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                              ),
                            ),
                            SizedBox(width: 10),
                            Icon(Icons.add, color: Colors.white),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 60),
                ],
              ),
            )
          : Stack(
              children: [
                Positioned.fill(
                  top: 0,
                  left: 0,
                  child: ReorderableListView.builder(
                    itemCount: pdfFiles.length,
                    onReorder: (oldIndex, newIndex) {
                      if (newIndex > oldIndex) newIndex--;
                      final item = pdfFiles.removeAt(oldIndex);
                      pdfFiles.insert(newIndex, item);
                      setState(() {});
                    },
                    itemBuilder: (context, index) {
                      final pdf = pdfFiles[index];
                      return Card(
                        color: widget.cardColor,
                        key: ValueKey(pdf.path),
                        margin: EdgeInsets.all(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                height: 150,
                                width: 150,
                                child: PdfThumbnail.fromFile(
                                  pdf.path,
                                  currentPageDecoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  backgroundColor: widget.cardColor,
                                  currentPage: 0,
                                  height: 150,
                                ),
                              ),
                              SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: size.width - 250,
                                    child: Text(
                                      pdf.name,
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: widget.textColor,
                                      ),
                                      maxLines: 5,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        "Size : ${pdf.size}",
                                        style: TextStyle(
                                          color: widget.textColor,
                                        ),
                                      ),
                                      IconButton(
                                        color: widget.textColor,
                                        hoverColor: Colors.red,
                                        onPressed: () => setState(() {
                                          pdfFiles.removeAt(index);
                                        }),
                                        icon: Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Positioned(
                  bottom: 5,
                  left: 0,
                  width: size.width,
                  child: Container(
                    margin: EdgeInsets.only(bottom: 20, left: 10, right: 10),
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: widget.cardColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: pickPdfFiles,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Color.fromARGB(255, 45, 48, 229),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Add PDF",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Icon(Icons.add, color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: mergePdfs,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Color(0xffE5322D),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Merge Pdf",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Icon(Icons.merge_type, color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ---------- MODEL CLASS ----------
class PdfFileModel {
  final String path;
  final String name;
  final int? page;
  final String? size;
  Uint8List? thumbnail;

  PdfFileModel({
    required this.path,
    required this.name,
    required this.page,
    required this.size,
    this.thumbnail,
  });
}
