import '../../export/export_exception.dart';
import 'prompt_errors.dart';

PromptError exportErrorOf(Object error) =>
    switch (error is ExportException ? error.failure : ExportFailure.failed) {
      ExportFailure.noSpace => (
        message: 'Your phone is full. Free some space, then try again.',
        action: PromptErrorAction.retry,
      ),
      ExportFailure.unsupported => (
        message: 'This phone cannot save this kind of video.',
        action: null,
      ),
      ExportFailure.failed => (
        message: 'Your video was not made. The cut is still here.',
        action: PromptErrorAction.retry,
      ),
    };
