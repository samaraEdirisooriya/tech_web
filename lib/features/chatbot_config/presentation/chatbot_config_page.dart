import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_colors.dart';

class ChatbotConfigPage extends StatefulWidget {
  const ChatbotConfigPage({super.key});

  @override
  State<ChatbotConfigPage> createState() => _ChatbotConfigPageState();
}

class _ChatbotConfigPageState extends State<ChatbotConfigPage> {
  final _promptCtrl = TextEditingController();
  String _selectedModel = '@cf/meta/llama-3.1-8b-instruct';
  bool _isSaving = false;
  bool _loading = true;
  int _totalQueries = 0;
  int _dailyAvg = 0;

  bool _privacyFilter = true;
  bool _autoStoreLink = true;
  bool _autoTicketSuggest = false;

  final List<Map<String, String>> _models = [
    {'value': '@cf/meta/llama-3.1-8b-instruct',      'label': 'Llama 3.1 (8B)'},
    {'value': '@cf/mistral/mistral-7b-instruct-v0.1', 'label': 'Mistral 7B'},
    {'value': '@cf/google/gemma-2b-it',              'label': 'Gemma 2B'},
    {'value': '@cf/meta/llama-3.1-70b-instruct',     'label': 'Llama 3.1 (70B)'},
  ];

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    setState(() => _loading = true);
    try {
      final config = await ApiService.instance.getChatbotConfig();
      final stats  = await ApiService.instance.getChatbotStats();
      if (mounted) {
        setState(() {
          _promptCtrl.text      = config['system_prompt']?.toString() ?? '';
          _selectedModel        = config['model']?.toString() ?? _selectedModel;
          _privacyFilter        = config['privacy_filter']      != 'false';
          _autoStoreLink        = config['auto_store_link']     != 'false';
          _autoTicketSuggest    = config['auto_ticket_suggest'] == 'true';
          _totalQueries         = stats['totalQueries'] as int? ?? 0;
          _dailyAvg             = stats['dailyAvg']     as int? ?? 0;
          _loading              = false;
        });
      }
    } catch (_) {
      // Fallback with default values (local dev without Worker)
      _promptCtrl.text = '당신은 NextHome의 친절한 AI 어시스턴트입니다. 사용자의 스마트홈 기기 설치, 장애 대응, 제품 추천에 대해 답변하세요. 항상 정중하고 전문적인 어조를 유지하세요.';
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveConfig() async {
    setState(() => _isSaving = true);
    try {
      await ApiService.instance.putChatbotConfig({
        'system_prompt':       _promptCtrl.text,
        'model':               _selectedModel,
        'privacy_filter':      _privacyFilter.toString(),
        'auto_store_link':     _autoStoreLink.toString(),
        'auto_ticket_suggest': _autoTicketSuggest.toString(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('챗봇 설정이 저장되었습니다. Cloudflare Worker 환경변수가 업데이트되었습니다.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('저장 실패: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: _buildMainConfig()),
                const SizedBox(width: 24),
                Expanded(flex: 2, child: _buildKnowledgeBase()),
              ],
            ),
            const SizedBox(height: 24),
            _buildUsageStats(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AI 챗봇 설정', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textMain)),
            SizedBox(height: 4),
            Text('스마트홈 가이드 상담원봇의 동작과 지식을 관리합니다.', style: TextStyle(fontSize: 14, color: AppColors.textSub)),
          ],
        ),
        ElevatedButton.icon(
          onPressed: _isSaving ? null : _saveConfig,
          icon: _isSaving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(LucideIcons.save, size: 18),
          label: const Text('설정 저장'),
        ),
      ],
    );
  }

  Widget _buildMainConfig() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('시스템 프롬프트 (System Prompt)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textMain)),
          const SizedBox(height: 12),
          TextField(
            controller: _promptCtrl,
            maxLines: 8,
            decoration: InputDecoration(
              hintText: '챗봇의 페르소나와 규칙을 입력하세요...',
              fillColor: AppColors.surfaceGray.withOpacity(0.5),
            ),
            style: const TextStyle(fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 32),
          const Text('추론 모델 선택', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textMain)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.surfaceGray.withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _models.any((m) => m['value'] == _selectedModel) ? _selectedModel : _models.first['value'],
                isExpanded: true,
                onChanged: (val) => setState(() => _selectedModel = val!),
                items: _models.map((m) => DropdownMenuItem(value: m['value'], child: Text(m['label']!))).toList(),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text('응답 옵션', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textMain)),
          const SizedBox(height: 16),
          _toggle('개인정보 유출 방지 필터', _privacyFilter, (v) => setState(() => _privacyFilter = v)),
          _toggle('제품 스토어 링크 자동 삽입', _autoStoreLink, (v) => setState(() => _autoStoreLink = v)),
          _toggle('기술 지원 티켓 자동 생성 제안', _autoTicketSuggest, (v) => setState(() => _autoTicketSuggest = v)),
        ],
      ),
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textMain)),
          Switch(value: value, onChanged: onChanged, activeThumbColor: AppColors.primary),
        ],
      ),
    );
  }

  Widget _buildKnowledgeBase() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('지식 베이스 (RAG)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textMain)),
              Icon(LucideIcons.filePlus, size: 20, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 4),
          const Text('D1/R2에 업로드된 FAQ 및 문서', style: TextStyle(fontSize: 12, color: AppColors.textSub)),
          const SizedBox(height: 20),
          _kbItem('hub_setup_guide.pdf', '2.4MB', '2026.03.10'),
          _kbItem('warranty_policy_v2.docx', '1.1MB', '2026.03.05'),
          _kbItem('customer_faq_list.csv', '45KB', '2026.03.18'),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('전체 지식 재생성 (Re-sync)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textMain)),
          ),
        ],
      ),
    );
  }

  Widget _kbItem(String name, String size, String date) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(LucideIcons.fileText, size: 18, color: AppColors.textSub),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textMain)),
                Text('$size • $date', style: const TextStyle(fontSize: 11, color: AppColors.textSub)),
              ],
            ),
          ),
          const Icon(LucideIcons.trash2, size: 16, color: AppColors.error),
        ],
      ),
    );
  }

  Widget _buildUsageStats() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('채팅 통계 (최근 7일)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textMain)),
          const SizedBox(height: 24),
          Row(
            children: [
              _statBox('총 질의 수', '$_totalQueries건', '최근 7일'),
              const SizedBox(width: 20),
              _statBox('일 평균 질의', '$_dailyAvg건', '7일 평균'),
              const SizedBox(width: 20),
              _statBox('사용 모델', _models.firstWhere((m) => m['value'] == _selectedModel, orElse: () => {'label': 'Unknown'})['label']!, '현재 설정'),
              const SizedBox(width: 20),
              _statBox('응답 필터', _privacyFilter ? '활성화' : '비활성화', '개인정보 보호'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, String trend) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.textMain)),
            Text(trend, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
