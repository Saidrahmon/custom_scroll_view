import 'package:custom_listview/chat_cache.dart';
import 'package:custom_listview/media_viewer/models/media.dart';
import 'package:custom_listview/media_viewer/models/viewer_action.dart';
import 'package:custom_listview/models/message.dart';
import 'package:custom_listview/models/chat.dart';
import 'package:custom_listview/repositories/ChatRepo.dart';
import 'package:custom_listview/media_viewer/media_viewer.dart';
import 'package:custom_listview/widgets/message_bubble.dart';
import 'package:custom_listview/widgets/message_list.dart';
import 'package:custom_listview/widgets/unread_divider.dart';
import 'package:custom_listview/widgets/video_cache.dart';
import 'package:flutter/material.dart';
import 'package:chat_anchor/chat_anchor.dart';

import 'dart:math';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chat, required this.repository});

  final Chat chat;
  final ChatRepository repository;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final GlobalKey _listKey = GlobalKey();
  final _scrollController = ScrollController();
  final _textController = TextEditingController();

  late final ChatAnchorTracker _anchorTracker;

  final List<Message> _older = [];
  final List<Message> _newer = [];

  bool _isLoading = true;

  String? _olderCursor;
  bool _isLoadingOlder = false;
  bool _hasMoreOlder = false;

  String? _newerCursor;
  bool _isLoadingNewer = false;
  bool _hasMoreNewer = false;

  bool _isSending = false;
  bool _showScrollDown = false;
  int _unreadCount = 0;

  bool _isJumpingToLatest = false;
  int _listVersion = 0;

  double _anchor = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    _anchorTracker = ChatAnchorTracker(
      viewportKey: _listKey,
      onAnchorChanged: (messageId) async {
        widget.repository.saveLastSeenMessageId(userId: widget.chat.id, messageId: messageId);

        final chat = await widget.repository.markRead(userId: widget.chat.id, messageId: messageId);

        if (!mounted || chat == null) return;

        if (chat.unreadCount != _unreadCount) {
          setState(() => _unreadCount = chat.unreadCount);
        }
      },
    );

    _unreadCount = widget.chat.unreadCount;
    _loadInitialPage();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _textController.dispose();
    _anchorTracker.dispose();

    _saveToCache();
    super.dispose();
  }

  void _saveToCache() {
    if (_older.isEmpty && _newer.isEmpty) return;

    widget.repository.cache.save(
      widget.chat.id,
      messages: [..._older.reversed, ..._newer],
      olderCursor: _olderCursor,
      hasMoreOlder: _hasMoreOlder,
      newerCursor: _newerCursor,
      hasMoreNewer: _hasMoreNewer,
    );
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isLoading) return;

    final position = _scrollController.position;

    _updateScrollDown();

    final atOlderEdge = position.maxScrollExtent > 0 && position.pixels >= position.maxScrollExtent - 200;

    if (atOlderEdge && _hasMoreOlder && !_isLoadingOlder) {
      _loadOlderPage();
      return;
    }

    final cursor = _newerCursor;
    final atNewerEdge = position.pixels - position.minScrollExtent <= 200;

    if (atNewerEdge && cursor != null && _hasMoreNewer && !_isLoadingNewer) {
      _loadNewerPage(cursor);
    }
  }

  Future<void> _loadInitialPage() async {
    final openAtId = widget.chat.firstUnreadMessageId ?? widget.repository.getLastSeenMessageId(widget.chat.id);

    final cached = widget.repository.cache.read(widget.chat.id);

    final cachedIndex = cached == null
        ? -1
        : openAtId == null
        ? (_isCacheFresh(cached) ? cached.messages.length - 1 : -1)
        : (_isCacheStale(cached) ? -1 : cached.messages.indexWhere((m) => m.id == openAtId));

    if (cached != null && cachedIndex != -1) {
      _showCached(cached, cachedIndex);

      return;
    }

    try {
      final MessagePage olderPage;
      MessagePage? newerPage;

      if (openAtId == null) {
        olderPage = await widget.repository.loadMessages(userId: widget.chat.id, limit: 40);
      } else {
        final window = await widget.repository.loadAround(userId: widget.chat.id, anchorId: openAtId);
        olderPage = window.older;
        newerPage = window.newer;

        if (!window.anchorFound && olderPage.messages.isNotEmpty) {
          widget.repository.saveLastSeenMessageId(userId: widget.chat.id, messageId: olderPage.messages.last.id);
        }
      }

      if (!mounted) return;

      setState(() {
        _older
          ..clear()
          ..addAll(olderPage.messages.reversed);
        _olderCursor = olderPage.nextCursor;
        _hasMoreOlder = olderPage.hasMore;

        _newer
          ..clear()
          ..addAll(newerPage?.messages ?? const <Message>[]);

        _newerCursor = newerPage?.nextCursor;
        _hasMoreNewer = newerPage?.hasMore ?? false;

        _isLoading = false;
      });

      _afterFirstLayout();
    } catch (e) {
      debugPrint(e.toString());

      if (!mounted) return;

      if (cached != null && cached.messages.isNotEmpty) {
        final found = openAtId == null ? -1 : cached.messages.indexWhere((m) => m.id == openAtId);
        _showCached(cached, found != -1 ? found : cached.messages.length - 1);
      } else {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadNewerPage(String cursor) async {
    final version = _listVersion;

    if (_isLoadingNewer) return;

    _isLoadingNewer = true;

    try {
      final page = await widget.repository.loadMessages(userId: widget.chat.id, cursor: cursor, newer: true);

      if (!mounted || version != _listVersion) return;

      setState(() {
        _newer.addAll(page.messages);
        _newerCursor = page.nextCursor;
        _hasMoreNewer = page.hasMore;
      });
    } catch (_) {
      debugPrint("Error on Loading newer");
    } finally {
      if (version == _listVersion) _isLoadingNewer = false;
    }
  }

  Future<void> _loadOlderPage() async {
    final version = _listVersion;

    final cursor = _olderCursor;

    if (cursor == null || _isLoadingOlder || !_hasMoreOlder) return;

    _isLoadingOlder = true;

    try {
      final page = await widget.repository.loadMessages(userId: widget.chat.id, cursor: cursor);

      if (!mounted || version != _listVersion) return;

      setState(() {
        _older.addAll(page.messages.reversed);
        _olderCursor = page.nextCursor;
        _hasMoreOlder = page.hasMore;
      });
    } catch (_) {
      debugPrint("Error on Loading older");
    } finally {
      if (version == _listVersion) _isLoadingOlder = false;
    }
  }

  bool _isCacheFresh(CachedMessages cached) {
    return cached.messages.isNotEmpty && !cached.hasMoreNewer && !_isCacheStale(cached);
  }

  bool _isCacheStale(CachedMessages cached) {
    final last = widget.chat.lastMessage;

    return !cached.hasMoreNewer && last != null && cached.messages.isNotEmpty && cached.messages.last.id != last.id;
  }

  void _showCached(CachedMessages cached, int index) {
    final stale = _isCacheStale(cached);

    setState(() {
      _older
        ..clear()
        ..addAll(cached.messages.sublist(0, index + 1).reversed);

      _newer
        ..clear()
        ..addAll(cached.messages.sublist(index + 1));

      _olderCursor = cached.olderCursor;
      _hasMoreOlder = cached.hasMoreOlder;

      _newerCursor = stale ? cached.messages.last.id : cached.newerCursor;
      _hasMoreNewer = stale || cached.hasMoreNewer;

      _isLoading = false;
    });

    _afterFirstLayout();
  }

  void _onScrollDownPressed() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    if (_unreadCount > 0 && position.pixels > 24) {
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      return;
    }

    if (_hasMoreNewer) {
      _jumpToLatest();
      return;
    }

    _scrollController.animateTo(position.minScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  void _updateScrollDown() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (!position.hasContentDimensions) return;

    final shouldShow = _hasMoreNewer || position.pixels - position.minScrollExtent > 300;

    if (shouldShow != _showScrollDown) {
      setState(() => _showScrollDown = shouldShow);
    }
  }

  Future<void> _jumpToLatest() async {
    if (_isJumpingToLatest) return;
    _isJumpingToLatest = true;

    final version = ++_listVersion;

    try {
      final page = await widget.repository.loadMessages(userId: widget.chat.id, limit: 40);
      if (!mounted || version != _listVersion) return;

      setState(() {
        _newer.clear();

        _older
          ..clear()
          ..addAll(page.messages.reversed);

        _olderCursor = page.nextCursor;
        _hasMoreOlder = page.hasMore;

        _newerCursor = null;
        _hasMoreNewer = false;

        _anchor = 0.0;

        _isLoadingOlder = false;
        _isLoadingNewer = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.jumpTo(0);
        _updateScrollDown();
        _anchorTracker.schedule();
      });
    } finally {
      _isJumpingToLatest = false;
    }
  }

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();

    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      final message = await widget.repository.sendMessage(userId: widget.chat.id, text: text);

      if (!mounted) return;

      setState(() {
        _newer.add(message);
        _textController.clear();
      });

      // _scrollToLatest();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Xabar yuborilmadi')));
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _afterFirstLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      final position = _scrollController.position;

      if (position.hasContentDimensions && widget.chat.firstUnreadMessageId != null) {
        final anchor = min(0.8, -position.minScrollExtent / position.viewportDimension);

        if (anchor != _anchor) setState(() => _anchor = anchor);

        _anchorTracker.schedule();
      }

      _updateScrollDown();
    });
  }

  Future<String> imageSource(String url) => cachedVideoPath(url);

  Future<String> videoSource(String url) async {
    try {
      return await cachedVideoPath(url);
    } catch (_) {
      return url;
    }
  }

  void _openMedia(Message tapped, int index) {
    final messages = [..._older, ..._newer]..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final items = <MediaItem>[];
    var start = 0;
    for (final m in messages) {
      if (m.media case MediaAlbum(items: final list)) {
        if (m.id == tapped.id) start = items.length + index;
        items.addAll(list);
      }
    }

    late final imageActions = [
      MediaViewerAction(label: 'Saqlash', icon: Icons.download_outlined, onTap: (item) => debugPrint('rasm saqlash ${item.url}')),
      MediaViewerAction(label: 'Nusxa olish', icon: Icons.copy_outlined, onTap: (item) => debugPrint('nusxa ${item.url}')),
      MediaViewerAction(
        label: "O'chirish",
        icon: Icons.delete_outline,
        destructive: true,
        onTap: (item) => debugPrint("o'chirish ${item.url}"),
      ),
    ];

    late final videoActions = [
      MediaViewerAction(label: 'Saqlash', icon: Icons.download_outlined, onTap: (item) => debugPrint('video saqlash ${item.url}')),
      MediaViewerAction(
        label: "O'chirish",
        icon: Icons.delete_outline,
        destructive: true,
        onTap: (item) => debugPrint("o'chirish ${item.url}"),
      ),
    ];

    MediaViewer.open(
      context,
      items: items,
      index: start,
      actions: (item) => item.kind == MediaKind.video ? videoActions : imageActions,
      imageSource: imageSource,
      videoSource: videoSource,
      loadMore: (edge, older) => widget.repository.loadMedia(userId: widget.chat.id, cursor: edge.messageId, newer: !older),
    );
  }

  Widget _buildItem(Message message) {
    final isMine = message.senderId == ChatRepository.currentUserId;
    final color = isMine ? Colors.blue.shade100 : Colors.grey.shade300;

    final bubble = switch (message.media) {
      MediaAlbum(:final items) => Bubble(
        isMine: isMine,
        color: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            MediaBubble(items: items, imageSource: imageSource, onTap: (i) => _openMedia(message, i)),
            if (message.text.isNotEmpty) BubbleText(message.text, time: message.createdAt),
          ],
        ),
      ),
      // Sticker(:final url) => Bubble(isMine: isMine, child: StickerBubble(url: url, imageSource: _imageSource)),
      null => Bubble(
        isMine: isMine,
        color: color,
        child: BubbleText(message.text, time: message.createdAt),
      ),
    };

    final item = AnchorItem(key: ValueKey(message.id), id: message.id, tracker: _anchorTracker, child: bubble);

    if (message.id != widget.chat.firstUnreadMessageId) return item;
    return Column(children: [UnreadDivider(), item]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.chat.title)),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ChatMessageList(
                          controller: _scrollController,
                          viewportKey: _listKey,
                          older: _older,
                          newer: _newer,
                          itemBuilder: _buildItem,
                          onScrollEnd: _anchorTracker.schedule,
                          anchor: _anchor,
                        ),
                ),
                if (_showScrollDown || _unreadCount > 0)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Badge(
                      isLabelVisible: _unreadCount > 0,
                      label: Text('$_unreadCount'),
                      child: FloatingActionButton.small(
                        heroTag: null,
                        onPressed: _onScrollDownPressed,
                        child: const Icon(Icons.keyboard_arrow_down),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      enabled: !_isSending,
                      decoration: const InputDecoration(hintText: 'Xabar yozing...', border: OutlineInputBorder()),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  IconButton(onPressed: _isSending ? null : _sendMessage, icon: const Icon(Icons.send)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// class _MessageBubble extends StatelessWidget {
//   const _MessageBubble({required this.message, required this.isMine, required this.onMediaTap});
//
//   final Message message;
//   final bool isMine;
//   final void Function(int index) onMediaTap;
//
//   static final _mineColor = Colors.blue.shade100;
//   static final _otherColor = Colors.grey.shade300;
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 12),
//       child: Align(
//         alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
//         child: Container(
//           margin: const EdgeInsets.only(bottom: 8),
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(color: isMine ? _mineColor : _otherColor, borderRadius: BorderRadius.circular(14)),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               if (message.media case MediaAlbum(:final items)) MediaBubble(items: items, onTap: onMediaTap),
//               if (message.text.isNotEmpty) Text(message.text),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
