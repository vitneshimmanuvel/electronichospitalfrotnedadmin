import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

String getBackendUrl() {
  return 'https://electronichospitalbackedn.vercel.app';
}

void main() {
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Electronic Hospital - Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F172A), background: const Color(0xFFF1F5F9)),
        useMaterial3: true,
        fontFamily: 'Inter',
      ),
      home: const AdminMainLayout(),
    );
  }
}

class AdminMainLayout extends StatefulWidget {
  const AdminMainLayout({super.key});

  @override
  State<AdminMainLayout> createState() => _AdminMainLayoutState();
}

class _AdminMainLayoutState extends State<AdminMainLayout> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const AllRequestsScreen(),
    const AdminSettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Console', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_none), onPressed: () {}),
          const CircleAvatar(radius: 16, backgroundColor: Color(0xFF0F172A), child: Icon(Icons.admin_panel_settings, color: Colors.white, size: 18)),
          const SizedBox(width: 16),
        ],
      ),
      drawer: const _AdminSidebar(),
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        backgroundColor: Colors.white,
        elevation: 10,
        indicatorColor: const Color(0xFF0F172A).withOpacity(0.1),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt), label: 'Requests'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  const _AdminSidebar();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF0F172A)),
            accountName: const Text("Super Admin", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            accountEmail: const Text("admin@electronichospital.com"),
            currentAccountPicture: const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.admin_panel_settings, size: 40, color: Color(0xFF0F172A))),
          ),
          ListTile(
            leading: const Icon(Icons.people_alt), 
            title: const Text('Manage Users'), 
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const UsersScreen()));
            }
          ),
          ListTile(leading: const Icon(Icons.hardware), title: const Text('Manage Technicians'), onTap: () => Navigator.pop(context)),
          ListTile(leading: const Icon(Icons.inventory_2_outlined), title: const Text('Inventory & Parts'), onTap: () => Navigator.pop(context)),
          const Divider(),
          ListTile(leading: const Icon(Icons.logout, color: Colors.red), title: const Text('Secure Log Out', style: TextStyle(color: Colors.red)), onTap: () => Navigator.pop(context)),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _activeCount = 0;
  int _pendingCount = 0;
  List<dynamic> _recentOrders = [];

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  void _fetchStats() async {
    try {
      final res = await http.get(Uri.parse('${getBackendUrl()}/api/admin/requests'));
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        setState(() {
          _activeCount = data.length;
          _pendingCount = data.where((r) => r['status'] == 'Pending Assignment').length;
          _recentOrders = data.take(3).toList();
        });
      }
    } catch (e) {
      debugPrint("Error fetching admin stats: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _StatCard(title: 'Active Repairs', value: '$_activeCount', icon: Icons.build, color: Colors.blue)),
              const SizedBox(width: 16),
              Expanded(child: _StatCard(title: 'Pending Action', value: '$_pendingCount', icon: Icons.pending_actions, color: Colors.orange)),
            ],
          ),
          const SizedBox(height: 32),
          const Text('Urgent Attention', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (_recentOrders.isEmpty)
             const Text("No recent orders...", style: TextStyle(color: Colors.grey))
          else
            ..._recentOrders.map((o) => _AdminOrderCard(
              id: 'REQ-010${o['id']}',
              customerName: o['customername'] ?? o['customerName'] ?? 'Customer',
              deviceType: o['devicetype'] ?? o['deviceType'] ?? 'Device',
              issue: o['issue'] ?? 'Unknown Issue',
              status: o['status'] ?? 'Unknown',
              statusColor: o['status'] == 'Pending Assignment' ? Colors.orange : Colors.blue,
              timeAgo: 'Recently',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(order: o))).then((_) => _fetchStats());
              },
            )),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title, value;
  final IconData icon;
  final MaterialColor color;
  const _StatCard({required this.title, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 24)),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class AllRequestsScreen extends StatefulWidget {
  const AllRequestsScreen({super.key});

  @override
  State<AllRequestsScreen> createState() => _AllRequestsScreenState();
}

