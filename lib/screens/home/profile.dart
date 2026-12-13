part of 'dashboard.dart';

class _LiveProfile extends StatefulWidget {
  const _LiveProfile({
    super.key,
    required this.ownerId,
    required this.service,
    required this.builder,
  });
  final String? ownerId;
  final ResidencyVerificationService service;
  final Widget Function(String?) builder;

  @override
  State<_LiveProfile> createState() => _LiveProfileState();
}

class _LiveProfileState extends State<_LiveProfile> {
  late final status = widget.ownerId == null
      ? null
      : widget.service.watchStatus(widget.ownerId!);

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
    stream: status,
    builder: (_, snapshot) => widget.builder(
      snapshot.hasError ? 'Status unavailable' : snapshot.data,
    ),
  );
}

Widget _profileAvatar(
  String? imagePath,
  double size, {
  Color? placeholderBackground,
  Color? placeholderIcon,
}) {
  final hasImage = imagePath != null && imagePath.isNotEmpty;
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: hasImage
          ? Colors.transparent
          : placeholderBackground ?? Colors.white.withValues(alpha: .16),
      shape: BoxShape.circle,
      image: hasImage
          ? DecorationImage(
              image: FileImage(File(imagePath)),
              fit: BoxFit.cover,
            )
          : null,
    ),
    child: hasImage
        ? null
        : Icon(
            Icons.person_outline,
            color: placeholderIcon ?? Colors.white,
            size: size * .52,
          ),
  );
}

