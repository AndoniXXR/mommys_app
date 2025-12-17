import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'dart:isolate';
import 'dart:ui';
import '../../main.dart';

class DownloadsQueueView extends StatefulWidget {
  const DownloadsQueueView({super.key});

  @override
  State<DownloadsQueueView> createState() => _DownloadsQueueViewState();
}

class _DownloadsQueueViewState extends State<DownloadsQueueView> {
  List<DownloadTask> _downloads = [];
  bool _isLoading = true;
  String _filter = 'all'; // all, running, completed, failed, paused
  final ReceivePort _port = ReceivePort();

  @override
  void initState() {
    super.initState();
    _bindBackgroundIsolate();
    _loadDownloads();
  }

  @override
  void dispose() {
    _unbindBackgroundIsolate();
    super.dispose();
  }

  void _bindBackgroundIsolate() {
    final isSuccess = IsolateNameServer.registerPortWithName(
      _port.sendPort,
      'downloader_send_port',
    );
    if (!isSuccess) {
      _unbindBackgroundIsolate();
      _bindBackgroundIsolate();
      return;
    }
    _port.listen((dynamic data) {
      _loadDownloads();
    });
  }

  void _unbindBackgroundIsolate() {
    IsolateNameServer.removePortNameMapping('downloader_send_port');
  }

