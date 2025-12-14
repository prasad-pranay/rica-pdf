import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rica/barchart.dart';

class Profilepage extends StatefulWidget {
  final Color bgColor;
  final Color cardColor;
  final Color textColor;

  const Profilepage({
    required this.bgColor,
    required this.cardColor,
    required this.textColor,
    super.key,
  });

  @override
  State<Profilepage> createState() => _ProfilepageState();
}

class Sales {
  final String year;
  final double sales;
  Sales(this.year, this.sales);
}

class _ProfilepageState extends State<Profilepage> {
  int currentTab = 0;
  TextEditingController emailController = TextEditingController();
  TextEditingController nameController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  FocusNode emailFocus = FocusNode();
  FocusNode nameFocus = FocusNode();
  FocusNode passwordFocus = FocusNode();

  final Box pdfBox = Hive.box("rica-history");
  final Box profileBox = Hive.box("rica-profile");

  String? userImage;

  Future<void> pickLocalFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null) {
        setState(() {
          userImage = result.files.single.path!;
        });
        await profileBox.put("image", result.files.single.path!);
      }
    } catch (e) {
      print("File picking error: $e");
    }
  }

  final List<Sales> data = [
    Sales('2018', 35),
    Sales('2019', 28),
    Sales('2020', 34),
    Sales('2021', 32),
    Sales('2022', 40),
  ];

  List<BarItem> bardata = [];

  final Map<String, List> allowedCategory = {
    "Pdf": ["pdf"],
    "Word": ["doc", "docx", "docs"],
    "Excel": ["xls", "xlsx", "xlx"],
    "Power Point": ["pptx", "ppt"],
    "Text": ["txt"],
    "Image": ["png", "jpg", "jpeg", "svg"],
  };

  final Map<String, int> fileCount = {
    "Pdf": 0,
    "Word": 0,
    "Excel": 0,
    "Power Point": 0,
    "Text": 0,
    "Image": 0,
  };

  final Map<String, String> fileWithThumbnail = {
    "Pdf": "assets/pdf.png",
    "Word": "assets/word.png",
    "Excel": "assets/excel.png",
    "Power Point": "assets/ppt.png",
    "Text": "assets/text.png",
    "Image": "assets/image.png",
  };

  @override
  void initState() {
    super.initState();
    emailController.text = profileBox.get("email") ?? "";
    nameController.text = profileBox.get("name") ?? "";
    passwordController.text = profileBox.get("password") ?? "";
    userImage = profileBox.get("image");

    for (var key in pdfBox.toMap().keys) {
      final file = pdfBox.get(key);
      if (allowedCategory["Pdf"]!.contains(file["ext"])) {
        fileCount["Pdf"] = fileCount["Pdf"]! + 1;
      } else if (allowedCategory["Word"]!.contains(file["ext"])) {
        fileCount["Word"] = fileCount["Word"]! + 1;
      } else if (allowedCategory["Excel"]!.contains(file["ext"])) {
        fileCount["Excel"] = fileCount["Excel"]! + 1;
      } else if (allowedCategory["Power Point"]!.contains(file["ext"])) {
        fileCount["Power Point"] = fileCount["Power Point"]! + 1;
      } else if (allowedCategory["Text"]!.contains(file["ext"])) {
        fileCount["Text"] = fileCount["Text"]! + 1;
      } else if (allowedCategory["Image"]!.contains(file["ext"])) {
        fileCount["Image"] = fileCount["Image"]! + 1;
      }
    }
    setState(() {
      bardata = [
        BarItem(
          label: "Pdf",
          value: fileCount["Pdf"]!.toDouble(),
          color: Color(0xffE5272B),
        ),
        BarItem(
          label: "Word",
          value: fileCount["Word"]!.toDouble(),
          color: Color(0xff158CE9),
        ),
        BarItem(
          label: "Excel",
          value: fileCount["Excel"]!.toDouble(),
          color: Color(0xff1CA466),
        ),
        BarItem(
          label: "Ppt",
          value: fileCount["Power Point"]!.toDouble(),
          color: Color(0xffFF9700),
        ),
        BarItem(
          label: "Txt",
          value: fileCount["Text"]!.toDouble(),
          color: Color(0xffD8DFE3),
        ),
        BarItem(
          label: "Img",
          value: fileCount["Image"]!.toDouble(),
          color: Color(0xff4285F4),
        ),
      ];
    });
  }

  bool showpass = false;

  @override
  Widget build(BuildContext context) {
    void saveState() async {
      await profileBox.put("email", emailController.text);
      await profileBox.put("name", nameController.text);
      await profileBox.put("password", passwordController.text);
      await profileBox.put("image", userImage);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Data Saved Successfully!")));
    }

    final Brightness brightness = MediaQuery.of(context).platformBrightness;
    final bool darktheme = brightness == Brightness.dark;
    final Size size = MediaQuery.of(context).size;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: widget.bgColor, // Make it transparent
        statusBarIconBrightness: darktheme
            ? Brightness.light
            : Brightness.dark, // White icons
      ),
    );
    Expanded tabItem(IconData tabicon, String title, int tab) {
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() {
            currentTab = tab;
          }),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: currentTab == tab ? Colors.blueAccent : widget.cardColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(
                  tabicon,
                  size: 30,
                  color: currentTab == tab ? Colors.white : widget.textColor,
                ),
                Text(
                  title,
                  style: TextStyle(
                    color: currentTab == tab ? Colors.white : widget.textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    IntrinsicHeight textBox(
      String title,
      IconData icon,
      TextEditingController controller,
      FocusNode focus,
    ) {
      return IntrinsicHeight(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          decoration: BoxDecoration(
            color: widget.bgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(icon, size: 25),
                  SizedBox(width: 10),
                  Text(title, style: TextStyle(fontSize: 18)),
                  Expanded(child: SizedBox()),
                  if (title == "Password")
                    GestureDetector(
                      onTap: () => setState(() {
                        showpass = !showpass;
                      }),
                      child: Icon(
                        showpass
                            ? CupertinoIcons.eye
                            : CupertinoIcons.eye_slash,
                      ),
                    ),
                ],
              ),

              Flexible(
                child: TextField(
                  controller: controller,
                  focusNode: focus,
                  style: TextStyle(color: widget.textColor),
                  onTapOutside: (event) => {focus.unfocus()},
                  obscureText: title == "Password" ? !showpass : false,
                  decoration: InputDecoration(
                    hintText: "Enter your ${title.toLowerCase()}",
                    hintStyle: TextStyle(color: widget.textColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: null,
      extendBodyBehindAppBar: true,
      backgroundColor: widget.bgColor,
      body: Column(
        children: [
          SizedBox(height: 30),
          // top icon with rica name
          Container(
            margin: EdgeInsets.symmetric(horizontal: 10),
            padding: EdgeInsets.symmetric(vertical: 20, horizontal: 20),
            decoration: BoxDecoration(
              color: widget.cardColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                SizedBox(
                  height: 40,
                  width: 40,
                  child: Image.asset("assets/icon.png"),
                ),
                SizedBox(width: 10),
                Text("Rica", style: TextStyle(fontSize: 26)),
                Expanded(child: SizedBox()),
                GestureDetector(
                  onTap: () => {Navigator.pop(context)},
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: widget.bgColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.chevron_left),
                        SizedBox(width: 10),
                        Text("Back"),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // tabs content here
          Container(
            width: size.width,
            padding: EdgeInsetsGeometry.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                tabItem(Icons.person_outline_rounded, "You", 0),
                SizedBox(width: 20),
                tabItem(Icons.bar_chart_rounded, "Stats", 1),
              ],
            ),
          ),
          Container(
            height: size.height - 230,
            width: size.width,
            margin: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
            padding: EdgeInsets.symmetric(horizontal: 25, vertical: 30),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: widget.cardColor,
            ),
            child: currentTab == 0
                ? Column(
                    children: [
                      SizedBox(
                        height: size.height - 350,
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              GestureDetector(
                                onTap: pickLocalFile,
                                child: Container(
                                  padding: userImage != null
                                      ? EdgeInsets.zero
                                      : EdgeInsets.all(40),
                                  margin: EdgeInsets.only(bottom: 50),
                                  height: 130,
                                  width: 130,
                                  decoration: BoxDecoration(
                                    color: widget.bgColor,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: userImage != null
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            100,
                                          ),
                                          child: FutureBuilder<bool>(
                                            future: File(userImage!).exists(),
                                            builder: (context, snapshot) {
                                              if (snapshot.connectionState ==
                                                  ConnectionState.waiting) {
                                                return CircularProgressIndicator(); // Show loading while checking the file.
                                              } else if (snapshot.hasError) {
                                                return Text(
                                                  'Error: ${snapshot.error}',
                                                );
                                              } else if (snapshot.data ==
                                                  true) {
                                                // File exists, use Image.file to display it.
                                                return Image.file(
                                                  File(userImage!),
                                                  fit: BoxFit.cover,
                                                );
                                              } else {
                                                return Text(
                                                  'File does not exist',
                                                );
                                              }
                                            },
                                          ),

                                          // Image.asset(
                                          //                             userImage!,
                                          //                             fit: BoxFit.cover,
                                          //                           )
                                        )
                                      : Icon(
                                          Icons.image_outlined,
                                          color: widget.textColor,
                                          size: 50,
                                        ),
                                ),
                              ),
                              textBox(
                                "Email",
                                Icons.email_outlined,
                                emailController,
                                emailFocus,
                              ),
                              SizedBox(height: 30),
                              textBox(
                                "Name",
                                Icons.text_snippet_outlined,
                                nameController,
                                nameFocus,
                              ),
                              SizedBox(height: 30),
                              textBox(
                                "Password",
                                Icons.key_outlined,
                                passwordController,
                                passwordFocus,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(child: SizedBox()),
                      SizedBox(
                        child: Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.power_settings_new_rounded,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      "Log Out",
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(width: 20),
                            Flexible(
                              child: GestureDetector(
                                onTap: saveState,
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.teal,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.save, color: Colors.white),
                                      SizedBox(width: 10),
                                      Text(
                                        "Save",
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.file_copy_outlined,
                              color: widget.textColor,
                            ),
                            SizedBox(width: 10),
                            Text(
                              "File Opened By Type",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: widget.textColor,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        Container(
                          height: 250,
                          padding: EdgeInsets.only(top: 20, left: 15),
                          decoration: BoxDecoration(
                            color: widget.bgColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: buildBarChart(bardata),
                        ),
                        SizedBox(height: 30),
                        ListView.builder(
                          physics: NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: fileWithThumbnail.length,
                          itemBuilder: (context, index) {
                            MapEntry entry = fileWithThumbnail.entries
                                .elementAt(index);
                            return Container(
                              margin: EdgeInsets.only(bottom: 20),
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 15,
                              ),
                              decoration: BoxDecoration(
                                color: widget.bgColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: Image.asset(entry.value),
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    entry.key,
                                    style: TextStyle(fontSize: 20),
                                  ),
                                  Expanded(child: SizedBox()),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      color: widget.cardColor,
                                    ),
                                    child: Text("${fileCount[entry.key]}"),
                                  ),
                                ],
                              ),
                            );
                          },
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
