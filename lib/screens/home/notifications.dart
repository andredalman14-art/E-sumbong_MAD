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

  List<_Notice> get notices => [
        _Notice(
          id: 'status',
          title: _tr('statusUpdated'),
          body: _tr('statusBody'),
          time: _tr('hoursAgo'),
          icon: Icons.error_outline,
          ticketId: 'BC-2026-0001',
        ),
        _Notice(
          id: 'remarks',
          title: _tr('officialRemarks'),
          body: _tr('remarksBody'),
          time: _tr('yesterday'),
          icon: Icons.chat_bubble_outline,
          ticketId: 'BC-2026-0001',
        ),
        _Notice(
          id: 'received',
          title: _tr('complaintReceived'),
          body: _tr('receivedBody'),
          time: 'Feb 14, 2026',
          icon: Icons.check_circle_outline,
          ticketId: 'BC-2026-0002',
        ),
        _Notice(
          id: 'announcement',
          title: _tr('barangayAnnouncement'),
          body: _tr('announcementBody'),
          time: 'Feb 12, 2026',
          icon: Icons.notifications_none,
          blue: true,
        ),
        _Notice(
          id: 'resolved',
          title: _tr('complaintResolved'),
          body: _tr('resolvedBody'),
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
              child: _label(_tr('close'), 13, color: _green, bold: true)),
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
                      _label(_tr('stayInformed'), 8, color: _green, bold: true),
                      const SizedBox(height: 4),
                      _label(_tr('notifications'), 22, bold: true),
                    ])),
                TextButton(
                  onPressed: markAllRead,
                  style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(bottom: 2)),
                  child: _label(_tr('markAllRead'), 11, color: _green, bold: true),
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
