import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../utils/app_router.dart';

class AdminShell extends StatefulWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  bool _isSidebarCollapsed = false;

  final List<_NavItem> _navItems = [
    _NavItem(icon: LucideIcons.layoutDashboard, label: '대시보드', route: AppRoutes.dashboard),
    _NavItem(icon: LucideIcons.fileEdit, label: '콘텐츠 편집기', route: AppRoutes.contentEditor),
    _NavItem(icon: LucideIcons.clipboardList, label: '게시판 관리', route: AppRoutes.boards),
    _NavItem(icon: LucideIcons.bot, label: '챗봇 설정', route: AppRoutes.chatbot),
  ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          if (!isMobile)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              width: _isSidebarCollapsed ? 70 : 240,
              child: _Sidebar(
                collapsed: _isSidebarCollapsed,
                navItems: _navItems,
                onToggle: () => setState(() => _isSidebarCollapsed = !_isSidebarCollapsed),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                _TopBar(isMobile: isMobile, navItems: _navItems),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isMobile ? _MobileNavBar(navItems: _navItems) : null,
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String route;
  const _NavItem({required this.icon, required this.label, required this.route});
}

class _Sidebar extends StatelessWidget {
  final bool collapsed;
  final List<_NavItem> navItems;
  final VoidCallback onToggle;

  const _Sidebar({
    required this.collapsed,
    required this.navItems,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final currentLocation = GoRouterState.of(context).matchedLocation;

    return Container(
      color: AppColors.sidebarBg,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: navItems.map((item) {
                  final isActive = currentLocation == item.route ||
                      (item.route != AppRoutes.dashboard && currentLocation.startsWith(item.route));
                  return _SidebarTile(
                    item: item,
                    isActive: isActive,
                    collapsed: collapsed,
                  );
                }).toList(),
              ),
            ),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(LucideIcons.cpu, color: Colors.white, size: 20),
          ),
          if (!collapsed) ...[
            const SizedBox(width: 10),
            const Text(
              'NextHome',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (!collapsed) const Spacer(),
          if (!collapsed)
            GestureDetector(
              onTap: onToggle,
              child: Icon(LucideIcons.panelLeftClose,
                  color: AppColors.sidebarText, size: 20),
            ),
          if (collapsed)
            const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFF2D3748), width: 1)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(LucideIcons.user, color: AppColors.primary, size: 18),
          ),
          if (!collapsed) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('관리자', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text('admin@nexthome.io', style: TextStyle(color: AppColors.sidebarText, fontSize: 11)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => context.go(AppRoutes.login),
              child: Icon(LucideIcons.logOut, color: AppColors.sidebarText, size: 18),
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final bool collapsed;

  const _SidebarTile({
    required this.item,
    required this.isActive,
    required this.collapsed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go(item.route),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? AppColors.sidebarActive.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? AppColors.sidebarActive.withOpacity(0.3) : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(
              item.icon,
              color: isActive ? AppColors.primary : AppColors.sidebarText,
              size: 20,
            ),
            if (!collapsed) ...[
              const SizedBox(width: 12),
              Text(
                item.label,
                style: TextStyle(
                  color: isActive ? Colors.white : AppColors.sidebarText,
                  fontSize: 14,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final bool isMobile;
  final List<_NavItem> navItems;

  const _TopBar({required this.isMobile, required this.navItems});

  @override
  Widget build(BuildContext context) {
    final currentLocation = GoRouterState.of(context).matchedLocation;
    final currentItem = navItems.firstWhere(
      (item) => currentLocation == item.route || (item.route != '/' && currentLocation.startsWith(item.route)),
      orElse: () => navItems.first,
    );

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (isMobile)
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(LucideIcons.menu),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Text(
            currentItem.label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textMain,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.successLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  '배포 완료',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          const CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primaryLight,
            child: Icon(LucideIcons.user, color: AppColors.primary, size: 18),
          ),
        ],
      ),
    );
  }
}

class _MobileNavBar extends StatelessWidget {
  final List<_NavItem> navItems;
  const _MobileNavBar({required this.navItems});

  @override
  Widget build(BuildContext context) {
    final currentLocation = GoRouterState.of(context).matchedLocation;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.sidebarBg,
        border: Border(top: BorderSide(color: Color(0xFF2D3748))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: navItems.map((item) {
            final isActive = currentLocation == item.route ||
                (item.route != AppRoutes.dashboard && currentLocation.startsWith(item.route));
            return Expanded(
              child: GestureDetector(
                onTap: () => context.go(item.route),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        color: isActive ? AppColors.primary : AppColors.sidebarText,
                        size: 22,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label.length > 4 ? item.label.substring(0, 4) : item.label,
                        style: TextStyle(
                          fontSize: 10,
                          color: isActive ? AppColors.primary : AppColors.sidebarText,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