class _Profile extends StatelessWidget {
  const _Profile({
    required this.account,
    required this.verificationStatus,
    required this.onReports,
    required this.onAccountChanged,
    required this.onSignOut,
  });
  final ResidentAccount account;
  final String? verificationStatus;
  final VoidCallback onReports;
  final VoidCallback onAccountChanged;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(context),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                child: Column(
                  children: [
                    _informationCard(),
                    const SizedBox(height: 14),
                    _accountCard(context),
                    const SizedBox(height: 14),
                    _signOut(context),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _header(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final verified =
        verificationStatus == 'Approved' ||
        (verificationStatus == null && account.isVerified);
    final status = verified
        ? 'Verified Resident'
        : verificationStatus ?? 'Not verified';
    return Container(
      decoration: const BoxDecoration(
        color: _green,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: top + 20,
            right: -35,
            child: IgnorePointer(
              child: Opacity(
                opacity: .14,
                child: Image.asset(
                  'assets/images/barangay_seal.png',
                  width: 220,
                  height: 220,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, top + 18, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('ACCOUNT', 10, color: const Color(0xFFDDD6FE), bold: true),
                const SizedBox(height: 4),
                _label(_tr('profile'), 25, color: Colors.white, bold: true),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _profileAvatar(account.profileImagePath, 58),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label(
                            account.fullName,
                            18,
                            color: Colors.white,
                            bold: true,
                          ),
                          const SizedBox(height: 3),
                          _label(
                            'Barangay Poblacion',
                            12,
                            color: const Color(0xFFEDE9FE),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: verified
                                  ? Colors.white.withValues(alpha: .18)
                                  : const Color(0x33F59E0B),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  verified ? Icons.verified : Icons.info_outline,
                                  color: verified
                                      ? Colors.white
                                      : const Color(0xFFFFD58A),
                                  size: 14,
                                ),
                                const SizedBox(width: 5),
                                _label(
                                  status,
                                  10,
                                  color: verified
                                      ? Colors.white
                                      : const Color(0xFFFFD58A),
                                  bold: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _informationCard() => _card('Resident Information', [
    _detail(Icons.person_outline, 'Full Name', account.fullName),
    _detail(Icons.phone_outlined, 'Contact Number', account.mobileNumber),
    _detail(Icons.location_on_outlined, 'Complete Address', account.address),
  ]);

  Widget _accountCard(BuildContext context) => _card('Account', [
    _menu(
      context,
      Icons.edit_outlined,
      _tr('editProfile'),
      () => Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              _EditProfile(account: account, onSaved: onAccountChanged),
        ),
      ),
    ),
    _menu(
      context,
      Icons.description_outlined,
      _tr('complaintReports'),
      onReports,
    ),
    _menu(
      context,
      Icons.notifications_none_outlined,
      _tr('notificationSettings'),
      () => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const _NotificationSettings()),
      ),
    ),
    _menu(
      context,
      Icons.language_outlined,
      _tr('language'),
      () => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const _LanguageSettings()),
      ),
    ),
    _menu(
      context,
      Icons.help_outline,
      _tr('helpSupport'),
      () => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const _HelpSupport()),
      ),
    ),
  ]);

  Widget _card(String title, List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFECEFF1)),
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x061A0A3D),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(title, 15, bold: true),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );

  Widget _detail(IconData icon, String label, String value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFF1F3F5))),
    ),
    child: Row(
      children: [
        _iconBox(icon),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(label, 10, color: _muted),
              const SizedBox(height: 3),
              _label(value, 12, bold: true),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _menu(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap,
  ) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F3F5))),
      ),
      child: Row(
        children: [
          _iconBox(icon),
          const SizedBox(width: 11),
          Expanded(child: _label(title, 12, bold: true)),
          const Icon(Icons.chevron_right, size: 18, color: _muted),
        ],
      ),
    ),
  );

  Widget _iconBox(IconData icon) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFF3E8FF),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, size: 19, color: _green),
  );

  Widget _signOut(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 50,
    child: OutlinedButton.icon(
      onPressed: () => _confirmSignOut(context),
      icon: const Icon(Icons.logout, size: 19, color: Color(0xFFDC2626)),
      label: Text(
        _tr('logout'),
        style: const TextStyle(
          color: Color(0xFFDC2626),
          fontWeight: FontWeight.w700,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFFECACA)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: _green, width: 1.5),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        title: const Text(
          'Logout of E-Sumbong?',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Are you sure you want to log out? You will need to sign in again to access your E-Sumbong account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: TextButton.styleFrom(
              foregroundColor: _green,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Logout',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) onSignOut();
  }
}

class _EditProfile extends StatefulWidget {
  const _EditProfile({required this.account, required this.onSaved});
  final ResidentAccount account;
  final VoidCallback onSaved;

  @override
  State<_EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<_EditProfile> {
  late final TextEditingController firstName;
  late final TextEditingController lastName;
  late final TextEditingController mobileNumber;
  late final TextEditingController address;
  String? profileImagePath;

  @override
  void initState() {
    super.initState();
    firstName = TextEditingController(text: widget.account.firstName);
    lastName = TextEditingController(text: widget.account.lastName);
    mobileNumber = TextEditingController(text: widget.account.mobileNumber);
    address = TextEditingController(text: widget.account.address);
    profileImagePath = widget.account.profileImagePath;
  }

  @override
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    mobileNumber.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if ([
      firstName,
      lastName,
      mobileNumber,
      address,
    ].any((field) => field.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all profile fields.')),
      );
      return;
    }
    final account = ResidentAccount(
      firstName: firstName.text.trim(),
      lastName: lastName.text.trim(),
      mobileNumber: mobileNumber.text.trim(),
      address: address.text.trim(),
      purok: widget.account.purok,
      isVerified: widget.account.isVerified,
      profileImagePath: profileImagePath,
    );
    try {
      await const ResidentAuthService().saveProfile(account);
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
      return;
    }
    if (!mounted) return;
    widget.onSaved();
    Navigator.pop(context);
  }

  Future<void> _pickProfileImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 800,
    );
    if (!mounted || image == null) return;
    setState(() => profileImagePath = image.path);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _background,
    appBar: AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.chevron_left, color: _ink),
      ),
      title: _label(_tr('editProfile'), 16, bold: true),
      centerTitle: true,
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        _profilePhotoPicker(),
        const SizedBox(height: 16),
        _editIntro(),
        const SizedBox(height: 16),
        _editField('First Name', firstName),
        _editField('Last Name', lastName),
        _editField(
          'Contact Number',
          mobileNumber,
          keyboardType: TextInputType.phone,
          readOnly: true,
        ),
        TextButton.icon(
          icon: const Icon(Icons.map_outlined),
          label: const Text('Choose address on map'),
          onPressed: () async {
            final selected = await showDialog<IncidentLocation>(
              context: context,
              builder: (_) => LocationPicker(searchQuery: address.text),
            );
            if (mounted && selected != null) address.text = selected.address;
          },
        ),
        _editField(
          'Complete Address',
          address,
          keyboardType: TextInputType.streetAddress,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: save,
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Save Changes',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _profilePhotoPicker() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFECEFF1)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        _profileAvatar(
          profileImagePath,
          64,
          placeholderBackground: const Color(0xFFF3E8FF),
          placeholderIcon: _green,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Profile photo', 13, bold: true),
              const SizedBox(height: 3),
              _label(
                'Add a photo so barangay staff can recognize your account.',
                10,
                color: _muted,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _pickProfileImage,
                  icon: const Icon(Icons.upload_outlined, size: 16),
                  label: Text(
                    profileImagePath == null ? 'Upload photo' : 'Change photo',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _green,
                    side: const BorderSide(color: Color(0xFFE9D5FF)),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _editIntro() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _mint,
      border: Border.all(color: const Color(0xFFE9D5FF)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _profileIconBox(Icons.edit_outlined),
        const SizedBox(width: 10),
        Expanded(
          child: _label(
            'Keep your resident information up to date so barangay staff can contact you when needed.',
            10,
            color: const Color(0xFF3B5547),
          ),
        ),
      ],
    ),
  );

  Widget _editField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    bool readOnly = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, 10, bold: true),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: keyboardType,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(fontSize: 12, color: _ink),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE1E7E3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE1E7E3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _green),
            ),
          ),
        ),
      ],
    ),
  );
}

