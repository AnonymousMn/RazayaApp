part of 'main.dart';

class _WeeklySchedulePage extends StatelessWidget {
  const _WeeklySchedulePage({
    required this.origin,
    required this.destination,
    required this.originType,
    required this.destinationType,
    required this.rideStatus,
    required this.onOpenRide,
  });

  final String origin;
  final String destination;
  final String originType;
  final String destinationType;
  final String rideStatus;
  final VoidCallback onOpenRide;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final friday = monday.add(const Duration(days: 4));
    final dateRange = monday.month == friday.month
        ? '${_monthName(monday.month)} ${monday.day}–${friday.day}'
        : '${_monthName(monday.month)} ${monday.day} – ${_monthName(friday.month)} ${friday.day}';

    return _ScrollMotionView(
      child: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
        children: [
          const Text(
            'WEEKLY OVERVIEW',
            style: TextStyle(
              color: _green,
              fontSize: 12,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              'Your school rides',
              style: TextStyle(
                color: _ink,
                fontSize: 26,
                height: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Plan ahead and know what is coming up.',
            style: TextStyle(color: _muted, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 18),
          _ScrollSquashCard(
            child: _GlassCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F1E4),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.calendar_month_outlined,
                      color: _green,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Week of $dateRange',
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Monday to Friday · 2 rides each day',
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Sample times shown for preview',
            style: TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 22),
          ...List<Widget>.generate(5, (index) {
            final date = monday.add(Duration(days: index));
            final isToday = date == today;
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _ScrollSquashCard(
                child: _ScheduleDayCard(
                  date: date,
                  dayName: _weekdays[index],
                  isToday: isToday,
                  origin: origin,
                  destination: destination,
                  originType: originType,
                  destinationType: destinationType,
                  morningStatus: isToday
                      ? rideStatus
                      : date.isBefore(today)
                      ? 'Completed'
                      : 'Scheduled',
                  returnStatus: date.isBefore(today)
                      ? 'Completed'
                      : 'Scheduled',
                  onOpenRide: isToday ? onOpenRide : null,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _FareBalancePage extends StatelessWidget {
  const _FareBalancePage({required this.isPaying, required this.onPay});

  final bool isPaying;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    return _ScrollMotionView(
      child: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
        children: [
          const Text(
            'FARE ACCOUNT',
            style: TextStyle(
              color: _green,
              fontSize: 12,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              'Fare balance',
              style: TextStyle(
                color: _ink,
                fontSize: 26,
                height: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'View what you owe for your rides.',
            style: TextStyle(color: _muted, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 22),
          _ScrollSquashCard(
            child: _GlassCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Balance due',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'R 250.00',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 34,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Example balance',
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: isPaying ? null : onPay,
            icon: isPaying
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.payments_outlined),
            label: Text(isPaying ? 'Preparing preview…' : 'Pay balance'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _green,
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleDayCard extends StatelessWidget {
  const _ScheduleDayCard({
    required this.date,
    required this.dayName,
    required this.isToday,
    required this.origin,
    required this.destination,
    required this.originType,
    required this.destinationType,
    required this.morningStatus,
    required this.returnStatus,
    required this.onOpenRide,
  });

  final DateTime date;
  final String dayName;
  final bool isToday;
  final String origin;
  final String destination;
  final String originType;
  final String destinationType;
  final String morningStatus;
  final String returnStatus;
  final VoidCallback? onOpenRide;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F1E4),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      dayName.substring(0, 3).toUpperCase(),
                      style: const TextStyle(
                        color: _green,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${date.day}',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 20,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        dayName,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_monthName(date.month)} ${date.day}',
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (isToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F1E4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Today',
                    style: TextStyle(
                      color: _green,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _ScheduleLeg(
            time: '06:10',
            label: 'School drop-off',
            route: '$originType · $origin → $destinationType · $destination',
            status: morningStatus,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 47, top: 12, bottom: 12),
            child: Container(height: 1, color: const Color(0xFFDCE8DD)),
          ),
          _ScheduleLeg(
            time: '14:30',
            label: 'Return ride',
            route: '$destinationType · $destination → $originType · $origin',
            status: returnStatus,
          ),
          if (onOpenRide != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onOpenRide,
                icon: const Icon(Icons.directions_bus_outlined, size: 18),
                label: const Text('Review today’s ride'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _green,
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: Color(0xFF9ABD9D)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleLeg extends StatelessWidget {
  const _ScheduleLeg({
    required this.time,
    required this.label,
    required this.route,
    required this.status,
  });

  final String time;
  final String label;
  final String route;
  final String status;

  @override
  Widget build(BuildContext context) {
    final statusText = switch (status) {
      'Pickup Confirmed' => 'Confirmed',
      'Ride Skipped' => 'Skipped',
      'Awaiting confirmation' => 'Needs confirmation',
      _ => status,
    };
    return Semantics(
      container: true,
      label: '$label at $time, $route, $statusText',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F7F1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.directions_bus_outlined,
              color: _green,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      time,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  route,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusText,
                  style: TextStyle(
                    color: status == 'Pickup Confirmed' ? _green : _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _monthName(int month) => const [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
][month - 1];
