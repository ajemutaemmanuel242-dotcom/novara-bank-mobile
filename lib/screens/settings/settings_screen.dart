import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// Chrome / iOS simulator: localhost | Android emulator: 10.0.2.2 | Real phone: your PC IP / live URL
const String _apiBase = 'https://novara-bank-backend.onrender.com/api';

const Color _navy = Color(0xFF071426);
const Color _gold = Color(0xFFD6B36A);
const Color _background = Color(0xFFF5F7FA);

// Sends a request to the backend and always returns a decoded map.
Future<Map<String, dynamic>> _request(
  String method,
  String path,
  String token, [
  Map<String, dynamic>? body,
]) async {
  final uri = Uri.parse('$_apiBase$path');
  final headers = {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  try {
    late http.Response response;

    switch (method) {
      case 'POST':
        response = await http.post(uri, headers: headers, body: jsonEncode(body));
        break;
      case 'PUT':
        response = await http.put(uri, headers: headers, body: jsonEncode(body));
        break;
      default:
        response = await http.get(uri, headers: headers);
    }

    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return {'success': false, 'message': 'Unexpected server response'};
    }
  } catch (_) {
    return {
      'success': false,
      'message': 'Could not reach the server. Check your connection.',
    };
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Taken from the route arguments sent by the Home screen.
  String? _token;
  bool _argumentsRead = false;

  bool _loading = true;
  String? _error;

  Map<String, dynamic> _profile = {};
  bool _transactionAlerts = true;
  bool _securityAlerts = true;
  bool _marketingEmails = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_argumentsRead) return;
    _argumentsRead = true;

    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is Map) {
      final token = arguments['token'];

      if (token is String && token.trim().isNotEmpty) {
        _token = token.trim();
      }
    }

    _load();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _load() async {
    if (_token == null) {
      setState(() {
        _loading = false;
        _error = 'Your login session is missing. Please log in again.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final results = await Future.wait([
      _request('GET', '/settings/profile', _token!),
      _request('GET', '/settings/notifications', _token!),
    ]);

    if (!mounted) return;

    final profileBody = results[0];
    final prefsBody = results[1];

    if (profileBody['success'] != true) {
      setState(() {
        _loading = false;
        _error = profileBody['message']?.toString() ?? 'Could not load settings.';
      });
      return;
    }

    if (prefsBody['success'] != true) {
      setState(() {
        _loading = false;
        _error = prefsBody['message']?.toString() ?? 'Could not load settings.';
      });
      return;
    }

    final prefs = prefsBody['preferences'] as Map<String, dynamic>;

    setState(() {
      _profile = Map<String, dynamic>.from(profileBody['profile'] as Map);
      _transactionAlerts = prefs['transactionAlerts'] == true;
      _securityAlerts = prefs['securityAlerts'] == true;
      _marketingEmails = prefs['marketingEmails'] == true;
      _loading = false;
    });
  }

  // Updates the switch straight away, saves it, and puts it back if saving fails.
  Future<void> _setPreference({
    required String field,
    required bool value,
    required bool previous,
    required void Function(bool) apply,
  }) async {
    setState(() => apply(value));

    final body = await _request(
      'PUT',
      '/settings/notifications',
      _token!,
      {field: value},
    );

    if (body['success'] != true) {
      if (mounted) setState(() => apply(previous));
      _snack(body['message']?.toString() ?? 'Could not save your preference.');
    }
  }

  Future<void> _openChangePassword() async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChangePasswordDialog(token: _token!),
    );

    if (changed == true) _snack('Password changed successfully.');
  }

  Future<void> _openChangePin() async {
    final hadPin = _profile['hasPin'] == true;

    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChangePinDialog(token: _token!, hasPin: hadPin),
    );

    if (changed == true) {
      if (mounted) setState(() => _profile['hasPin'] = true);
      _snack(hadPin ? 'Transaction PIN changed.' : 'Transaction PIN set.');
    }
  }

  String get _initials {
    final name = (_profile['fullName'] ?? _profile['email'] ?? '?').toString().trim();
    if (name.isEmpty) return '?';

    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44, color: Colors.redAccent),
            const SizedBox(height: 14),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _navy),
              onPressed: _load,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final hasPin = _profile['hasPin'] == true;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _navy,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: _gold,
                child: Text(
                  _initials,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (_profile['fullName'] ?? 'Novara customer').toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (_profile['email'] != null)
                      Text(
                        _profile['email'].toString(),
                        style: const TextStyle(color: Color(0xFFD7DEE8), fontSize: 13),
                      ),
                    if (_profile['phone'] != null)
                      Text(
                        _profile['phone'].toString(),
                        style: const TextStyle(color: Color(0xFFD7DEE8), fontSize: 13),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        _sectionTitle('Security'),
        _card([
          ListTile(
            leading: const Icon(Icons.lock_outline_rounded, color: _navy),
            title: const Text('Change password'),
            subtitle: const Text('Use a strong password you do not use elsewhere'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openChangePassword,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.pin_outlined, color: _navy),
            title: const Text('Transaction PIN'),
            subtitle: Text(
              hasPin
                  ? 'Change the PIN you use to approve withdrawals'
                  : 'Set a PIN to approve withdrawals',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openChangePin,
          ),
        ]),
        const SizedBox(height: 22),
        _sectionTitle('Notifications'),
        _card([
          SwitchListTile(
            activeThumbColor: _navy,
            secondary: const Icon(Icons.swap_horiz_rounded, color: _navy),
            title: const Text('Transaction alerts'),
            subtitle: const Text('Deposits, withdrawals and payments'),
            value: _transactionAlerts,
            onChanged: (value) => _setPreference(
              field: 'transactionAlerts',
              value: value,
              previous: _transactionAlerts,
              apply: (v) => _transactionAlerts = v,
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            activeThumbColor: _navy,
            secondary: const Icon(Icons.shield_outlined, color: _navy),
            title: const Text('Security alerts'),
            subtitle: const Text('Password and PIN changes, new sign-ins'),
            value: _securityAlerts,
            onChanged: (value) => _setPreference(
              field: 'securityAlerts',
              value: value,
              previous: _securityAlerts,
              apply: (v) => _securityAlerts = v,
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            activeThumbColor: _navy,
            secondary: const Icon(Icons.campaign_outlined, color: _navy),
            title: const Text('Offers and news'),
            subtitle: const Text('Product updates and promotions'),
            value: _marketingEmails,
            onChanged: (value) => _setPreference(
              field: 'marketingEmails',
              value: value,
              previous: _marketingEmails,
              apply: (v) => _marketingEmails = v,
            ),
          ),
        ]),
        const SizedBox(height: 22),
        const Center(
          child: Text(
            'Novara Bank',
            style: TextStyle(color: Color(0xFF7A8292), fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: _navy,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }
}

// ---------------------------------------------------------------------------
// Change password dialog
// ---------------------------------------------------------------------------

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.token});

  final String token;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final body = await _request('POST', '/settings/change-password', widget.token, {
      'currentPassword': _current.text,
      'newPassword': _new.text,
    });

    if (!mounted) return;

    if (body['success'] == true) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _submitting = false;
        _error = body['message']?.toString() ?? 'Could not change password.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Change password'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _current,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current password'),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Enter your current password' : null,
              ),
              TextFormField(
                controller: _new,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
                validator: (v) {
                  final value = v ?? '';
                  if (value.length < 8) return 'Use at least 8 characters';
                  if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
                      !RegExp(r'\d').hasMatch(value)) {
                    return 'Include a letter and a number';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _confirm,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm new password'),
                validator: (v) => v != _new.text ? 'Passwords do not match' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _navy),
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Set / change transaction PIN dialog
// ---------------------------------------------------------------------------

class _ChangePinDialog extends StatefulWidget {
  const _ChangePinDialog({required this.token, required this.hasPin});

  final String token;
  final bool hasPin;

  @override
  State<_ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends State<_ChangePinDialog> {
  final _formKey = GlobalKey<FormState>();
  final _proof = TextEditingController(); // current PIN, or password for first setup
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _proof.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final body = await _request('POST', '/settings/change-pin', widget.token, {
      'newPin': _new.text,
      if (widget.hasPin) 'currentPin': _proof.text else 'password': _proof.text,
    });

    if (!mounted) return;

    if (body['success'] == true) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _submitting = false;
        _error = body['message']?.toString() ?? 'Could not update your PIN.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(widget.hasPin ? 'Change transaction PIN' : 'Set transaction PIN'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _proof,
                obscureText: true,
                keyboardType:
                    widget.hasPin ? TextInputType.number : TextInputType.visiblePassword,
                maxLength: widget.hasPin ? 4 : null,
                decoration: InputDecoration(
                  labelText: widget.hasPin ? 'Current PIN' : 'Account password',
                  counterText: '',
                ),
                validator: (v) {
                  final value = v ?? '';
                  if (widget.hasPin) {
                    return RegExp(r'^\d{4}$').hasMatch(value)
                        ? null
                        : 'Enter your current 4-digit PIN';
                  }
                  return value.isEmpty ? 'Enter your account password' : null;
                },
              ),
              TextFormField(
                controller: _new,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'New 4-digit PIN',
                  counterText: '',
                ),
                validator: (v) {
                  final value = v ?? '';
                  if (!RegExp(r'^\d{4}$').hasMatch(value)) {
                    return 'PIN must be exactly 4 digits';
                  }
                  if (RegExp(r'^(\d)\1{3}$').hasMatch(value) ||
                      const ['0123', '1234', '2345', '3456', '4567', '5678', '6789',
                              '3210', '4321', '5432', '6543', '7654', '8765', '9876']
                          .contains(value)) {
                    return 'Choose a PIN that is harder to guess';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _confirm,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Confirm new PIN',
                  counterText: '',
                ),
                validator: (v) => v != _new.text ? 'PINs do not match' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _navy),
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}