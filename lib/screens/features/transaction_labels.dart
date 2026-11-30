// Turns raw database values into customer-friendly transaction labels.

String transactionTitle(
  String type, {
  String? senderName,
  String? receiverName,
}) {
  final sender = (senderName ?? '').trim();
  final receiver = (receiverName ?? '').trim();

  switch (type) {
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

    default:
      final text = type.replaceAll('_', ' ').trim();
      if (text.isEmpty) return 'Transaction';
      return text[0].toUpperCase() + text.substring(1);
  }
}

String transactionStatusLabel(String status) {
  switch (status) {
    case 'successful':
    case 'completed':
      return 'Successful';

    case 'failed':
      return 'Failed';

    case 'pending':
    case 'processing':
      return 'Pending';

    case 'needs_review':
      return 'Under review';

    default:
      if (status.isEmpty) return '';
      return status[0].toUpperCase() + status.substring(1);
  }
}