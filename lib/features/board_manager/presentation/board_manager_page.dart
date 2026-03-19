import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_colors.dart';

class BoardManagerPage extends StatefulWidget {
  const BoardManagerPage({super.key});

  @override
  State<BoardManagerPage> createState() => _BoardManagerPageState();
}

class _BoardManagerPageState extends State<BoardManagerPage> {
  String _activeBoard = 'contacts';
  final TextEditingController _searchCtrl = TextEditingController();
  String _statusFilter = 'all';

  // API state
  List<dynamic> _items = [];
  int _total = 0;
  int _page = 1;
  bool _loading = false;
  String? _error;

  final List<Map<String, String>> _boardTabs = [
    {'id': 'contacts', 'label': '1:1 문의', 'icon': 'mail'},
    {'id': 'questions', 'label': 'Q&A', 'icon': 'messageSquare'},
    {'id': 'partnerships', 'label': '제휴 문의', 'icon': 'handshake'},
    {'id': 'tickets', 'label': 'A/S 접수', 'icon': 'wrench'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchData();
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _page = 1;
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await ApiService.instance.listBoard(
        _activeBoard,
        page: _page,
        status: _statusFilter,
        search: _searchCtrl.text,
      );
      if (mounted) {
        setState(() {
          _items = result['items'] as List<dynamic>? ?? [];
          _total = result['total'] as int? ?? 0;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  Future<void> _updateStatus(dynamic item, String newStatus) async {
    final id = item['id']?.toString() ?? '';
    try {
      await ApiService.instance.updateBoard(_activeBoard, id, {'status': newStatus});
      _fetchData();
    } catch (_) {}
  }

  Future<void> _deleteItem(dynamic item) async {
    final id = item['id']?.toString() ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('삭제 확인'),
        content: const Text('이 항목을 삭제하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ApiService.instance.deleteBoard(_activeBoard, id);
      _fetchData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildTabs(),
          _buildFilterBar(),
          Expanded(child: _buildDataTable()),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: _boardTabs.map((tab) {
          final isActive = _activeBoard == tab['id'];
          return InkWell(
            onTap: () {
              setState(() {
                _activeBoard = tab['id']!;
                _statusFilter = 'all';
                _page = 1;
              });
              _fetchData();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isActive ? AppColors.primary : Colors.transparent,
                    width: 3,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getIcon(tab['icon']!),
                    size: 18,
                    color: isActive ? AppColors.primary : AppColors.textSub,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    tab['label']!,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                      color: isActive ? AppColors.primary : AppColors.textSub,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Container(
            width: 320,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: '제목 또는 작성자 검색',
                prefixIcon: Icon(LucideIcons.search, size: 18, color: AppColors.textSub),
                contentPadding: EdgeInsets.symmetric(vertical: 10),
                filled: false,
              ),
            ),
          ),
          const SizedBox(width: 16),
          _buildStatusDropdown(),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _fetchData,
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            label: const Text('새로고침'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.surfaceGray,
              foregroundColor: AppColors.textMain,
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _statusFilter,
          icon: const Icon(LucideIcons.chevronDown, size: 14, color: AppColors.textSub),
          style: const TextStyle(fontSize: 14, color: AppColors.textMain, fontWeight: FontWeight.w600),
          onChanged: (val) {
            setState(() { _statusFilter = val!; _page = 1; });
            _fetchData();
          },
          items: [
            const DropdownMenuItem(value: 'all', child: Text('전체 상태')),
            ..._getStatusOptions().map((opt) => DropdownMenuItem(value: opt['id'], child: Text(opt['label']!))),
          ],
        ),
      ),
    );
  }

  List<Map<String, String>> _getStatusOptions() {
    if (_activeBoard == 'contacts') {
      return [{'id': 'unread', 'label': '미확인'}, {'id': 'read', 'label': '확인'}, {'id': 'replied', 'label': '답변완료'}];
    } else if (_activeBoard == 'tickets') {
      return [{'id': 'received', 'label': '접수'}, {'id': 'processing', 'label': '처리중'}, {'id': 'complete', 'label': '완료'}];
    } else if (_activeBoard == 'partnerships') {
      return [{'id': 'new', 'label': '신규'}, {'id': 'negotiating', 'label': '협의중'}, {'id': 'closed', 'label': '완료'}];
    } else if (_activeBoard == 'questions') {
      return [{'id': 'unanswered', 'label': '미답변'}, {'id': 'answered', 'label': '답변완료'}];
    }
    return [];
  }

  Widget _buildDataTable() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(LucideIcons.alertCircle, size: 48, color: AppColors.error),
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: AppColors.error)),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _fetchData, child: const Text('다시 시도')),
        ]),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Table header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: const BoxDecoration(
              color: AppColors.surfaceGray,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                const Expanded(flex: 1, child: Text('#', style: _headerStyle)),
                Expanded(flex: 5, child: Text(_getMainColumn(), style: _headerStyle)),
                const Expanded(flex: 2, child: Text('작성자', style: _headerStyle)),
                const Expanded(flex: 2, child: Text('접수일', style: _headerStyle)),
                const Expanded(flex: 2, child: Text('상태', style: _headerStyle)),
                const Expanded(flex: 1, child: Text('관리', style: _headerStyle)),
              ],
            ),
          ),
          // Table body
          Expanded(
            child: _items.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, i) => _buildDataRow(_items[i] as Map<String, dynamic>),
                  ),
          ),
          // Pagination
          _buildPagination(),
        ],
      ),
    );
  }

  String _getMainColumn() {
    switch (_activeBoard) {
      case 'contacts': return '문의 내용';
      case 'questions': return '질문 제목';
      case 'partnerships': return '회사명';
      case 'tickets': return '모델 / 증상';
      default: return '제목';
    }
  }

  Widget _buildDataRow(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final date = item['created_at']?.toString().substring(0, 10) ?? '';
    final status = item['status']?.toString() ?? 'unread';

    String mainText;
    String author;
    if (_activeBoard == 'partnerships') {
      mainText = item['company']?.toString() ?? '';
      author   = item['contact']?.toString() ?? '';
    } else if (_activeBoard == 'tickets') {
      mainText = '${item['model']} – ${item['description']?.toString().substring(0, 20)}...';
      author   = item['name']?.toString() ?? '';
    } else if (_activeBoard == 'questions') {
      mainText = item['title']?.toString() ?? '';
      author   = item['author']?.toString() ?? '';
    } else {
      // contacts
      mainText = item['message']?.toString() ?? '';
      if (mainText.length > 40) mainText = '${mainText.substring(0, 40)}...';
      author   = item['name']?.toString() ?? '';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(flex: 1, child: Text('#$id', style: _cellStyle)),
          Expanded(
            flex: 5,
            child: Text(mainText,
              style: _cellStyle.copyWith(fontWeight: FontWeight.w700, color: AppColors.textMain),
              overflow: TextOverflow.ellipsis),
          ),
          Expanded(flex: 2, child: Text(author, style: _cellStyle)),
          Expanded(flex: 2, child: Text(date, style: _cellStyle)),
          Expanded(flex: 2, child: _StatusBadge(status: status)),
          Expanded(
            flex: 1,
            child: PopupMenuButton<String>(
              icon: const Icon(LucideIcons.moreHorizontal, size: 20, color: AppColors.textSub),
              itemBuilder: (_) => [
                ..._getStatusOptions().map((opt) => PopupMenuItem(
                  value: 'status:${opt['id']}',
                  child: Row(children: [
                    const Icon(LucideIcons.checkCircle, size: 16),
                    const SizedBox(width: 8),
                    Text('${opt['label']}(으)로 변경'),
                  ]),
                )),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(LucideIcons.trash2, size: 16, color: AppColors.error),
                    SizedBox(width: 8),
                    Text('삭제', style: TextStyle(color: AppColors.error)),
                  ]),
                ),
              ],
              onSelected: (val) async {
                if (val == 'delete') {
                  await _deleteItem(item);
                } else if (val.startsWith('status:')) {
                  await _updateStatus(item, val.substring(7));
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.searchX, size: 48, color: AppColors.textSub.withOpacity(0.3)),
          const SizedBox(height: 12),
          const Text('조건에 맞는 결과가 없습니다.', style: TextStyle(color: AppColors.textSub)),
        ],
      ),
    );
  }

  Widget _buildPagination() {
    final totalPages = (_total / 20).ceil().clamp(1, 999);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _pageBtn(LucideIcons.chevronLeft, _page > 1, () { setState(() => _page--); _fetchData(); }),
          const SizedBox(width: 12),
          ...List.generate(totalPages.clamp(1, 5), (i) {
            final n = i + 1;
            return _pageNumber(n, n == _page, () { setState(() => _page = n); _fetchData(); });
          }),
          const SizedBox(width: 12),
          _pageBtn(LucideIcons.chevronRight, _page < totalPages, () { setState(() => _page++); _fetchData(); }),
        ],
      ),
    );
  }

  Widget _pageNumber(int n, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text('$n', style: TextStyle(
            fontSize: 14, fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active ? Colors.white : AppColors.textSub,
          )),
        ),
      ),
    );
  }

  Widget _pageBtn(IconData icon, bool enabled, VoidCallback onTap) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: AppColors.surfaceGray,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: enabled ? AppColors.textMain : AppColors.textSub.withOpacity(0.5)),
      ),
    );
  }

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'mail':          return LucideIcons.mail;
      case 'messageSquare': return LucideIcons.messageSquare;
      case 'handshake':     return LucideIcons.users;
      case 'wrench':        return LucideIcons.wrench;
      default:              return LucideIcons.circle;
    }
  }

  static const _headerStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSub);
  static const _cellStyle   = TextStyle(fontSize: 14, color: AppColors.textSub);
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final config = _statusConfigs[status] ?? _statusConfigs['unread']!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config.bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: config.color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(config.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: config.color)),
        ],
      ),
    );
  }

  static const _statusConfigs = {
    'unread':      _SConfig('미확인',   AppColors.error,              AppColors.errorLight),
    'read':        _SConfig('확인',     AppColors.warning,            AppColors.warningLight),
    'replied':     _SConfig('답변완료', AppColors.success,            AppColors.successLight),
    'new':         _SConfig('신규',     AppColors.primary,            AppColors.primaryLight),
    'negotiating': _SConfig('협의중',   Color(0xFF8B5CF6),            Color(0xFFEDE9FE)),
    'closed':      _SConfig('완료',     AppColors.success,            AppColors.successLight),
    'received':    _SConfig('접수',     Color(0xFF8B5CF6),            Color(0xFFEDE9FE)),
    'processing':  _SConfig('처리중',   AppColors.warning,            AppColors.warningLight),
    'complete':    _SConfig('완료',     AppColors.success,            AppColors.successLight),
    'unanswered':  _SConfig('미답변',   AppColors.error,              AppColors.errorLight),
    'answered':    _SConfig('답변완료', AppColors.success,            AppColors.successLight),
  };
}

class _SConfig {
  final String label;
  final Color color;
  final Color bgColor;
  const _SConfig(this.label, this.color, this.bgColor);
}
