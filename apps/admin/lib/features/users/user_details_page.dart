import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class UserDetailsPage extends ConsumerStatefulWidget {
  final AppUser user;

  const UserDetailsPage({super.key, required this.user});

  @override
  ConsumerState<UserDetailsPage> createState() => _UserDetailsPageState();
}

class _UserDetailsPageState extends ConsumerState<UserDetailsPage> {
  late bool isActive;
  late String subRole;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    isActive = widget.user.isActive;
    subRole = widget.user.subRole;
  }

  Future<void> _updateUser() async {
    setState(() => isLoading = true);
    try {
      await ref.read(adminRepositoryProvider).updateUserProfile(
        userId: widget.user.id,
        isActive: isActive,
        subRole: subRole,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account updated successfully.'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true); // true indicates a refresh is needed
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  List<DropdownMenuItem<String>> _getSubRoleItems() {
    if (widget.user.role == 'student') {
      return const [
        DropdownMenuItem(value: 'none', child: Text('Regular Student')),
        DropdownMenuItem(value: 'cr', child: Text('Class Representative (CR)')),
      ];
    } else if (widget.user.role == 'teacher') {
      return const [
        DropdownMenuItem(value: 'none', child: Text('Unassigned')),
        DropdownMenuItem(value: 'teaching', child: Text('Teaching Staff')),
        DropdownMenuItem(value: 'non_teaching', child: Text('Non-Teaching Staff')),
        DropdownMenuItem(value: 'hod', child: Text('Head of Department (HOD)')),
      ];
    }
    return const [DropdownMenuItem(value: 'none', child: Text('None'))];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Account Details', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Hero(
                tag: 'avatar_${widget.user.id}',
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: AppTheme.adminPrimary.withOpacity(0.1),
                  child: Text(
                    widget.user.fullName[0].toUpperCase(),
                    style: const TextStyle(fontSize: 40, color: AppTheme.adminPrimary, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Column(
                children: [
                  Text(widget.user.fullName, style: AppTheme.displayLarge.copyWith(color: Colors.black, fontSize: 24)),
                  const SizedBox(height: 4),
                  Text(widget.user.email, style: const TextStyle(color: Colors.grey, fontSize: 16)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.adminSecondary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.user.role.toUpperCase(),
                      style: const TextStyle(color: AppTheme.adminSecondary, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Text('Access Controls', style: AppTheme.titleLarge.copyWith(color: AppTheme.adminPrimary)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Account Active', style: TextStyle(color: isActive ? Colors.green : Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          const Text('Toggle to suspend or grant access.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                      Switch(
                        value: isActive,
                        activeColor: Colors.green,
                        onChanged: (v) => setState(() => isActive = v),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Sub-Role Assignment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: subRole,
                        items: _getSubRoleItems(),
                        onChanged: widget.user.role == 'admin' ? null : (v) => setState(() => subRole = v!),
                        decoration: AppTheme.inputDecoration(AppTheme.adminPrimary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            GradientButton(
              onPressed: isLoading ? () {} : _updateUser,
              text: 'Save Changes',
              gradient: AppTheme.adminGradient,
              isLoading: isLoading,
            ),
          ],
        ),
      ),
    );
  }
}