class _LanguageSettings extends StatefulWidget {
  const _LanguageSettings();

  @override
  State<_LanguageSettings> createState() => _LanguageSettingsState();
}

class _LanguageSettingsState extends State<_LanguageSettings> {
  late AppLanguage selected;

  @override
  void initState() {
    super.initState();
    selected = AppLanguageController.instance.current;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _background,
    appBar: _settingsAppBar(context, _tr('languageSettings')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        _settingsIntro(
          Icons.language_outlined,
          _tr('language'),
          _tr('chooseLanguage'),
        ),
        const SizedBox(height: 16),
        _settingsCard(_tr('language'), [
          RadioGroup<AppLanguage>(
            groupValue: selected,
            onChanged: (value) async {
              if (value != null) {
                setState(() => selected = value);
                await AppLanguageController.instance.setLanguage(value);
                if (!context.mounted) return;
                await showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(_tr('restartRequired')),
                    content: Text(_tr('restartMessage')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: Text(_tr('cancel')),
                      ),
                      FilledButton(
                        onPressed: () => SystemNavigator.pop(),
                        child: Text(_tr('restartNow')),
                      ),
                    ],
                  ),
                );
              }
            },
            child: Column(
              children: [
                for (final language in AppLanguage.values)
                  RadioListTile<AppLanguage>(
                    contentPadding: EdgeInsets.zero,
                    value: language,
                    title: Text(language.label),
                  ),
              ],
            ),
          ),
        ]),
      ],
    ),
  );

  PreferredSizeWidget _settingsAppBar(BuildContext context, String title) =>
      AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.chevron_left, color: _ink),
        ),
        title: _label(title, 16, bold: true),
        centerTitle: true,
      );

  Widget _settingsIntro(IconData icon, String title, String body) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _mint,
      border: Border.all(color: const Color(0xFFE9D5FF)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _profileIconBox(icon),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(title, 13, color: _green, bold: true),
              const SizedBox(height: 4),
              _label(body, 10, color: const Color(0xFF3B5547)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _settingsCard(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFECEFF1)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(title, 14, bold: true),
        const SizedBox(height: 6),
        ...children,
      ],
    ),
  );
}

