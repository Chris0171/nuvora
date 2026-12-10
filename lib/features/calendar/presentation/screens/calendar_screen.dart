import 'package:flutter/material.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';

enum CalendarView { day, week, month }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    this.initialDate,
    this.clock,
  });

  final DateTime? initialDate;
  final DateTime Function()? clock;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _selectedDate;
  CalendarView _view = CalendarView.month;

  DateTime get _today => _dateOnly((widget.clock ?? DateTime.now)());

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  @override
  void initState() {
    super.initState();
    _selectedDate = _dateOnly(
      widget.initialDate ?? (widget.clock ?? DateTime.now)(),
    );
  }

  void _selectDate(DateTime date) => setState(() {
    _selectedDate = _dateOnly(date);
  });

  void _movePeriod(int amount) {
    setState(() {
      switch (_view) {
        case CalendarView.day:
          _selectedDate = _selectedDate.add(Duration(days: amount));
        case CalendarView.week:
          _selectedDate = _selectedDate.add(Duration(days: amount * 7));
        case CalendarView.month:
          final month = DateTime(
            _selectedDate.year,
            _selectedDate.month + amount,
            1,
          );
          final day = _selectedDate.day.clamp(
            1,
            DateUtils.getDaysInMonth(month.year, month.month),
          );
          _selectedDate = DateTime(month.year, month.month, day);
      }
    });
  }

  String _periodTitle(MaterialLocalizations localizations) {
    switch (_view) {
      case CalendarView.day:
        return localizations.formatFullDate(_selectedDate);
      case CalendarView.week:
        final start = _weekStart(_selectedDate);
        final end = start.add(const Duration(days: 6));
        return '${localizations.formatMediumDate(start)} – ${localizations.formatMediumDate(end)}';
      case CalendarView.month:
        return localizations.formatMonthYear(_selectedDate);
    }
  }

  DateTime _weekStart(DateTime date) =>
      _dateOnly(date).subtract(Duration(days: date.weekday - DateTime.monday));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final horizontalPadding = AppResponsive.pagePadding(context);

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AppResponsive.maxContentWidth(context),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                AppSpacing.lg,
                horizontalPadding,
                112,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Icon(
                          Icons.calendar_month_rounded,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Planning',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                            Text(
                              'Calendar',
                              style: theme.textTheme.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _buildPeriodCard(context, localizations),
                  const SizedBox(height: AppSpacing.lg),
                  AnimatedSwitcher(
                    duration: AppMotion.resolvedDuration(
                      context,
                      AppMotion.duration,
                    ),
                    switchInCurve: AppMotion.resolvedCurve(
                      context,
                      AppMotion.curve,
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_view),
                      child: switch (_view) {
                        CalendarView.month => _buildMonth(
                          context,
                          localizations,
                        ),
                        CalendarView.week => _buildWeek(context, localizations),
                        CalendarView.day => _buildDay(context, localizations),
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _buildSelectedDayCard(context, localizations),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodCard(
    BuildContext context,
    MaterialLocalizations localizations,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  key: const ValueKey('calendar-previous'),
                  tooltip: 'Previous period',
                  onPressed: () => _movePeriod(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: AppMotion.duration,
                    child: Text(
                      _periodTitle(localizations),
                      key: ValueKey(_periodTitle(localizations)),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('calendar-next'),
                  tooltip: 'Next period',
                  onPressed: () => _movePeriod(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (MediaQuery.sizeOf(context).width < 430)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _todayButton(),
                  Center(child: _viewSelector(context)),
                ],
              )
            else
              Row(
                children: [
                  _todayButton(),
                  const Spacer(),
                  _viewSelector(context),
                ],
              ),
            Divider(color: scheme.outlineVariant.withValues(alpha: 0.6)),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                switch (_view) {
                  CalendarView.day => 'A closer look at your selected day',
                  CalendarView.week => 'Choose a day from this week',
                  CalendarView.month => 'Choose a day to plan ahead',
                },
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _todayButton() => TextButton.icon(
    key: const ValueKey('calendar-today'),
    onPressed: () => _selectDate(_today),
    icon: const Icon(Icons.today_outlined, size: 18),
    label: const Text('Today'),
  );

  Widget _viewSelector(BuildContext context) => SegmentedButton<CalendarView>(
    showSelectedIcon: false,
    segments: const [
      ButtonSegment(value: CalendarView.day, label: Text('Day')),
      ButtonSegment(value: CalendarView.week, label: Text('Week')),
      ButtonSegment(value: CalendarView.month, label: Text('Month')),
    ],
    selected: {_view},
    onSelectionChanged: (selection) => setState(() => _view = selection.first),
    style: ButtonStyle(
      visualDensity: VisualDensity.compact,
      textStyle: WidgetStatePropertyAll(Theme.of(context).textTheme.labelSmall),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
    ),
  );

  Widget _buildMonth(
    BuildContext context,
    MaterialLocalizations localizations,
  ) {
    final weekdays = const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final firstOfMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    final firstOffset = firstOfMonth.weekday - DateTime.monday;
    final firstVisible = firstOfMonth.subtract(Duration(days: firstOffset));

    return Card(
      key: const ValueKey('calendar-month-view'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                for (var index = 0; index < weekdays.length; index++)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          weekdays[index],
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            GridView.builder(
              key: const ValueKey('calendar-month-grid'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 42,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1.08,
              ),
              itemBuilder: (context, index) {
                final date = firstVisible.add(Duration(days: index));
                return _buildDateCell(
                  context,
                  date,
                  isInCurrentMonth: date.month == _selectedDate.month,
                  localizations: localizations,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeek(BuildContext context, MaterialLocalizations localizations) {
    final start = _weekStart(_selectedDate);
    return Card(
      key: const ValueKey('calendar-week-view'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            for (var day = 0; day < 7; day++)
              Expanded(
                child: _buildDateCell(
                  context,
                  start.add(Duration(days: day)),
                  isInCurrentMonth: true,
                  localizations: localizations,
                  compact: true,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateCell(
    BuildContext context,
    DateTime date, {
    required bool isInCurrentMonth,
    required MaterialLocalizations localizations,
    bool compact = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = DateUtils.isSameDay(date, _selectedDate);
    final today = DateUtils.isSameDay(date, _today);
    final foreground = selected
        ? scheme.onPrimary
        : isInCurrentMonth
        ? scheme.onSurface
        : scheme.onSurfaceVariant.withValues(alpha: 0.5);

    return Semantics(
      button: true,
      selected: selected,
      label: localizations.formatFullDate(date),
      child: Padding(
        padding: EdgeInsets.all(compact ? 1 : 2),
        child: Material(
          color: selected ? scheme.primary : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: today && !selected
                ? BorderSide(color: scheme.primary, width: 1.4)
                : BorderSide.none,
          ),
          child: InkWell(
            key: ValueKey(
              'calendar-date-${date.year}-${date.month}-${date.day}',
            ),
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () => _selectDate(date),
            child: SizedBox(
              height: compact ? 66 : 42,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (compact)
                    Text(
                      const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday -
                          1],
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: selected
                            ? foreground.withValues(alpha: 0.82)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  Text(
                    '${date.day}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: selected || today
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDay(BuildContext context, MaterialLocalizations localizations) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const ValueKey('calendar-day-view'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Icon(Icons.wb_sunny_outlined, size: 32, color: scheme.primary),
            const SizedBox(height: AppSpacing.sm),
            Text(
              localizations.formatFullDate(_selectedDate),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              DateUtils.isSameDay(_selectedDate, _today)
                  ? 'Today'
                  : 'Selected day',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final hour in [9, 12, 15])
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        '${hour.toString().padLeft(2, '0')}:00',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: scheme.outlineVariant.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedDayCard(
    BuildContext context,
    MaterialLocalizations localizations,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      key: const ValueKey('calendar-selected-day'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.event_available_outlined, color: scheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizations.formatFullDate(_selectedDate),
                  key: const ValueKey('calendar-selected-date-label'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Your plans will appear here in a future update.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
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
