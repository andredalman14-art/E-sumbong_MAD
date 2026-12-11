part of 'dashboard.dart';

class _ComplaintsHeader extends StatelessWidget {
  const _ComplaintsHeader({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => ColoredBox(
      color: Colors.white,
      child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(_tr('residentServices'),
                        style: const TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.3,
                            fontWeight: FontWeight.w800,
                            color: _green)),
                    const SizedBox(height: 4),
                    _label(_tr('myComplaints'), 24, bold: true),
                  ])),
              IconButton.filled(
                  tooltip: _tr('createComplaint'),
                  onPressed: onAdd,
                  style: IconButton.styleFrom(
                      backgroundColor: _green,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  icon: _icon('complaints_plus', 20, Colors.white)),
            ]),
          )));
}

class _ComplaintFilters extends StatelessWidget {
  const _ComplaintFilters({required this.selected, required this.onSelect});
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => Container(
      decoration: BoxDecoration(
          color: const Color(0xFFEBF0ED),
          borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.all(4),
      child: Row(children: [
        for (final status in ['Total', 'Active', 'Resolved'])
          Expanded(
              child: Semantics(
                  button: true,
                  selected: status == selected,
                  child: Material(
                      color: status == selected
                          ? Colors.white
                          : Colors.transparent,
                      elevation: status == selected ? 2 : 0,
                      shadowColor: const Color(0x336D28D9),
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                          onTap: () => onSelect(status),
                          child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Center(
                                  child: _label(
                                      status == 'Total'
                                          ? _tr('all')
                                          : _tr(status.toLowerCase()),
                                      12,
                                      color:
                                          status == selected ? _green : _muted,
                                      bold: status == selected))))))),
      ]));
}

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({required this.ticket, required this.onDetails});
  final _Ticket ticket;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) => _Panel(
      onTap: onDetails,
      border: const Color(0xFFE7EFEB),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: _label(ticket.id, 13, bold: true, color: _green)),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: ticket.status.fill,
                  borderRadius: BorderRadius.circular(999)),
              child: Text(_statusLabel(ticket.status),
                  style: TextStyle(
                      color: ticket.status.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w600))),
        ]),
        _label(ticket.displayCategory, 16, bold: true),
        const Divider(color: Color(0xFFF0F2F4), height: 24, thickness: 1),
        Row(children: [
          _icon('complaints_calendar', 14, _muted),
          const SizedBox(width: 6),
          Expanded(child: _label(ticket.displayDate, 12, color: _muted)),
          _label(_tr('viewDetails'), 12, color: _green, bold: true)
        ]),
      ]));
}
