part of 'dashboard.dart';

class _Notice {
  const _Notice({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.icon,
    this.ticketId,
    this.blue = false,
  });

  final String id;
  final String title;
  final String body;
  final String time;
  final IconData icon;
  final String? ticketId;
  final bool blue;
}

class _Notifications extends StatefulWidget {
  const _Notifications({
    required this.tickets,
    required this.onDetails,
    required this.hasUnread,
    required this.onUnreadChanged,
  });

  final List<_Ticket> tickets;
  final ValueChanged<_Ticket> onDetails;
  final bool hasUnread;
  final ValueChanged<bool> onUnreadChanged;

  @override
  State<_Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<_Notifications> {
  final Set<String> read = {'received', 'announcement', 'resolved'};

  List<_Notice> get notices => const [
        _Notice(
          id: 'status',
          title: 'Status Updated',
          body: 'Your complaint BC-2026-0001 is now Under Review.',
          time: '2 hours ago',
          icon: Icons.error_outline,
          ticketId: 'BC-2026-0001',
        ),
        _Notice(
          id: 'remarks',
          title: 'Official Remarks Added',
          body: 'Barangay Secretary added remarks to BC-2026-0001.',
          time: 'Yesterday',
          icon: Icons.chat_bubble_outline,
          ticketId: 'BC-2026-0001',
        ),
        _Notice(
          id: 'received',
          title: 'Complaint Received',
          body:
              'Your complaint BC-2026-0002 has been recorded and is queued for verification.',
          time: 'Feb 14, 2026',
          icon: Icons.check_circle_outline,
          ticketId: 'BC-2026-0002',
        ),
        _Notice(
          id: 'announcement',
          title: 'Barangay Announcement',
          body:
              'Scheduled clean-up drive this Saturday, Feb 21 at 7:00 AM along Mabini Street.',
          time: 'Feb 12, 2026',
          icon: Icons.notifications_none,
          blue: true,
        ),
        _Notice(
          id: 'resolved',
          title: 'Complaint Resolved',
          body:
              'Your complaint BC-2026-0003 (Property Disputes) has been marked as Resolved.',
          time: 'Jan 28, 2026',
          icon: Icons.check_circle_outline,
          ticketId: 'BC-2026-0003',
        ),
      ];

  void markAllRead() {
    setState(() => read.addAll(notices.map((notice) => notice.id)));
    widget.onUnreadChanged(false);
  }

  void openNotice(_Notice notice) {
    if (!read.contains(notice.id)) {
      setState(() => read.add(notice.id));
      widget.onUnreadChanged(notices.any((item) => !read.contains(item.id)));
    }

    if (notice.ticketId != null) {
      final ticket = widget.tickets.cast<_Ticket?>().firstWhere(
            (item) => item?.id == notice.ticketId,
            orElse: () => null,
          );
      if (ticket != null) widget.onDetails(ticket);
      return;
    }

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(notice.title),
        content: Text(notice.body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: _label('Close', 13, color: _green, bold: true)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      _label('STAY INFORMED', 8, color: _green, bold: true),
                      const SizedBox(height: 4),
                      _label('Notifications', 22, bold: true),
                    ])),
                TextButton(
                  onPressed: markAllRead,
                  style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(bottom: 2)),
                  child: _label('Mark all read', 11, color: _green, bold: true),
                ),
              ]),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
            itemCount: notices.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, index) => _noticeCard(notices[index]),
          ),
        ),
      ]);

  Widget _noticeCard(_Notice notice) {
    final isRead = read.contains(notice.id);
    final iconColor = notice.blue ? const Color(0xFF2F6FED) : _green;
    return Material(
      color: isRead ? Colors.white : const Color(0xFFFCF9FF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: isRead ? const Color(0xFFECEFF1) : const Color(0xFFC8E6D5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openNotice(notice),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: notice.blue
                      ? const Color(0xFFEBF2FE)
                      : const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(notice.icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  _label(notice.title, 11, bold: true),
                  const SizedBox(height: 3),
                  Text(notice.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 9, height: 1.35, color: Color(0xFF5A626A))),
                  const SizedBox(height: 4),
                  _label(notice.time, 8, color: const Color(0xFF9AA2AC)),
                ])),
            if (!isRead)
              const Padding(
                  padding: EdgeInsets.only(top: 1, left: 4),
                  child: CircleAvatar(radius: 3, backgroundColor: _green)),
          ]),
        ),
      ),
    );
  }
}
