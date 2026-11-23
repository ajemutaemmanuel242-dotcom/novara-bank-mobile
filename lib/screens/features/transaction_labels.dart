// Turns the raw values stored in the database into text a customer should see.
// Use these wherever a transaction is shown (history list, details, receipts).

String transactionTitle(String type) {
  switch (type) {
    case 'external_transfer':
      return 'Transfer to other bank';
    case 'novara_transfer_out':
      return 'Transfer to Novara account';
    case 'novara_transfer_in':
      return 'Received from Novara account';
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
      // Unknown type: "some_new_type" -> "Some new type"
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

// Example:
//   Text(transactionTitle(tx['transaction_type']))
//   Text(transactionStatusLabel(tx['status']))