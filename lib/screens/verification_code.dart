import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_colors.dart';
import '../widgets/auth_widgets.dart';

class VerificationCodeScreen extends StatefulWidget {
  final String phoneNumber; // received from the Forget Password screen

  const VerificationCodeScreen({super.key, required this.phoneNumber});

  @override
  State<VerificationCodeScreen> createState() => _VerificationCodeScreenState();
}

class _VerificationCodeScreenState extends State<VerificationCodeScreen> {
  String _code = ''; // the code typed so far, ready for the API call

  void _onVerifyPressed() {
    // action here (send _code + widget.phoneNumber to the API)
    if (_code.isEmpty) return;
  }

  void _onResendPressed() {
    // action here (resend the code)
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(title: 'Verification Code'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Text + the dynamic number in bold
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.text,
                        ),
                        children: [
                          const TextSpan(
                            text:
                                'Please enter verification code, we sent it to your Number : ',
                          ),
                          TextSpan(
                            text: widget.phoneNumber,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    _OtpInputRow(onChanged: (code) => _code = code),
                    const SizedBox(height: 16),
                    // Static text for now (no timer yet)
                    const Center(
                      child: Text(
                        'Resend code in 04:24',
                        style: TextStyle(fontSize: 14, color: AppColors.hint),
                      ),
                    ),
                    const SizedBox(height: 24),
                    BottomLinkRow(
                      question: "Did you don't get code?",
                      actionLabel: 'Resend Code',
                      onTap: _onResendPressed,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: PrimaryButton(label: 'Verify', onPressed: _onVerifyPressed),
            ),
          ],
        ),
      ),
    );
  }
}

/// Row of OTP boxes. Each box holds one digit.
/// - typing a digit moves focus to the next box
/// - deleting moves focus back to the previous box
/// - a filled box gets a green border + light green background
class _OtpInputRow extends StatefulWidget {
  /// Gives the full code typed so far.
  final ValueChanged<String> onChanged;

  const _OtpInputRow({required this.onChanged});

  @override
  State<_OtpInputRow> createState() => _OtpInputRowState();
}

class _OtpInputRowState extends State<_OtpInputRow> {
  static const int _length = 5;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_length, (_) => TextEditingController());
    _focusNodes = List.generate(_length, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _notify() => widget.onChanged(_controllers.map((c) => c.text).join());

  void _onChanged(int index, String value) {
    if (value.isNotEmpty && index < _length - 1) {
      _focusNodes[index + 1].requestFocus(); // digit typed -> next box
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus(); // digit deleted -> previous box
    }
    _notify();
  }

  /// Backspace pressed on an EMPTY box (onChanged does not fire in that case).
  KeyEventResult _onKey(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      _notify();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildBox(int index) {
    // Rebuilds this box whenever its text or its focus changes.
    return ListenableBuilder(
      listenable: Listenable.merge([_controllers[index], _focusNodes[index]]),
      builder: (context, _) {
        final filled = _controllers[index].text.isNotEmpty;
        final focused = _focusNodes[index].hasFocus;

        final Color borderColor = filled
            ? AppColors.success
            : focused
                ? AppColors.primary
                : AppColors.fieldBorder;

        final border = OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: borderColor),
        );

        return SizedBox(
          width: 44,
          height: 48,
          child: Focus(
            canRequestFocus: false,
            onKeyEvent: (_, event) => _onKey(index, event),
            child: TextField(
              controller: _controllers[index],
              focusNode: _focusNodes[index],
              autofocus: index == 0,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(1),
              ],
              onChanged: (value) => _onChanged(index, value),
              decoration: InputDecoration(
                contentPadding: EdgeInsets.zero,
                filled: true,
                fillColor: filled ? AppColors.successBackground : Colors.white,
                enabledBorder: border,
                focusedBorder: border,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < _length; i++) ...[
          if (i > 0) const SizedBox(width: 16),
          _buildBox(i),
        ],
      ],
    );
  }
}
