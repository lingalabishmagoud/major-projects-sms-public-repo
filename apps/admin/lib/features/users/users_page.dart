import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'add_user_page.dart';
import 'user_details_page.dart';
import '../shell/admin_shell.dart';

class UsersPage extends ConsumerStatefulWidget {
  const UsersPage({super.key});

  @override
  ConsumerState<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends ConsumerState<UsersPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<AppUser>> _usersFuture;
  RealtimeSubscription? _subscription;
  late final Client _client;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _loadUsers();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final realtime = Realtime(_client);
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.profilesCollection}.documents',
    ]);
    
    _subscription?.stream.listen((event) {
      if (mounted) {
        setState(() {
          _loadUsers();
        });
      }
    });
  }

  void _loadUsers() {
    _usersFuture = ref.read(adminRepositoryProvider).getAllUsers();
  }

  @override
  void dispose() {
    _subscription?.close();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AddUserPage()));
          },
          backgroundColor: AppTheme.adminPrimary,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Add User', style: TextStyle(color: Colors.white)),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: FutureBuilder<List<AppUser>>(
                future: _usersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary));
                  }
                  final users = snapshot.data ?? [];
                  
                  final students = users.where((u) => u.role == 'student').toList();
                  final staff = users.where((u) => u.role == 'teacher').toList();
                  final admins = users.where((u) => u.role == 'admin').toList();

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildUserList(students),
                      _buildUserList(staff),
                      _buildUserList(admins),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.adminPrimary.withOpacity(0.9),
            AppTheme.adminPrimary.withOpacity(0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16, left: 8, right: 16, bottom: 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    } else {
                      final shellState = context.findAncestorStateOfType<AdminShellState>();
                      shellState?.setTab(1);
                    }
                  },
                ),
                const Icon(Icons.people_alt, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Text('USER MANAGEMENT', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.neonCyan,
            indicatorWeight: 3,
            labelColor: AppTheme.neonCyan,
            unselectedLabelColor: Colors.white60,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
            tabs: const [
              Tab(text: 'STUDENTS'),
              Tab(text: 'STAFF'),
              Tab(text: 'ADMINS'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserList(List<AppUser> users) {
    if (users.isEmpty) {
      return const Center(child: Text('No users in this category', style: TextStyle(color: Colors.grey)));
    }
    return ListView.separated(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 120),
      itemCount: users.length,
      separatorBuilder: (c, i) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _buildUserTile(users[index]);
      },
    );
  }

  Widget _buildUserTile(AppUser user) {
    Color roleColor;
    IconData roleIcon;
    
    switch (user.role) {
      case 'admin':
        roleColor = Colors.purple;
        roleIcon = Icons.admin_panel_settings;
        break;
      case 'teacher':
        roleColor = Colors.green;
        roleIcon = Icons.school;
        break;
      default:
        roleColor = Colors.blue;
        roleIcon = Icons.person;
    }

    if (!user.isActive) {
      roleColor = Colors.grey;
    }

    return GestureDetector(
      onTap: () async {
        final didUpdate = await Navigator.push(
          context, 
          MaterialPageRoute(builder: (_) => UserDetailsPage(user: user))
        );
        if (didUpdate == true) {
          setState(() {
            _loadUsers();
          });
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2)),
          ]
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          leading: Hero(
            tag: 'avatar_${user.id}',
            child: CircleAvatar(
              backgroundColor: roleColor.withOpacity(0.1),
              child: Icon(roleIcon, color: roleColor),
            ),
          ),
          title: Text(
            user.fullName, 
            style: TextStyle(
              fontWeight: FontWeight.bold,
              decoration: user.isActive ? null : TextDecoration.lineThrough,
              color: user.isActive ? Colors.black : Colors.grey,
            )
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.email, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
              if (user.subRole != 'none')
                Text(
                  '↳ ${user.subRole.toUpperCase()}', 
                  style: TextStyle(color: AppTheme.adminPrimary, fontSize: 11, fontWeight: FontWeight.bold)
                ),
            ],
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: roleColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              user.isActive ? user.role.toUpperCase() : 'SUSPENDED',
              style: TextStyle(color: roleColor, fontWeight: FontWeight.bold, fontSize: 10),
            ),
          ),
        ),
      ),
    );
  }
}
