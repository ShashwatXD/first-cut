import 'package:flutter/widgets.dart';

/// Unfocuses the field itself. `FocusScope.unfocus` remembers the field, and
/// the keyboard comes back when a drawer or a dialog changes the focus.
void hideKeyboard() => FocusManager.instance.primaryFocus?.unfocus();