class _NotificationSettings extends StatefulWidget {
  const _NotificationSettings();

  @override
  State<_NotificationSettings> createState() => _NotificationSettingsState();
}

class _NotificationSettingsState extends State<_NotificationSettings> {
  bool complaintUpdates = true;
  bool verificationUpdates = true;
  bool barangayAnnouncements = true;
  bool reminders = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final uid = ResidentSession.instance.userId;
    if (uid == null) return;
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getStringList(
      ResidentSession.notificationSettingsKey(uid),
    );
    if (!mounted ||
        saved == null ||
        saved.length != 4 ||
        uid != ResidentSession.instance.userId) {
      return;
    }
    setState(() {
      complaintUpdates = saved[0] == '1';
      verificationUpdates = saved[1] == '1';
      barangayAnnouncements = saved[2] == '1';
      reminders = saved[3] == '1';
    });
  }

  Future<void> _saveSettings() async {
    final uid = ResidentSession.instance.userId;
    if (uid == null) return;
    final preferences = await SharedPreferences.getInstance();
    if (uid == ResidentSession.instance.userId) {
      await preferences.setStringList(
        ResidentSession.notificationSettingsKey(uid),
        [
          if (complaintUpdates) '1' else '0',
          if (verificationUpdates) '1' else '0',
          if (barangayAnnouncements) '1' else '0',
          if (reminders) '1' else '0',
        ],
      );
    }
  }

  void _updateSetting(VoidCallback update) {
    setState(update);
    _saveSettings();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _background,
    appBar: _settingsAppBar(context, _tr('notificationSettings')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        _settingsIntro(
          Icons.notifications_active_outlined,
          'Stay updated',
          'Choose which in-app updates to show. Announcements and reminders are not available in this showcase.',
        ),
        const SizedBox(height: 16),
        _settingsCard('Complaint Updates', [
          _toggle(
            'Complaint status updates',
            'Get notified when your complaint status changes.',
            complaintUpdates,
            (value) => _updateSetting(() => complaintUpdates = value),
            Icons.assignment_outlined,
          ),
          _toggle(
            'Barangay announcements',
            'Not available in this showcase.',
            barangayAnnouncements,
            null,
            Icons.campaign_outlined,
          ),
        ]),
        const SizedBox(height: 14),
        _settingsCard('Account & Reminders', [
          _toggle(
            'Verification updates',
            'Know when your residency verification is reviewed.',
            verificationUpdates,
            (value) => _updateSetting(() => verificationUpdates = value),
            Icons.verified_user_outlined,
          ),
          _toggle(
            'Reminder notifications',
            'Not available in this showcase.',
            reminders,
            null,
            Icons.alarm_outlined,
          ),
        ]),
        const SizedBox(height: 14),
        _settingsCard('Delivery', [
          _deliveryRow(
            Icons.phone_android_outlined,
            'In-app updates',
            'Shown in your Notifications tab',
          ),
          _deliveryRow(
            Icons.email_outlined,
            'Email notifications',
            'Not available in this prototype',
          ),
        ]),
        const SizedBox(height: 16),
        _label(
          'Notifications help you stay informed about your complaints and barangay services. Standard notification charges may apply depending on your provider.',
          10,
          color: _muted,
        ),
      ],
    ),
  );

  PreferredSizeWidget _settingsAppBar(BuildContext context, String title) =>
      AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.chevron_left, color: _ink),
        ),
        title: _label(title, 16, bold: true),
        centerTitle: true,
      );

  Widget _settingsIntro(IconData icon, String title, String body) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _mint,
      border: Border.all(color: const Color(0xFFE9D5FF)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _profileIconBox(icon),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(title, 13, color: _green, bold: true),
              const SizedBox(height: 4),
              _label(body, 10, color: const Color(0xFF3B5547)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _settingsCard(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFECEFF1)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(title, 14, bold: true),
        const SizedBox(height: 4),
        ...children,
      ],
    ),
  );

  Widget _toggle(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool>? onChanged,
    IconData icon,
  ) => Row(
    children: [
      _profileIconBox(icon),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(title, 12, bold: true),
            const SizedBox(height: 3),
            _label(subtitle, 9, color: _muted),
          ],
        ),
      ),
      Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeThumbColor: _green,
      ),
    ],
  );

  Widget _deliveryRow(IconData icon, String title, String subtitle) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        _profileIconBox(icon),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(title, 12, bold: true),
              const SizedBox(height: 3),
              _label(subtitle, 9, color: _muted),
            ],
          ),
        ),
        if (title == 'In-app updates')
          const Icon(Icons.check_circle, size: 18, color: _green),
      ],
    ),
  );
}

