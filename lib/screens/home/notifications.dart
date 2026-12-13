part of 'dashboard.dart';

class _NoticeEvent {
  const _NoticeEvent(this.id, this.title, this.body, this.time);

  final String id;
  final String title;
  final String body;
  final String time;
}

class _Notice {
  const _Notice({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.icon,
    this.ticketId,
    this.verification = false,
  });

  final String id;
  final String title;
  final String body;
  final String time;
  final IconData icon;
  final String? ticketId;
  final bool verification;
  final bool blue = false;
}

class _Notifications extends StatefulWidget {
  const _Notifications({
    required this.tickets,
    required this.onDetails,
    required this.onUnreadChanged,
    required this.verificationStatus,
    required this.onVerification,
  });

  final List<_Ticket> tickets;
  final ValueChanged<_Ticket> onDetails;
  final ValueChanged<int> onUnreadChanged;
  final String? verificationStatus;
  final VoidCallback onVerification;

  @override
  State<_Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<_Notifications> {
  final Set<String> read = {};
  bool _complaintUpdates = true;
  bool _verificationUpdates = true;

  @override
  void initState() {
    super.initState();
    _loadRead();
  }

  Future<void> _loadRead() async {
    final uid = ResidentSession.instance.userId;
    if (uid == null) return;
    final preferences = await SharedPreferences.getInstance();
    if (!mounted || uid != ResidentSession.instance.userId) return;
    final settings = preferences.getStringList(
      ResidentSession.notificationSettingsKey(uid),
    );
    setState(() {
      read.addAll(
        preferences.getStringList(ResidentSession.readNotificationsKey(uid)) ??
            const [],
      );
      if (settings != null && settings.length == 4) {
        _complaintUpdates = settings[0] == '1';
        _verificationUpdates = settings[1] == '1';
      }
    });
    widget.onUnreadChanged(
      notices.where((item) => !read.contains(item.id)).length,
    );
  }

  @override
  void didUpdateWidget(covariant _Notifications oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tickets != widget.tickets ||
        oldWidget.verificationStatus != widget.verificationStatus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onUnreadChanged(
            notices.where((item) => !read.contains(item.id)).length,
          );
        }
      });
    }
  }

  Future<void> _saveRead() async {
    final uid = ResidentSession.instance.userId;
    if (uid == null) return;
    final preferences = await SharedPreferences.getInstance();
    if (uid == ResidentSession.instance.userId) {
      await preferences.setStringList(
        ResidentSession.readNotificationsKey(uid),
        read.toList(),
      );
    }
  }

  List<_Notice> get notices => [
    if (_complaintUpdates)
      for (final ticket in widget.tickets)
        _Notice(
          id: 'complaint-${ticket.id}-${ticket.status.name}',
          title: _tr('statusUpdated'),
          body: '${ticket.displayCategory} · ${_statusLabel(ticket.status)}',
          time: ticket.displayDate,
          icon: Icons.notifications_none,
          ticketId: ticket.id,
        ),
    if (_complaintUpdates)
      for (final ticket in widget.tickets)
        for (final event in ticket.events)
          _Notice(
            id: '${ticket.id}-${event.id}',
            title: event.title,
            body: event.body,
            time: event.time,
            icon: event.title == 'New next step'
                ? Icons.checklist_outlined
                : event.title == 'Request decision'
                ? Icons.assignment_turned_in_outlined
                : Icons.chat_bubble_outline,
            ticketId: ticket.id,
          ),
    if (_verificationUpdates && widget.verificationStatus != null)
      _Notice(
        id: 'verification-${widget.verificationStatus}',
        title: _tr('verificationUpdate'),
        body: _verificationLabel(widget.verificationStatus!),
        time: '',
        icon: Icons.verified_user_outlined,
        verification: true,
      ),
  ];

  String _verificationLabel(String status) => switch (status.toLowerCase()) {
    'pending review' => _tr('verificationPending'),
    'approved' => _tr('verificationApproved'),
    'rejected' => _tr('verificationRejected'),
    _ => status,
  };
  void markAllRead() {
    setState(() => read.addAll(notices.map((notice) => notice.id)));
    _saveRead();
    widget.onUnreadChanged(0);
  }

  void openNotice(_Notice notice) {
    if (!read.contains(notice.id)) {
      setState(() => read.add(notice.id));
      _saveRead();
      widget.onUnreadChanged(
        notices.where((item) => !read.contains(item.id)).length,
      );
    }

    if (notice.ticketId != null) {
      final ticket = widget.tickets.cast<_Ticket?>().firstWhere(
        (item) => item?.id == notice.ticketId,
        orElse: () => null,
      );
      if (ticket != null) widget.onDetails(ticket);
      return;
    }

    if (notice.verification) {
      widget.onVerification();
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
            child: _label(_tr('close'), 13, color: _green, bold: true),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ColoredBox(
        color: Colors.white,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(_tr('stayInformed'), 8, color: _green, bold: true),
                      const SizedBox(height: 4),
                      _label(_tr('notifications'), 22, bold: true),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: markAllRead,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.only(bottom: 2),
                  ),
                  child: _label(
                    _tr('markAllRead'),
                    11,
                    color: _green,
                    bold: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        child: notices.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _label(_tr('noNotifications'), 12, color: _muted),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
                itemCount: notices.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, index) => _noticeCard(notices[index]),
              ),
      ),
    ],
  );

  Widget _noticeCard(_Notice notice) {
    final isRead = read.contains(notice.id);
    final iconColor = notice.blue ? const Color(0xFF2F6FED) : _green;
    return Material(
      color: isRead ? Colors.white : const Color(0xFFFCF9FF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isRead ? const Color(0xFFECEFF1) : const Color(0xFFC8E6D5),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openNotice(notice),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: notice.blue
                      ? const Color(0xFFEBF2FE)
                      : const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(notice.icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(notice.title, 11, bold: true),
                    const SizedBox(height: 3),
                    Text(
                      notice.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9,
                        height: 1.35,
                        color: Color(0xFF5A626A),
                      ),
                    ),
                    if (notice.time.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      _label(notice.time, 8, color: const Color(0xFF9AA2AC)),
                    ],
                  ],
                ),
              ),
              if (!isRead)
                const Padding(
                  padding: EdgeInsets.only(top: 1, left: 4),
                  child: CircleAvatar(radius: 3, backgroundColor: Colors.red),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