  Future<void> _loadDownloads() async {
    setState(() => _isLoading = true);
    try {
      final tasks = await FlutterDownloader.loadTasks() ?? [];
      setState(() {
        _downloads = tasks;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  List<DownloadTask> get _filteredDownloads {
    switch (_filter) {
      case 'running':
        return _downloads.where((d) => d.status == DownloadTaskStatus.running).toList();
      case 'completed':
        return _downloads.where((d) => d.status == DownloadTaskStatus.complete).toList();
      case 'failed':
        return _downloads.where((d) => d.status == DownloadTaskStatus.failed).toList();
      case 'paused':
        return _downloads.where((d) => d.status == DownloadTaskStatus.paused).toList();
      case 'pending':
        return _downloads.where((d) => d.status == DownloadTaskStatus.enqueued).toList();
      default:
        return _downloads;
    }
  }

  String _getStatusText(DownloadTaskStatus status) {
    switch (status) {
      case DownloadTaskStatus.undefined:
        return languageProvider.translate('download_undefined');
      case DownloadTaskStatus.enqueued:
        return languageProvider.translate('download_pending');
      case DownloadTaskStatus.running:
        return languageProvider.translate('download_running');
      case DownloadTaskStatus.complete:
        return languageProvider.translate('download_completed');
      case DownloadTaskStatus.failed:
        return languageProvider.translate('download_failed');
      case DownloadTaskStatus.canceled:
        return languageProvider.translate('download_canceled');
      case DownloadTaskStatus.paused:
        return languageProvider.translate('download_paused');
    }
  }

  Color _getStatusColor(DownloadTaskStatus status) {
    switch (status) {
      case DownloadTaskStatus.undefined:
        return Colors.grey;
      case DownloadTaskStatus.enqueued:
        return Colors.orange;
      case DownloadTaskStatus.running:
        return Colors.blue;
      case DownloadTaskStatus.complete:
        return Colors.green;
      case DownloadTaskStatus.failed:
        return Colors.red;
      case DownloadTaskStatus.canceled:
        return Colors.red;
      case DownloadTaskStatus.paused:
        return Colors.amber;
    }
  }

  IconData _getStatusIcon(DownloadTaskStatus status) {
    switch (status) {
      case DownloadTaskStatus.undefined:
        return Icons.help;
      case DownloadTaskStatus.enqueued:
        return Icons.hourglass_empty;
      case DownloadTaskStatus.running:
        return Icons.downloading;
      case DownloadTaskStatus.complete:
        return Icons.check_circle;
      case DownloadTaskStatus.failed:
        return Icons.error;
      case DownloadTaskStatus.canceled:
        return Icons.cancel;
      case DownloadTaskStatus.paused:
        return Icons.pause_circle;
    }
  }

  Future<void> _pauseDownload(String taskId) async {
    await FlutterDownloader.pause(taskId: taskId);
    _loadDownloads();
  }

  Future<void> _resumeDownload(String taskId) async {
    await FlutterDownloader.resume(taskId: taskId);
    _loadDownloads();
  }

  Future<void> _retryDownload(String taskId) async {
    await FlutterDownloader.retry(taskId: taskId);
    _loadDownloads();
  }

  Future<void> _cancelDownload(String taskId) async {
    await FlutterDownloader.cancel(taskId: taskId);
    _loadDownloads();
  }

  Future<void> _removeDownload(String taskId) async {
    await FlutterDownloader.remove(taskId: taskId, shouldDeleteContent: false);
    _loadDownloads();
  }

  Future<void> _removeDownloadWithFile(String taskId) async {
    await FlutterDownloader.remove(taskId: taskId, shouldDeleteContent: true);
    _loadDownloads();
  }

  Future<void> _clearAllCompleted() async {
    final completedTasks = _downloads.where((d) => d.status == DownloadTaskStatus.complete).toList();
    for (final task in completedTasks) {
      await FlutterDownloader.remove(taskId: task.taskId, shouldDeleteContent: false);
    }
    _loadDownloads();
  }

  Future<void> _clearAllFailed() async {
    final failedTasks = _downloads.where((d) => d.status == DownloadTaskStatus.failed || d.status == DownloadTaskStatus.canceled).toList();
    for (final task in failedTasks) {
      await FlutterDownloader.remove(taskId: task.taskId, shouldDeleteContent: true);
    }
    _loadDownloads();
  }

  Future<void> _pauseAllRunning() async {
    final runningTasks = _downloads.where((d) => d.status == DownloadTaskStatus.running).toList();
    for (final task in runningTasks) {
      await FlutterDownloader.pause(taskId: task.taskId);
    }
    _loadDownloads();
  }

  Future<void> _resumeAllPaused() async {
    final pausedTasks = _downloads.where((d) => d.status == DownloadTaskStatus.paused).toList();
    for (final task in pausedTasks) {
      await FlutterDownloader.resume(taskId: task.taskId);
    }
    _loadDownloads();
  }

  void _showDownloadOptions(DownloadTask task) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.info),
              title: Text(languageProvider.translate('download_info')),
              subtitle: Text(task.filename ?? 'Unknown'),
            ),
            const Divider(),
            if (task.status == DownloadTaskStatus.running)
              ListTile(
                leading: const Icon(Icons.pause),
                title: Text(languageProvider.translate('pause')),
                onTap: () {
                  Navigator.pop(context);
                  _pauseDownload(task.taskId);
                },
              ),
            if (task.status == DownloadTaskStatus.paused)
              ListTile(
                leading: const Icon(Icons.play_arrow),
                title: Text(languageProvider.translate('resume')),
                onTap: () {
                  Navigator.pop(context);
                  _resumeDownload(task.taskId);
                },
              ),
            if (task.status == DownloadTaskStatus.failed)
              ListTile(
                leading: const Icon(Icons.refresh),
                title: Text(languageProvider.translate('retry')),
                onTap: () {
                  Navigator.pop(context);
                  _retryDownload(task.taskId);
                },
              ),
            if (task.status == DownloadTaskStatus.running || task.status == DownloadTaskStatus.enqueued)
              ListTile(
                leading: const Icon(Icons.cancel),
                title: Text(languageProvider.translate('cancel')),
                onTap: () {
                  Navigator.pop(context);
                  _cancelDownload(task.taskId);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(languageProvider.translate('remove_from_list')),
              onTap: () {
                Navigator.pop(context);
                _removeDownload(task.taskId);
              },
            ),
            if (task.status == DownloadTaskStatus.complete)
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: Text(languageProvider.translate('delete_file')),
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteConfirmation(task);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(DownloadTask task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('delete_file')),
        content: Text(languageProvider.translate('delete_file_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              _removeDownloadWithFile(task.taskId);
            },
            child: Text(languageProvider.translate('delete')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredDownloads = _filteredDownloads;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('downloads_queue')),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              switch (value) {
                case 'clear_completed':
                  _clearAllCompleted();
                  break;
                case 'clear_failed':
                  _clearAllFailed();
                  break;
                case 'pause_all':
                  _pauseAllRunning();
                  break;
                case 'resume_all':
                  _resumeAllPaused();
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'pause_all',
                child: Row(
                  children: [
                    const Icon(Icons.pause),
                    const SizedBox(width: 12),
                    Text(languageProvider.translate('pause_all')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'resume_all',
                child: Row(
                  children: [
                    const Icon(Icons.play_arrow),
                    const SizedBox(width: 12),
                    Text(languageProvider.translate('resume_all')),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'clear_completed',
                child: Row(
                  children: [
                    const Icon(Icons.cleaning_services),
                    const SizedBox(width: 12),
                    Text(languageProvider.translate('clear_completed')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'clear_failed',
                child: Row(
                  children: [
                    const Icon(Icons.delete_sweep),
                    const SizedBox(width: 12),
                    Text(languageProvider.translate('clear_failed')),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDownloads,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildFilterChip('all', languageProvider.translate('filter_all')),
                const SizedBox(width: 8),
                _buildFilterChip('running', languageProvider.translate('filter_running')),
                const SizedBox(width: 8),
                _buildFilterChip('pending', languageProvider.translate('filter_pending')),
                const SizedBox(width: 8),
                _buildFilterChip('paused', languageProvider.translate('filter_paused')),
                const SizedBox(width: 8),
                _buildFilterChip('completed', languageProvider.translate('filter_completed')),
                const SizedBox(width: 8),
                _buildFilterChip('failed', languageProvider.translate('filter_failed')),
              ],
            ),
          ),
          // Stats
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text(
                  '${filteredDownloads.length} ${languageProvider.translate('downloads')}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
                const Spacer(),
                Text(
                  '${_downloads.where((d) => d.status == DownloadTaskStatus.running).length} ${languageProvider.translate('active')}',
                  style: TextStyle(color: Colors.blue, fontSize: 13),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Downloads list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredDownloads.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.download_done, size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            Text(
                              languageProvider.translate('no_downloads'),
                              style: const TextStyle(color: Colors.grey, fontSize: 16),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadDownloads,
                        child: ListView.builder(
                          itemCount: filteredDownloads.length,
                          itemBuilder: (context, index) {
                            final task = filteredDownloads[index];
                            return _buildDownloadTile(task);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _filter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _filter = value);
      },
    );
  }

  Widget _buildDownloadTile(DownloadTask task) {
    final status = task.status;
    final progress = task.progress;
    final filename = task.filename ?? 'Unknown';

    return ListTile(
      leading: Icon(
        _getStatusIcon(status),
        color: _getStatusColor(status),
      ),
      title: Text(
        filename,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _getStatusColor(status).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _getStatusText(status),
                  style: TextStyle(fontSize: 11, color: _getStatusColor(status)),
                ),
              ),
              if (status == DownloadTaskStatus.running || status == DownloadTaskStatus.paused) ...[
                const SizedBox(width: 8),
                Text('$progress%', style: const TextStyle(fontSize: 12)),
              ],
            ],
          ),
          if (status == DownloadTaskStatus.running || status == DownloadTaskStatus.paused)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: LinearProgressIndicator(
                value: progress / 100,
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation(_getStatusColor(status)),
              ),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == DownloadTaskStatus.running)
            IconButton(
              icon: const Icon(Icons.pause),
              onPressed: () => _pauseDownload(task.taskId),
            ),
          if (status == DownloadTaskStatus.paused)
            IconButton(
              icon: const Icon(Icons.play_arrow),
              onPressed: () => _resumeDownload(task.taskId),
            ),
          if (status == DownloadTaskStatus.failed)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _retryDownload(task.taskId),
            ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () => _showDownloadOptions(task),
          ),
        ],
      ),
      onTap: () => _showDownloadOptions(task),
    );
  }
}
