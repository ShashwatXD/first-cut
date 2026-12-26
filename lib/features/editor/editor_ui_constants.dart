import '../../providers/providers.dart';

abstract final class EditorUiConstants {
  static const split = 'Split';
  static const delete = 'Delete';
  static const effect = 'Effect';
  static const transition = 'Transition';
  static const undo = 'Undo';
  static const redo = 'Redo';
  static const play = 'Play';
  static const pause = 'Pause';
  static const export = 'Export';
  static const addClip = 'Add a clip';
  static const addClipDetail =
      'It goes to the end. Hold and drag it to move it.';
  static const chooseVideo = 'Choose a video';
  static const chat = 'Chat';
  static const chatDetail = 'about this project';
  static const openChat = 'Open chat';
  static const closeChat = 'Close chat';
  static const plan = "On it. Here is what I'm doing:";
  static const watching = 'Watching your video…';
  static const watched = 'Watched your video';
  static const working = 'Working on it…';
  static const edit = 'Edit';
  static const done = 'Done';

  static const splitTooClose = 'Move the line further from the edge of a clip';
  static const pickClip = 'Tap a clip first';
  static const unselectClip = 'Unselect clip';
  static const lastClip = 'This is the only clip left';
  static const noCut = 'Split the video first';
  static const tooManyVideos = 'This project has the most videos it can have';
  static const badVideo = 'This video could not be opened. Pick another one';

  static const effectLabels = {
    PartEffect.none: 'None',
    PartEffect.blackAndWhite: 'B&W',
    PartEffect.warm: 'Warm',
    PartEffect.cool: 'Cool',
    PartEffect.vivid: 'Vivid',
  };
  static const transitionLabels = {
    PartTransition.none: 'None',
    PartTransition.fadeBlack: 'Fade',
    PartTransition.flashWhite: 'Flash',
  };

  /// The player reports its position about this often.
  static const positionStep = Duration(milliseconds: 120);
}
