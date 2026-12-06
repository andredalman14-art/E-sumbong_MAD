import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../services/auth_service.dart';

part 'my_complaints.dart';
part 'submit_complaint.dart';
part 'complaint_reports.dart';
part 'report_preview.dart';
part 'complaint_details.dart';
part 'notifications.dart';
part 'verify_account.dart';
part 'verify_status.dart';
part 'verify_review.dart';
part 'profile.dart';

const _green = Color(0xFF6D28D9);
const _ink = Color(0xFF1A1D1F);
const _muted = Color(0xFF7A828A);
const _mint = Color(0xFFF3E8FF);
const _background = Color(0xFFF8F9FA);
const _tabs = [
  'Home',
  'Complaints',
  'Verify Account',
  'Notifications',
  'Profile'
];
const _navIcons = ['21597', 'a4683', '2c1cd', '22b83', '69fad'];

Widget _icon(String asset, double size, Color color) => SvgPicture.asset(
      'assets/icons/$asset.svg',
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );

Text _label(String value, double size,
        {Color color = _ink, bool bold = false}) =>
    Text(value,
        style: TextStyle(
            fontSize: size,
            color: color,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500));

enum _Status {
  review('Under Review', Color(0xFFFDECE4), Color(0xFFC2592B)),
  verify('For Verification', Color(0xFFFEF5E1), Color(0xFFB47B17)),
  resolved('Resolved', Color(0xFFF3E8FF), Color(0xFF7C3AED));

  const _Status(this.label, this.fill, this.ink);
  final String label;
  final Color fill, ink;
}

class _Ticket {
  const _Ticket(this.id, this.category, this.date, this.status,
      [this.description = '']);
  final String id, category, description;
  final DateTime date;
  final _Status status;
  String get month => const [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December'
      ][date.month - 1];
  String get displayDate =>
      '$month ${date.day.toString().padLeft(2, '0')}, ${date.year}';
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final tickets = [
    _Ticket('BC-2026-0001', 'Noise', DateTime(2026, 2, 8), _Status.review),
    _Ticket('BC-2026-0002', 'Garbage / Cleanliness', DateTime(2026, 2, 14),
        _Status.verify),
    _Ticket('BC-2026-0003', 'Property Disputes', DateTime(2026, 2, 22),
        _Status.resolved),
    _Ticket('BC-2026-0004', 'Public Safety', DateTime(2026, 2, 28),
        _Status.resolved),
  ];
  int tab = 0;
  String filter = 'Total', query = '';
  bool unread = true;
  bool tracking = false;

  void select(int index, {String status = 'Total', bool search = false}) =>
      setState(() {
        tab = index;
        filter = status;
        query = '';
        tracking = search;
      });

  bool matches(_Ticket t, String status) =>
      status == 'Total' ||
      (status == 'Resolved') == (t.status == _Status.resolved);

