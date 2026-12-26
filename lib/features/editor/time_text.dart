String clockTime(Duration time) {
  final seconds = (time.inSeconds % 60).toString().padLeft(2, '0');
  return '${time.inMinutes}:$seconds';
}

String secondsText(Duration duration) =>
    '${(duration.inMilliseconds / 1000).toStringAsFixed(1)}s';
