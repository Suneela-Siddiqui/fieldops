import 'service_request.dart';

/// Sample price list for the demo. A real backend would own this.
class PriceList {
  static const labourRate = 85.0; // per hour
  static const calloutFee = 45.0;
  static const vatRate = 0.20;
  static const defaultPartPrice = 25.0;

  static const parts = <String, double>{
    'Condensate pump': 68.0,
    'Drain hose 2 m': 12.5,
    'Latch solenoid 24V': 39.0,
  };

  /// Standard hours billed per category when no time was logged.
  static double hoursFor(RequestCategory c) => switch (c) {
        RequestCategory.hvac => 1.5,
        RequestCategory.electrical => 1.0,
        RequestCategory.plumbing => 1.0,
      };

  static double partPrice(String name) => parts[name] ?? defaultPartPrice;
}

class InvoiceLine {
  final String label;
  final double quantity;
  final double unitPrice;

  const InvoiceLine(this.label, this.quantity, this.unitPrice);

  double get amount => quantity * unitPrice;
}

/// An invoice raised for one resolved request (PRACFIELD-35).
class Invoice {
  final ServiceRequest request;

  /// The backend's id; empty in the demo.
  final String id;
  final bool paid;
  final List<InvoiceLine> lines;
  final double? _vat;

  /// [vat] is the amount the backend charged. The demo works it out.
  Invoice({required this.request, required this.paid, required this.lines, this.id = '', double? vat}) : _vat = vat;

  factory Invoice.forRequest(ServiceRequest r, {bool paid = false}) {
    final hours = PriceList.hoursFor(r.category);
    return Invoice(request: r, paid: paid, lines: [
      const InvoiceLine('Call-out', 1, PriceList.calloutFee),
      InvoiceLine('Labour (${_qty(hours)} h)', hours, PriceList.labourRate),
      for (final p in r.parts) InvoiceLine(p.name, p.quantity.toDouble(), PriceList.partPrice(p.name)),
    ]);
  }

  String get number => 'INV-${request.id.replaceFirst('SR-', '')}';
  double get subtotal => lines.fold(0, (sum, l) => sum + l.amount);
  double get vat => _vat ?? subtotal * PriceList.vatRate;
  double get total => subtotal + vat;
}

String _qty(double q) => q == q.roundToDouble() ? q.toStringAsFixed(0) : q.toString();

/// Formats an amount in pounds, e.g. £1,234.50.
String formatMoney(double v) {
  final fixed = v.toStringAsFixed(2);
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '£$whole.${parts[1]}';
}

String formatQuantity(double q) => _qty(q);
