import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class DashboardScreen extends StatefulWidget {
  final LawyerProfile profile;
  final ValueChanged<LawyerProfile> onProfileUpdated;
  final VoidCallback onLogout;

  const DashboardScreen({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
    required this.onLogout,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _navy = Color(0xFF173B57);
  static const _gold = Color(0xFFC9A24B);
  static const _bg = Color(0xFFF4F6F9);

  int _tabIndex = 0;
  bool _loading = true;
  bool _fromCache = false;
  int _pendingOps = 0;

  List<ClientItem> _clients = [];
  List<CaseItem> _cases = [];
  List<AppointmentItem> _appointments = [];
  Set<String> _readAlerts = {};

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    await ApiService.syncPending();
    final pending = await ApiService.pendingCount();

    try {
      final results = await Future.wait([
        ApiService.fetchClients(),
        ApiService.fetchCases(),
        ApiService.fetchAppointments(),
      ]);
      final clientsRes = results[0] as ({List<ClientItem> items, bool fromCache});
      final casesRes = results[1] as ({List<CaseItem> items, bool fromCache});
      final apptsRes = results[2] as ({List<AppointmentItem> items, bool fromCache});
      final reads = await ApiService.fetchReadAlerts();

      if (!mounted) return;
      setState(() {
        _clients = clientsRes.items;
        _cases = casesRes.items;
        _appointments = apptsRes.items;
        _fromCache = clientsRes.fromCache || casesRes.fromCache || apptsRes.fromCache;
        _pendingOps = pending;
        _readAlerts = reads;
        _loading = false;
      });
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) {
        await ApiService.clearSession();
        if (mounted) widget.onLogout();
        return;
      }
      if (!mounted) return;
      setState(() {
        _pendingOps = pending;
        _loading = false;
      });
      _showToast('تعذر الاتصال بالخادم، تأكد من تشغيل Spring Boot');
    }
  }

  void _showToast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  List<AppAlertItem> _computeAlerts() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final alerts = <AppAlertItem>[];

    if (widget.profile.caseAlerts) {
      for (final c in _cases) {
        if (c.status.toUpperCase() == 'CLOSED' || c.nextHearingDate == null) continue;
        final target = DateTime.tryParse(c.nextHearingDate!.split('T').first);
        if (target == null) continue;
        final days = target.difference(today).inDays;
        if (days < 0 || days > widget.profile.reminderDaysAhead) continue;

        final key = 'hearing-${c.id}-${c.nextHearingDate!.split('T').first}';
        alerts.add(AppAlertItem(
          key: key,
          kind: 'hearing',
          title: c.caseNumber.isNotEmpty ? 'جلسة قضية ${c.caseNumber}' : 'جلسة: ${c.title}',
          subtitle: [c.clientName ?? '', c.courtName].where((s) => s.isNotEmpty).join(' · '),
          whenText: '${daysRemainingArabic(days)} · ${c.nextHearingDate}',
          urgencyDays: days,
          caseId: c.id,
          read: _readAlerts.contains(key),
        ));
      }
    }

    if (widget.profile.appointmentAlerts) {
      for (final a in _appointments) {
        if (a.status.toUpperCase() != 'SCHEDULED') continue;
        final target = DateTime.tryParse(a.appointmentDate.split('T').first);
        if (target == null) continue;
        final days = target.difference(today).inDays;
        if (days < 0 || days > 7) continue;

        final key = 'appointment-${a.id}-${a.appointmentDate.split('T').first}';
        alerts.add(AppAlertItem(
          key: key,
          kind: 'appointment',
          title: a.description,
          subtitle: [a.caseTitle ?? '', a.location ?? ''].where((s) => s.isNotEmpty).join(' · '),
          whenText: '${daysRemainingArabic(days)} · ${a.appointmentDate} · ${a.appointmentTime}',
          urgencyDays: days,
          caseId: a.caseId,
          read: _readAlerts.contains(key),
        ));
      }
    }

    alerts.sort((a, b) => a.urgencyDays.compareTo(b.urgencyDays));
    return alerts;
  }

  Future<void> _openNotificationsSheet() async {
    final alerts = _computeAlerts();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active, color: _navy),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'الإشعارات والتنبيهات',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _navy),
                      ),
                    ),
                    if (alerts.any((a) => !a.read))
                      TextButton(
                        onPressed: () async {
                          final keys = alerts.where((a) => !a.read).map((a) => a.key).toList();
                          setState(() => _readAlerts.addAll(keys));
                          await ApiService.markAlertsRead(keys);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('تحديد الكل كمقروء'),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: alerts.isEmpty
                    ? const Center(child: Text('لا توجد تنبيهات مستحقة حاليًا'))
                    : ListView.separated(
                        controller: scrollCtrl,
                        itemCount: alerts.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final item = alerts[i];
                          return ListTile(
                            tileColor: item.read ? null : _navy.withValues(alpha: 0.05),
                            leading: CircleAvatar(
                              backgroundColor: _gold.withValues(alpha: 0.2),
                              child: Icon(
                                item.kind == 'hearing' ? Icons.gavel : Icons.event,
                                color: _navy,
                              ),
                            ),
                            title: Text(
                              item.title,
                              style: TextStyle(
                                fontWeight: item.read ? FontWeight.normal : FontWeight.bold,
                              ),
                            ),
                            subtitle: Text('${item.whenText}\n${item.subtitle}'),
                            isThreeLine: true,
                            onTap: () async {
                              if (!item.read) {
                                setState(() => _readAlerts.add(item.key));
                                await ApiService.markAlertsRead([item.key]);
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (item.caseId != null) {
                                final match = _cases.where((c) => c.id == item.caseId).firstOrNull;
                                if (match != null && mounted) _openCaseDetails(match);
                              }
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _mutateAndRefresh(String method, String path, [Map<String, dynamic>? body]) async {
    try {
      final synced = await ApiService.mutate(method: method, path: path, body: body);
      _showToast(synced ? 'تم الحفظ في PostgreSQL بنجاح' : 'تم الحفظ محليًا وسيتم رفعه عند عودة الاتصال');
      await _loadAll();
    } catch (e) {
      _showToast(e.toString());
    }
  }

  Future<void> _showClientDialog([ClientItem? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(existing == null ? 'إضافة عميل جديد' : 'تعديل بيانات العميل'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الكامل *')),
                TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'الهاتف')),
                TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'البريد')),
                TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'العنوان')),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'ملاحظات'), maxLines: 2),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final payload = {
        'fullName': nameCtrl.text.trim(),
        'phone': phoneCtrl.text.trim(),
        'email': emailCtrl.text.trim(),
        'address': addrCtrl.text.trim(),
        'notes': notesCtrl.text.trim(),
      };
      if (existing == null) {
        await _mutateAndRefresh('POST', '/api/clients', payload);
      } else {
        await _mutateAndRefresh('PUT', '/api/clients/${existing.id}', payload);
      }
    }
  }

  Future<void> _showCaseDialog([CaseItem? existing]) async {
    if (_clients.isEmpty) {
      _showToast('أضف عميلًا أولًا قبل إنشاء قضية');
      return;
    }
    final numCtrl = TextEditingController(text: existing?.caseNumber ?? '');
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final courtCtrl = TextEditingController(text: existing?.courtName ?? '');
    final hearingCtrl = TextEditingController(text: existing?.nextHearingDate ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    int selectedClientId = existing?.clientId ?? _clients.first.id;
    String status = existing?.status ?? 'OPEN';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(existing == null ? 'إضافة قضية جديدة' : 'تعديل القضية'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: _clients.any((c) => c.id == selectedClientId) ? selectedClientId : _clients.first.id,
                    decoration: const InputDecoration(labelText: 'العميل *'),
                    items: _clients
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.fullName)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedClientId = v);
                    },
                  ),
                  TextField(controller: numCtrl, decoration: const InputDecoration(labelText: 'رقم القضية *')),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'عنوان القضية *')),
                  TextField(controller: courtCtrl, decoration: const InputDecoration(labelText: 'المحكمة')),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'الحالة'),
                    items: const [
                      DropdownMenuItem(value: 'OPEN', child: Text('جديدة')),
                      DropdownMenuItem(value: 'IN_PROGRESS', child: Text('قيد النظر')),
                      DropdownMenuItem(value: 'ON_HOLD', child: Text('مؤجلة')),
                      DropdownMenuItem(value: 'CLOSED', child: Text('منتهية')),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => status = v);
                    },
                  ),
                  TextField(
                    controller: hearingCtrl,
                    decoration: const InputDecoration(labelText: 'تاريخ الجلسة (YYYY-MM-DD)'),
                    textDirection: TextDirection.ltr,
                  ),
                  TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'ملاحظات')),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: () {
                  if (numCtrl.text.trim().isEmpty || titleCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );

    if (ok == true) {
      final payload = {
        'clientId': selectedClientId,
        'caseNumber': numCtrl.text.trim(),
        'title': titleCtrl.text.trim(),
        'courtName': courtCtrl.text.trim(),
        'status': status,
        'nextHearingDate': hearingCtrl.text.trim().isEmpty ? null : hearingCtrl.text.trim(),
        'notes': notesCtrl.text.trim(),
      };
      if (existing == null) {
        await _mutateAndRefresh('POST', '/api/cases?clientId=$selectedClientId', payload);
      } else {
        await _mutateAndRefresh('PUT', '/api/cases/${existing.id}?clientId=$selectedClientId', payload);
      }
    }
  }

  Future<void> _showAppointmentDialog([AppointmentItem? existing]) async {
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final dateCtrl = TextEditingController(
      text: existing?.appointmentDate ?? DateTime.now().add(const Duration(days: 1)).toIso8601String().split('T').first,
    );
    final timeCtrl = TextEditingController(text: existing?.appointmentTime ?? '10:00');
    final locCtrl = TextEditingController(text: existing?.location ?? '');
    int? caseId = existing?.caseId;
    String status = existing?.status ?? 'SCHEDULED';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(existing == null ? 'إضافة موعد جديد' : 'تعديل الموعد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'الوصف *')),
                  TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'التاريخ (YYYY-MM-DD)')),
                  TextField(controller: timeCtrl, decoration: const InputDecoration(labelText: 'الوقت (HH:MM)')),
                  TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'المكان')),
                  DropdownButtonFormField<int?>(
                    initialValue: caseId,
                    decoration: const InputDecoration(labelText: 'القضية المرتبطة (اختياري)'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('بدون قضية')),
                      ..._cases.map((c) => DropdownMenuItem<int?>(value: c.id, child: Text('${c.caseNumber} - ${c.title}'))),
                    ],
                    onChanged: (v) => setModalState(() => caseId = v),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'الحالة'),
                    items: const [
                      DropdownMenuItem(value: 'SCHEDULED', child: Text('مجدول')),
                      DropdownMenuItem(value: 'COMPLETED', child: Text('تم')),
                      DropdownMenuItem(value: 'CANCELLED', child: Text('ملغي')),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => status = v);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: () {
                  if (descCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );

    if (ok == true) {
      final payload = {
        'description': descCtrl.text.trim(),
        'appointmentDate': dateCtrl.text.trim(),
        'appointmentTime': timeCtrl.text.trim(),
        'location': locCtrl.text.trim(),
        'status': status,
        if (caseId != null) 'caseId': caseId,
      };
      if (existing == null) {
        await _mutateAndRefresh('POST', '/api/appointments', payload);
      } else {
        await _mutateAndRefresh('PUT', '/api/appointments/${existing.id}', payload);
      }
    }
  }

  void _openClientDetails(ClientItem client) {
    final linkedCases = _cases.where((c) => c.clientId == client.id).toList();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _navy,
            foregroundColor: Colors.white,
            title: Text(client.fullName),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () {
                  Navigator.pop(context);
                  _showClientDialog(client);
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الهاتف: ${client.phone.isEmpty ? "—" : client.phone}'),
                      const SizedBox(height: 6),
                      Text('البريد: ${client.email.isEmpty ? "—" : client.email}'),
                      const SizedBox(height: 6),
                      Text('العنوان: ${client.address.isEmpty ? "—" : client.address}'),
                      if (client.notes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text('ملاحظات: ${client.notes}'),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'القضايا المرتبطة (${linkedCases.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _navy),
              ),
              const SizedBox(height: 8),
              ...linkedCases.map((c) => Card(
                    child: ListTile(
                      title: Text(c.title),
                      subtitle: Text('${c.caseNumber} · ${caseStatusArabic(c.status)}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openCaseDetails(c),
                    ),
                  )),
            ],
          ),
        ),
      ),
    ));
  }

  void _openCaseDetails(CaseItem lc) {
    final linkedAppts = _appointments.where((a) => a.caseId == lc.id).toList();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _navy,
            foregroundColor: Colors.white,
            title: Text('قضية ${lc.caseNumber}'),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () {
                  Navigator.pop(context);
                  _showCaseDialog(lc);
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lc.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _navy)),
                      const SizedBox(height: 8),
                      Text('الحالة: ${caseStatusArabic(lc.status)}'),
                      Text('الموكل: ${lc.clientName ?? "—"}'),
                      Text('المحكمة: ${lc.courtName.isEmpty ? "—" : lc.courtName}'),
                      Text('الجلسة القادمة: ${lc.nextHearingDate ?? "—"}'),
                      if (lc.description.isNotEmpty) Text('التفاصيل: ${lc.description}'),
                      if (lc.notes.isNotEmpty) Text('ملاحظات: ${lc.notes}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'المواعيد المرتبطة (${linkedAppts.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _navy),
              ),
              const SizedBox(height: 8),
              ...linkedAppts.map((a) => Card(
                    child: ListTile(
                      title: Text(a.description),
                      subtitle: Text('${a.appointmentDate} · ${a.appointmentTime}'),
                    ),
                  )),
            ],
          ),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final alerts = _computeAlerts();
    final unread = alerts.where((a) => !a.read).length;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        title: Text(widget.profile.officeName ?? 'إدارة مكتب المحاماة'),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: _openNotificationsSheet,
              ),
              if (unread > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: _gold,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(color: _navy, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAll,
          ),
        ],
      ),
      floatingActionButton: _tabIndex >= 1 && _tabIndex <= 3
          ? FloatingActionButton(
              backgroundColor: _navy,
              foregroundColor: Colors.white,
              onPressed: () {
                if (_tabIndex == 1) _showClientDialog();
                if (_tabIndex == 2) _showCaseDialog();
                if (_tabIndex == 3) _showAppointmentDialog();
              },
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          if (_fromCache || _pendingOps > 0)
            Container(
              width: double.infinity,
              color: _gold.withValues(alpha: 0.2),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off, size: 18, color: _navy),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _pendingOps > 0
                          ? 'يوجد $_pendingOps عملية بانتظار المزامنة مع الخادم'
                          : 'تعرض آخر بيانات محفوظة محليًا (بدون اتصال)',
                      style: const TextStyle(fontSize: 12, color: _navy),
                    ),
                  ),
                  TextButton(onPressed: _loadAll, child: const Text('مزامنة')),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : IndexedStack(
                    index: _tabIndex,
                    children: [
                      _buildHomeTab(alerts),
                      _buildClientsTab(),
                      _buildCasesTab(),
                      _buildAppointmentsTab(),
                      _buildSettingsTab(),
                    ],
                  ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'العملاء'),
          NavigationDestination(icon: Icon(Icons.gavel_outlined), label: 'القضايا'),
          NavigationDestination(icon: Icon(Icons.calendar_today_outlined), label: 'المواعيد'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'الإعدادات'),
        ],
      ),
    );
  }

  Widget _buildHomeTab(List<AppAlertItem> alerts) {
    final activeCases = _cases.where((c) => c.status.toUpperCase() != 'CLOSED').length;
    final upcomingAppts = _appointments.where((a) => a.status.toUpperCase() == 'SCHEDULED').length;

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'مرحبًا ${widget.profile.fullName}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _navy),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _statCard('قضايا جارية', activeCases, Icons.gavel),
              const SizedBox(width: 10),
              _statCard('عملاء', _clients.length, Icons.people),
              const SizedBox(width: 10),
              _statCard('مواعيد', upcomingAppts, Icons.event_available),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'التذكيرات القادمة',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _navy),
          ),
          const SizedBox(height: 8),
          if (alerts.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('لا توجد جلسات أو مواعيد مستحقة خلال الفترة المحددة'),
              ),
            )
          else
            ...alerts.take(5).map((a) => Card(
                  child: ListTile(
                    leading: Icon(a.kind == 'hearing' ? Icons.gavel : Icons.event, color: _navy),
                    title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${a.whenText}\n${a.subtitle}'),
                    isThreeLine: true,
                    onTap: _openNotificationsSheet,
                  ),
                )),
        ],
      ),
    );
  }

  Widget _statCard(String label, int value, IconData icon) {
    return Expanded(
      child: Card(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: _gold),
              const SizedBox(height: 6),
              Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _navy)),
              Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7785))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClientsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _clients.length,
        itemBuilder: (_, i) {
          final c = _clients[i];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _navy.withValues(alpha: 0.1),
                child: Text(c.fullName.isNotEmpty ? c.fullName[0] : '؟', style: const TextStyle(color: _navy)),
              ),
              title: Text(c.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text([c.phone, c.address].where((s) => s.isNotEmpty).join(' · ')),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFD64545)),
                onPressed: () => _mutateAndRefresh('DELETE', '/api/clients/${c.id}'),
              ),
              onTap: () => _openClientDetails(c),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCasesTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _cases.length,
        itemBuilder: (_, i) {
          final lc = _cases[i];
          return Card(
            child: ListTile(
              title: Text(lc.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${lc.caseNumber} · ${caseStatusArabic(lc.status)} · ${lc.clientName ?? ""}',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFD64545)),
                onPressed: () => _mutateAndRefresh('DELETE', '/api/cases/${lc.id}'),
              ),
              onTap: () => _openCaseDetails(lc),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppointmentsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _appointments.length,
        itemBuilder: (_, i) {
          final a = _appointments[i];
          return Card(
            child: ListTile(
              title: Text(a.description, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${a.appointmentDate} · ${a.appointmentTime} · ${appointmentStatusArabic(a.status)}',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFD64545)),
                onPressed: () => _mutateAndRefresh('DELETE', '/api/appointments/${a.id}'),
              ),
              onTap: () => _showAppointmentDialog(a),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSettingsTab() {
    final nameCtrl = TextEditingController(text: widget.profile.fullName);
    final officeCtrl = TextEditingController(text: widget.profile.officeName ?? '');
    final phoneCtrl = TextEditingController(text: widget.profile.phone);
    final addrCtrl = TextEditingController(text: widget.profile.address ?? '');
    final urlCtrl = TextEditingController(text: ApiConfig.baseUrl);
    bool apptAlerts = widget.profile.appointmentAlerts;
    bool caseAlerts = widget.profile.caseAlerts;
    int daysAhead = widget.profile.reminderDaysAhead;

    return StatefulBuilder(
      builder: (ctx, setTabState) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('بيانات المكتب', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _navy)),
                  const SizedBox(height: 10),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
                  TextField(controller: officeCtrl, decoration: const InputDecoration(labelText: 'اسم المكتب')),
                  TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'الهاتف')),
                  TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'العنوان')),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('تذكيرات المواعيد'),
                    value: apptAlerts,
                    onChanged: (v) => setTabState(() => apptAlerts = v),
                  ),
                  SwitchListTile(
                    title: const Text('تنبيهات جلسات القضايا'),
                    value: caseAlerts,
                    onChanged: (v) => setTabState(() => caseAlerts = v),
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: [3, 7, 14, 21, 30].contains(daysAhead) ? daysAhead : 14,
                    decoration: const InputDecoration(labelText: 'مدة التذكير قبل الجلسة'),
                    items: const [
                      DropdownMenuItem(value: 3, child: Text('3 أيام')),
                      DropdownMenuItem(value: 7, child: Text('7 أيام')),
                      DropdownMenuItem(value: 14, child: Text('14 يومًا')),
                      DropdownMenuItem(value: 21, child: Text('21 يومًا')),
                      DropdownMenuItem(value: 30, child: Text('30 يومًا')),
                    ],
                    onChanged: (v) {
                      if (v != null) setTabState(() => daysAhead = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlCtrl,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'Spring Boot Server URL'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _navy,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: () async {
                      await ApiConfig.setBaseUrl(urlCtrl.text);
                      try {
                        final updated = await ApiService.updateMe({
                          'fullName': nameCtrl.text.trim(),
                          'officeName': officeCtrl.text.trim(),
                          'phone': phoneCtrl.text.trim(),
                          'address': addrCtrl.text.trim(),
                          'appointmentAlerts': apptAlerts,
                          'caseAlerts': caseAlerts,
                          'reminderDaysAhead': daysAhead,
                        });
                        widget.onProfileUpdated(updated);
                        _showToast('تم حفظ الإعدادات في PostgreSQL');
                      } catch (e) {
                        _showToast(e.toString());
                      }
                    },
                    child: const Text('حفظ الإعدادات'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFD64545),
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: () async {
              await ApiService.clearSession();
              widget.onLogout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
  }
}
