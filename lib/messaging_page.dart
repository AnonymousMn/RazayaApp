part of 'main.dart';

class DriverMessagingPage extends StatefulWidget {
  const DriverMessagingPage({
    super.key,
    this.pickupAddress = '',
    this.pickupLocation,
  });

  final String pickupAddress;
  final OpenStreetMapPlace? pickupLocation;

  @override
  State<DriverMessagingPage> createState() => _DriverMessagingPageState();
}

class _DriverMessagingPageState extends State<DriverMessagingPage> {
  final _messageController = TextEditingController();
  final _messages = <_ChatMessage>[
    const _ChatMessage(
      text: 'Hi Guest, I’m on my way. I’ll be there by 6:30 AM.',
      isMine: false,
    ),
    const _ChatMessage(text: 'Thanks, I’ll be ready.', isMine: true),
  ];
  Uint8List? _pendingPhoto;
  bool _isSending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _choosePhoto() async {
    final photo = await _pickProfilePhoto(context);
    if (photo != null && mounted) setState(() => _pendingPhoto = photo);
  }

  void _sendMessage() {
    if (_isSending) return;
    final text = _messageController.text.trim();
    final photo = _pendingPhoto;
    if (text.isEmpty && photo == null) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);
    Future<void>.delayed(_previewActionDelay, () {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            text: text.isEmpty ? null : text,
            photo: photo,
            isMine: true,
          ),
        );
        _pendingPhoto = null;
        _messageController.clear();
        _isSending = false;
      });
      _showMessage('Message added to preview only; it was not sent.');
    });
  }

  void _sharePickupLocation() {
    final location = widget.pickupLocation;
    if (location == null) {
      _showMessage(
        'Select a pickup address from OpenStreetMap to share its coordinates.',
      );
      return;
    }
    if (_isSending) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);
    Future<void>.delayed(_previewActionDelay, () {
      if (!mounted) return;
      final latitude = location.latitude.toStringAsFixed(6);
      final longitude = location.longitude.toStringAsFixed(6);
      setState(() {
        _messages.add(
          _ChatMessage(
            text:
                'Pickup: ${widget.pickupAddress}\n'
                'Latitude: $latitude\n'
                'Longitude: $longitude\n'
                'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude',
            isMine: true,
          ),
        );
        _isSending = false;
      });
      _showMessage('Location added to preview only; it was not sent.');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: Color(0xFFE5F3E2),
              child: Text(
                'DM',
                style: TextStyle(
                  color: _green,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'David Makhubela',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Your driver',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Share pickup location',
            onPressed: _isSending ? null : _sharePickupLocation,
            icon: const Icon(Icons.location_on_outlined),
          ),
          IconButton(
            tooltip: 'Call driver',
            onPressed: () => _showMessage('Calling David Makhubela…'),
            style: IconButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.call_rounded, size: 20),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                itemCount: _messages.length,
                itemBuilder: (context, index) => _MessageBubble(
                  message: _messages[_messages.length - 1 - index],
                ),
              ),
            ),
            _MessageComposer(
              controller: _messageController,
              pendingPhoto: _pendingPhoto,
              isSending: _isSending,
              onChoosePhoto: _choosePhoto,
              onRemovePhoto: () => setState(() => _pendingPhoto = null),
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({this.text, this.photo, required this.isMine});

  final String? text;
  final Uint8List? photo;
  final bool isMine;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final alignment = message.isMine
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;
    return Align(
      alignment: message.isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: message.isMine ? const Color(0xFFE5F4E2) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(message.isMine ? 18 : 5),
            bottomRight: Radius.circular(message.isMine ? 5 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: alignment,
          children: [
            if (message.photo case final photo?)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  photo,
                  width: 220,
                  height: 180,
                  fit: BoxFit.cover,
                  semanticLabel: 'Photo message',
                ),
              ),
            if (message.text case final text?)
              Padding(
                padding: EdgeInsets.only(top: message.photo == null ? 0 : 8),
                child: Text(
                  text,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.pendingPhoto,
    required this.isSending,
    required this.onChoosePhoto,
    required this.onRemovePhoto,
    required this.onSend,
  });

  final TextEditingController controller;
  final Uint8List? pendingPhoto;
  final bool isSending;
  final VoidCallback onChoosePhoto;
  final VoidCallback onRemovePhoto;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE7EAE7))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pendingPhoto case final photo?)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      photo,
                      width: 72,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: -7,
                    right: -7,
                    child: IconButton(
                      tooltip: 'Remove photo',
                      onPressed: isSending ? null : onRemovePhoto,
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        backgroundColor: _ink,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              IconButton(
                tooltip: 'Add a photo',
                onPressed: isSending ? null : onChoosePhoto,
                color: _green,
                icon: const Icon(Icons.camera_alt_outlined),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: !isSending,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Message your driver',
                    filled: true,
                    fillColor: const Color(0xFFF3F5F3),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => onSend(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Send message',
                onPressed: isSending ? null : onSend,
                style: IconButton.styleFrom(backgroundColor: _green),
                icon: isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 19),
              ),
            ],
          ),
          if (isSending)
            const Padding(
              padding: EdgeInsets.only(left: 12, top: 6),
              child: Text(
                'Sending…',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