  void sheet(String title, Widget content) {
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => Padding(
              padding: EdgeInsets.fromLTRB(
                  24, 0, 24, 24 + MediaQuery.viewInsetsOf(ctx).bottom),
              child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _label(title, 21, bold: true),
                      const SizedBox(height: 16),
                      content
                    ],
                  ))),
            ));
  }

  void details(_Ticket t) => Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => _ComplaintDetails(
            ticket: t,
            onNavigate: (index) {
              Navigator.popUntil(context, (route) => route.isFirst);
              select(index);
            },
          ),
        ),
      );

  void reports() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ComplaintReports(tickets: List.unmodifiable(tickets)),
      ),
    );
  }

  Future<void> submitComplaint() async {
    final draft = await Navigator.push<(String, String)>(
      context,
      MaterialPageRoute(builder: (_) => const _SubmitComplaint()),
    );
    if (!mounted || draft == null) return;
    final now = DateTime.now();
    final number = (tickets.length + 1).toString().padLeft(4, '0');
    final ticket = _Ticket(
        'BC-${now.year}-$number', draft.$1, now, _Status.review, draft.$2);
    setState(() {
      tickets.insert(0, ticket);
      unread = true;
    });
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ComplaintSubmitted(
          ticket: ticket,
          onTrack: () => setState(() => tab = 1),
          onHome: () => setState(() => tab = 0),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            tab == 0 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: tab == 1 ? const Color(0xFFF7F9F8) : _background,
          body: tab == 0
              ? home()
              : tab == 1
                  ? complaints()
                  : tab == 2
                      ? verifyAccount()
                      : tab == 3
                          ? notifications()
                          : tab == 4
                              ? profile()
                              : SafeArea(
                                  child: ListView(
                                  key: ValueKey(tab),
                                  padding: const EdgeInsets.all(18),
                                  children: [
                                    _label(_tabs[tab], 24, bold: true),
                                    const SizedBox(height: 18),
                                    ...tabContent()
                                  ],
                                )),
          bottomNavigationBar:
              tab == 2 ? null : _Navigation(selected: tab, onSelect: select),
        ),
      );

  Widget notifications() => _Notifications(
        tickets: tickets,
        onDetails: details,
        hasUnread: unread,
        onUnreadChanged: (value) => setState(() => unread = value),
      );

  Widget verifyAccount() =>
      _VerifyAccount(onBack: () => setState(() => tab = 0));

  Widget profile() => _Profile(
        account: MockAuthService.currentAccount,
        onReports: reports,
        onAccountChanged: () => setState(() {}),
        onSignOut: () => Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.login, (_) => false),
      );

  Widget complaints() {
    final results = tickets.where((t) =>
        matches(t, filter) &&
        '${t.id} ${t.category}'
            .toLowerCase()
            .contains(query.toLowerCase().trim()));
    return Column(children: [
      _ComplaintsHeader(onAdd: submitComplaint),
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _ComplaintFilters(
              selected: filter, onSelect: (s) => setState(() => filter = s))),
      Expanded(
          child: ListView(
              key: ValueKey(filter),
              padding: const EdgeInsets.all(20),
              children: [
            TextField(
                onChanged: (s) => setState(() => query = s),
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search by ticket ID or category')),
            if (results.isEmpty) const Text('No matching complaints.'),
            for (final t in results)
              Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child:
                      _ComplaintCard(ticket: t, onDetails: () => details(t))),
            OutlinedButton.icon(
                onPressed: reports,
                icon: _icon('complaints_report', 18, _green),
                label: _label('View My Complaint Reports', 13,
                    color: _green, bold: true),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE9D5FF)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)))),
          ])),
    ]);
  }

  List<Widget> tabContent() {
    if (tab == 3) {
      return [
        for (final t in tickets)
          ListTile(
              leading: const Icon(Icons.notifications_outlined, color: _green),
              title: Text('${t.category}: ${t.status.label}'),
              subtitle: Text(t.id),
              onTap: () => details(t))
      ];
    }
    if (tab == 2) {
      return [
        const ListTile(
            leading: Icon(Icons.badge_outlined, color: _green),
            title: Text('Account not verified'),
            subtitle: Text(
                'Identity verification is not connected in this prototype.'))
      ];
    }
    return [
      const ListTile(
          leading: Icon(Icons.person_outline, color: _green),
          title: Text('User'),
          subtitle: Text('Barangay resident')),
      ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Sign out'),
          onTap: () => Navigator.pushNamedAndRemoveUntil(
              context, AppRoutes.login, (_) => false))
    ];
  }

  Widget home() {
    final top = MediaQuery.paddingOf(context).top;
    final heroHeight = 230.0 + top;
    return ListView(padding: EdgeInsets.zero, children: [
      Stack(children: [
        Container(
            height: heroHeight,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
                color: _green,
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(28))),
            child: Stack(children: [
              Positioned(
                  top: top + 36,
                  left: 0,
                  right: 0,
                  child: Image.asset('assets/images/barangay_seal.png',
                      height: 264,
                      opacity: const AlwaysStoppedAnimation(.14),
                      excludeFromSemantics: true)),
              Padding(
                  padding: EdgeInsets.fromLTRB(20, top + 14, 16, 0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12)),
                              child: Image.asset(
                                  'assets/images/crystal_violet_house_icon.png',
                                  width: 23,
                                  height: 23,
                                  fit: BoxFit.contain)),
                          const SizedBox(width: 8),
                          const Text.rich(
                              TextSpan(children: [
                                TextSpan(
                                    text: AppStrings.appName,
                                    style:
                                        TextStyle(fontWeight: FontWeight.w800)),
                              ]),
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  letterSpacing: -.7)),
                          const Spacer(),
                          IconButton(
                              tooltip: 'Notifications',
                              onPressed: () => select(3),
                              icon: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                      color: Color(0xFF8B5CF6),
                                      shape: BoxShape.circle),
                                  child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        _icon('64f7b', 18, Colors.white),
                                        if (unread)
                                          const Positioned(
                                              right: 8,
                                              top: 7,
                                              child: CircleAvatar(
                                                  radius: 3,
                                                  backgroundColor:
                                                      Color(0xFFF7B648))),
                                      ]))),
                        ]),
                        const SizedBox(height: 36),
                        _label('Hello, User!', 23,
                            color: Colors.white, bold: true),
                        const SizedBox(height: 5),
                        _label('How can we help you today?', 11,
                            color: const Color(0xFFEDE9FE)),
                      ])),
            ])),
        Padding(
            padding: EdgeInsets.fromLTRB(16, heroHeight - 32, 16, 0),
            child: IntrinsicHeight(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Expanded(
                      child: action('Submit a Complaint', 'Report a concern',
                          '7901f', true, submitComplaint)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: action('Track My Complaint', 'Check progress',
                          '84557', false, () => select(1, search: true))),
                ]))),
      ]),
      Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: _label('My complaints', 16, bold: true)),
              TextButton(
                  onPressed: () => select(1),
                  child: _label('View all', 11, color: _green, bold: true))
            ]),
            Row(children: [
              for (final s in ['Total', 'Active', 'Resolved']) ...[
                if (s != 'Total') const SizedBox(width: 9),
                Expanded(
                    child: _Panel(
                        onTap: () => select(1, status: s),
                        padding: 13,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                  radius: 3.5,
                                  backgroundColor: const {
                                    'Total': Color(0xFF2F6FED),
                                    'Active': Color(0xFFF59E0B),
                                    'Resolved': Color(0xFF7C3AED)
                                  }[s]),
                              const SizedBox(height: 6),
                              _label(
                                  tickets
                                      .where((t) => matches(t, s))
                                      .length
                                      .toString()
                                      .padLeft(2, '0'),
                                  20,
                                  bold: true),
                              _label(s, 10, color: _muted),
                            ]))),
              ],
            ]),
            const SizedBox(height: 21),
            _label('Recent complaints', 16, bold: true),
            const SizedBox(height: 12),
            for (final t in tickets.take(3)) ticketCard(t),
            const SizedBox(height: 8),
            _Panel(
                onTap: reports,
                color: _mint,
                border: const Color(0xFFE9D5FF),
                child: Row(children: [
                  _icon('66a66', 20, _green),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        _label('My Complaint Reports', 13,
                            color: _green, bold: true),
                        const SizedBox(height: 3),
                        _label('View your monthly complaint summary', 10,
                            color: _green),
                      ])),
                  _icon('476a3', 16, _green)
                ])),
          ])),
    ]);
  }

  Widget action(String title, String subtitle, String icon, bool mint,
          VoidCallback tap) =>
      _Panel(
          onTap: tap,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: mint
                        ? const Color(0xFFF3E8FF)
                        : const Color(0xFFFDF3E7),
                    borderRadius: BorderRadius.circular(12)),
                child:
                    _icon(icon, 21, mint ? _green : const Color(0xFFC47B13))),
            const SizedBox(height: 12),
            _label(title, 13, bold: true),
            const SizedBox(height: 3),
            _label(subtitle, 10, color: _muted),
          ]));

  Widget ticketCard(_Ticket t) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _Panel(
          onTap: () => details(t),
          border: const Color(0xFFE1EAE4),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: _label(t.id, 10, color: _green, bold: true)),
              _badge(t.status)
            ]),
            _label(t.category, 14, bold: true),
            const SizedBox(height: 11),
            Row(children: [
              _icon('a8f9d', 12, _muted),
              const SizedBox(width: 6),
              Expanded(child: _label(t.displayDate, 10, color: _muted)),
              _label('View details', 10, color: _green, bold: true)
            ]),
          ])));
}

