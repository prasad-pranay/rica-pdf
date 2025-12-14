import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:async';
import 'package:pdftron_flutter/pdftron_flutter.dart';
import 'package:path/path.dart'; // for file path manipulation
import 'dart:typed_data';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rica/classificationButton.dart';
import 'package:rica/filedata.dart';

class FileViewerPage extends StatefulWidget {
  final String? path;
  final Color bgColor;
  final Color cardColor;
  final Color textColor;
  const FileViewerPage({
    required this.path,
    required this.bgColor,
    required this.cardColor,
    required this.textColor,
    super.key,
  });

  @override
  State<FileViewerPage> createState() => _FileViewerPageState();
}

class _FileViewerPageState extends State<FileViewerPage>
    with SingleTickerProviderStateMixin {
  String? pickedFilePath;

  Box pdfBox = Hive.box('rica-history');
  Map? allValues;
  void refreshCategoryFound() {
    setState(() {
      if (allValues!.isEmpty) {
        categoryFound = false;
      } else if (currentTabItem == 0) {
        categoryFound = allValues!.values.any(
          (values) =>
              allowedCategory[classificationSelected]!.contains(values["ext"]),
        );
      } else {
        categoryFound = allValues!.values.any(
          (values) =>
              allowedCategory[classificationSelected]!.contains(
                values["ext"],
              ) &&
              values["type"] == tabItems[currentTabItem][2],
        );
      }
    });
  }

  void refreshPdfBox() {
    setState(() {
      pdfBox = Hive.box("rica-history");
      allValues = pdfBox.toMap();
    });
    refreshCategoryFound();
  }

  String previousOpenFile = "";

  Map<int, List> allowedCategory = {
    -1: [
      "all",
      "pdf",
      "ppt",
      "pptx",
      "doc",
      "docx",
      "xls",
      "xlsx",
      "txt",
      "html",
      "png",
      "jpg",
      "jpeg",
      "svg",
    ],
    0: ["pdf"],
    1: ["doc", "docx", "docs"],
    2: ["xlsx", "xlx"],
    3: ["pptx", "ppt"],
    4: ["txt"],
    5: ["png", "jpg", "jpeg", "svg"],
  };

  Map<String, String> fileTypeThumbnail = {
    "pdf": "assets/pdf.png",
    "doc": "assets/word.png",
    "docs": "assets/word.png",
    "docx": "assets/word.png",
    "xls": "assets/excel.png",
    "xlsx": "assets/excel.png",
    "ppt": "assets/ppt.png",
    "pptx": "assets/ppt.png",
    "txt": "assets/text.png",
    "all": "assets/all.png",
  };

  List<String> months = [
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
  ];

  Future<void> copyToDownloads(String cacheFilePath) async {
    File file = File(cacheFilePath);
    Uint8List bytes = await file.readAsBytes();

    String fileNameWithoutExt = basenameWithoutExtension(file.path);
    String fileExtension = extension(file.path);

    final params = SaveFileDialogParams(
      data: bytes,
      fileName: "$fileNameWithoutExt-Edited.$fileExtension", // or dynamic name
      mimeTypesFilter: ['application/$fileExtension'],
    );

    final result = await FlutterFileDialog.saveFile(params: params);

    File savedFile = File(result!);
    print(savedFile.path);

    // print('Saved file to: $result'); // this is the user-picked location
  }

  Future<void> pickLocalFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
      );

      if (result != null) {
        pickedFilePath = result.files.single.path!;
        openDocument(pickedFilePath!, size: result.files.single.size);
      }
    } catch (e) {
      print("File picking error: $e");
    }
  }

  String formatBytes(int bytes, [int decimals = 2]) {
    if (bytes == 0) return "0 Bytes";

    const k = 1024;
    const sizes = ["Bytes", "KB", "MB", "GB", "TB"];

    int i = (bytes == 0) ? 0 : (log(bytes) / log(k)).floor();

    double value = bytes / pow(k, i);

    return "${value.toStringAsFixed(decimals)} ${sizes[i]}";
  }

  Future<(String, int)> copyFileFromUri(String uri, String fileName) async {
    final data = await MethodChannel(
      "file_helper_channel",
    ).invokeMethod("readContentUri", uri);
    final Uint8List byteData = data.buffer.asUint8List();
    final Directory dir = await getTemporaryDirectory();
    final String storeDirectory = "${dir.path}/$fileName";
    final File file = File(storeDirectory);
    // Write the bytes
    await file.writeAsBytes(byteData, flush: true);
    int size = await file.length();
    return (file.path, size);
  }

  static const MethodChannel fileHelper = MethodChannel("file_helper_channel");
  Future<void> getFileName(String uri, int? pageCount) async {
    String fileName = await fileHelper.invokeMethod("getFileName", {
      "uri": uri,
    });

    final (String file, int size) = await copyFileFromUri(uri, fileName);
    print("FILE SIXZE IS : $size");
    saveFileHistory(file, size: size, pageCount: pageCount);
  }

  void saveFileHistory(
    String path, {
    int? size = 0,
    int? pageCount = 0,
    String? edited,
    String? type,
  }) async {
    // Store in Hive
    final String fileName = path.split("/").last;
    final String exten = fileName.split(".").last;
    DateTime now = DateTime.now();
    final history = pdfBox.get(fileName);
    if (history == null) {
      if (!path.contains("content://")) {
        await pdfBox.put(fileName, {
          "date": now.day,
          "month": now.month,
          "hour": now.hour,
          "minute": now.minute,
          "edited": edited,
          "type": type ?? "open",
          "ext": exten,
          "page": pageCount,
          "path": path,
          "size": formatBytes(size!),
        });
      } else {
        getFileName(path, pageCount);
        refreshPdfBox();
      }
    } else {
      await pdfBox.put(fileName, {
        "date": now.day,
        "month": now.month,
        "hour": now.hour,
        "minute": now.minute,
        "edited": edited ?? history["edited"],
        "type": type ?? history["type"],
        "ext": history["ext"] ?? exten,
        "page": history["page"] == 0 ? pageCount : history["page"],
        "path": history["path"] ?? path,
        "size": history["size"] ?? formatBytes(size!),
      });
    }
  }

  Future<void> openDocument(String path, {int size = 0}) async {
    try {
      var config = Config();
      config.showDocumentSavedToast = true;
      config.autoSaveEnabled = true;

      await PdftronFlutter.openDocument(path, config: config).then((
        onValue,
      ) async {
        onValue;
        int? getPageCount = 0;
        try {
          getPageCount = await PdftronFlutter.getPageCount();
        } on PlatformException catch (e) {
          print("PlatformException: ${e.message}");
        } catch (e) {
          print("Unknown error: $e");
        }

        saveFileHistory(path, size: size, pageCount: getPageCount);
      });

      //  SAVE DOCUMENT WHEN YOU CLOSE OR SAVE CHANGES
      startExportAnnotationCommandListener((xfdfCommand) async {
        String? savedPath = await PdftronFlutter.saveDocument();
        print('flutter xfdfCommand: $xfdfCommand');
        print("Saved while editing: $savedPath");
        saveFileHistory(path, edited: "yes", type: "edited");
        refreshPdfBox();
      });

      refreshPdfBox();
    } catch (e) {
      print("Document open error: $e");
    }
  }

  int classificationSelected = -1;
  bool categoryFound = true;

  Padding Dividers() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Divider(color: Colors.black54, thickness: 1),
    );
  }

  // 0:Home, 1:tools, 2:Search
  int whichPage = 0;

  TextEditingController searchToolsController = TextEditingController();
  FocusNode searchToolsFocus = FocusNode();
  String searchTools = "";

  TextEditingController searchTextController = TextEditingController();
  String searchText = "";
  bool hasSearch = false;

  // animation here
  late AnimationController _controller;
  late Animation<double> _animation;

  void restartAnimation() {
    _controller.reset(); // Reset to beginning
    _controller.forward(); // Play again
  }

  List toolsPdfOptions = [
    ["Merge", "assets/tools/merge.png", 'pdf-merge'],
    ["Protect", "assets/tools/protect.png", "pdf-protect"],
    ["Unlock", "assets/tools/unlock.png", "pdf-unlock"],
    ["Compress", "assets/tools/compress.png", ""],
    ["Pdf - Img", "assets/tools/pdftoimg.png", ""],
    ["Pdf - Word", "assets/tools/pdftoword.png", ""],
    ["Pdf - Text", "assets/tools/pdftotext.png", ""],
  ];
  List toolsImagesOptions = [
    ["Img - Pdf", "assets/tools/imgtopdf.png", ""],
    ["Img - Text", "assets/tools/imgtotext.png", ""],
    ["Compress", "assets/tools/compressimg.png", ""],
  ];
  List toolsWordOptions = [
    ["Word to excel Pdf", "assets/tools/wordtopdf.png", ""],
    ["Word - Text", "assets/tools/wordtotext.png", ""],
  ];
  List toolsExcelOptions = [
    ["Excel to Pdf", "assets/tools/exceltopdf.png", ""],
  ];
  List toolsPptOptions = [
    ["PPT to Pdf", "assets/tools/ppttopdf.png", ""],
  ];
  List toolsTextOptions = [
    ["Text to Pdf", "assets/tools/texttopdf.png", ""],
  ];

  List allOptions = [];
  bool viewCategory = true;

  List<bool> toolsCollapsed = [true, true, true, true, true, true];

  final List tabItems = [
    [CupertinoIcons.home, "Recent", "all"],
    [CupertinoIcons.refresh, "Opened", "open"],
    [CupertinoIcons.pencil, "Edited", "edited"],
    [CupertinoIcons.arrow_2_circlepath, "Converted", "converted"],
  ];
  int currentTabItem = 0;

  List<String> longPressSelected = [];
  void addLongPress(String value) {
    setState(() {
      longPressSelected.add(value);
    });
  }

  void removeLongPress(String value) {
    int foundIndex = longPressSelected.indexOf(value);
    setState(() {
      longPressSelected.removeAt(foundIndex);
    });
  }

  Row appBarItem(Color textColor, String text, String image) {
    return Row(
      children: [
        Text("-", style: TextStyle(color: textColor)),
        SizedBox(width: 10),
        SizedBox(width: 30, height: 30, child: Image.asset(image)),
        SizedBox(width: 10),
        Text(text, style: TextStyle(fontSize: 18, color: textColor)),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    setState(() {
      allValues = pdfBox.toMap();
      allOptions =
          toolsPdfOptions +
          toolsImagesOptions +
          toolsWordOptions +
          toolsExcelOptions +
          toolsPptOptions +
          toolsTextOptions;
      if (pdfBox.length == 0) {
        categoryFound = false;
      } else {
        refreshCategoryFound();
      }
      print(pdfBox.toMap());
    });

    searchToolsController.addListener(() {
      setState(() {
        searchTools = searchToolsController.text.toLowerCase();
      });
    });
    searchTextController.addListener(() {
      setState(() {
        if (whichPage == 2) {
          hasSearch = allValues!.keys.any((key) => key.contains(searchText));
        }
        searchText = searchTextController.text.toLowerCase();
        if (searchText == "") {
          hasSearch = true;
        }
      });
    });

    // animation
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );

    // Start zoom-in animation on load
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = MediaQuery.of(context).platformBrightness;
    final Size size = MediaQuery.of(context).size;
    var darktheme = brightness == Brightness.dark;

    TextStyle headingFont = TextStyle(
      color: darktheme ? Colors.white : Colors.black87,
      fontSize: 20,
      fontWeight: FontWeight.w400,
    );

    ScaleTransition toolsButton(String title, String imgPath, String path) {
      return ScaleTransition(
        scale: _animation,
        child: GestureDetector(
          onTap: () => Navigator.pushNamed(context, "/$path"),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            margin: EdgeInsets.only(right: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: widget.bgColor,
            ),
            child: Column(
              children: [
                SizedBox(width: 45, height: 45, child: Image.asset(imgPath)),
                SizedBox(height: 5),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: darktheme ? Colors.white70 : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (widget.path != null && widget.path != previousOpenFile) {
      openDocument(widget.path!);
      previousOpenFile = widget.path!;
    }

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: widget.bgColor, // Make it transparent
        statusBarIconBrightness: darktheme
            ? Brightness.light
            : Brightness.dark, // White icons
      ),
    );

    Container toolsContainer(
      String image,
      String title,
      int collapseIndex,
      List iterativeList,
    ) {
      return Container(
        decoration: BoxDecoration(
          color: widget.cardColor,
          borderRadius: BorderRadius.circular(8),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 10),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 15),
              child: Row(
                children: [
                  ScaleTransition(
                    scale: _animation,
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: Image.asset(image),
                    ),
                  ),
                  SizedBox(width: 10),
                  ScaleTransition(
                    scale: _animation,
                    child: Text(title, style: headingFont),
                  ),
                  Expanded(child: SizedBox()),
                  ScaleTransition(
                    scale: _animation,
                    child: IconButton(
                      onPressed: () => setState(() {
                        toolsCollapsed[collapseIndex] =
                            toolsCollapsed[collapseIndex] ? false : true;
                      }),
                      icon: Icon(
                        toolsCollapsed[collapseIndex]
                            ? CupertinoIcons.chevron_compact_down
                            : CupertinoIcons.chevron_compact_up,
                        color: darktheme ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (toolsCollapsed[collapseIndex]) SizedBox(height: 10),
            AnimatedSize(
              curve: Curves.easeInOut,
              duration: Duration(milliseconds: 300),
              child: toolsCollapsed[collapseIndex]
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: GridView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: iterativeList.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 5 / 4.3,
                        ),
                        itemBuilder: (_, index) {
                          return toolsButton(
                            iterativeList[index][0],
                            iterativeList[index][1],
                            iterativeList[index][2],
                          );
                        },
                      ),
                    )
                  : SizedBox.shrink(),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: null,
      extendBodyBehindAppBar: true,
      backgroundColor: widget.bgColor,
      floatingActionButton: whichPage != 0
          ? null
          : ScaleTransition(
              scale: _animation,
              child: GestureDetector(
                onTap: pickLocalFile,
                child: Container(
                  padding: EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Color(darktheme ? 0xff272B34 : 0xffFDFDFF),
                    boxShadow: [
                      BoxShadow(
                        color: darktheme
                            ? const Color.fromARGB(26, 67, 120, 255)
                            : Color(0x162600FB), // Shadow color
                        blurRadius: 10, // Softness
                        spreadRadius: 1, // How wide it spreads
                        offset: Offset(0, 4), // Position: (x, y)
                      ),
                    ],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.add, size: 30, color: Colors.blueAccent),
                ),
              ),
            ),
      bottomNavigationBar: Container(
        height: 60,
        decoration: BoxDecoration(
          color: widget.cardColor,
          boxShadow: [
            BoxShadow(
              color: const Color.fromARGB(13, 0, 0, 0), // Shadow color
              blurRadius: 10, // Softness
              spreadRadius: 1, // How wide it spreads
              offset: Offset(0, 4), // Position: (x, y)
            ),
          ],
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(4),
          ),
        ),
        child: Row(
          children: longPressSelected.isNotEmpty
              ? [
                  IconButton(
                    onPressed: () => setState(() {
                      longPressSelected.clear();
                    }),
                    icon: Icon(Icons.close, color: widget.textColor),
                  ),
                  SizedBox(width: 20),
                  Text(
                    "${longPressSelected.length} Selected",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: widget.textColor,
                    ),
                  ),
                  Expanded(child: SizedBox()),
                  GestureDetector(
                    onTap: () async {
                      for (final filePath in longPressSelected) {
                        await pdfBox.delete(filePath);
                        try {
                          final File toDel = File(allValues![filePath]["path"]);
                          await toDel.delete();
                        } catch (err) {
                          print("Error while deleating file: $err");
                        }
                      }
                      setState(() {
                        longPressSelected.clear();
                      });

                      refreshPdfBox();
                    },
                    child: Container(
                      padding: EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: widget.bgColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    // padding: EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                    margin: EdgeInsets.only(right: 10),
                    child: PopupMenuButton(
                      color: widget.cardColor,
                      icon: appBarItem(
                        widget.textColor,
                        "Tools",
                        "assets/tools.png",
                      ),
                      offset: Offset(0, 100),
                      onSelected: (value) => {
                        Navigator.pushReplacementNamed(context, "/$value"),
                      },
                      itemBuilder: (context) {
                        return allOptions.map((item) {
                          return PopupMenuItem(
                            value: item[2],
                            child: appBarItem(
                              widget.textColor,
                              item[0],
                              item[1],
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                ]
              : [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        whichPage = 0;
                        restartAnimation();
                      }),
                      child: Container(
                        color: widget.cardColor,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.home,
                              color: whichPage == 0
                                  ? Colors.blue
                                  : darktheme
                                  ? Colors.white
                                  : Colors.black,
                            ),
                            Text(
                              "Home",
                              style: TextStyle(
                                color: whichPage == 0
                                    ? Colors.blue
                                    : darktheme
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        whichPage = 1;
                        restartAnimation();
                      }),
                      child: Container(
                        color: widget.cardColor,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.bolt_horizontal,
                              color: whichPage == 1
                                  ? Colors.blue
                                  : darktheme
                                  ? Colors.white
                                  : Colors.black,
                            ),
                            Text(
                              "Tools",
                              style: TextStyle(
                                color: whichPage == 1
                                    ? Colors.blue
                                    : darktheme
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
        ),
      ),
      body: Column(
        children: whichPage == 0
            ? [
                SizedBox(height: 35),

                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pushNamed(context, "/profile"),
                        child: Container(
                          margin: EdgeInsets.symmetric(horizontal: 15),
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: widget.cardColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              ScaleTransition(
                                scale: _animation,
                                child: SizedBox(
                                  height: 60,
                                  width: 60,
                                  child: Image.asset(
                                    "assets/icon.png",
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ScaleTransition(
                                    scale: _animation,
                                    child: Text(
                                      "Rica",
                                      style: TextStyle(
                                        fontSize: 25,
                                        color: darktheme
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                    ),
                                  ),
                                  ScaleTransition(
                                    scale: _animation,
                                    child: Text(
                                      "One Tap. Any File.",
                                      style: TextStyle(
                                        color: darktheme
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() {
                        whichPage = 2;
                      }),
                      child: Container(
                        margin: EdgeInsets.only(right: 15),
                        padding: EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: widget.cardColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ScaleTransition(
                          scale: _animation,
                          child: Icon(
                            CupertinoIcons.search,
                            color: darktheme ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                Container(
                  margin: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: widget.cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 10, top: 5),
                        child: Row(
                          children: [
                            ScaleTransition(
                              scale: _animation,
                              child: Icon(
                                CupertinoIcons.color_filter,
                                color: darktheme ? Colors.white : Colors.black,
                              ),
                            ),
                            SizedBox(width: 5),
                            ScaleTransition(
                              scale: _animation,
                              child: Text("Category", style: headingFont),
                            ),
                            Expanded(child: SizedBox()),
                            ScaleTransition(
                              scale: _animation,
                              child: IconButton(
                                onPressed: () => setState(() {
                                  viewCategory = !viewCategory;
                                }),
                                icon: Icon(
                                  viewCategory
                                      ? CupertinoIcons.eye
                                      : CupertinoIcons.eye_slash,
                                  color: darktheme
                                      ? Colors.white
                                      : Colors.black,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 5),
                      Container(
                        margin: EdgeInsets.only(bottom: 10),
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              AnimatedClassificationButton(
                                viewCategory: viewCategory,
                                ext: 'all',
                                title: 'All',
                                number: -1,
                                classificationSelected: classificationSelected,
                                onSelected: (num) {
                                  setState(() {
                                    classificationSelected = num;
                                    refreshCategoryFound();
                                  });
                                },
                              ),
                              AnimatedClassificationButton(
                                viewCategory: viewCategory,
                                ext: 'pdf',
                                title: 'PDF',
                                number: 0,
                                classificationSelected: classificationSelected,
                                onSelected: (num) {
                                  setState(() {
                                    classificationSelected = num;
                                    refreshCategoryFound();
                                  });
                                },
                              ),
                              AnimatedClassificationButton(
                                viewCategory: viewCategory,
                                ext: 'doc',
                                title: 'Word',
                                number: 1,
                                classificationSelected: classificationSelected,
                                onSelected: (num) {
                                  setState(() {
                                    classificationSelected = num;
                                    refreshCategoryFound();
                                  });
                                },
                              ),
                              AnimatedClassificationButton(
                                viewCategory: viewCategory,
                                ext: 'xlsx',
                                title: 'Excel',
                                number: 2,
                                classificationSelected: classificationSelected,
                                onSelected: (num) {
                                  setState(() {
                                    classificationSelected = num;
                                    refreshCategoryFound();
                                  });
                                },
                              ),
                              AnimatedClassificationButton(
                                viewCategory: viewCategory,
                                ext: 'ppt',
                                title: 'PowerPoint',
                                number: 3,
                                classificationSelected: classificationSelected,
                                onSelected: (num) {
                                  setState(() {
                                    classificationSelected = num;
                                    refreshCategoryFound();
                                  });
                                },
                              ),
                              AnimatedClassificationButton(
                                viewCategory: viewCategory,
                                ext: 'txt',
                                title: 'Text',
                                number: 4,
                                classificationSelected: classificationSelected,
                                onSelected: (num) {
                                  setState(() {
                                    classificationSelected = num;
                                    refreshCategoryFound();
                                  });
                                },
                              ),
                              AnimatedClassificationButton(
                                viewCategory: viewCategory,
                                ext: 'png',
                                title: 'Image',
                                number: 5,
                                classificationSelected: classificationSelected,
                                onSelected: (num) {
                                  setState(() {
                                    classificationSelected = num;
                                    refreshCategoryFound();
                                  });
                                },
                              ),
                              // ClassificationButton("all", "All", -1),
                              // ClassificationButton("pdf", "PDF", 0),
                              // ClassificationButton("doc", "Word", 1),
                              // ClassificationButton("xlsx", "Excel", 2),
                              // ClassificationButton("ppt", "Powerpoint", 3),
                              // ClassificationButton("txt", "Text", 4),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 15),
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  height: size.height - 370,
                  decoration: BoxDecoration(
                    color: widget.cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 10,
                            right: 10,
                            top: 10,
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  refreshPdfBox();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text("Refreshed !")),
                                  );
                                },
                                child: Row(
                                  children: [
                                    ScaleTransition(
                                      scale: _animation,
                                      child: Icon(
                                        tabItems[currentTabItem][0],
                                        color: darktheme
                                            ? Colors.white
                                            : Colors.black,
                                        size: 19,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    ScaleTransition(
                                      scale: _animation,
                                      child: Text(
                                        tabItems[currentTabItem][1],
                                        style: headingFont,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 10),
                              PopupMenuButton(
                                color: widget.cardColor,
                                icon: ScaleTransition(
                                  scale: _animation,
                                  child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: darktheme
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                                offset: Offset(0, 50),
                                onSelected: (value) => setState(() {
                                  currentTabItem = int.parse(value);
                                  refreshCategoryFound();
                                }),
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: "0",
                                    child: Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.home,
                                          size: 20,
                                          color: darktheme
                                              ? Colors.white
                                              : Colors.black,
                                        ),
                                        SizedBox(width: 20),
                                        Text(
                                          "Recent Files",
                                          style: TextStyle(
                                            color: darktheme
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: "1",
                                    child: Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.refresh,
                                          size: 20,
                                          color: darktheme
                                              ? Colors.white
                                              : Colors.black,
                                        ),
                                        SizedBox(width: 20),
                                        Text(
                                          "Opened Files",
                                          style: TextStyle(
                                            color: darktheme
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: "2",
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.edit,
                                          size: 20,
                                          color: darktheme
                                              ? Colors.white
                                              : Colors.black,
                                        ),
                                        SizedBox(width: 20),
                                        Text(
                                          "Edited Files",
                                          style: TextStyle(
                                            color: darktheme
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: "3",
                                    child: Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.arrow_2_circlepath,
                                          size: 20,
                                          color: darktheme
                                              ? Colors.white
                                              : Colors.black,
                                        ),
                                        SizedBox(width: 20),
                                        Text(
                                          "Converted Files",
                                          style: TextStyle(
                                            color: darktheme
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Expanded(child: SizedBox()),
                              ScaleTransition(
                                scale: _animation,
                                child: Text(
                                  allowedCategory[classificationSelected]![0]
                                      .toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: darktheme
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 5),
                        if (categoryFound)
                          SizedBox(
                            height: size.height - 425,
                            child: ListView.builder(
                              padding: EdgeInsets.only(bottom: 25, top: 5),
                              itemCount: allValues!.length,
                              itemBuilder: (context, index) {
                                MapEntry entry = allValues!.entries.elementAt(
                                  index,
                                );

                                if (currentTabItem == 0) {
                                  if (allowedCategory[classificationSelected]!
                                      .contains(entry.value["ext"])) {
                                    return AnimatedFileTile(
                                      entry: entry,
                                      openDocument: openDocument,
                                      months: months,
                                      refreshPdfBox: refreshPdfBox,
                                      longPressSelected: longPressSelected,
                                      addLongPress: addLongPress,
                                      removeLongPress: removeLongPress,
                                    );
                                  } else {
                                    return SizedBox();
                                  }
                                } else if (allowedCategory[classificationSelected]!
                                        .contains(entry.value["ext"]) &&
                                    entry.value["type"] ==
                                        tabItems[currentTabItem][2]) {
                                  return AnimatedFileTile(
                                    entry: entry,
                                    openDocument: openDocument,
                                    months: months,
                                    refreshPdfBox: refreshPdfBox,
                                    longPressSelected: longPressSelected,
                                    addLongPress: addLongPress,
                                    removeLongPress: removeLongPress,
                                  );
                                } else {
                                  return SizedBox();
                                }
                              },
                            ),
                          ),

                        AnimatedSize(
                          curve: Curves.easeInOut,
                          // scale: toolsCollapsed[0] ? 1 : 0,
                          duration: Duration(milliseconds: 300),
                          child: !categoryFound
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Column(
                                      children: [
                                        SizedBox(height: 30),
                                        ScaleTransition(
                                          scale: _animation,
                                          child: SizedBox(
                                            height: 200,
                                            child: Image.asset(
                                              "assets/notfound.png",
                                            ),
                                          ),
                                        ),
                                        ScaleTransition(
                                          scale: _animation,
                                          child: Text(
                                            "No file here",
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontFamily: "Horizon",
                                              color: darktheme
                                                  ? Colors.white
                                                  : const Color.fromARGB(
                                                      196,
                                                      0,
                                                      12,
                                                      115,
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                )
                              : SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ]
            : whichPage == 1
            ? [
                SizedBox(height: 30),
                // make page for tools
                Container(
                  decoration: BoxDecoration(
                    color: widget.cardColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      // Column(
                      //   children: [
                      ScaleTransition(
                        scale: _animation,
                        child: SizedBox(
                          height: 30,
                          width: 30,
                          child: Image.asset("assets/tools.png"),
                        ),
                      ),
                      SizedBox(width: 10),
                      ScaleTransition(
                        scale: _animation,
                        child: Text(
                          "Tools",
                          style: TextStyle(
                            fontSize: 22,
                            color: darktheme ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                      //   ],
                      // ),
                      Expanded(child: SizedBox()),

                      ScaleTransition(
                        scale: _animation,
                        child: Container(
                          decoration: BoxDecoration(
                            color: widget.bgColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 15,
                          ),
                          width: 200,
                          height: 50,
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: searchToolsController,
                                  focusNode: searchToolsFocus,
                                  onTapOutside: (event) => {
                                    searchToolsFocus.unfocus(),
                                  },
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: darktheme
                                        ? Colors.white70
                                        : Colors.black87,
                                  ),
                                  decoration: InputDecoration(
                                    hintStyle: TextStyle(
                                      color: darktheme
                                          ? Colors.white70
                                          : Colors.black87,
                                    ),
                                    border: InputBorder.none,
                                    hintText:
                                        "Search tools here..", // <-- Placeholder text
                                  ),
                                ),
                              ),
                              Icon(
                                CupertinoIcons.search,
                                size: 20,
                                color: darktheme
                                    ? Colors.white70
                                    : Colors.black87,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (searchTools.isEmpty)
                  Container(
                    height: size.height - 200,
                    margin: EdgeInsets.only(top: 20),
                    width: size.width,
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        // for pdf
                        toolsContainer(
                          "assets/pdf.png",
                          "Pdf",
                          0,
                          toolsPdfOptions,
                        ),
                        SizedBox(height: 20),
                        // for Images
                        toolsContainer(
                          "assets/image.png",
                          "Image",
                          1,
                          toolsImagesOptions,
                        ),
                        SizedBox(height: 20),
                        // for word
                        toolsContainer(
                          "assets/word.png",
                          "Word",
                          2,
                          toolsWordOptions,
                        ),
                        SizedBox(height: 20),
                        // for ppt
                        toolsContainer(
                          "assets/ppt.png",
                          "PowerPoint",
                          3,
                          toolsPptOptions,
                        ),
                        SizedBox(height: 20),
                        // for excel
                        toolsContainer(
                          "assets/excel.png",
                          "Excel",
                          4,
                          toolsExcelOptions,
                        ),
                        SizedBox(height: 20),
                        // for text
                        toolsContainer(
                          "assets/text.png",
                          "Text",
                          5,
                          toolsTextOptions,
                        ),
                      ],
                    ),
                  ),
                if (searchTools.isNotEmpty)
                  Container(
                    margin: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: widget.cardColor,
                    ),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 10,
                        childAspectRatio: 3 / 2, // width / height → NOT square
                      ),
                      itemCount: allOptions.length,
                      itemBuilder: (_, index) {
                        if (allOptions[index][0].toLowerCase().contains(
                          searchTools,
                        )) {
                          return toolsButton(
                            allOptions[index][0],
                            allOptions[index][1],
                            allOptions[index][2],
                          );
                        } else {
                          return Opacity(
                            opacity: .1,
                            child: toolsButton(
                              allOptions[index][0],
                              allOptions[index][1],
                              allOptions[index][2],
                            ),
                          );
                        }
                      },
                    ),
                  ),
              ]
            : [
                SizedBox(height: 45),
                Container(
                  decoration: BoxDecoration(
                    color: widget.cardColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(() {
                          restartAnimation();
                          whichPage = 0;
                        }),
                        icon: Icon(
                          CupertinoIcons.chevron_back,
                          color: darktheme ? Colors.white : Colors.black,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: searchTextController,
                          autofocus: true,
                          style: TextStyle(
                            color: darktheme ? Colors.white : Colors.black,
                          ),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintStyle: TextStyle(
                              color: darktheme
                                  ? Colors.white70
                                  : Colors.black87,
                            ),
                            hintText:
                                "Search for a file name", // <-- Placeholder text
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: Icon(
                          CupertinoIcons.search,
                          color: darktheme ? Colors.white : Colors.black,
                        ),
                      ),
                      // IconButton(onPressed: (){setState(()=>{whichPage=0})}, icon: Icon())
                    ],
                  ),
                ),
                if (hasSearch)
                  Container(
                    decoration: BoxDecoration(
                      color: widget.cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 20,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 5,
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: allValues!.length,
                      itemBuilder: (context, index) {
                        MapEntry entry = allValues!.entries.elementAt(index);
                        if (entry.key.contains(searchText)) {
                          return AnimatedFileTile(
                            entry: entry,
                            openDocument: openDocument,
                            months: months,
                            refreshPdfBox: refreshPdfBox,
                            longPressSelected: [],
                            addLongPress: addLongPress,
                            removeLongPress: removeLongPress,
                          );
                        } else {
                          return SizedBox();
                        }
                      },
                    ),
                  ),
                if (!hasSearch)
                  Container(
                    decoration: BoxDecoration(
                      color: widget.cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 20,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 15,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Column(
                          children: [
                            SizedBox(height: 30),
                            ScaleTransition(
                              scale: _animation,
                              child: SizedBox(
                                height: 200,
                                child: Image.asset("assets/notfound.png"),
                              ),
                            ),
                            SizedBox(height: 15),
                            ScaleTransition(
                              scale: _animation,
                              child: SizedBox(
                                width: size.width - 60,
                                child: Text(
                                  searchText.isEmpty
                                      ? "Start Searching..."
                                      : "No file found with name '$searchText'.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 17,
                                    color: darktheme
                                        ? Colors.white
                                        : Colors.black,
                                    fontFamily: "Horizon",
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
      ),
    );
  }
}
