// ============================================================
// NOVARA BANK - TRANSACTION FORMATTERS
// ============================================================

// Converts database transaction types into customer-friendly titles.

String transactionTitle(
  String? type, {
  String? senderName,
  String? receiverName,
}) {
  final value = (type ?? '').trim().toLowerCase();
  final sender = (senderName ?? '').trim();
  final receiver = (receiverName ?? '').trim();

  switch (value) {
    case 'external_transfer':
      return receiver.isNotEmpty
          ? 'Transfer to $receiver'
          : 'Transfer to other bank';

    case 'novara_transfer_out':
      return receiver.isNotEmpty
          ? 'Transfer to $receiver'
          : 'Transfer to Novara account';

    case 'novara_transfer_in':
      return sender.isNotEmpty
          ? 'Transfer from $sender'
          : 'Received from Novara account';

    case 'airtime_purchase':
      return 'Airtime purchase';

    case 'data_purchase':
      return 'Data purchase';

    case 'bill_payment':
      return 'Bill payment';

    case 'withdrawal':
      return 'Withdrawal';

    case 'round_up_savings':
      return 'Round-Up savings';

    case 'savings_deposit':
      return 'Savings deposit';

    case 'savings_withdrawal':
      return 'Savings withdrawal';

    case 'automatic_savings':
      return 'Automatic savings';

    case 'deposit':
      return 'Deposit';

    default:
      final text = value.replaceAll('_', ' ').trim();

      if (text.isEmpty) return 'Transaction';

      return text[0].toUpperCase() + text.substring(1);
  }
}

// Converts database transaction statuses into customer-friendly labels.

String transactionStatusLabel(String? status) {
  final value = (status ?? '').trim().toLowerCase();

  switch (value) {
    case 'successful':
    case 'completed':
    case 'success':
      return 'Successful';

    case 'failed':
      return 'Failed';

    case 'pending':
    case 'processing':
      return 'Pending';

    case 'needs_review':
      return 'Under review';

    case 'cancelled':
    case 'canceled':
      return 'Cancelled';

    default:
      if (value.isEmpty) return 'Unknown';

      return value[0].toUpperCase() + value.substring(1);
  }
}
