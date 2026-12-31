import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const RailwaySubstationApp());
}

class RailwaySubstationApp extends StatelessWidget {
  const RailwaySubstationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Railway Substation Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D2C54), // Railway Deep Blue
          primary: const Color(0xFF0D2C54),
          secondary: const Color(0xFFFF8C00), // Safety Orange
          surface: const Color(0xFFF4F6F9),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D2C54),
          foregroundColor: Colors.white,
          elevation: 2,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ==========================================
// 1. AUTH GATE (Login / Create Account + 4-Digit PIN)
// ==========================================
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _hasAccounts = false;
  bool _loading = true;
  bool _showCreate = false;
  List> _accounts = [];

  final _nameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  String _designation = 'Technician';

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('accounts_list');
    if (raw != null) {
      final list = List>.from(jsonDecode(raw));
      setState(() {
        _accounts = list;
        _hasAccounts = list.isNotEmpty;
        _showCreate = list.isEmpty;
        _loading = false;
      });
    } else {
      setState(() {
        _hasAccounts = false;
        _showCreate = true;
        _loading = false;
      });
    }
  }

  Future<void> _createAccount() async {
    final name = _nameCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    if (name.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Name and Password')),
      );
      return;
    }

    // Generate random 4-digit PIN
    final pin = (1000 + Random().nextInt(9000)).toString();
    final newUser = {
      'name': name,
      'designation': _designation,
      'password': pass,
      'pin': pin,
      'createdAt': DateTime.now().toIso8601String(),
    };

    _accounts.add(newUser);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accounts_list', jsonEncode(_accounts));

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Account Created!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Welcome, $name ($_designation)'),
            const SizedBox(height: 12),
            const Text('Your 4-Digit Quick Login PIN is:'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0D2C54),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                pin,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber,
                  letterSpacing: 6,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Save this PIN! You can login directly using this 4-digit code.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => DashboardScreen(currentUser: newUser),
                ),
              );
            },
            child: const Text('Enter Dashboard'),
          ),
        ],
      ),
    );
  }

  void _loginWithPin() {
    final pin = _pinCtrl.text.trim();
    if (pin.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid 4-digit PIN')),
      );
      return;
    }

    final match = _accounts.cast?>().firstWhere(
      (u) => u?['pin'] == pin,
      orElse: () => null,
    );

    if (match == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid 4-Digit PIN!')),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DashboardScreen(currentUser: match),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D2C54),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.train, size: 56, color: Color(0xFF0D2C54)),
                    const SizedBox(height: 8),
                    const Text(
                      'Railway Substation',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      'Daily Operations & Maintenance',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    if (_showCreate) ...[
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _designation,
                        decoration: const InputDecoration(
                          labelText: 'Designation',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.badge),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Supervisor', child: Text('Supervisor (Priority Access)')),
                          DropdownMenuItem(value: 'Technician', child: Text('Technician')),
                        ],
                        onChanged: (v) => setState(() => _designation = v ?? 'Technician'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF8C00),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _createAccount,
                          child: const Text('CREATE ACCOUNT', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: _pinCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 24, letterSpacing: 12, fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          labelText: 'Enter 4-Digit Login PIN',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0D2C54),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _loginWithPin,
                          child: const Text('LOGIN WITH PIN', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (_hasAccounts)
                      TextButton(
                        onPressed: () => setState(() => _showCreate = !_showCreate),
                        child: Text(_showCreate ? 'Already have a PIN? Login' : 'Create New Account'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 2. DASHBOARD SCREEN
// ==========================================
class DashboardScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser;
  const DashboardScreen({super.key, required this.currentUser});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAttendancePopup());
  }

  Future<void> _checkAttendancePopup() async {
    final createdStr = widget.currentUser['createdAt'];
    if (createdStr == null) return;
    final createdTime = DateTime.tryParse(createdStr);
    if (createdTime == null) return;

    final diffHours = DateTime.now().difference(createdTime).inMinutes / 60.0;
    if (diffHours < 2.0) return; // Only show popup after 2 hours of account creation

    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final raw = prefs.getString('attendance_records');
    final records = raw != null ? List>.from(jsonDecode(raw)) : [];
    final alreadyMarked = records.any(
      (r) => r['date'] == today && r['name'] == widget.currentUser['name'],
    );

    if (!alreadyMarked && mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Daily Attendance Reminder'),
          content: const Text('Please mark your attendance for today.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Later')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AttendanceScreen(currentUser: widget.currentUser)),
                );
              },
              child: const Text('Mark Attendance'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSupervisor = widget.currentUser['designation'] == 'Supervisor';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Substation Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AuthGate()),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: const Color(0xFF0D2C54),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isSupervisor ? Colors.amber : Colors.lightBlueAccent,
                  child: Icon(isSupervisor ? Icons.admin_panel_settings : Icons.engineering, color: Colors.black),
                ),
                title: Text(
                  widget.currentUser['name'],
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                ),
                subtitle: Text(
                  '${widget.currentUser['designation']} • PIN: ${widget.currentUser['pin']}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  _menuCard(
                    'Day Duty',
                    Icons.calendar_today,
                    Colors.blue.shade700,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => DayDutyScreen(isSupervisor: isSupervisor))),
                  ),
                  _menuCard(
                    'Attendance',
                    Icons.fact_check,
                    Colors.green.shade700,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => AttendanceScreen(currentUser: widget.currentUser))),
                  ),
                  _menuCard(
                    'BDV Calculator',
                    Icons.electric_bolt,
                    Colors.orange.shade800,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BdvCalculatorScreen())),
                  ),
                  _menuCard(
                    'Equipment Status',
                    Icons.electrical_services,
                    Colors.purple.shade700,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EquipmentStatusScreen())),
                  ),
                  _menuCard(
                    'Daily Notes',
                    Icons.note_alt,
                    Colors.teal.shade700,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotesScreen())),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Card(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(radius: 28, backgroundColor: color.withValues(alpha: 0.15), child: Icon(icon, size: 32, color: color)),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 3. DAY DUTY SCREEN
// ==========================================
class DayDutyScreen extends StatefulWidget {
  final bool isSupervisor;
  const DayDutyScreen({super.key, required this.isSupervisor});

  @override
  State<DayDutyScreen> createState() => _DayDutyScreenState();
}

class _DayDutyScreenState extends State<DayDutyScreen> {
  List> _duties = [];

  @override
  void initState() {
    super.initState();
    _loadDuties();
  }

  Future<void> _loadDuties() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('day_duties');
    if (raw != null) {
      setState(() => _duties = List>.from(jsonDecode(raw)));
    }
  }

  Future<void> _addDuty() async {
    final taskCtrl = TextEditingController();
    final shiftCtrl = TextEditingController(text: 'Day Shift');
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Update Day Duty'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: shiftCtrl, decoration: const InputDecoration(labelText: 'Shift')),
            TextField(controller: taskCtrl, decoration: const InputDecoration(labelText: 'Duty / Task Details'), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (taskCtrl.text.trim().isEmpty) return;
              _duties.insert(0, {'date': dateStr, 'shift': shiftCtrl.text.trim(), 'task': taskCtrl.text.trim()});
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('day_duties', jsonEncode(_duties));
              if (mounted) {
                setState(() {});
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Day Duty Schedule')),
      floatingActionButton: widget.isSupervisor
          ? FloatingActionButton.extended(onPressed: _addDuty, icon: const Icon(Icons.add), label: const Text('Add Duty'))
          : null,
      body: _duties.isEmpty
          ? const Center(child: Text('No duties updated yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _duties.length,
              itemBuilder: (_, i) => Card(
                child: ListTile(
                  leading: const Icon(Icons.assignment, color: Color(0xFF0D2C54)),
                  title: Text(_duties[i]['task']),
                  subtitle: Text('${_duties[i]['date']} • ${_duties[i]['shift']}'),
                ),
              ),
            ),
    );
  }
}

// ==========================================
// 4. ATTENDANCE SCREEN
// ==========================================
class AttendanceScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser;
  const AttendanceScreen({super.key, required this.currentUser});

  @override
  State<AttendanceScreen> c
