import 'package:flutter/material.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/features/reminders/application/reminder_filters.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class ReminderFiltersSheet extends StatefulWidget {
  const ReminderFiltersSheet({super.key, required this.initialFilters});

  final ReminderFilters initialFilters;

  @override
  State<ReminderFiltersSheet> createState() => _ReminderFiltersSheetState();
}

class _ReminderFiltersSheetState extends State<ReminderFiltersSheet> {
  late ReminderStatusFilter _status;
  late ReminderDateFilter _date;
  ReminderType? _type;
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  @override
  void initState() {
    super.initState();
    _status = widget.initialFilters.status;
    _date = widget.initialFilters.date;
    _type = widget.initialFilters.type;
    _customStartDate = widget.initialFilters.customStartDate;
    _customEndDate = widget.initialFilters.customEndDate;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            strings.remindersFilterTitle,
                            style: AppTypography.headlineMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: strings.notesCloseFilters,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<ReminderStatusFilter>(
                      key: const ValueKey('reminder-filter-status'),
                      initialValue: _status,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: strings.remindersStatus,
                      ),
                      items: ReminderStatusFilter.values
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(_statusLabel(value)),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value != null) setState(() => _status = value);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<ReminderDateFilter>(
                      key: const ValueKey('reminder-filter-date'),
                      initialValue: _date,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: strings.remindersDate,
                      ),
                      items: ReminderDateFilter.values
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(_dateLabel(value)),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value == null) return;
                        if (value == ReminderDateFilter.custom) {
                          final previousDate = _date;
                          setState(() => _date = value);
                          _pickCustomRange(revertDate: previousDate);
                        } else {
                          setState(() => _date = value);
                        }
                      },
                    ),
                    if (_date == ReminderDateFilter.custom) ...[
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton.icon(
                        key: const ValueKey('reminder-filter-custom-range'),
                        onPressed: _pickCustomRange,
                        icon: const Icon(Icons.date_range),
                        label: Text(_customRangeLabel()),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      key: const ValueKey('reminder-filter-type'),
                      initialValue: _type?.name ?? 'all',
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: strings.remindersType,
                      ),
                      items: [
                        DropdownMenuItem<String>(
                          value: 'all',
                          child: Text(strings.remindersAllTypes),
                        ),
                        ...ReminderType.values.map(
                          (value) => DropdownMenuItem<String>(
                            value: value.name,
                            child: Text(_typeLabel(value)),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _type = value == null || value == 'all'
                              ? null
                              : ReminderType.values.byName(value);
                        });
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        TextButton(
                          key: const ValueKey('reminder-filter-clear-all'),
                          onPressed: _clearDraft,
                          child: Text(strings.clearAll),
                        ),
                        FilledButton(
                          key: const ValueKey('reminder-filter-apply'),
                          onPressed: () {
                            Navigator.pop(
                              context,
                              ReminderFilters(
                                status: _status,
                                date: _date,
                                type: _type,
                                customStartDate: _customStartDate,
                                customEndDate: _customEndDate,
                              ),
                            );
                          },
                          child: Text(strings.showResults),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickCustomRange({ReminderDateFilter? revertDate}) async {
    final now = DateTime.now();
    final earliest = DateTime(now.year - 20);
    final latest = DateTime(now.year + 20, 12, 31);
    final firstDate = _customStartDate?.isBefore(earliest) == true
        ? _customStartDate!
        : earliest;
    final lastDate = _customEndDate?.isAfter(latest) == true
        ? _customEndDate!
        : latest;
    final selected = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: _customStartDate != null && _customEndDate != null
          ? DateTimeRange(start: _customStartDate!, end: _customEndDate!)
          : null,
    );
    if (!mounted) return;
    if (selected == null) {
      if (revertDate != null) setState(() => _date = revertDate);
      return;
    }
    setState(() {
      _customStartDate = selected.start;
      _customEndDate = selected.end;
    });
  }

  void _clearDraft() {
    setState(() {
      _status = ReminderStatusFilter.all;
      _date = ReminderDateFilter.any;
      _type = null;
      _customStartDate = null;
      _customEndDate = null;
    });
  }

  String _customRangeLabel() {
    if (_customStartDate == null || _customEndDate == null) {
      return AppLocalizations.of(context)!.chooseDateRange;
    }
    return '${_formatDate(_customStartDate!)} – ${_formatDate(_customEndDate!)}';
  }

  String _formatDate(DateTime date) {
    return MaterialLocalizations.of(context).formatShortDate(date);
  }

  String _statusLabel(ReminderStatusFilter value) {
    final strings = AppLocalizations.of(context)!;
    return switch (value) {
      ReminderStatusFilter.all => strings.remindersAll,
      ReminderStatusFilter.active => strings.remindersActive,
      ReminderStatusFilter.inactive => strings.remindersInactiveFilter,
    };
  }

  String _dateLabel(ReminderDateFilter value) {
    final strings = AppLocalizations.of(context)!;
    return switch (value) {
      ReminderDateFilter.any => strings.notesAnyDate,
      ReminderDateFilter.today => strings.notesToday,
      ReminderDateFilter.tomorrow => strings.remindersTomorrow,
      ReminderDateFilter.thisWeek => strings.remindersThisWeek,
      ReminderDateFilter.next7Days => strings.remindersNext7Days,
      ReminderDateFilter.thisMonth => strings.notesThisMonth,
      ReminderDateFilter.overdue => strings.remindersPastDue,
      ReminderDateFilter.custom => strings.notesCustomRange,
    };
  }

  String _typeLabel(ReminderType value) {
    final strings = AppLocalizations.of(context)!;
    return switch (value) {
      ReminderType.task => strings.remindersTask,
      ReminderType.note => strings.remindersNote,
    };
  }
}
