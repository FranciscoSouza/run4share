import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';

/// The small round play sign on a picture that stands for a video.
class PlayMark extends StatelessWidget {
  const PlayMark({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0x990D0C0A),
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: EdgeInsets.all(5),
          child: Icon(AppIcons.play, size: 13, color: Colors.white),
        ),
      );
}