class _AllRequestsScreenState extends State<AllRequestsScreen> {
  List<dynamic> _orders = [];
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() => _isLoading = true);
    try {
      final res = await http.get(Uri.parse('${getBackendUrl()}/api/admin/requests'));
      if (res.statusCode == 200) {
        setState(() {
          _orders = jsonDecode(res.body);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    List<dynamic> getFiltered() {
      if (_searchQuery.isEmpty) return _orders;
      return _orders.where((o) {
        final q = _searchQuery.toLowerCase();
        final c = (o['customername'] ?? o['customerName'] ?? '').toString().toLowerCase();
        final i = (o['issue'] ?? '').toString().toLowerCase();
        final s = (o['status'] ?? '').toString().toLowerCase();
        return c.contains(q) || i.contains(q) || s.contains(q);
      }).toList();
    }

    final filteredOrders = getFiltered();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(24.0).copyWith(bottom: 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search by Customer, Issue, or Status...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _fetchRequests,
                  tooltip: 'Refresh Requests',
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : filteredOrders.isEmpty
              ? const Center(child: Text("No Requests Found."))
              : RefreshIndicator(
                  onRefresh: _fetchRequests,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(24.0),
                    itemCount: filteredOrders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final o = filteredOrders[index];
                      final idFormatted = 'REQ-010${o['id']}';
                      final status = o['status'] ?? 'Unknown';
                      final isPending = status == 'Pending Assignment';

                      return _AdminOrderCard(
                        id: idFormatted, 
                        customerName: o['customername'] ?? o['customerName'] ?? 'Customer',
                        deviceType: o['devicetype'] ?? o['deviceType'] ?? 'Device', 
                        issue: o['issue'] ?? 'Issue', 
                        status: status, 
                        statusColor: isPending ? Colors.orange : (status.toLowerCase().contains('decline') ? Colors.red : Colors.blue), 
                        timeAgo: 'Recently',
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(order: o))).then((_) => _fetchRequests());
                        },
                      );
                    },
                  ),
                ),
        )
      ],
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  final String id, customerName, deviceType, issue, status, timeAgo;
  final MaterialColor statusColor;
  final VoidCallback onTap;

  const _AdminOrderCard({
    required this.id, required this.customerName, required this.deviceType, 
    required this.issue, required this.status, required this.statusColor, 
    required this.timeAgo, required this.onTap
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.black.withOpacity(0.05)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
                  child: Icon(Icons.devices, color: const Color(0xFF0F172A)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(customerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('$id • $timeAgo', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: statusColor.shade50, borderRadius: BorderRadius.circular(20)),
                  child: Text(status, style: TextStyle(color: statusColor.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class OrderDetailScreen extends StatefulWidget {
  final dynamic order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool _isUpdating = false;
  final TextEditingController _adminMsgCtrl = TextEditingController();

  @override
  void dispose() {
    _adminMsgCtrl.dispose();
    super.dispose();
  }

  void _updateStatus(String newStatus) async {
    setState(() => _isUpdating = true);
    try {
      final res = await http.put(
        Uri.parse('${getBackendUrl()}/api/admin/requests/${widget.order['id']}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'status': newStatus,
          'adminMessage': _adminMsgCtrl.text.trim()
        }),
      );
      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Status manually updated to: $newStatus')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to update status')));
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final photoUrl = o['photourl'] ?? o['photoUrl'];
    final issue = o['issue'] ?? 'Unknown Issue';
    final customer = o['customername'] ?? o['customerName'] ?? 'Unknown';
    final deviceType = o['devicetype'] ?? o['deviceType'] ?? 'Unknown';
    final status = o['status'] ?? 'Pending';
    final customerPhone = o['customerPhone'] ?? o['customerphone'] ?? 'No phone provided';
    final customerAddress = o['customerAddress'] ?? o['customeraddress'];

    return Scaffold(
      appBar: AppBar(title: const Text('Order Details')),
      backgroundColor: const Color(0xFFF1F5F9),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Customer Information', style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
                  Text(customer, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Row(children: [const Icon(Icons.phone, size: 16, color: Colors.grey), const SizedBox(width: 8), Text(customerPhone, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey))]),
                  if (customerAddress != null && customerAddress.toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(children: [const Icon(Icons.location_on, size: 16, color: Colors.grey), const SizedBox(width: 8), Expanded(child: Text(customerAddress, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)))]),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Device Details & Cloudinary Photo', style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 16),
                  Row(children: [const Text('Device Type: '), Expanded(child: Text(deviceType, style: const TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right))]),
                  const Divider(height: 24),
                  const Text('Complaint / Issue:', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(issue, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  // CLOUDINARY IMAGE RENDERER
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 200),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16)),
                    child: (photoUrl != null && photoUrl.toString().isNotEmpty)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(photoUrl, fit: BoxFit.cover, 
                            errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.broken_image, size: 48, color: Colors.grey)),
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(child: CircularProgressIndicator());
                            },
                          ),
                        )
                      : const Center(child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.image_not_supported, size: 48, color: Colors.grey),
                            SizedBox(height: 8),
                            Text("No Photo Uploaded", style: TextStyle(color: Colors.grey))
                          ]
                        )),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            if (status == 'Pending Assignment') ...[
              TextField(
                controller: _adminMsgCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Message to Customer (Optional)',
                  hintText: 'e.g. Please bring original box, or We cannot accept this...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      onPressed: _isUpdating ? null : () => _updateStatus('Declined by Admin'),
                      icon: const Icon(Icons.cancel),
                      label: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      onPressed: _isUpdating ? null : () => _updateStatus('Parts Ordered'),
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Accept & Order Parts'),
                    ),
                  ),
                ],
              ),
            ],
            if (status != 'Completed') ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: _isUpdating ? null : () => _showCustomStatusDialog(context),
                  icon: _isUpdating ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.edit),
                  label: const Text('Update Request Status', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCustomStatusDialog(BuildContext context) {
    final statusCtrl = TextEditingController(text: widget.order['status']);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('New Status:'),
            const SizedBox(height: 8),
            TextField(controller: statusCtrl, decoration: const InputDecoration(border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (statusCtrl.text.isNotEmpty) {
                _updateStatus(statusCtrl.text.trim());
              }
            },
            child: const Text('Update'),
          )
        ],
      ),
    );
  }
}

class AdminSettingsScreen extends StatelessWidget {
    const AdminSettingsScreen({super.key});
  
    @override
    Widget build(BuildContext context) {
      return const Center(child: Text("Settings Module Loaded"));
    }
  }

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  List<dynamic> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  void _fetchUsers() async {
    try {
      final res = await http.get(Uri.parse('${getBackendUrl()}/api/admin/users'));
      if (res.statusCode == 200) {
        setState(() {
          _users = jsonDecode(res.body);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching users: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Users')),
      backgroundColor: const Color(0xFFF1F5F9),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView.separated(
            padding: const EdgeInsets.all(24),
            itemCount: _users.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final u = _users[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundImage: (u['profilePhotoUrl'] != null && u['profilePhotoUrl'].toString().isNotEmpty) ? NetworkImage(u['profilePhotoUrl']) as ImageProvider : null,
                      child: (u['profilePhotoUrl'] == null || u['profilePhotoUrl'].toString().isEmpty) ? const Icon(Icons.person) : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u['fullName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text('${u['phone']} • ${u['email']}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                          if (u['address'] != null && u['address'].toString().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(u['address'], style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                          ]
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }
}