class _HelpSupport extends StatelessWidget {
  const _HelpSupport();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _background,
    appBar: _supportAppBar(context),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        _supportIntro(),
        const SizedBox(height: 18),
        _supportSection('Frequently Asked Questions', [
          _faq(
            'How do I submit a complaint?',
            'Open the Complaints tab, tap Submit a Complaint, provide the details, and send your report for review.',
          ),
          _faq(
            'How can I track my complaint?',
            'Open Complaints and select a report to see its current status and details.',
          ),
          _faq(
            'Why do I need to verify my residency?',
            'Residency verification helps the barangay confirm that requests are from residents of Barangay Poblacion.',
          ),
          _faq(
            'How long does verification take?',
            'Most verification requests are reviewed within 1-2 business days. You will receive an update when the review is complete.',
          ),
        ]),
        const SizedBox(height: 14),
        _supportSection('Need More Help?', [
          _supportAction(
            context,
            Icons.phone_outlined,
            'Contact Barangay Poblacion',
            'For urgent concerns and follow-ups',
            'Contact',
          ),
          _supportAction(
            context,
            Icons.report_problem_outlined,
            'Report a technical problem',
            'Tell us if something is not working',
            'Report',
          ),
        ]),
        const SizedBox(height: 18),
        Center(child: _label('BaryoLink • Version 1.0.0', 10, color: _muted)),
      ],
    ),
  );

  PreferredSizeWidget _supportAppBar(BuildContext context) => AppBar(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    leading: IconButton(
      onPressed: () => Navigator.pop(context),
      icon: const Icon(Icons.chevron_left, color: _ink),
    ),
    title: _label('Help & Support', 16, bold: true),
    centerTitle: true,
  );

  Widget _supportIntro() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _green,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .16),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.support_agent_outlined,
            color: Colors.white,
            size: 25,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                'We are here to help',
                15,
                color: Colors.white,
                bold: true,
              ),
              const SizedBox(height: 4),
              _label(
                'Find quick answers or contact your barangay support team.',
                10,
                color: const Color(0xFFEDE9FE),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _supportSection(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFECEFF1)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(title, 14, bold: true),
        const SizedBox(height: 4),
        ...children,
      ],
    ),
  );

  Widget _faq(String question, String answer) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: 10),
    iconColor: _green,
    collapsedIconColor: _muted,
    title: _label(question, 11, bold: true),
    children: [_label(answer, 10, color: _muted)],
  );

  Widget _supportAction(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    String action,
  ) => InkWell(
    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$action option is ready to connect.')),
    ),
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          _profileIconBox(icon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(title, 11, bold: true),
                const SizedBox(height: 3),
                _label(subtitle, 9, color: _muted),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 18, color: _muted),
        ],
      ),
    ),
  );
}

Widget _profileIconBox(IconData icon) => Container(
  width: 36,
  height: 36,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    color: const Color(0xFFF3E8FF),
    borderRadius: BorderRadius.circular(10),
  ),
  child: Icon(icon, size: 19, color: _green),
);
