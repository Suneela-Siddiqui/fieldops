/// Something new on a request or an invoice (PRACFIELD-80).
class AppNotification {
  final int id;
  final String requestId;

  /// Opens the invoices instead of the request.
  final bool aboutInvoice;
  final String title;
  final String body;

  /// When it happened, such as "Today 10:42".
  final String when;
  final bool read;

  const AppNotification({
    required this.id,
    required this.requestId,
    required this.title,
    required this.body,
    required this.when,
    this.aboutInvoice = false,
    this.read = false,
  });

  AppNotification asRead() => AppNotification(
      id: id, requestId: requestId, title: title, body: body, when: when, aboutInvoice: aboutInvoice, read: true);
}
