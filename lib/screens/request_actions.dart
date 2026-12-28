import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../models/service_request.dart';
import '../models/user_role.dart';
import '../widgets/common.dart';
import '../widgets/reason_dialog.dart';

/// Whether [role] may cancel [r] (PRACFIELD-76): customers until work
/// starts, dispatch while it is open. The server applies the same rule.
bool canCancel(ServiceRequest r, UserRole role) => switch (role) {
      UserRole.dispatcher => r.status.isOpen,
      UserRole.customer =>
        r.startedAt == null && (r.status == RequestStatus.newRequest || r.status == RequestStatus.assigned),
      UserRole.technician => false,
    };

bool canReopen(ServiceRequest r, UserRole role) => r.status == RequestStatus.resolved && role != UserRole.technician;

Future<void> cancelRequest(BuildContext context, ServiceRequest r) async {
  final app = AppScope.read(context);
  final reason = await askReason(
    context,
    title: 'Cancel ${r.id}?',
    message: r.technician == null
        ? 'Nobody will come out for this request. To get help later, raise a new one.'
        : '${r.technician} will no longer come out for this request. To get help later, raise a new one.',
    label: 'Why are you cancelling?',
    hint: 'It started working again.',
    action: 'Cancel request',
    dismiss: 'Keep request',
  );
  if (reason == null) return;
  if (await app.cancelRequest(r.id, reason) && context.mounted) showMessage(context, '${r.id} is cancelled.');
}

Future<void> reopenRequest(BuildContext context, ServiceRequest r) async {
  final app = AppScope.read(context);
  final reason = await askReason(
    context,
    title: 'Still not fixed?',
    message: 'This goes back to dispatch, who will send an engineer. The return visit is not billed again.',
    label: 'What is still wrong?',
    hint: 'It is leaking again.',
    action: 'Reopen request',
  );
  if (reason == null) return;
  if (await app.reopenRequest(r.id, reason) && context.mounted) showMessage(context, '${r.id} is open again.');
}
