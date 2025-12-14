import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:share_plus/share_plus.dart';

class AnimatedFileTile extends StatefulWidget {
  final MapEntry entry;
  final Function(String path) openDocument;
  final List<String> months;
  final Function() refreshPdfBox;
  final List longPressSelected;
  final void Function(String value) addLongPress;
  final void Function(String value) removeLongPress;
  const AnimatedFileTile({
    required this.entry,
    required this.openDocument,
    required this.months,
    required this.longPressSelected,
    required this.addLongPress,
    required this.removeLongPress,
    required this.refreshPdfBox,
    super.key,
  });

  @override
  _AnimatedFileTileState createState() => _AnimatedFileTileState();
}

class _AnimatedFileTileState extends State<AnimatedFileTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  final Box pdfBox = Hive.box('rica-history');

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

  final List imgext = ["png", "jpg", "jpeg", "svg"];

  Map<String, List> toolsOptions = {
    "pdf": [
      ["Merge", "assets/tools/merge.png", "pdf-merge"],
      ["Protect", "assets/tools/protect.png", "pdf-protect"],
      ["Unlock", "assets/tools/unlock.png", "pdf-unlock"],
      ["Compress", "assets/tools/compress.png", ""],
      ["Pdf to Images", "assets/tools/pdftoimg.png", ""],
      ["Pdf to Word", "assets/tools/pdftoword.png", ""],
      ["Pdf to Text", "assets/tools/pdftotext.png", ""],
    ],

    "img": [
      ["Img - Pdf", "assets/tools/imgtopdf.png", ""],
      ["Img - Text", "assets/tools/imgtotext.png", ""],
      ["Compress", "assets/tools/compressimg.png", ""],
    ],
    "doc": [
      ["Word - Pdf", "assets/tools/wordtopdf.png", ""],
      ["Word - Text", "assets/tools/wordtotext.png", ""],
    ],
    "docs": [
      ["Word - Pdf", "assets/tools/wordtopdf.png", ""],
      ["Word - Text", "assets/tools/wordtotext.png", ""],
    ],
    "docx": [
      ["Word - Pdf", "assets/tools/wordtopdf.png", ""],
      ["Word - Text", "assets/tools/wordtotext.png", ""],
    ],
    "xls": [
      ["Excel - Pdf", "assets/tools/exceltopdf.png", ""],
    ],
    "xlsx": [
      ["Excel - Pdf", "assets/tools/exceltopdf.png", ""],
    ],
    "ppt": [
      ["PPT - Pdf", "assets/tools/ppttopdf.png", ""],
    ],
    "pptx": [
      ["PPT - Pdf", "assets/tools/ppttopdf.png", ""],
    ],
    "txt": [
      ["Text - Pdf", "assets/tools/texttopdf.png", ""],
    ],
    "all": [
      ["Other File", "assets/all.png", ""],
    ],
  };

  static const platform = MethodChannel("file_helper_channel");

  Future<void> openWith(String path) async {
    await platform.invokeMethod("openWith", {"path": path});
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 400),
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

  List toolsOptionsCurrent(value) {
    if (toolsOptions.containsKey(value)) {
      return toolsOptions[value]!;
    } else {
      return toolsOptions["all"]!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final brightness = MediaQuery.of(context).platformBrightness;
    var darktheme = brightness == Brightness.dark;

    final Color bgColor = darktheme ? Color(0xff272B34) : Color(0xffF5F6FB);
    final Color cardColor = darktheme ? Color(0xff363A45) : Color(0xffFDFDFF);
    final Color textColor = darktheme ? Colors.white : Colors.black;
    Container myDivider() {
      return Container(
        height: 1,
        margin: EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: darktheme ? Colors.white12 : Colors.black26,
        ),
      );
    }

    ScaleTransition toolsButton(String title, String imgPath, String path) {
      return ScaleTransition(
        scale: _animation,
        child: GestureDetector(
          onTap: () async {
            final File temp = File(widget.entry.value["path"]);
            bool isexist = await temp.exists();
            if (isexist) {
              Navigator.pop(context);

              Navigator.pushNamed(
                context,
                "/$path",
                arguments: [widget.entry.value["path"]],
              );
            } else {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text("File Not Found!")));
            }
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            margin: EdgeInsets.only(right: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: bgColor,
            ),
            child: Column(
              children: [
                SizedBox(width: 45, height: 45, child: Image.asset(imgPath)),
                Text(
                  title,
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

    Future<Image> showThumbnailImage(dynamic value) async {
      bool isImage = imgext.contains(value["ext"]);
      bool isexist = false;
      if (isImage) {
        File tempfile = File(value["path"]);
        isexist = await tempfile.exists();
        if (isexist) {
          return Image.file(tempfile);
        } else {
          return Image.asset("assets/image.png");
        }
      } else {
        return Image.asset(
          fileTypeThumbnail[value["ext"]] ?? "assets/other.png",
        );
      }
    }

    return ScaleTransition(
      scale: _animation,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onLongPress: () {
          widget.addLongPress(widget.entry.key);
          print(widget.longPressSelected);
        },
        onTap: () async {
          if (widget.longPressSelected.isEmpty) {
            widget.openDocument(widget.entry.value["path"]);
          } else {
            if (widget.longPressSelected.contains(widget.entry.key)) {
              widget.removeLongPress(widget.entry.key);
            } else {
              widget.addLongPress(widget.entry.key);
            }
          }
        },
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          margin: EdgeInsets.only(bottom: 15, left: 5, right: 5),
          decoration: BoxDecoration(
            color: widget.longPressSelected.contains(widget.entry.key)
                ? Colors.cyan
                : bgColor,
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: const Color.fromARGB(10, 134, 134, 134), // Shadow color
                blurRadius: 10, // Softness
                spreadRadius: .5, // How wide it spreads
                offset: Offset(0, 4), // Position: (x, y)
              ),
            ],
          ),
          child: Row(
            children: [
              if (widget.longPressSelected.contains(widget.entry.key))
                Icon(Icons.check_circle, color: textColor, size: 40),
              if (widget.longPressSelected.contains(widget.entry.key))
                SizedBox(width: 10),
              SizedBox(
                height: 40,
                width: 40,
                child: FutureBuilder<Image>(
                  future: showThumbnailImage(
                    widget.entry.value,
                  ), // your Future<Image>
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return CircularProgressIndicator(); // show loading indicator
                    } else if (snapshot.hasError) {
                      return Text('Error: ${snapshot.error}');
                    } else if (snapshot.hasData) {
                      return snapshot.data!; // return the loaded Image
                    } else {
                      return Text('No image found.');
                    }
                  },
                ),

                // child: Image.asset(
                //   imgext.contains(widget.entry.value["ext"])
                //       ? widget.entry.value["path"]
                //       : fileTypeThumbnail[widget.entry.value["ext"]] ??
                //             "assets/other.png",
                // ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.entry.key,
                      style: TextStyle(
                        fontSize: 16,
                        color:
                            widget.longPressSelected.contains(widget.entry.key)
                            ? Colors.black
                            : textColor,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                    if (widget.longPressSelected.isEmpty)
                      Row(
                        children: [
                          Text(
                            "${widget.entry.value["size"]} • ${widget.entry.value['page']} pages ",
                            // "${widget.entry.value["hour"]}:${widget.entry.value["minute"]} • ${widget.entry.value['date']} ${widget.months[widget.entry.value['month'] - 1]}",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: darktheme
                                  ? Colors.white60
                                  : const Color.fromARGB(255, 103, 103, 103),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (widget.entry.value["edited"] == "yes")
                IconButton(onPressed: () {}, icon: Icon(CupertinoIcons.pencil)),
              if (widget.entry.value["edited"] != null &&
                  widget.entry.value["edited"] != "yes")
                IconButton(
                  onPressed: () {},
                  icon: Icon(CupertinoIcons.arrow_branch),
                ),
              if (widget.longPressSelected.isEmpty)
                IconButton(
                  icon: Icon(CupertinoIcons.ellipsis, color: textColor),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: bgColor,
                      builder: (context) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.only(left: 10, top: 15),
                              child: Column(
                                children: [
                                  SizedBox(
                                    height: 80,
                                    child: FutureBuilder<Image>(
                                      future: showThumbnailImage(
                                        widget.entry.value,
                                      ), // your Future<Image>
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState ==
                                            ConnectionState.waiting) {
                                          return CircularProgressIndicator(); // show loading indicator
                                        } else if (snapshot.hasError) {
                                          return Text(
                                            'Error: ${snapshot.error}',
                                          );
                                        } else if (snapshot.hasData) {
                                          return snapshot
                                              .data!; // return the loaded Image
                                        } else {
                                          return Text('No image found.');
                                        }
                                      },
                                    ),
                                  ),
                                  SizedBox(height: 10),
                                  SizedBox(
                                    width: size.width - 60,
                                    child: Text(
                                      widget.entry.key,
                                      style: TextStyle(
                                        fontSize: 25,
                                        color: textColor,
                                      ),
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: cardColor,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            "File Size",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w500,
                                              color: textColor,
                                            ),
                                          ),
                                          SizedBox(height: 5),
                                          Row(
                                            children: [
                                              Icon(
                                                CupertinoIcons.doc_chart,
                                                color: textColor,
                                                size: 20,
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                widget.entry.value["size"],
                                                style: TextStyle(
                                                  color: textColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      margin: EdgeInsets.only(left: 20),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: cardColor,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            "Access Date & Time",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w500,
                                              color: textColor,
                                            ),
                                          ),
                                          SizedBox(height: 5),
                                          Row(
                                            children: [
                                              Icon(
                                                CupertinoIcons.calendar,
                                                color: textColor,
                                                size: 18,
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                "${widget.entry.value["date"]} ${widget.months[widget.entry.value["month"] - 1]}",
                                                style: TextStyle(
                                                  color: textColor,
                                                ),
                                              ),
                                              SizedBox(width: 20),
                                              Icon(
                                                CupertinoIcons.clock,
                                                size: 18,
                                                color: textColor,
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                "${widget.entry.value["hour"]}:${widget.entry.value["minute"]}",
                                                style: TextStyle(
                                                  color: textColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      margin: EdgeInsets.only(left: 20),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: cardColor,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            "Is Edited",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w500,
                                              color: textColor,
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              Icon(
                                                widget.entry.value["edited"] ==
                                                        null
                                                    ? CupertinoIcons
                                                          .pencil_slash
                                                    : CupertinoIcons.pencil,
                                                color: textColor,
                                              ),
                                              SizedBox(width: 10),
                                              Text(
                                                widget.entry.value["edited"] ??
                                                    "No",
                                                style: TextStyle(
                                                  color: textColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: 20),
                                  ],
                                ),
                              ),
                            ),
                            myDivider(),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: 120, // your maximum allowed height
                              ),
                              child: Container(
                                width: size.width,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                child: GridView.builder(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  // physics: NeverScrollableScrollPhysics(),
                                  itemCount: toolsOptionsCurrent(
                                    widget.entry.value["ext"],
                                  ).length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 10,
                                        childAspectRatio: 5 / 3.8,
                                      ),
                                  itemBuilder: (_, index) {
                                    return toolsButton(
                                      toolsOptionsCurrent(
                                        widget.entry.value["ext"],
                                      )[index][0],
                                      toolsOptionsCurrent(
                                        widget.entry.value["ext"],
                                      )[index][1],
                                      toolsOptionsCurrent(
                                        widget.entry.value["ext"],
                                      )[index][2],
                                    );
                                  },
                                ),
                              ),
                            ),
                            myDivider(),
                            Row(
                              children: [
                                Flexible(
                                  flex: 5,
                                  child: ListTile(
                                    leading: Icon(
                                      Icons.share,
                                      color: textColor,
                                      size: 20,
                                    ),
                                    title: Text(
                                      "Share",
                                      style: TextStyle(color: textColor),
                                    ),
                                    onTap: () async {
                                      final params = ShareParams(
                                        files: [
                                          XFile(widget.entry.value["path"]),
                                        ],
                                      );
                                      await SharePlus.instance.share(params);
                                    },
                                  ),
                                ),
                                Flexible(
                                  flex: 4,
                                  child: ListTile(
                                    leading: Icon(
                                      Icons.open_in_browser_rounded,
                                      color: textColor,
                                      size: 20,
                                    ),
                                    title: Text(
                                      "Open",
                                      style: TextStyle(color: textColor),
                                    ),
                                    onTap: () {
                                      Navigator.pop(context);
                                      openWith(widget.entry.value['path']);
                                    },
                                  ),
                                ),
                                Flexible(
                                  flex: 5,
                                  child: ListTile(
                                    leading: Icon(
                                      Icons.delete,
                                      color: textColor,
                                      size: 20,
                                    ),
                                    title: Text(
                                      "Delete",
                                      style: TextStyle(color: textColor),
                                    ),
                                    onTap: () async {
                                      await pdfBox.delete(widget.entry.key);
                                      try {
                                        final File toDel = File(
                                          widget.entry.value["path"],
                                        );
                                        bool exist = await toDel.exists();
                                        if (exist) {
                                          await toDel.delete();
                                        }
                                      } catch (err) {
                                        print(
                                          "Error while deleating file: $err",
                                        );
                                      }
                                      widget.refreshPdfBox();
                                      Navigator.pop(context);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
