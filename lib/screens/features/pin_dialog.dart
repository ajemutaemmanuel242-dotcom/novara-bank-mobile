import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const Color _navy = Color(0xFF071426);
const Color _gold = Color(0xFFD6B36A);
const Color _background = Color(0xFFF5F7FA);

/// Shows the Transaction PIN dialog.
/// Returns the 4-digit PIN, or null if the customer cancelled.
Future<String?> showTransactionPinDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _TransactionPinDialog(),
  );
}

// The dialog owns its controller and form key, so they are disposed
// only when the dialog is really removed from the widget tree
// (after the closing animation), not while it is still on screen.
class _TransactionPinDialog extends StatefulWidget {
  const _TransactionPinDialog();

  @override
  State<_TransactionPinDialog> createState() => _TransactionPinDialogState();
}

class _TransactionPinDialogState extends State<_TransactionPinDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      title: const Text(
        'Confirm Transaction PIN',
        style: TextStyle(
          color: _navy,
          fontWeight: FontWeight.w800,
          fontSize: 19,
        ),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5DE),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: _gold,
                size: 38,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Enter your four-digit Novara Transaction PIN to authorize this deposit.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF687386),
                fontSize: 13,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: _controller,
              autofocus: true,
              obscureText: true,
              obscuringCharacter: '●',
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 4,
              style: const TextStyle(
                color: _navy,
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: 12,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: InputDecoration(
                hintText: '••••',
                hintStyle: const TextStyle(
                  color: Color(0xFFB5BDCA),
                  letterSpacing: 12,
                ),
                counterText: '',
                filled: true,
                fillColor: _background,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 17,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E7EF)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _gold, width: 1.5),
                ),
              ),
              validator: (value) {
                if (value == null || !RegExp(r'^\d{4}$').hasMatch(value)) {
                  return 'Enter your four-digit PIN';
                }
                return null;
              },
              onFieldSubmitted: (_) => _confirm(),
            ),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF7A8494),
                  size: 15,
                ),
                SizedBox(width: 6),
                Text(
                  'Your PIN is securely verified',
                  style: TextStyle(color: Color(0xFF7A8494), fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _navy,
                  side: const BorderSide(color: Color(0xFFE2E7EF)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _confirm,
                style: FilledButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Confirm PIN',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}