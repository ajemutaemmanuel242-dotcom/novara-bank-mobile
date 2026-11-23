import 'package:flutter/material.dart';

import '../network/api_service.dart';

class CardsScreen extends StatefulWidget {
  /// The logged-in customer's token. Without it the screen makes
  /// no network calls and asks the customer to log in again.
  final String? token;

  /// Shown on the card face.
  final String cardholderName;

  const CardsScreen({
    super.key,
    this.token,
    this.cardholderName = 'CARDHOLDER NAME',
  });

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  static const Color navy = Color(0xFF071426);
  static const Color gold = Color(0xFFD6B36A);
  static const Color background = Color(0xFFF5F7FB);
  static const Color muted = Color(0xFF7A8494);
  static const Color border = Color(0xFFE8ECF2);

  bool _loading = true;
  bool _busy = false;
  String? _error;

  int? _accountId;
  List<Map<String, dynamic>> _cards = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ============================================================
  // DATA
  // ============================================================

  int _int(dynamic value) {
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _clean(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _load({bool silent = false}) async {
    final String? token = widget.token;

    if (token == null || token.trim().isEmpty) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Your login session is missing. Please log in again.';
      });
      return;
    }

    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final response = await ApiService.getCards(token: token);

      final cards = <Map<String, dynamic>>[];
      final raw = response['cards'];

      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            cards.add(Map<String, dynamic>.from(item));
          }
        }
      }

      // The account ID is only needed to request a new card, so a
      // failure here must not hide the customer's existing cards.
      int? accountId = _accountId;

      if (accountId == null) {
        try {
          final accountResponse =
              await ApiService.getMyAccount(token: token);
          final account = accountResponse['account'];

          if (account is Map) {
            final rawId = account['id'] ?? account['accountId'];

            accountId = rawId is num
                ? rawId.toInt()
                : int.tryParse(rawId?.toString() ?? '');
          }
        } catch (_) {
          accountId = null;
        }
      }

      if (!mounted) return;

      setState(() {
        _cards = cards;
        _accountId = accountId;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _clean(error);
      });
    }
  }

  Future<void> _requestCard(String cardType) async {
    final String? token = widget.token;

    if (_busy || token == null || token.trim().isEmpty) return;

    final int? accountId = _accountId;

    if (accountId == null || accountId < 1) {
      _message('Your bank account could not be found.');
      return;
    }

    setState(() {
      _busy = true;
    });

    try {
      final response = await ApiService.requestCard(
        token: token,
        accountId: accountId,
        cardType: cardType,
      );

      _message(
        (response['message'] ?? 'Your card request was recorded.')
            .toString(),
      );

      await _load(silent: true);
    } catch (error) {
      _message(_clean(error));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _changeStatus(
    Map<String, dynamic> card,
    String action,
  ) async {
    final String? token = widget.token;

    if (_busy || token == null || token.trim().isEmpty) return;

    final int cardId = _int(card['id']);

    setState(() {
      _busy = true;
    });

    try {
      Map<String, dynamic> response;

      switch (action) {
        case 'freeze':
          response = await ApiService.freezeCard(
            token: token,
            cardId: cardId,
          );
          break;
        case 'unfreeze':
          response = await ApiService.unfreezeCard(
            token: token,
            cardId: cardId,
          );
          break;
        default:
          response = await ApiService.blockCard(
            token: token,
            cardId: cardId,
          );
      }

      _message((response['message'] ?? 'Card updated.').toString());

      await _load(silent: true);
    } catch (error) {
      _message(_clean(error));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _confirmBlock(Map<String, dynamic> card) async {
    final bool pending =
        (card['status'] ?? '').toString().toLowerCase() == 'pending';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            pending ? 'Cancel card request' : 'Block this card',
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            pending
                ? 'Do you want to cancel this card request?'
                : 'Blocking is permanent. You will need a new card '
                    'to replace it. Do you want to continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep card'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(pending ? 'Cancel request' : 'Block card'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await _changeStatus(card, 'block');
    }
  }

  void _showNewCardSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Request a new card',
                  style: TextStyle(
                    color: navy,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                ListTile(
                  leading: const Icon(Icons.language, color: navy),
                  title: const Text('Virtual card'),
                  subtitle: const Text('For online payments'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _requestCard('virtual');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.credit_card, color: navy),
                  title: const Text('Physical card'),
                  subtitle: const Text('For in-store payments'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _requestCard('physical');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // FORMATTING
  // ============================================================

  String _status(Map<String, dynamic> card) {
    return (card['status'] ?? '').toString().toLowerCase();
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'active':
        return 'Active';
      case 'frozen':
        return 'Frozen';
      case 'blocked':
        return 'Blocked';
      case 'pending':
        return 'Pending';
      default:
        return 'Unknown';
    }
  }

  String _number(Map<String, dynamic> card) {
    final last4 = (card['last4'] ?? '').toString().trim();

    if (last4.isEmpty) return '••••  ••••  ••••  ••••';

    return '••••  ••••  ••••  $last4';
  }

  String _expiry(Map<String, dynamic> card) {
    final month = _int(card['expiry_month']);
    final year = _int(card['expiry_year']);

    if (month < 1 || month > 12 || year < 1) return '••/••';

    return '${month.toString().padLeft(2, '0')}/'
        '${(year % 100).toString().padLeft(2, '0')}';
  }

  String _typeLabel(Map<String, dynamic> card) {
    return (card['card_type'] ?? '').toString().toLowerCase() == 'physical'
        ? 'PHYSICAL CARD'
        : 'VIRTUAL CARD';
  }

  // ============================================================
  // WIDGETS
  // ============================================================

  Widget _buildCard(Map<String, dynamic> card) {
    final status = _status(card);
    final bool inactive = status == 'frozen' || status == 'blocked';
    final bool pending = status == 'pending';

    final brand = (card['brand'] ?? '').toString().trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      child: Column(
        children: [
          Container(
            height: 200,
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: inactive
                    ? const [Color(0xFF4A5565), Color(0xFF2B323D)]
                    : const [Color(0xFF102743), Color(0xFF071426)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: navy.withValues(alpha: 0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _typeLabel(card),
                      style: const TextStyle(
                        color: Colors.white70,
                        letterSpacing: 2,
                        fontSize: 11,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _statusLabel(status),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  _number(card),
                  style: TextStyle(
                    color: inactive ? Colors.white54 : Colors.white,
                    fontSize: 20,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CARDHOLDER',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 9,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            widget.cardholderName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'EXPIRES',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 9,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _expiry(card),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(width: 18),
                    Text(
                      brand.isEmpty ? 'NOVARA' : brand.toUpperCase(),
                      style: const TextStyle(
                        color: gold,
                        fontSize: 14,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (pending)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Your request is being processed. '
                'The card number will appear once it is issued.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 11),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (status == 'active' || status == 'frozen')
                Expanded(
                  child: _actionCard(
                    icon: status == 'frozen'
                        ? Icons.lock_open
                        : Icons.ac_unit,
                    title:
                        status == 'frozen' ? 'Unfreeze' : 'Freeze card',
                    color: status == 'frozen'
                        ? const Color(0xFF247449)
                        : const Color(0xFFB7791F),
                    onTap: () => _changeStatus(
                      card,
                      status == 'frozen' ? 'unfreeze' : 'freeze',
                    ),
                  ),
                ),
              if (status == 'active' || status == 'frozen')
                const SizedBox(width: 12),
              if (status != 'blocked')
                Expanded(
                  child: _actionCard(
                    icon: Icons.block,
                    title: pending ? 'Cancel request' : 'Block card',
                    color: Colors.red,
                    onTap: () => _confirmBlock(card),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _busy ? null : onTap,
      borderRadius: BorderRadius.circular(18),
      child: Opacity(
        opacity: _busy ? 0.5 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: const Column(
        children: [
          Icon(Icons.credit_card_rounded, color: gold, size: 52),
          SizedBox(height: 15),
          Text(
            'No cards yet',
            style: TextStyle(
              color: navy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Request a virtual or physical card to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 45,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 15),
            Text(
              _error ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: navy),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: _load,
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Manage your cards',
          style: TextStyle(
            color: navy,
            fontSize: 25,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Your payment cards, all in one place.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 22),
        if (_cards.isEmpty) _buildEmpty() else ..._cards.map(_buildCard),
        const SizedBox(height: 6),
        ElevatedButton.icon(
          onPressed: _busy ? null : _showNewCardSheet,
          icon: const Icon(Icons.add_card),
          label: const Text('Request a new card'),
          style: ElevatedButton.styleFrom(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        if (_busy) ...[
          const SizedBox(height: 20),
          const Center(
            child: CircularProgressIndicator(color: navy),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: navy,
        elevation: 0,
        title: const Text(
          'My Cards',
          style: TextStyle(
            color: navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loading || _busy ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh cards',
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: navy),
              )
            : _error != null && _cards.isEmpty
                ? _buildError()
                : RefreshIndicator(
                    onRefresh: () => _load(silent: true),
                    color: navy,
                    child: _buildContent(),
                  ),
      ),
    );
  }
}