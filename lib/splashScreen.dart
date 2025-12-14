import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Splashscreen extends StatefulWidget {
  const Splashscreen({super.key});

  @override
  State<Splashscreen> createState() => _SplashscreenState();
}

class _SplashscreenState extends State<Splashscreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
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
    Size size = MediaQuery.of(context).size;
    final brightness = MediaQuery.of(context).platformBrightness;
    var darktheme = brightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: darktheme ? Color(0xff272B34) : Color(0xffF5F6FB),
        statusBarIconBrightness: darktheme ? Brightness.light : Brightness.dark,
      ),
    );

    return Scaffold(
      appBar: null,
      extendBodyBehindAppBar: true,
      backgroundColor: darktheme ? Color(0xff272B34) : Color(0xffF5F6FB),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            width: size.width,
            height: size.height,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _animation,
                  child: SizedBox(
                    height: 200,
                    width: 200,
                    child: Image.asset("assets/icon.png"),
                  ),
                ),
                SizedBox(height: 20),
                ScaleTransition(
                  scale: _animation,
                  child: Text(
                    "RICA",
                    style: TextStyle(
                      fontFamily: "Horizon",
                      fontSize: 40,
                      color: darktheme ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            bottom: 20,
            left: size.width / 2 - 30,
            child: Text(
              "By Pranay",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: darktheme ? Colors.white : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
