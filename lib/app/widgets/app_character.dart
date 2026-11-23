import 'package:flutter/widgets.dart';

import '../theme/app_world.dart';
import 'app_character_drawing.dart';
import 'app_world_scene.dart';

export 'app_character_drawing.dart' show AppCharacterPose;

/// A world's character on its own, in one [pose], on a soft disc. It keeps
/// its proportions at any [size] (it stays recognizable from 24 to 420 px),
/// is painted in the world's colors, mirrors in right-to-left, takes no
/// pointers and is hidden from screen readers: the text around it says what
/// it shows.
///
/// Today only «إنجاز» has a character («بُرعُم»); another world's character
/// is another drawing in [AppCharacterDrawing] and one more case here.
class AppCharacter extends StatelessWidget {
  const AppCharacter({
    super.key,
    required this.pose,
    required this.size,
    this.world = AppWorld.achieve,
  });

  final AppCharacterPose pose;

  /// The width and height of the square it is drawn in.
  final double size;

  /// The world whose character and colors it uses.
  final AppWorld world;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: AppWorldScene(moment: AppSceneMoment.pose, world: world, pose: pose),
  );
}
