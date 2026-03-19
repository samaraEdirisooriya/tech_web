import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_colors.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _loadingStats = true;
  Map<String, dynamic> _stats = {};
  List<dynamic> _activities = [];
  String? _statsError; // shown when API fails

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _loadingStats = true; _statsError = null; });
    try {
      final results = await Future.wait([
        ApiService.instance.getStats(),
        ApiService.instance.getActivity(),
      ]);
      if (mounted) {
        setState(() {
          _stats = results[0] as Map<String, dynamic>;
          _activities = results[1] as List<dynamic>;
          _loadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _loadingStats = false; _statsError = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr = '${now.year}년 ${now.month}월 ${now.day}일';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader('오늘의 현황', dateStr),
              const SizedBox(height: 16),
              _buildStatsGrid(),
              const SizedBox(height: 32),
              _BuildStatusCard(),
              const SizedBox(height: 32),
              _buildQuickActions(context),
              const SizedBox(height: 32),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _ActivityFeedWidget(activities: _activities, loading: _loadingStats)),
                  const SizedBox(width: 20),
                  Expanded(flex: 2, child: _RecentSubmissions()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textMain)),
        const SizedBox(height: 4),
        Text(subtitle,
            style: const TextStyle(fontSize: 14, color: AppColors.textSub)),
      ],
    );
  }

  Widget _buildStatsGrid() {
    final stats = [
      _StatData(
        title: '오늘 방문자',
        value: _loadingStats ? '...' : '${_stats['visitors'] ?? 0}',
        change: '+12.4%',
        isUp: true,
        icon: LucideIcons.users,
        color: AppColors.primary,
        bgColor: AppColors.primaryLight,
      ),
      _StatData(
        title: '신규 문의',
        value: _loadingStats ? '...' : '${_stats['newContacts'] ?? 0}',
        change: '+${_stats['newContacts'] ?? 0}',
        isUp: true,
        icon: LucideIcons.mail,
        color: AppColors.success,
        bgColor: AppColors.successLight,
      ),
      _StatData(
        title: '미처리 A/S',
        value: _loadingStats ? '...' : '${_stats['pendingTickets'] ?? 0}',
        change: '-3',
        isUp: false,
        icon: LucideIcons.wrench,
        color: AppColors.warning,
        bgColor: AppColors.warningLight,
      ),
      _StatData(
        title: 'AI 챗봇 질의',
        value: _loadingStats ? '...' : '${_stats['aiQueries'] ?? 0}',
        change: '+8.1%',
        isUp: true,
        icon: LucideIcons.bot,
        color: const Color(0xFF8B5CF6),
        bgColor: const Color(0xFFEDE9FE),
      ),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final crossAxisCount = constraints.maxWidth > 900 ? 4 : 2;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.7,
        ),
        itemCount: stats.length,
        itemBuilder: (context, i) => _StatCard(data: stats[i]),
      );
    });
  }

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      _ActionData(icon: LucideIcons.fileEdit, label: '콘텐츠 편집', color: AppColors.primary, bgColor: AppColors.primaryLight),
      _ActionData(icon: LucideIcons.bellPlus, label: '공지 등록', color: AppColors.success, bgColor: AppColors.successLight),
      _ActionData(icon: LucideIcons.ticket, label: 'A/S 접수 보기', color: AppColors.warning, bgColor: AppColors.warningLight),
      _ActionData(icon: LucideIcons.barChart2, label: '통계 리포트', color: const Color(0xFF8B5CF6), bgColor: const Color(0xFFEDE9FE)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('빠른 작업',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textMain)),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: actions
                .map((a) => Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _QuickActionChip(data: a),
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _StatData {
  final String title;
  final String value;
  final String change;
  final bool isUp;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _StatData({
    required this.title,
    required this.value,
    required this.change,
    required this.isUp,
    required this.icon,
    required this.color,
    required this.bgColor,
  });
}

class _StatCard extends StatelessWidget {
  final _StatData data;
  const _StatCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20), // approx 0.03
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: data.bgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(data.icon, color: data.color, size: 20),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: data.isUp ? AppColors.successLight : AppColors.errorLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      data.isUp ? LucideIcons.trendingUp : LucideIcons.trendingDown,
                      size: 12,
                      color: data.isUp ? AppColors.success : AppColors.error,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      data.change,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: data.isUp ? AppColors.success : AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data.value,
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.textMain)),
              Text(data.title,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSub)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionData {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  const _ActionData({required this.icon, required this.label, required this.color, required this.bgColor});
}

class _QuickActionChip extends StatelessWidget {
  final _ActionData data;
  const _QuickActionChip({required this.data});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(5), // approx 0.02
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: data.bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(data.icon, color: data.color, size: 18),
            ),
            const SizedBox(width: 10),
            Text(data.label,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain)),
          ],
        ),
      ),
    );
  }
}

