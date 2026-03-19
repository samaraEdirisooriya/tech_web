import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_colors.dart';

class ContentEditorPage extends StatefulWidget {
  const ContentEditorPage({super.key});

  @override
  State<ContentEditorPage> createState() => _ContentEditorPageState();
}

class _ContentEditorPageState extends State<ContentEditorPage> {
  String _currentPath = 'content';
  String? _selectedPath;
  String? _selectedSha;
  final TextEditingController _contentController = TextEditingController();
  bool _isSaving = false;
  bool _isLoadingFile = false;
  bool _isLoadingList = false;
  bool _showPreview = true;

  // File list from API
  List<dynamic> _files = [];

  @override
  void initState() {
    super.initState();
    _loadFileList();
  }

  Future<void> _loadFileList() async {
    setState(() => _isLoadingList = true);
    try {
      final list = await ApiService.instance.listContent();
      if (mounted) setState(() { _files = list; _isLoadingList = false; });
    } catch (_) {
      // Fallback for local dev
      _files = [
        {'name': 'company.md', 'type': 'file', 'path': 'content/company.md'},
        {'name': 'vision.md',  'type': 'file', 'path': 'content/vision.md'},
      ];
      if (mounted) setState(() => _isLoadingList = false);
    }
  }

  Future<void> _onFileSelected(Map<String, dynamic> file) async {
    if (file['type'] == 'dir') {
      // Folder — navigate into it
      setState(() => _currentPath = file['path']?.toString() ?? _currentPath);
      _loadFileList();
      return;
    }
    // File — load content
    setState(() { _isLoadingFile = true; _selectedPath = file['path']?.toString(); });
    try {
      final data = await ApiService.instance.getContent(_selectedPath!);
      if (mounted) {
        setState(() {
        _contentController.text = data['content']?.toString() ?? '';
        _selectedSha = data['sha']?.toString();
        _isLoadingFile = false;
      });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
        _contentController.text = '# ${file['name']}\n\n새로운 콘텐츠를 입력하세요.';
        _selectedSha = '';
        _isLoadingFile = false;
      });
      }
    }
  }

  Future<void> _saveContent() async {
    if (_selectedPath == null) return;
    setState(() => _isSaving = true);
    try {
      await ApiService.instance.saveContent(
        path: _selectedPath!,
        content: _contentController.text,
        sha: _selectedSha ?? '',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('콘텐츠가 저장되었습니다. GitHub에 커밋되었으며 배포가 시작됩니다.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sidebar: File Browser
          Container(
            width: 300,
            decoration: const BoxDecoration(
              border: Border(right: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFileBrowserHeader(),
                Expanded(
                  child: ListView.builder(
                    itemCount: _files.length,
                    itemBuilder: (context, index) {
                      final f = _files[index] as Map<String, dynamic>;
                      return _buildFileTile(f);
                    },
                  ),
                ),
              ],
            ),
          ),
          // Main: Editor or Empty State
          Expanded(
            child: _isLoadingFile
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _selectedPath == null ? _buildEmptyState() : _buildEditor(),
          ),
        ],
      ),
    );
  }

  Widget _buildFileBrowserHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('파일 브라우저', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textMain)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceGray,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.folder, size: 14, color: AppColors.textSub),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_currentPath, style: const TextStyle(fontSize: 12, color: AppColors.textSub, overflow: TextOverflow.ellipsis)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileTile(Map<String, dynamic> file) {
    final path = file['path']?.toString() ?? '';
    final name = file['name']?.toString() ?? '';
    final type = file['type']?.toString() ?? 'file';
    final isSelected = _selectedPath == path;
    return InkWell(
      onTap: () => _onFileSelected(file),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        color: isSelected ? AppColors.primaryLight.withAlpha(128) : Colors.transparent,
        child: Row(
          children: [
            Icon(
              type == 'dir' ? LucideIcons.folder : LucideIcons.fileText,
              size: 18,
              color: isSelected ? AppColors.primary : AppColors.textSub,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.primary : AppColors.textMain,
                ),
              ),
            ),
            if (type == 'dir')
              const Icon(LucideIcons.chevronRight, size: 14, color: AppColors.textSub),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.fileEdit, size: 64, color: AppColors.textSub.withAlpha(77)),
          const SizedBox(height: 16),
          const Text('편집할 파일을 선택하세요', style: TextStyle(fontSize: 16, color: AppColors.textSub, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildEditor() {
    return Column(
      children: [
        // Editor Header
        _buildEditorHeader(),
        // Split View Editor
        Expanded(
          child: Row(
            children: [
              // Markdown Input
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  color: Colors.white,
                  child: TextField(
                    controller: _contentController,
                    maxLines: null,
                    expands: true,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 14, height: 1.6),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              if (_showPreview) const VerticalDivider(width: 1),
              // Markdown Preview
              if (_showPreview)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    color: AppColors.background,
                    child: Markdown(
                      data: _contentController.text,
                      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                        h1: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.textMain),
                        h2: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textMain),
                        p: const TextStyle(fontSize: 16, height: 1.6, color: AppColors.textMain),
                      ),
                      imageBuilder: (uri, title, alt) => ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.network(uri.toString()),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditorHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(LucideIcons.arrowLeft, size: 20),
            onPressed: () => setState(() { _selectedPath = null; _contentController.clear(); }),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_selectedPath?.split('/').last ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textMain)),
              Text('GitHub / $_selectedPath', style: const TextStyle(fontSize: 11, color: AppColors.textSub)),
            ],
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () => setState(() => _showPreview = !_showPreview),
            icon: Icon(_showPreview ? LucideIcons.eyeOff : LucideIcons.eye, size: 18),
            label: Text(_showPreview ? '미리보기 숨기기' : '미리보기'),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSub),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: _isSaving ? null : _saveContent,
            icon: _isSaving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(LucideIcons.save, size: 18),
            label: Text(_isSaving ? '저장 중...' : '저장 및 커밋'),
          ),
        ],
      ),
    );
  }
}
