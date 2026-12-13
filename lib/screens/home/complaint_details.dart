part of 'dashboard.dart';

class _ComplaintDetails extends StatefulWidget {
  const _ComplaintDetails({required this.ticket, required this.onNavigate});
  final _Ticket ticket;
  final ValueChanged<int> onNavigate;

  @override
  State<_ComplaintDetails> createState() => _ComplaintDetailsState();
}

class _ComplaintDetailsState extends State<_ComplaintDetails> {
  final _translated = <String, String>{};
  late Stream<Map<String, dynamic>?> _caseUpdates;
  final _messageController = TextEditingController();
  final _updatingTasks = <String>{};
  bool _sending = false;

  _Ticket get ticket => widget.ticket;
  ValueChanged<int> get onNavigate => widget.onNavigate;

  @override
  void initState() {
    super.initState();
    _caseUpdates = _loadCaseUpdates();
    _loadTranslations();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Stream<Map<String, dynamic>?> _loadCaseUpdates() =>
      ComplaintService().watchCaseUpdates(ticket.id);

  Future<void> _sharePublicly() async {
    final title = TextEditingController(text: ticket.displayCategory);
    final summary = TextEditingController();
    final accepted = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
      title: const Text('Share with nearby residents'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('This summary will be visible to other residents. Leave out names, contact details and private allegations. Choose an approximate public location next.'),
        TextField(controller: title, maxLength: 100, decoration: const InputDecoration(labelText: 'Public title')),
        TextField(controller: summary, maxLength: 1000, maxLines: 4, decoration: const InputDecoration(labelText: 'Public summary')),
      ])), actions: [TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
        TextButton(onPressed: () { if (title.text.trim().isNotEmpty && summary.text.trim().isNotEmpty) Navigator.pop(dialog, true); }, child: const Text('Choose area'))]));
    final publicTitle = title.text.trim(), publicSummary = summary.text.trim();
    // Dispose after the dialog's closing animation releases its text fields.
    Future<void>.delayed(const Duration(milliseconds: 400), () { title.dispose(); summary.dispose(); });
    if (accepted != true || !mounted) return;
    final area = await showDialog<IncidentLocation>(context: context, builder: (_) => const LocationPicker());
    if (area == null || !mounted) return;
    final uid = ResidentSession.instance.userId;
    if (uid == null) return;
    try {
      final ref = FirebaseFirestore.instance.collection('communityComplaints').doc('${uid}_${ticket.id}');
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final existing = await tx.get(ref);
        if (existing.exists) return;
        tx.set(ref, {'ownerId': uid, 'complaintId': ticket.id, 'title': publicTitle,
          'description': publicSummary, 'area': 'Nearby area',
          'latitude': double.parse(area.latitude.toStringAsFixed(2)),
          'longitude': double.parse(area.longitude.toStringAsFixed(2)),
          'petitionCount': 0, 'createdAt': FieldValue.serverTimestamp()});
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Complaint shared with nearby residents.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not share this complaint. Please try again.')));
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ComplaintService().sendMessage(ticket.id, text);
      _messageController.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message could not be sent. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _completeTask(String id) async {
    if (_updatingTasks.contains(id)) return;
    setState(() => _updatingTasks.add(id));
    try {
      await ComplaintService().completeTask(ticket.id, id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Next step marked complete.')),
        );
      }
    } catch (error) {
      if (mounted) {
        final message = error is FirebaseException &&
                error.code == 'permission-denied'
            ? 'We couldn’t update this step. Please try again later or contact barangay staff.'
            : error.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingTasks.remove(id));
    }
  }

  Future<void> _requestFollowUp() async {
    String type = 'Follow-up';
    final requestTypes = [
      'Follow-up',
      'Withdrawal',
      'Mediation',
      if (ticket.status == _Status.resolved) 'Reopen',
    ];
    final reasonController = TextEditingController();
    var sending = false;
    String? errorMessage;
    try {
      final submitted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Request follow-up'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  items: requestTypes
                      .map((value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ))
                      .toList(),
                  onChanged: sending
                      ? null
                      : (value) => setDialogState(() => type = value ?? type),
                  decoration: const InputDecoration(labelText: 'Request type'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  maxLength: 2000,
                  enabled: !sending,
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    hintText: 'Tell the barangay staff what you need',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: sending
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: sending
                    ? null
                    : () async {
                        final reason = reasonController.text.trim();
                        if (reason.isEmpty) {
                          setDialogState(() =>
                              errorMessage = 'Enter a reason for your request.');
                          return;
                        }
                        setDialogState(() {
                          sending = true;
                          errorMessage = null;
                        });
                        try {
                          await ComplaintService()
                              .sendRequest(ticket.id, type, reason);
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } catch (error) {
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              sending = false;
                              errorMessage =
                                  'Your request could not be sent. Please try again.';
                            });
                          }
                        }
                      },
                child: sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send request'),
              ),
            ],
          ),
        ),
      );
      if (submitted == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request sent to barangay staff.')),
        );
      }
    } finally {
      reasonController.dispose();
    }
  }

  String _decoded(String value) {
    try {
      return Uri.decodeComponent(value);
    } catch (_) {
      return value;
    }
  }

  Future<void> _loadTranslations() async {
    final description = ticket.description.isNotEmpty
        ? ticket.description
        : 'No description provided.';
    final values = <String>[ticket.displayCategory, description];
    if (ticket.location != null) values.add(ticket.location!.address);
    for (final answer in ticket.answers.entries) {
      values.add(answer.key);
      values.add(answer.value);
    }
    final translated = await TranslationService.instance
        .translateAll(values, AppLanguageController.instance.current);
    if (!mounted) return;
    setState(() => _translated.addAll(translated));
  }

  String _value(String value) =>
      _translated[_decoded(value)] ?? _decoded(value);

  int get currentStep => ticket.status == _Status.resolved
      ? 4
      : ticket.status == _Status.review
          ? 3
          : 2;

  String get description => ticket.description.isNotEmpty
      ? ticket.description
      : 'No description provided.';

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF7F9F8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          toolbarHeight: 39,
          centerTitle: true,
          leadingWidth: 42,
          leading: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFF0F4F2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9)),
              ),
              icon: const Icon(Icons.chevron_left, size: 17, color: _ink),
            ),
          ),
          title: _label(_tr('complaintDetails'), 15, bold: true),
          actions: [
            IconButton(
              tooltip: 'Refresh case updates',
              onPressed: () =>
                  setState(() => _caseUpdates = _loadCaseUpdates()),
              icon: const Icon(Icons.refresh, size: 17, color: _ink),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(11, 12, 11, 32),
          children: [
            _summary(),
            const SizedBox(height: 10),
            _section(_tr('statusProgress'), _progress()),
            const SizedBox(height: 10),
            _section(_tr('complaintInformation'), _information()),
            const SizedBox(height: 10),
            _section('Case updates', _caseUpdatesWidget()),
            const SizedBox(height: 10),
            _section('Next steps', _nextSteps()),
            const SizedBox(height: 10),
            _section('Contact barangay staff', _conversation()),
            TextButton.icon(onPressed: _sharePublicly, icon: const Icon(Icons.groups_outlined), label: const Text('Share with nearby residents')),
            const SizedBox(height: 10),
            Center(child: TextButton.icon(onPressed: _requestFollowUp, icon: const Icon(Icons.help_outline), label: Text(ticket.status == _Status.resolved ? 'Request follow-up or reopening' : 'Request follow-up'))),
          ],
        ),
        bottomNavigationBar: _Navigation(selected: 1, onSelect: onNavigate),
      );

  Widget _summary() => Container(
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 14),
        decoration: BoxDecoration(
          color: _green,
          borderRadius: BorderRadius.circular(10),
          image: const DecorationImage(
            image: AssetImage('assets/images/barangay_seal.png'),
            fit: BoxFit.none,
            scale: 3.2,
            opacity: .09,
            alignment: Alignment.center,
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: _label(_tr('referenceNumber'), 9,
                    color: const Color(0xFFD8F1DF))),
            _smallStatus(),
          ]),
          const SizedBox(height: 2),
          _label(ticket.id, 15, color: Colors.white, bold: true),
          const SizedBox(height: 10),
          const Divider(color: Color(0x2678B890), height: 1),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(
                child: _summaryValue(
                    _tr('category'), _value(ticket.displayCategory))),
            Expanded(
                child: _summaryValue(_tr('submitted'), ticket.displayDate)),
          ]),
        ]),
      );

  Widget _smallStatus() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(999)),
        child: _label(
            ticket.status == _Status.resolved
                ? _tr('resolved')
                : _tr('submittedStatus'),
            9,
            color: Colors.white,
            bold: true),
      );

  Widget _summaryValue(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, 9, color: const Color(0xFFD8F1DF)),
          const SizedBox(height: 2),
          _label(value, 10, color: Colors.white, bold: true),
        ],
      );

  Widget _progress() {
    final names = [
      _tr('submittedStatus'),
      _tr('forVerification'),
      _tr('underReview'),
      _tr('resolved'),
    ];
    return Column(children: [
      for (var i = 0; i < names.length; i++)
        _progressRow(i, names[i], i + 1 == 1 ? 'Current status' : 'Upcoming',
            i + 1 < names.length),
    ]);
  }

  Widget _progressRow(
      int index, String title, String subtitle, bool connector) {
    final done = index + 1 <= currentStep;
    final active = index + 1 == currentStep;
    return SizedBox(
      height: connector ? 42 : 32,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 18,
          child: Stack(alignment: Alignment.topCenter, children: [
            if (connector)
              Positioned(
                  top: 15,
                  bottom: 0,
                  child: Container(
                      width: 1,
                      color: done ? _green : const Color(0xFFE2E8E4))),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                  color: done ? _green : Colors.white,
                  shape: BoxShape.circle,
                  border:
                      done ? null : Border.all(color: const Color(0xFFD9E0DC))),
              child: Center(
                  child: _label('${index + 1}', 8,
                      color: done ? Colors.white : _muted, bold: true)),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(title, 11,
              color:
                  active ? _green : (done ? _green : const Color(0xFF68766D)),
              bold: true),
          const SizedBox(height: 1),
          _label(
              active ? subtitle : (done ? _tr('completed') : _tr('upcoming')),
              9,
              color: const Color(0xFFA3ADA7)),
        ]),
      ]),
    );
  }

  Widget _information() => SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ticket.location != null)
              _infoValue(_tr('incidentLocation'),
                  '${_value(ticket.location!.address)} (${ticket.location!.latitude.toStringAsFixed(5)}, ${ticket.location!.longitude.toStringAsFixed(5)})'),
            _infoValue(_tr('description'), _value(description)),
            if (ticket.evidence.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _EvidencePreviews(items: ticket.evidence),
              ),
            for (final answer in ticket.answers.entries)
              _infoValue(_value(answer.key), _value(answer.value)),
          ],
        ),
      );

  Widget _infoValue(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(label, 10, color: const Color(0xFF90A1B9)),
          const SizedBox(height: 3),
          _label(value, 12, color: const Color(0xFF1D293D), bold: true),
        ]),
      );

  Widget _updates() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.outbox_outlined, color: _green),
          title: _label(_tr('complaintSubmitted'), 11, bold: true),
          subtitle: _label(ticket.displayDate, 9, color: _muted),
        ),
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.track_changes_outlined, color: _green),
          title: _label('Current status: ${_statusLabel(ticket.status)}', 11,
              bold: true),
        ),
        const Text('Case updates could not be loaded. Refresh and try again.',
            style: TextStyle(fontSize: 10, color: _muted)),
      ]);

  Widget _caseUpdatesWidget() => StreamBuilder<Map<String, dynamic>?>(stream: _caseUpdates, builder: (context, snapshot) {
    final data = snapshot.data;
    final history = (data?['history'] as List? ?? const []).whereType<Map>().toList();
    final requests = (data?['requests'] as List? ?? const []).whereType<Map>().toList();
    if (snapshot.connectionState == ConnectionState.waiting) return const LinearProgressIndicator();
    if (data == null) return _updates();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Current status: ${data['status'] ?? ticket.status.label}', style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      for (final item in history.reversed) ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.history, color: _green), title: Text('${item['text'] ?? 'Case updated'}'), subtitle: Text('${item['date'] ?? ''}')),
      for (final item in requests.reversed) ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.assignment_outlined, color: _green), title: Text('${item['type'] ?? 'Request'} · ${item['status'] ?? 'Pending'}'), subtitle: Text('${item['reason'] ?? item['note'] ?? ''}')),
    ]);
  });

  Widget _nextSteps() => StreamBuilder<Map<String, dynamic>?>(
        stream: _caseUpdates,
        builder: (context, snapshot) {
          final tasks = (snapshot.data?['tasks'] as List? ?? const [])
              .whereType<Map>()
              .toList();
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LinearProgressIndicator();
          }
          if (snapshot.data == null || tasks.isEmpty) {
            return const Text(
              'Barangay staff have not requested any next steps.',
              style: TextStyle(fontSize: 11, color: _muted),
            );
          }
          return Column(
            children: [
              for (final task in tasks) _nextStep(task),
            ],
          );
        },
      );

  Widget _nextStep(Map task) {
    final id = '${task['id'] ?? ''}';
    final completed = task['status'] == 'Completed';
    final updating = _updatingTasks.contains(id);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        completed ? Icons.check_circle : Icons.radio_button_unchecked,
        color: completed ? _green : _muted,
      ),
      title: Text('${task['text'] ?? ''}'),
      subtitle: Text(completed ? 'Completed' : 'To do'),
      trailing: completed
          ? null
          : TextButton(
              onPressed: updating || id.isEmpty
                  ? null
                  : () => _completeTask(id),
              child: Text(updating ? 'Saving…' : 'Mark done'),
            ),
    );
  }

  Widget _conversation() => StreamBuilder<Map<String, dynamic>?>(
        stream: _caseUpdates,
        builder: (context, snapshot) {
          final messages = (snapshot.data?['messages'] as List? ?? const [])
              .whereType<Map>()
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: messages.isEmpty ? 38 : 220,
                child: messages.isEmpty
                    ? const Center(child: Text('No messages yet.'))
                    : ListView.builder(
                        reverse: true,
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[messages.length - 1 - index];
                          final isResident = message['role'] == 'resident';
                          return Card(
                            color: isResident ? _mint : Colors.white,
                            child: ListTile(
                              title: Text(
                                '${message['sender'] ?? (isResident ? 'You' : 'Barangay staff')}',
                              ),
                              subtitle: Text('${message['text'] ?? ''}'),
                            ),
                          );
                        },
                      ),
              ),
              TextField(
                controller: _messageController,
                maxLines: 2,
                maxLength: 2000,
                decoration: const InputDecoration(
                  hintText: 'Write a message to barangay staff',
                  border: OutlineInputBorder(),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _sending ? null : _sendMessage,
                  icon: const Icon(Icons.send),
                  label: const Text('Send'),
                ),
              ),
            ],
          );
        },
      );

  Widget _section(String title, Widget child) => Container(
        padding: const EdgeInsets.fromLTRB(12, 13, 12, 12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFECEFF1))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(title, 13, bold: true),
          const SizedBox(height: 12),
          child,
        ]),
      );
}
