part of 'main.dart';

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.firstName,
    required this.greeting,
    required this.onProfile,
  });

  final String firstName;
  final String greeting;
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/MySkoller Green Commute Banner.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => const Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _HeaderArtworkPainter()),
                Positioned(
                  top: 37,
                  right: 3,
                  width: 154,
                  height: 92,
                  child: CustomPaint(painter: _VanPainter()),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            top: 31,
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: TextStyle(
                      color: _ink,
                      fontSize: 18,
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '$firstName!',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _green,
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onProfile != null)
            Positioned(
              right: 18,
              top: 22,
              child: IconButton.filledTonal(
                tooltip: 'Edit profile',
                onPressed: onProfile,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.88),
                  foregroundColor: _green,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.person_outline),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.fullName,
    required this.photo,
    required this.isComplete,
    required this.missingDetails,
    required this.onPressed,
  });

  final String fullName;
  final Uint8List? photo;
  final bool isComplete;
  final String missingDetails;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final displayName = fullName.trim().isEmpty
        ? 'Add your full name'
        : fullName;
    return _GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Semantics(
            image: true,
            label: photo == null ? 'Profile placeholder' : 'Profile photo',
            excludeSemantics: true,
            child: CircleAvatar(
              radius: 25,
              backgroundColor: const Color(0xFFDDEEDF),
              backgroundImage: photo == null ? null : MemoryImage(photo!),
              child: photo == null
                  ? const Icon(Icons.person_outline, color: _green, size: 28)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 2,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Row(
                    key: ValueKey(isComplete),
                    children: [
                      Icon(
                        isComplete
                            ? Icons.check_circle_outline
                            : Icons.info_outline,
                        color: isComplete ? _green : const Color(0xFF80530D),
                        size: 17,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          isComplete
                              ? 'Profile complete'
                              : 'Profile incomplete · Missing $missingDetails',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isComplete
                                ? _green
                                : const Color(0xFF70480A),
                            fontSize: 12,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: isComplete ? 'Edit profile' : 'Complete profile',
            onPressed: onPressed,
            color: _green,
            icon: const Icon(Icons.edit_outlined, size: 19),
          ),
        ],
      ),
    );
  }
}
