import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf_thumbnail/pdf_thumbnail.dart';
import 'package:pdftron_flutter/pdftron_flutter.dart';
import 'package:rica/tools/AppBarComponent.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class Protectpdf extends StatefulWidget {
  final Color bgColor;
  final Color cardColor;
  final Color textColor;

  const Protectpdf({
    required this.bgColor,
    required this.cardColor,
    required this.textColor,
    super.key,
  });

  @override
  State<Protectpdf> createState() => _ProtectpdfState();
}

class _ProtectpdfState extends State<Protectpdf> {
  PdfFileModel? pdfFile;
  Box pdfBox = Hive.box('rica-history');

  @override
  void initState() {
    super.initState();
    PdftronFlutter.initialize(); // If using no license
    passwordController.addListener(() {
      setState(() {
        enteredPassword = passwordController.text;
      });
    });
  }

  // ---------- PICK MULTIPLE PDF FILES ----------
  Future<void> pickPdfFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
    );

    if (result == null) return;

    PlatformFile file = result.files.first;
    setState(() {
      pdfFile = PdfFileModel(path: file.path!, name: file.name);
    });
  }

  String formatBytes(int bytes, [int decimals = 2]) {
    if (bytes == 0) return "0 Bytes";

    const k = 1024;
    const sizes = ["Bytes", "KB", "MB", "GB", "TB"];

    int i = (bytes == 0) ? 0 : (log(bytes) / log(k)).floor();

    double value = bytes / pow(k, i);

    return "${value.toStringAsFixed(decimals)} ${sizes[i]}";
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
      "edited": "pdf-protect",
      "type": "converted",
      "ext": exten,
      "page": pageCount,
      "path": path,
      "size": formatBytes(size!),
    });
  }

  void argumentFiles(String recievedFiles) {
    setState(() {
      pdfFile = PdfFileModel(
        path: recievedFiles,
        name: recievedFiles.split("/").last,
      );
    });
  }

  Future<void> protectPdfAndSave() async {
    // 1️⃣ Pick a PDF

    final File newPdfFile = File(pdfFile!.path);

    // 2️⃣ Open the PDF
    final PdfDocument document = PdfDocument(
      inputBytes: newPdfFile.readAsBytesSync(),
    );

    // 3️⃣ Apply password
    document.security.userPassword = enteredPassword!;

    // 4️⃣ Save the PDF
    final bytes = await document.save();
    document.dispose();

    // 5️⃣ Prompt user to save
    final Directory dir = await getTemporaryDirectory();
    // 3️⃣ Save file (prompt user)
    final String tempPath = "${dir.path}/${pdfFile!.name}-rica-protected.pdf";
    final tempFile = File(tempPath);
    await tempFile.writeAsBytes(bytes, flush: true);

    final params = SaveFileDialogParams(
      fileName: "${pdfFile!.name}-rica-protected.pdf",
      sourceFilePath: tempFile.path,
      mimeTypesFilter: ["application/pdf"],
    );

    final savedPath = await FlutterFileDialog.saveFile(params: params);
    setState(() {
      enteredPassword = null;
      pdfFile = null;
    });
    int size = await tempFile.length();
    if (savedPath != null) {
      saveFileHistory(tempFile.path, size: size);
    }
  }

  TextEditingController passwordController = TextEditingController();
  FocusNode passwordFocus = FocusNode();
  String? enteredPassword;

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final List? recievedFiles =
        ModalRoute.of(context)!.settings.arguments as List?;
    if (recievedFiles != null) {
      argumentFiles(recievedFiles[0]);
    }

    return Scaffold(
      backgroundColor: widget.bgColor,
      appBar: toolsAppbar(
        widget.bgColor,
        widget.textColor,
        widget.cardColor,
        context,
        "pdf",
        1,
      ),
      body: pdfFile == null
          ? Container(
              width: size.width,
              height: size.height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 180,
                    width: 180,
                    child: Image.asset("assets/tools/protect.png"),
                  ),
                  Text(
                    "Protect PDF file",
                    style: TextStyle(fontSize: 30, color: widget.textColor),
                  ),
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
                          color: Color(0xffFF5975),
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
                Positioned(
                  top: 0,
                  left: 0,
                  width: size.width,
                  child: Container(
                    margin: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 20,
                        right: 20,
                        bottom: 30,
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 350,
                            width: size.width - 50,
                            child: PdfThumbnail.fromFile(
                              pdfFile!.path,
                              backgroundColor: widget.cardColor,
                              currentPageDecoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              currentPage: 0,
                              height: 350,
                            ),
                          ),
                          SizedBox(height: 10),
                          Container(
                            padding: EdgeInsets.symmetric(
                              vertical: 5,
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: widget.bgColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.doc,
                                  color: widget.textColor,
                                ),
                                SizedBox(width: 10),
                                SizedBox(
                                  width: size.width - 170,
                                  child: Text(
                                    pdfFile!.name,
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: widget.textColor,
                                    ),
                                    maxLines: 5,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => setState(() {
                                    pdfFile = null;
                                  }),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 15),
                          Container(
                            padding: EdgeInsets.symmetric(
                              vertical: 5,
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: widget.bgColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: passwordController,
                                    focusNode: passwordFocus,
                                    style: TextStyle(color: widget.textColor),
                                    onTapOutside: (event) => {
                                      passwordFocus.unfocus(),
                                    },
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      hintStyle: TextStyle(
                                        color: widget.textColor,
                                      ),
                                      hintText: "Create a Password",
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.lock_outline,
                                  color: widget.textColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Positioned(
                  bottom: 10,
                  left: 0,
                  width: size.width,
                  child: GestureDetector(
                    onTap: () {
                      protectPdfAndSave();
                    },
                    child: Container(
                      margin: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 20,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Color(0xffFF5975),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Protect PDF",
                            style: TextStyle(color: Colors.white, fontSize: 20),
                          ),
                          SizedBox(width: 10),
                          Icon(Icons.lock_outline, color: Colors.white),
                        ],
                      ),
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
  Uint8List? thumbnail;

  PdfFileModel({required this.path, required this.name, this.thumbnail});
}
