/// The three people FieldOps connects. Each role signs in to the same app
/// and sees its own navigation, numbers and slice of the request list.
enum UserRole { dispatcher, customer, technician }

/// A sidebar / bottom-bar destination.
enum Section { queue, schedule, technicians, customers, reports, equipment, invoices, parts }

class NavItem {
  final Section section;
  final String label;

  /// Shorter label for the phone's bottom navigation bar.
  final String? _short;

  const NavItem(this.section, this.label, [this._short]);

  String get shortLabel => _short ?? label;
}

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.dispatcher => 'Dispatcher',
        UserRole.customer => 'Customer',
        UserRole.technician => 'Technician',
      };

  /// Label for the compact role switcher.
  String get short => switch (this) {
        UserRole.dispatcher => 'Dispatch',
        UserRole.customer => 'Customer',
        UserRole.technician => 'Tech',
      };

  List<NavItem> get nav => switch (this) {
        UserRole.dispatcher => const [
            NavItem(Section.queue, 'Request queue', 'Queue'),
            NavItem(Section.schedule, 'Schedule'),
            NavItem(Section.technicians, 'Technicians'),
            NavItem(Section.customers, 'Customers'),
            NavItem(Section.invoices, 'Invoices'),
            NavItem(Section.reports, 'Reports'),
          ],
        UserRole.customer => const [
            NavItem(Section.queue, 'My requests', 'Requests'),
            NavItem(Section.equipment, 'My equipment', 'Equipment'),
            NavItem(Section.invoices, 'Invoices'),
          ],
        UserRole.technician => const [
            NavItem(Section.queue, 'My jobs', 'Jobs'),
            NavItem(Section.schedule, 'Today'),
            NavItem(Section.parts, 'Parts'),
          ],
      };

  /// Title and subtitle of the queue page for this role.
  (String, String) get queueHeading => switch (this) {
        UserRole.dispatcher => ('Request queue', 'Every request across your customers, newest first'),
        UserRole.customer => ('My requests', 'Everything you have reported, newest first'),
        UserRole.technician => ('My jobs', 'Assigned to you for today and tomorrow'),
      };

  /// The demo account each role signs in as, shown on the phone app.
  (String, String) get demoUser => switch (this) {
        UserRole.dispatcher => ('A. Sohail', 'AS'),
        UserRole.customer => ('Priya Raman', 'PR'),
        UserRole.technician => ('Joseph Okafor', 'JO'),
      };

  String get backLabel => switch (this) {
        UserRole.dispatcher => 'queue',
        UserRole.customer => 'my requests',
        UserRole.technician => 'my jobs',
      };
}