class _BuildStatusCard extends StatefulWidget {
  @override
  State<_BuildStatusCard> createState() => _BuildStatusCardState();
}

class _BuildStatusCardState extends State<_BuildStatusCard> {
  String _status = 'success'; // 'building', 'success', 'failed'

  @override
  Widget build(BuildContext context) {
    final statusConfig = {
      'success': _BStatus('배포 완료', '2026-03-18 16:45:23', AppColors.success, AppColors.successLight, LucideIcons.checkCircle2),
      'building': _BStatus('빌드 중...', '빌드가 진행 중입니다', AppColors.warning, AppColors.warningLight, LucideIcons.loader),
      'failed': _BStatus('배포 실패', '빌드에 오류가 발생했습니다', AppColors.error, AppColors.errorLight, LucideIcons.xCircle),
    };
    final s = statusConfig[_status]!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: s.bgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(s.icon, color: s.color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cloudflare Pages 빌드 상태',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSub)),
                const SizedBox(height: 2),
                Text(s.label,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: s.color)),
                Text(s.subtitle,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
              ],
            ),
          ),
          Row(
            children: [
              _statusBtn('성공', 'success'),
              const SizedBox(width: 6),
              _statusBtn('빌드중', 'building'),
              const SizedBox(width: 6),
              _statusBtn('실패', 'failed'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBtn(String label, String value) {
    final isActive = _status == value;
    return GestureDetector(
      onTap: () => setState(() => _status = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryLight : AppColors.surfaceGray,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isActive ? AppColors.primary : AppColors.textSub,
            )),
      ),
    );
  }
}

class _BStatus {
  final String label;
  final String subtitle;
  final Color color;
  final Color bgColor;
  final IconData icon;
  _BStatus(this.label, this.subtitle, this.color, this.bgColor, this.icon);
}

class _ActivityFeedWidget extends StatelessWidget {
  final List<dynamic> activities;
  final bool loading;
  const _ActivityFeedWidget({required this.activities, required this.loading});

  static IconData _iconForType(String? type) {
    switch (type) {
      case 'contact': return LucideIcons.mail;
      case 'ticket':  return LucideIcons.wrench;
      case 'partner': return LucideIcons.users;
      default:        return LucideIcons.gitCommit;
    }
  }

  static Color _colorForType(String? type) {
    switch (type) {
      case 'contact': return AppColors.success;
      case 'ticket':  return AppColors.warning;
      case 'partner': return const Color(0xFF8B5CF6);
      default:        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('최근 활동',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textMain)),
          const SizedBox(height: 16),
          if (loading)
            ...List.generate(5, (_) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(children: [
                Container(width: 34, height: 34, decoration: BoxDecoration(color: AppColors.surfaceGray, borderRadius: BorderRadius.circular(10))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(height: 12, width: double.infinity, decoration: BoxDecoration(color: AppColors.surfaceGray, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 6),
                  Container(height: 10, width: 80, decoration: BoxDecoration(color: AppColors.surfaceGray, borderRadius: BorderRadius.circular(4))),
                ])),
              ]),
            ))
          else if (activities.isEmpty)
            const Center(child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('최근 활동이 없습니다.', style: TextStyle(color: AppColors.textSub)),
            ))
          else
            ...activities.map((a) {
              final m = a as Map<String, dynamic>;
              final type = m['type'] as String?;
              final icon  = _iconForType(type);
              final color = _colorForType(type);
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34, height: 34,
                      decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(10)),
                      child: Icon(icon, size: 16, color: color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m['text']?.toString() ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMain)),
                      const SizedBox(height: 2),
                      Text(m['time']?.toString() ?? m['created_at']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
                    ])),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}



class _RecentSubmissions extends StatelessWidget {
  final _submissions = const [
    {'name': '김**', 'type': '설치 문의', 'time': '15분 전', 'status': '미확인'},
    {'name': '박**', 'type': 'A/S 접수', 'time': '1시간 전', 'status': '처리중'},
    {'name': '이**', 'type': '제휴 문의', 'time': '3시간 전', 'status': '협의중'},
    {'name': '최**', 'type': '일반 문의', 'time': '5시간 전', 'status': '답변완료'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('최근 접수',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textMain)),
          const SizedBox(height: 16),
          ..._submissions.map((s) {
            final statusColors = {
              '미확인': [AppColors.errorLight, AppColors.error],
              '처리중': [AppColors.warningLight, AppColors.warning],
              '협의중': [const Color(0xFFEDE9FE), const Color(0xFF8B5CF6)],
              '답변완료': [AppColors.successLight, AppColors.success],
            };
            final colors = statusColors[s['status']]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(s['name']![0], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s['name']!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textMain)),
                        Text(s['type']!, style: const TextStyle(fontSize: 11, color: AppColors.textSub)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colors[0],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(s['status']!,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: colors[1])),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
