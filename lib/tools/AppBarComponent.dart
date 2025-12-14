import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";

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
};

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

AppBar toolsAppbar(
  Color bgColor,
  Color textColor,
  Color cardColor,
  BuildContext context,
  String type,
  index,
) {
  final currentItem = toolsOptions[type]![index];
  return AppBar(
    backgroundColor: bgColor,
    leading: IconButton(
      onPressed: () => {Navigator.pop(context)},
      icon: Icon(CupertinoIcons.chevron_back, color: textColor),
    ),
    title: Row(
      children: [
        GestureDetector(
          onTap: () => {
            Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false),
          },
          child: Row(
            children: [
              SizedBox(
                height: 40,
                width: 40,
                child: Image.asset("assets/icon.png"),
              ),
              SizedBox(width: 10),
              Text(
                "Rica",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
        Expanded(child: SizedBox()),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 15, vertical: 5),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: PopupMenuButton(
            color: cardColor,
            icon: appBarItem(textColor, currentItem[0], currentItem[1]),
            offset: Offset(0, 60),
            onSelected: (value) => {
              Navigator.pushReplacementNamed(context, "/$value"),
            },
            itemBuilder: (context) {
              return toolsOptions[type]!.map((item) {
                return PopupMenuItem(
                  value: item[2],
                  child: appBarItem(textColor, item[0], item[1]),
                );
              }).toList();
            },
          ),
        ),
      ],
    ),
  );
}