Widget _badge(_Status s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration:
        BoxDecoration(color: s.fill, borderRadius: BorderRadius.circular(999)),
    child: _label(s.label, 9, color: s.ink, bold: true));

class _Panel extends StatelessWidget {
  const _Panel(
      {required this.child,
      required this.onTap,
      this.color = Colors.white,
      this.padding = 16,
      this.border});
  final Widget child;
  final VoidCallback onTap;
  final Color color;
  final Color? border;
  final double padding;
  @override
  Widget build(BuildContext context) => Material(
      color: color,
      elevation: 3,
      shadowColor: const Color(0x181A0A3D),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: border == null ? BorderSide.none : BorderSide(color: border!)),
      child: InkWell(
          onTap: onTap,
          child: Padding(padding: EdgeInsets.all(padding), child: child)));
}

class _Navigation extends StatelessWidget {
  const _Navigation({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(
            top: 20,
            child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: .06), blurRadius: 14)
            ]))),
        SafeArea(
            top: false,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (int i = 0; i < _tabs.length; i++)
                Expanded(
                    child: Semantics(
                        selected: selected == i,
                        button: true,
                        child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                                onTap: () => onSelect(i),
                                child: Padding(
                                    padding:
                                        const EdgeInsets.fromLTRB(1, 0, 1, 8),
                                    child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (i == 2)
                                            Container(
                                                width: 58,
                                                height: 58,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                    color: _green,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                        color: Colors.white,
                                                        width: 4),
                                                    boxShadow: const [
                                                      BoxShadow(
                                                          color:
                                                              Color(0x406D28D9),
                                                          blurRadius: 12,
                                                          offset: Offset(0, 3))
                                                    ]),
                                                child: _icon(_navIcons[i], 25,
                                                    Colors.white))
                                          else
                                            Column(children: [
                                              Container(
                                                  width: 28,
                                                  height: 3,
                                                  decoration: BoxDecoration(
                                                      color: selected == i
                                                          ? _green
                                                          : Colors.transparent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              4))),
                                              const SizedBox(height: 13),
                                              _icon(
                                                  _navIcons[i],
                                                  18,
                                                  selected == i
                                                      ? _green
                                                      : _muted),
                                            ]),
                                          const SizedBox(height: 6),
                                          FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: _label(_tabs[i], 10,
                                                  color: i == 2 || i == selected
                                                      ? _green
                                                      : _muted,
                                                  bold:
                                                      i == 2 || i == selected)),
                                        ])))))),
            ])),
      ]);
}
