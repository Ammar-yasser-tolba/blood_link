import 'package:flutter/widgets.dart';

/// Mirrors a shared value into a screen's editing buffer without moving the
/// caret when the text already matches.
///
/// The screens keep their own [TextEditingController]s as editing buffers; the
/// shared user provider remains the source of truth.
void syncTextController(TextEditingController controller, String value) {
  if (controller.text == value) return;
  controller.value = TextEditingValue(
    text: value,
    selection: TextSelection.collapsed(offset: value.length),
  );
}
