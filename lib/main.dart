import 'package:flutter/services.dart';
import 'package:pdftron_flutter/pdftron_flutter.dart';
import 'package:flutter/material.dart';
import 'package:rica/fileViewPage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:rica/profilepage.dart';
import 'package:rica/splashScreen.dart';
import 'package:rica/tools/mergepdf.dart';
import 'package:rica/tools/protectpdf.dart';
import 'package:rica/tools/unlockpdf.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox('rica-history'); // Box to store thumbnails
  await Hive.openBox('rica-profile'); // Box to store thumbnails

  /// Initialize PDFTron (empty "" = trial mode)
  await PdftronFlutter.initialize("");
  await Permission.storage.request();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const MethodChannel _channel = MethodChannel("open_file_channel");

  String? incomingPath;

  @override
  void initState() {
    super.initState();

    // Listen for external file open requests
    _channel.setMethodCallHandler((call) async {
      if (call.method == "openFile") {
        setState(() {
          incomingPath = call.arguments;
        });
      }
    });

    Future.delayed(
      Duration(milliseconds: 2000),
      () => setState(() {
        splashScreen = false;
      }),
    );
  }

  bool splashScreen = true;

  @override
  Widget build(BuildContext context) {
    final brightness = MediaQuery.of(context).platformBrightness;
    var darktheme = brightness == Brightness.dark;

    final Color bgColor = darktheme ? Color(0xff272B34) : Color(0xffF5F6FB);
    final Color cardColor = darktheme ? Color(0xff363A45) : Color(0xffFDFDFF);
    final Color textColor = darktheme ? Colors.white : Colors.black;

    return MaterialApp(
      color: bgColor,
      home: splashScreen
          ? Splashscreen()
          : FileViewerPage(
              path: incomingPath,
              bgColor: bgColor,
              cardColor: cardColor,
              textColor: textColor,
            ),
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),

      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        // '/': (context) => FileViewerPage(path: incomingPath),
        '/pdf-merge': (context) => MergePdf(
          bgColor: bgColor,
          cardColor: cardColor,
          textColor: textColor,
        ),
        '/pdf-protect': (context) => Protectpdf(
          bgColor: bgColor,
          cardColor: cardColor,
          textColor: textColor,
        ),
        '/pdf-unlock': (context) => Unlockpdf(
          bgColor: bgColor,
          cardColor: cardColor,
          textColor: textColor,
        ),
        '/profile': (context) => Profilepage(
          bgColor: bgColor,
          cardColor: cardColor,
          textColor: textColor,
        ),
      },
    );
  }
}

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       home: const FileViewerPage(),
//       debugShowCheckedModeBanner: false,
//     );
//   }
// }
