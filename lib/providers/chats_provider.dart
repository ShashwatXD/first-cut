import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../storage/preference_utils.dart';
import 'chats_constants.dart';

/// The newest chat comes first. Each video has one chat.
final chatsProvider = NotifierProvider<ChatsController, List<Chat>>(
  ChatsController.new,
);

/// The chat of one video, if it has one.
final chatProvider = Provider.autoDispose.family<Chat?, String>(
  (ref, videoPath) => _findIn(ref.watch(chatsProvider), videoPath),
);

Chat? _findIn(List<Chat> chats, String videoPath) {
  for (final chat in chats) {
    if (chat.videoPath == videoPath) return chat;
  }
  return null;
}

class ChatsController extends Notifier<List<Chat>> {
  @override
  List<Chat> build() {
    final savedChats = PreferenceUtils.get<String>(PreferenceKeys.chats);
    if (savedChats == null) return const [];
    return [
      for (final chat in jsonDecode(savedChats) as List)
        Chat.fromJson(chat as Map<String, dynamic>),
    ];
  }

  Chat? find(String videoPath) => _findIn(state, videoPath);

  void create(String videoPath, VideoEdit edit) {
    if (find(videoPath) == null) _putFirst(videoPath, const [], edit);
  }

  void addTurn(String videoPath, ChatTurn turn, VideoEdit edit) {
    final turns = [...?find(videoPath)?.turns, turn];
    final extra = turns.length - ChatsConstants.maxTurns;
    // The first one stays, because it is the title of the project.
    if (extra > 0) turns.removeRange(1, 1 + extra);
    _putFirst(videoPath, turns, edit);
  }

  void _putFirst(String videoPath, List<ChatTurn> turns, VideoEdit edit) {
    final chat = Chat(
      videoPath: videoPath,
      turns: turns,
      parts: const [],
    ).withEdit(edit);
    _save(
      [
        chat,
        for (final other in state)
          if (other.videoPath != videoPath) other,
      ].take(ChatsConstants.maxChats).toList(),
    );
  }

  void updateEdit(String videoPath, VideoEdit edit) {
    if (find(videoPath) == null) return;
    _save([
      for (final chat in state)
        chat.videoPath == videoPath ? chat.withEdit(edit) : chat,
    ]);
  }

  void _save(List<Chat> chats) {
    state = chats;
    unawaited(
      PreferenceUtils.set(
        PreferenceKeys.chats,
        jsonEncode([for (final chat in chats) chat.toJson()]),
      ),
    );
  }
}
