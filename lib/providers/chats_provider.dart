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

  Chat? find(String videoPath) {
    for (final chat in state) {
      if (chat.videoPath == videoPath) return chat;
    }
    return null;
  }

  void create(String videoPath, VideoEdit edit) {
    if (find(videoPath) == null) _putFirst(videoPath, const [], edit);
  }

  void addPrompt(String videoPath, String prompt, VideoEdit edit) {
    _putFirst(videoPath, [...?find(videoPath)?.prompts, prompt], edit);
  }

  void _putFirst(String videoPath, List<String> prompts, VideoEdit edit) {
    final chat = Chat(
      videoPath: videoPath,
      prompts: prompts,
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
