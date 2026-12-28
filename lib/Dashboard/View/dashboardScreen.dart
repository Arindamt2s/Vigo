import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vigo/API/loginReposiratory.dart';
import 'package:vigo/Dashboard/ViewModel/dashboard_bloc.dart';
import 'package:vigo/Inspections/Food/View/foodPermitListScreen.dart';
import 'package:vigo/Inspections/Food/View/incompleteInspectionsScreen.dart';
import 'package:vigo/inspectionType.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onLogout});

  /// Runs instead of the normal logout. Usually you can leave this empty.
  final VoidCallback? onLogout;

  static const _background = Color(0xFFF5F7FA);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Opening the dashboard loads the saved data, then calls the API.
  final _bloc = DashboardBloc()..add(const DashboardStarted());

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _showMessage(BuildContext context, DashboardState state) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(state.message!)));
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text(
          'Are you sure you want to logout?\n\n'
          'Incomplete inspections stay on this device and show again when '
          'you log in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _logout();
  }

  /// Deletes the saved token, user and permits, then opens the login screen.
  Future<void> _logout() async {
    final onLogout = widget.onLogout;
    if (onLogout != null) {
      onLogout();
      return;
    }

    try {
      await const LoginRepository().logout();
    } catch (e) {
      debugPrint('Logout error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not logout. Please try again.')),
      );
      return;
    }
    if (!mounted) return;
    // '/' is the login screen in main.dart.
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  void _openInspections(BuildContext context, InspectionStatus status) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => switch (status) {
          InspectionStatus.newInspection => const FoodPermitListScreen(),
          InspectionStatus.incomplete => const IncompleteInspectionsScreen(),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DashboardBloc, DashboardState>(
      bloc: _bloc,
      listenWhen: (previous, current) => current.message != null,
      listener: _showMessage,
      builder: _buildScreen,
    );
  }

  Widget _buildScreen(BuildContext context, DashboardState state) {
    return Scaffold(
      backgroundColor: DashboardScreen._background,
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: state.syncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      semanticsLabel: 'Syncing',
                    ),
                  )
                : const Icon(Icons.sync),
            tooltip: 'Sync',
            onPressed: state.syncing
                ? null
                : () => _bloc.add(const DashboardSyncPressed()),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            // Off while syncing, so no permits are saved after the logout.
            onPressed: state.syncing ? null : () => _confirmLogout(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _WelcomeBox(name: state.userName),
            if (state.syncing) _SyncProgress(state: state),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  for (final type in InspectionType.all)
                    _InspectionCard(
                      type: type,
                      subtitle: '${state.foodPermitCount} permits',
                      onSelected: (status) =>
                          _openInspections(context, status),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeBox extends StatelessWidget {
  const _WelcomeBox({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    // "Developer" gives D, "First Last" gives FL.
    final initials = name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
    final today =
        MaterialLocalizations.of(context).formatFullDate(DateTime.now());

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1565C0),
            child: initials.isEmpty
                ? const Icon(Icons.person, size: 30)
                : Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name.isNotEmpty) ...[
                  const Text(
                    'Welcome,',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  name.isEmpty ? 'Welcome' : name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          today,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows what is downloading now, for example "Food codes, 5 of 6".
class _SyncProgress extends StatelessWidget {
  const _SyncProgress({required this.state});

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    const total = DashboardState.syncStepCount;
    const color = Color(0xFF1565C0);
    final step = state.syncStep;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.cloud_download_outlined, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Syncing ${state.syncName}...',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '$step of $total',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: step / total,
            minHeight: 6,
            color: color,
            backgroundColor: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
    );
  }
}

class _InspectionCard extends StatelessWidget {
  const _InspectionCard({
    required this.type,
    required this.subtitle,
    required this.onSelected,
  });

  final InspectionType type;
  final String subtitle;
  final ValueChanged<InspectionStatus> onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey<String>(type.title),
        shape: const Border(),
        iconColor: Colors.blue.shade700,
        textColor: Colors.black87,
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade50,
          child: Icon(type.icon, color: Colors.blue.shade700),
        ),
        title: Text(
          type.title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
        ),
        children: [
          for (final status in InspectionStatus.values)
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: ListTile(
                leading:
                    Icon(status.icon, size: 22, color: Colors.grey.shade700),
                title: Text(
                  status.label,
                  style: const TextStyle(fontSize: 15),
                ),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => onSelected(status),
              ),
            ),
        ],
      ),
    );
  }
}