import 'package:flutter/material.dart';

class AnimatedClassificationButton extends StatefulWidget {
  final String ext;
  final String title;
  final int number;
  final int classificationSelected;
  final Function(int) onSelected;
  final bool viewCategory;

  const AnimatedClassificationButton({
    required this.ext,
    required this.title,
    required this.number,
    required this.classificationSelected,
    required this.onSelected,
    required this.viewCategory,
    super.key,
  });

  @override
  _AnimatedClassificationButtonState createState() =>
      _AnimatedClassificationButtonState();
}

class _AnimatedClassificationButtonState
    extends State<AnimatedClassificationButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  Map<String, String> fileTypeThumbnail = {
    "pdf": "assets/icon/pdf.png",
    "doc": "assets/icon/word.png",
    "docs": "assets/icon/word.png",
    "docx": "assets/icon/word.png",
    "xls": "assets/icon/excel.png",
    "xlsx": "assets/icon/excel.png",
    "ppt": "assets/icon/ppt.png",
    "pptx": "assets/icon/ppt.png",
    "txt": "assets/icon/text.png",
    "all": "assets/icon/all.png",
    "png": "assets/image.png",
  };

  void restartAnimation() {
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.bounceInOut,
    );
    _controller.reset(); // Reset to beginning
    _controller.forward(); // Play again
  }

  @override
  void initState() {
    super.initState();
    // Animation controller for load animation
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 400),
    );

    // Tween for scale animation: 0 -> 1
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
    var darktheme = brightness == Brightness.dark;

    return ScaleTransition(
      scale: _animation,
      child: GestureDetector(
        onTapDown: (_) => restartAnimation(),
        onTap: () => widget.onSelected(widget.number),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: widget.viewCategory ? 5 : 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: widget.classificationSelected == widget.number
                ? Colors.blueAccent
                : Colors.transparent,
          ),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: Colors.white,
                ),
                height: 45,
                width: 45,
                child: Image.asset(
                  fileTypeThumbnail[widget.ext]!,
                  fit: BoxFit.cover,
                ),
              ),
              if (widget.viewCategory)
                Text(
                  widget.title,
                  style: TextStyle(
                    color: widget.classificationSelected == widget.number
                        ? Colors.white
                        : darktheme
                        ? Colors.white
                        : Colors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
