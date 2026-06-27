import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../../core/realtime/realtime_service.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';
import '../profile/public_profile_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, required this.api, required this.realtime});

  final ApiClient api;
  final RealtimeService realtime;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  late Future<List<dynamic>> conversations;
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    conversations = loadConversations();
  }

  Future<List<dynamic>> loadConversations() async {
    currentUserId ??= await _loadCurrentUserId();
    final data = await widget.api.get('/conversations');
    return dataList(data);
  }

  Future<String?> _loadCurrentUserId() async {
    final data = await widget.api.get('/users/me');
    final user = Map<String, dynamic>.from(data['data'] as Map);
    return user['id']?.toString();
  }

  Future<void> refresh() async {
    setState(() {
      conversations = loadConversations();
    });
    await conversations;
  }

  Map<String, dynamic>? _otherParticipant(Map<String, dynamic> conversation) {
    final participants = (conversation['participants'] as List?) ?? [];
    for (final p in participants) {
      final user = (p as Map<String, dynamic>)['user'] as Map<String, dynamic>?;
      if (user != null && user['id']?.toString() != currentUserId) {
        return user;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
      child: FutureBuilder<List<dynamic>>(
        future: conversations,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingList();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: snapshot.error.toString(),
              onRetry: refresh,
            );
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const EmptyView(
              icon: Icons.chat_bubble_outline,
              title: 'Sin mensajes',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final conversation = Map<String, dynamic>.from(
                items[index] as Map,
              );
              final lastMessage = ((conversation['messages'] as List?) ?? [])
                  .cast<dynamic>()
                  .firstOrNull;
              final other = _otherParticipant(conversation);
              final otherName =
                  other?['name']?.toString() ?? 'Conversaci\u00f3n';
              final otherPhoto = other?['profilePicture']?.toString();
              return Card(
                margin: EdgeInsets.zero,
                child: InkWell(
                  onTap: () {
                    widget.realtime.joinConversation(
                      conversation['id'].toString(),
                    );
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          api: widget.api,
                          conversationId: conversation['id'].toString(),
                          otherUserId: other?['id']?.toString(),
                          otherUserName: otherName,
                          otherUserPhoto: otherPhoto,
                          realtime: widget.realtime,
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundImage: otherPhoto != null
                              ? NetworkImage(otherPhoto)
                              : null,
                          child: otherPhoto == null
                              ? Text(
                                  initials(otherName),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                otherName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                (lastMessage as Map?)?['content']?.toString() ??
                                    'Sin mensajes recientes',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF666666),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: Color(0xFF999999),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.api,
    required this.conversationId,
    this.otherUserId,
    this.otherUserName,
    this.otherUserPhoto,
    this.realtime,
  });

  final ApiClient api;
  final String conversationId;
  final String? otherUserId;
  final String? otherUserName;
  final String? otherUserPhoto;
  final RealtimeService? realtime;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _DealPanel extends StatelessWidget {
  const _DealPanel({
    required this.deal,
    required this.currentUserId,
    required this.busy,
    required this.onCreate,
    required this.onAccept,
    required this.onFinish,
    required this.onReview,
  });

  final Map<String, dynamic>? deal;
  final String? currentUserId;
  final bool busy;
  final VoidCallback? onCreate;
  final VoidCallback onAccept;
  final VoidCallback onFinish;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentDeal = deal;
    String title = 'Realizar trato';
    String subtitle =
        'Cuando acuerden el trabajo, inicien el trato desde aqu\u00ed.';
    Widget action = FilledButton.icon(
      onPressed: busy ? null : onCreate,
      icon: const Icon(Icons.handshake_outlined, size: 16),
      label: const Text('Realizar trato'),
    );

    if (currentDeal != null) {
      final status = currentDeal['status']?.toString() ?? 'PENDING';
      final isClient = currentDeal['clientId']?.toString() == currentUserId;
      final other = isClient
          ? currentDeal['provider'] as Map?
          : currentDeal['client'] as Map?;
      final otherName = other?['name']?.toString() ?? 'La otra parte';
      final accepted = isClient
          ? currentDeal['clientAcceptedAt'] != null
          : currentDeal['providerAcceptedAt'] != null;
      final finished = isClient
          ? currentDeal['clientFinishedAt'] != null
          : currentDeal['providerFinishedAt'] != null;
      final reviews = (currentDeal['reviews'] as List?) ?? [];
      final alreadyReviewed = reviews.any(
        (item) => (item as Map?)?['reviewerId']?.toString() == currentUserId,
      );

      if (status == 'COMPLETED') {
        title = 'Trato completado';
        subtitle = alreadyReviewed
            ? 'Tu calificaci\u00f3n ya fue registrada.'
            : 'Ahora puedes calificar a la otra parte.';
        action = OutlinedButton.icon(
          onPressed: busy || alreadyReviewed ? null : onReview,
          icon: const Icon(Icons.star_outline, size: 16),
          label: Text(alreadyReviewed ? 'Calificado' : 'Calificar'),
        );
      } else if (status == 'IN_PROGRESS') {
        title = 'Trato en curso';
        subtitle = finished
            ? 'Ya marcaste finalizado. Falta la otra parte.'
            : 'Cuando terminen, marca el trabajo como finalizado.';
        action = FilledButton.icon(
          onPressed: busy || finished ? null : onFinish,
          icon: const Icon(Icons.task_alt, size: 16),
          label: Text(finished ? 'Finalizado' : 'Finalizar'),
        );
      } else {
        title = 'Trato pendiente';
        subtitle = accepted
            ? 'Ya aceptaste. Falta $otherName.'
            : '$otherName ya hizo trato, faltas t\u00fa.';
        action = FilledButton.icon(
          onPressed: busy || accepted ? null : onAccept,
          icon: const Icon(Icons.check_circle_outline, size: 16),
          label: Text(accepted ? 'Aceptado' : 'Aceptar'),
        );
      }
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD9D7CF)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 360;
          final textBlock = Row(
            children: [
              Icon(
                Icons.handshake_outlined,
                size: 18,
                color: const Color(0xFF0A66C2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(subtitle, style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [textBlock, const SizedBox(height: 10), action],
            );
          }

          return Row(
            children: [
              Expanded(child: textBlock),
              const SizedBox(width: 8),
              action,
            ],
          );
        },
      ),
    );
  }
}

class _ChatScreenState extends State<ChatScreen> {
  final text = TextEditingController();
  final picker = ImagePicker();
  Timer? _dealTimer;
  late Future<List<dynamic>> messages;
  String? _currentUserId;
  String? _myPhoto;
  Map<String, dynamic>? _deal;
  bool _dealBusy = false;
  bool sending = false;

  bool _otherTyping = false;
  bool _isTyping = false;
  Timer? _typingDebounce;

  @override
  void initState() {
    super.initState();
    widget.realtime?.joinConversation(widget.conversationId);
    messages = loadMessages();
    _dealTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _refreshDealOnly();
    });
    text.addListener(_onTextChanged);
    _setupTypingListeners();
  }

  @override
  void dispose() {
    _dealTimer?.cancel();
    _typingDebounce?.cancel();
    if (_isTyping) {
      widget.realtime?.emitTypingStop(widget.conversationId);
    }
    widget.realtime?.leaveConversation(widget.conversationId);
    widget.realtime?.onTypingStart = null;
    widget.realtime?.onTypingStop = null;
    widget.realtime?.onMessageNew = null;
    widget.realtime?.onMessageChanged = null;
    text.removeListener(_onTextChanged);
    text.dispose();
    super.dispose();
  }

  void _setupTypingListeners() {
    final rt = widget.realtime;
    if (rt == null) return;
    rt.onTypingStart = (convId, userId) {
      if (convId != widget.conversationId) return;
      if (userId == _currentUserId) return;
      if (!mounted) return;
      setState(() => _otherTyping = true);
    };
    rt.onTypingStop = (convId, userId) {
      if (convId != widget.conversationId) return;
      if (userId == _currentUserId) return;
      if (!mounted) return;
      setState(() => _otherTyping = false);
    };
    rt.onMessageNew = (message) {
      if (message['conversationId']?.toString() != widget.conversationId) {
        return;
      }
      _reloadMessagesFromRealtime();
    };
    rt.onMessageChanged = (message) {
      if (message['conversationId']?.toString() != widget.conversationId) {
        return;
      }
      _reloadMessagesFromRealtime();
    };
  }

  void _reloadMessagesFromRealtime() {
    if (!mounted) return;
    setState(() {
      messages = loadMessages();
    });
  }

  void _onTextChanged() {
    final rt = widget.realtime;
    if (rt == null) return;
    if (text.text.isEmpty) {
      if (_isTyping) {
        _isTyping = false;
        _typingDebounce?.cancel();
        rt.emitTypingStop(widget.conversationId);
      }
      return;
    }
    if (!_isTyping) {
      _isTyping = true;
      rt.emitTypingStart(widget.conversationId);
    }
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 2), () {
      if (_isTyping) {
        _isTyping = false;
        rt.emitTypingStop(widget.conversationId);
      }
    });
  }

  Future<List<dynamic>> loadMessages() async {
    final data = await widget.api.get(
      '/conversations/${widget.conversationId}/messages',
    );
    if (_currentUserId == null) {
      final me = await widget.api.get('/users/me');
      final meData = Map<String, dynamic>.from(me['data'] as Map);
      _currentUserId = meData['id']?.toString();
      _myPhoto = meData['profilePicture']?.toString();
    }
    await _loadDeal();
    return dataList(data);
  }

  Future<void> _loadDeal() async {
    try {
      final response = await widget.api.get('/deals');
      final deals = dataList(response);
      final conversationDeals = deals
          .where(
            (item) =>
                (item as Map)['conversationId']?.toString() ==
                    widget.conversationId &&
                item['status']?.toString() != 'CANCELLED',
          )
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      _deal = conversationDeals.isEmpty ? null : conversationDeals.first;
    } catch (_) {}
  }

  Future<void> _refreshDealOnly() async {
    if (!mounted || _currentUserId == null) return;
    final previousSignature = _deal.toString();
    await _loadDeal();
    if (!mounted) return;
    if (previousSignature != _deal.toString()) setState(() {});
  }

  Future<void> send() async {
    final content = text.text.trim();
    if (content.isEmpty) return;
    setState(() => sending = true);
    try {
      await widget.api.post(
        '/conversations/${widget.conversationId}/messages',
        {'type': 'TEXT', 'content': content},
      );
      if (_isTyping) {
        _isTyping = false;
        _typingDebounce?.cancel();
        widget.realtime?.emitTypingStop(widget.conversationId);
      }
      text.clear();
      setState(() {
        messages = loadMessages();
      });
    } on TimeoutException {
      if (mounted) {
        showSnack(context, 'No se pudo enviar. Revisa tu conexi\u00f3n.');
      }
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> sendImage() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1400,
      );
      if (image == null) return;
      setState(() => sending = true);
      final upload = await widget.api.uploadBytes(
        path: '/uploads/messages',
        fieldName: 'image',
        bytes: await image.readAsBytes(),
        filename: image.name,
      );
      final data = Map<String, dynamic>.from(upload['data'] as Map);
      await widget.api
          .post('/conversations/${widget.conversationId}/messages', {
            'type': 'IMAGE',
            'imageUrl': data['imageUrl'],
            'cloudinaryPublicId': data['cloudinaryPublicId'],
          });
      setState(() {
        messages = loadMessages();
      });
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> editMessage(Map<String, dynamic> message) async {
    final controller = TextEditingController(
      text: message['content']?.toString() ?? '',
    );
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Editar mensaje'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.trim().isEmpty) return;
    await widget.api.patch(
      '/conversations/${widget.conversationId}/messages/${message['id']}',
      {'content': value.trim()},
    );
    setState(() {
      messages = loadMessages();
    });
  }

  Future<void> deleteMessage(Map<String, dynamic> message) async {
    await widget.api.delete(
      '/conversations/${widget.conversationId}/messages/${message['id']}',
    );
    setState(() {
      messages = loadMessages();
    });
  }

  Future<void> _refreshChat() async {
    setState(() {
      messages = loadMessages();
    });
    await messages;
  }

  Future<void> _createDeal() async {
    if (_currentUserId == null || widget.otherUserId == null) return;
    final role = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Realizar trato'),
        content: const Text('Define qui\u00e9n es el cliente en este acuerdo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'provider'),
            child: const Text('Yo soy trabajador'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'client'),
            child: const Text('Yo soy cliente'),
          ),
        ],
      ),
    );
    if (role == null) return;

    setState(() => _dealBusy = true);
    try {
      final isClient = role == 'client';
      final response = await widget.api.post('/deals', {
        'conversationId': widget.conversationId,
        'clientId': isClient ? _currentUserId : widget.otherUserId,
        'providerId': isClient ? widget.otherUserId : _currentUserId,
      });
      _deal = Map<String, dynamic>.from(response['data'] as Map);
      if (mounted) {
        showSnack(context, 'Trato enviado. Falta que la otra parte acepte.');
      }
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => _dealBusy = false);
    }
  }

  Future<void> _acceptDeal() async {
    final deal = _deal;
    if (deal == null) return;
    setState(() => _dealBusy = true);
    try {
      final response = await widget.api.post('/deals/${deal['id']}/accept', {});
      _deal = Map<String, dynamic>.from(response['data'] as Map);
      if (mounted) showSnack(context, 'Trato aceptado.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => _dealBusy = false);
    }
  }

  Future<void> _finishDeal() async {
    final deal = _deal;
    if (deal == null) return;
    setState(() => _dealBusy = true);
    try {
      final response = await widget.api.post('/deals/${deal['id']}/finish', {});
      _deal = Map<String, dynamic>.from(response['data'] as Map);
      final completed = _deal?['status']?.toString() == 'COMPLETED';
      if (mounted) {
        showSnack(
          context,
          completed
              ? 'Trabajo completado. Ya pueden calificarse.'
              : 'Marcado como finalizado. Falta la otra parte.',
        );
      }
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => _dealBusy = false);
    }
  }

  Future<void> _reviewDeal() async {
    final deal = _deal;
    if (deal == null) return;
    int rating = 5;
    final comment = TextEditingController();
    final shouldSend = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: const Text('Calificar trato'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (index) => IconButton(
                    onPressed: () => setDialogState(() => rating = index + 1),
                    icon: Icon(
                      Icons.star,
                      color: index < rating ? Colors.amber : Colors.grey,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: comment,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Comentario opcional',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Enviar'),
            ),
          ],
        ),
      ),
    );
    if (shouldSend != true) {
      comment.dispose();
      return;
    }

    setState(() => _dealBusy = true);
    try {
      await widget.api.post('/reviews', {
        'dealId': deal['id'],
        'rating': rating,
        'comment': comment.text.trim().isEmpty ? null : comment.text.trim(),
      });
      if (mounted) showSnack(context, 'Calificaci\u00f3n enviada.');
      await _refreshChat();
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      comment.dispose();
      if (mounted) setState(() => _dealBusy = false);
    }
  }

  void openOtherProfile() {
    final id = widget.otherUserId;
    if (id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicProfileScreen(api: widget.api, userId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F2EF),
      appBar: AppBar(
        title: InkWell(
          onTap: openOtherProfile,
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundImage: widget.otherUserPhoto != null
                    ? NetworkImage(widget.otherUserPhoto!)
                    : null,
                child: widget.otherUserPhoto == null
                    ? Text(
                        initials(widget.otherUserName ?? 'U'),
                        style: const TextStyle(fontSize: 11),
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.otherUserName ?? 'Chat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          _DealPanel(
            deal: _deal,
            currentUserId: _currentUserId,
            busy: _dealBusy,
            onCreate: widget.otherUserId == null || _currentUserId == null
                ? null
                : _createDeal,
            onAccept: _acceptDeal,
            onFinish: _finishDeal,
            onReview: _reviewDeal,
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: messages,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingList();
                }
                final items = snapshot.data ?? [];
                final userId = _currentUserId;

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final message = Map<String, dynamic>.from(
                      items[items.length - 1 - index] as Map,
                    );
                    final senderId = message['senderId']?.toString() ?? '';
                    final isMine = senderId == userId && userId != null;
                    final type = message['type']?.toString() ?? 'TEXT';
                    final content = message['content']?.toString();
                    final imageUrl = message['imageUrl']?.toString();
                    final sender = message['sender'] as Map?;
                    final senderPhoto = sender?['profilePicture']?.toString();
                    final senderName = sender?['name']?.toString() ?? '';

                    return GestureDetector(
                      onLongPress: !isMine
                          ? null
                          : () => showModalBottomSheet<void>(
                              context: context,
                              builder: (ctx) => SafeArea(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (type == 'TEXT')
                                      ListTile(
                                        leading: const Icon(
                                          Icons.edit_outlined,
                                        ),
                                        title: const Text('Editar'),
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          editMessage(message);
                                        },
                                      ),
                                    ListTile(
                                      leading: const Icon(Icons.delete_outline),
                                      title: const Text('Eliminar'),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        deleteMessage(message);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          textDirection: isMine
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundImage: isMine
                                  ? (_myPhoto != null
                                        ? NetworkImage(_myPhoto!)
                                        : null)
                                  : (senderPhoto != null
                                        ? NetworkImage(senderPhoto)
                                        : null),
                              child:
                                  (isMine && _myPhoto == null) ||
                                      (!isMine && senderPhoto == null)
                                  ? Text(
                                      initials(isMine ? 'T\u00fa' : senderName),
                                      style: const TextStyle(fontSize: 9),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.7,
                                ),
                                child: Column(
                                  crossAxisAlignment: isMine
                                      ? CrossAxisAlignment.end
                                      : CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 13,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isMine
                                            ? const Color(0xFF0A66C2)
                                            : Colors.white,
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(12),
                                          topRight: const Radius.circular(12),
                                          bottomLeft: Radius.circular(
                                            isMine ? 12 : 3,
                                          ),
                                          bottomRight: Radius.circular(
                                            isMine ? 3 : 12,
                                          ),
                                        ),
                                        border: !isMine
                                            ? Border.all(
                                                color: const Color(0xFFD9D7CF),
                                              )
                                            : null,
                                      ),
                                      child: type == 'IMAGE' && imageUrl != null
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: Image.network(
                                                imageUrl,
                                                width: 210,
                                                fit: BoxFit.contain,
                                              ),
                                            )
                                          : Text(
                                              content ?? '',
                                              style: TextStyle(
                                                color: isMine
                                                    ? Colors.white
                                                    : const Color(0xFF333333),
                                                fontSize: 14,
                                              ),
                                            ),
                                    ),
                                    if (message['createdAt'] != null)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: 2,
                                          left: 4,
                                          right: 4,
                                        ),
                                        child: Text(
                                          formatDate(
                                            message['createdAt']?.toString(),
                                          ),
                                          style: theme.textTheme.labelSmall,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_otherTyping)
            _TypingIndicator(userName: widget.otherUserName ?? ''),
          Container(
            color: Colors.white,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: sending ? null : sendImage,
                      icon: const Icon(
                        Icons.image_outlined,
                        size: 22,
                        color: Color(0xFF666666),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: text,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Mensaje',
                          hintStyle: const TextStyle(color: Color(0xFF999999)),
                          filled: true,
                          fillColor: const Color(0xFFF3F2EF),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(
                              color: Color(0xFF0A66C2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: sending ? null : send,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF0A66C2),
                        foregroundColor: Colors.white,
                        shape: const CircleBorder(),
                      ),
                      icon: sending
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator({required this.userName});

  final String userName;

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _anim1;
  late final Animation<double> _anim2;
  late final Animation<double> _anim3;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _anim1 = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.3, curve: Curves.easeInOut),
      ),
    );
    _anim2 = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.45, curve: Curves.easeInOut),
      ),
    );
    _anim3 = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.6, curve: Curves.easeInOut),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Text(
              '${widget.userName} est\u00e1 escribiendo',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(width: 6),
            _dot(_anim1),
            _dot(_anim2),
            _dot(_anim3),
          ],
        ),
      ),
    );
  }

  Widget _dot(Animation<double> anim) {
    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        final size = 4.0 + (anim.value * 4.0);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1.5),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}
