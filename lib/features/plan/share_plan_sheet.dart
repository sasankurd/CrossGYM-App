import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';
import 'package:flutter/services.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/export/plan_pdf.dart';
import '../../data/export/route_video.dart' show ShareOutcome;
import '../../data/export/route_video_factory.dart';
import '../../data/models.dart';
import '../../data/plan_share.dart';

/// Share a plan day, the next workout, or a whole program: by message, as a
/// post, on WhatsApp, with the phone's share sheet, as a PDF, or copied.
Future<void> showSharePlan(
  BuildContext context, {
  required String title,
  required String text,
  required String subtitle,
  required List<PlanDay> days,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheet,
    builder: (_) => _ShareSheet(
        title: title, text: text, subtitle: subtitle, days: days),
  );
}

/// Share one day of [program].
Future<void> sharePlanDay(BuildContext context, Program program, PlanDay day) =>
    showSharePlan(
      context,
      title: '${day.name} - ${program.name}',
      text: dayShareText(program, day),
      subtitle: program.name,
      days: [day],
    );

/// Share a whole [program].
Future<void> shareProgram(BuildContext context, Program program) =>
    showSharePlan(
      context,
      title: program.name,
      text: programShareText(program),
      subtitle: '${program.days.length} days',
      days: program.days,
    );

class _ShareSheet extends StatelessWidget {
  const _ShareSheet({
    required this.title,
    required this.text,
    required this.subtitle,
    required this.days,
  });

  final String title;
  final String text;
  final String subtitle;
  final List<PlanDay> days;

  Future<void> _whatsapp(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final ok =
        openUrl('https://wa.me/?text=${Uri.encodeComponent(text)}');
    if (!ok) {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not open WhatsApp. The text is copied.')));
    }
    nav.pop();
  }

  Future<void> _system(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final outcome = await shareText(title, text);
    if (outcome == ShareOutcome.unsupported) {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(const SnackBar(
          content: Text('This browser has no share sheet. The text is copied.')));
    }
    nav.pop();
  }

  Future<void> _pdf(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final bytes =
        await buildPlanPdf(title: title, subtitle: subtitle, days: days);
    final name = '${title.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')}.pdf';
    final ok = saveBytes(name, bytes, 'application/pdf');
    messenger.showSnackBar(SnackBar(
        content: Text(ok
            ? 'PDF saved: $name'
            : 'PDF export works in the web app.')));
    nav.pop();
  }

  void _post(BuildContext context) {
    final state = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final count = days.fold(0, (n, d) => n + d.items.length);
    state.addPost(
      text,
      PostAttachment(
        kind: AttachmentKind.plan,
        title: title,
        detail: '$count exercises',
      ),
    );
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Posted to Community')));
  }

  Future<void> _message(BuildContext context) async {
    final state = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final user = await showModalBottomSheet<AppUser>(
      context: context,
      backgroundColor: AppColors.sheet,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text('Send to', style: Theme.of(sheet).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final u in state.otherUsers)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: UserAvatar(name: u.name, photo: u.photo, size: 40),
                title: Text(u.name),
                subtitle: Text('@${u.handle}'),
                onTap: () => Navigator.of(sheet).pop(u),
              ),
          ],
        ),
      ),
    );
    if (user == null) return;
    state.sendMessage(user.id, text);
    nav.pop();
    messenger.showSnackBar(SnackBar(content: Text('Sent to ${user.name}')));
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    Widget tile(IconData icon, String label, String hint, VoidCallback onTap) =>
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: AppColors.gray300),
          title: Text(label),
          subtitle: Text(hint),
          onTap: onTap,
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Share', style: style.titleLarge),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.bodySmall?.copyWith(color: AppColors.gray400)),
            const SizedBox(height: 8),
            tile(Icons.send_outlined, 'Send in a message',
                'To someone on CrossGYM', () => _message(context)),
            tile(Icons.dynamic_feed_outlined, 'Post to Community',
                'Add it to your feed', () => _post(context)),
            tile(Icons.chat_outlined, 'WhatsApp',
                'Opens WhatsApp with the text', () => _whatsapp(context)),
            tile(Icons.ios_share, 'More apps', 'Your phone\'s share sheet',
                () => _system(context)),
            tile(Icons.picture_as_pdf_outlined, 'Export as PDF',
                'Download a printable file', () => _pdf(context)),
            tile(Icons.copy_outlined, 'Copy text', 'Paste it anywhere',
                () async {
              final messenger = ScaffoldMessenger.of(context);
              final nav = Navigator.of(context);
              await Clipboard.setData(ClipboardData(text: text));
              nav.pop();
              messenger.showSnackBar(
                  const SnackBar(content: Text('Copied')));
            }),
          ],
        ),
      ),
    );
  }
}
