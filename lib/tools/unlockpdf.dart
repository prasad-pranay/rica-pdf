import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:pdftron_flutter/pdftron_flutter.dart';
import 'package:rica/tools/AppBarComponent.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class Unlockpdf extends StatefulWidget {
  final Color bgColor;
  final Color cardColor;
  final Color textColor;

  const Unlockpdf({
    required this.bgColor,
    required this.cardColor,
    required this.textColor,
    super.key,
  });

  @override
  State<Unlockpdf> createState() => _UnlockpdfState();
}

class _UnlockpdfState extends State<Unlockpdf> {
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

  void argumentFiles(String recievedFiles) {
    setState(() {
      pdfFile = PdfFileModel(
        path: recievedFiles,
        name: recievedFiles.split("/").last,
      );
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
      "edited": "pdf-unlocked",
      "type": "converted",
      "ext": exten,
      "page": pageCount,
      "path": path,
      "size": formatBytes(size!),
    });
  }

  Future<void> unlockPdf() async {
    // 1️⃣ Pick the locked PDF
    try {
      String inputPath = pdfFile!.path;

      // 2️⃣ Ask user to enter the password (you can build your UI instead)
      String password = enteredPassword!; // Temp: replace with TextField input

      // 3️⃣ Load PDF with password
      final PdfDocument? document;
      try {
        document = PdfDocument(
          inputBytes: await File(inputPath).readAsBytes(),
          password: password,
        );
      } on ArgumentError catch (e) {
        print("Invalid password: ${e.message}");
        return;
      } catch (err) {
        return;
      }

      // 4️⃣ Remove all passwords (unlock!)
      document.security.userPassword = '';

      // 5️⃣ Save unlocked PDF bytes
      List<int> unlockedBytes = await document.save();
      document.dispose();

      final tempPath =
          "${Directory.systemTemp.path}/${pdfFile!.name}-unlocked.pdf";
      final tempFile = File(tempPath);
      await tempFile.writeAsBytes(unlockedBytes, flush: true);

      final params = SaveFileDialogParams(
        fileName: "${pdfFile!.name}-unlocked.pdf",
        sourceFilePath: tempFile.path,
        mimeTypesFilter: ["application/pdf"],
      );
      // 6️⃣ Ask user where to save (save dialog)
      final savedPath = await FlutterFileDialog.saveFile(params: params);

      if (savedPath == null) return;
      setState(() {
        enteredPassword = null;
        pdfFile = null;
      });
      int size = await tempFile.length();
      saveFileHistory(tempFile.path, size: size);
    } catch (err) {
      print("Error");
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
        2,
      ),
      body: pdfFile == null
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
                    child: Image.asset("assets/tools/unlock.png"),
                  ),
                  Text(
                    "Unlock PDF file",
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
                          color: Color(0xffF96969),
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
                    padding: EdgeInsets.symmetric(horizontal: 15, vertical: 25),
                    margin: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: widget.cardColor,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 350,
                          width: size.width - 50,
                          child: Image.asset("assets/pdf.png"),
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
                              Icon(CupertinoIcons.doc, color: widget.textColor),
                              SizedBox(width: 10),
                              SizedBox(
                                width: size.width - 160,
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
                                  color: widget.textColor,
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
                                    hintStyle: TextStyle(
                                      color: widget.textColor,
                                    ),
                                    hintText: "Enter Password",
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.lock_open_outlined,
                                color: widget.textColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Positioned(
                  bottom: 10,
                  left: 0,
                  width: size.width,
                  child: GestureDetector(
                    onTap: () => {unlockPdf()},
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
                        color: Color(0xffF96969),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Unlock PDF",
                            style: TextStyle(color: Colors.white, fontSize: 20),
                          ),
                          SizedBox(width: 10),
                          Icon(Icons.lock_open_outlined, color: Colors.white),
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
