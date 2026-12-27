import 'package:flutter/material.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/features/notes/application/note_filters.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class NoteFiltersSheet extends StatefulWidget {
  const NoteFiltersSheet({super.key, required this.initialFilters});

  final NoteFilters initialFilters;

  @override
  State<NoteFiltersSheet> createState() => _NoteFiltersSheetState();
}

class _NoteFiltersSheetState extends State<NoteFiltersSheet> {
  late NotePinnedFilter _pinned;
  late NoteArchiveFilter _archive;
  late NoteDateFilter _date;
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  @override
  void initState() {
    super.initState();
    _pinned = widget.initialFilters.pinned;
    _archive = widget.initialFilters.archive;
    _date = widget.initialFilters.date;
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
                            strings.notesFilterTitle,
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
                    KeyedSubtree(
                      key: ValueKey('note-filter-pinned-${_pinned.name}'),
                      child: DropdownButtonFormField<NotePinnedFilter>(
                        key: const ValueKey('note-filter-pinned-dropdown'),
                        initialValue: _pinned,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.notesFilterPinned,
                        ),
                        items: NotePinnedFilter.values
                            .map(
                              (filter) => DropdownMenuItem(
                                value: filter,
                                child: Text(_pinnedLabel(filter)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _pinned = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KeyedSubtree(
                      key: ValueKey('note-filter-archive-${_archive.name}'),
                      child: DropdownButtonFormField<NoteArchiveFilter>(
                        key: const ValueKey('note-filter-archive-dropdown'),
                        initialValue: _archive,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.notesArchived,
                        ),
                        items: NoteArchiveFilter.values
                            .map(
                              (filter) => DropdownMenuItem(
                                value: filter,
                                child: Text(_archiveLabel(filter)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _archive = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KeyedSubtree(
                      key: ValueKey('note-filter-date-${_date.name}'),
                      child: DropdownButtonFormField<NoteDateFilter>(
                        key: const ValueKey('note-filter-date-dropdown'),
                        initialValue: _date,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.notesFilterUpdated,
                        ),
                        items: NoteDateFilter.values
                            .map(
                              (filter) => DropdownMenuItem(
                                value: filter,
                                child: Text(_dateLabel(filter)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          if (value == null) return;
                          if (value == NoteDateFilter.custom) {
                            final previousDate = _date;
                            setState(() => _date = value);
                            _pickCustomRange(revertDate: previousDate);
                          } else {
                            setState(() => _date = value);
                          }
                        },
                      ),
                    ),
                    if (_date == NoteDateFilter.custom) ...[
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton.icon(
                        key: const ValueKey('note-filter-custom-date-range'),
                        onPressed: _pickCustomRange,
                        icon: const Icon(Icons.date_range),
                        label: Text(_customRangeLabel(context)),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        TextButton(
                          key: const ValueKey('note-filter-clear-all'),
                          onPressed: _clearDraft,
                          child: Text(strings.clearAll),
                        ),
                        FilledButton(
                          key: const ValueKey('note-filter-apply'),
                          onPressed: () {
                            Navigator.pop(
                              context,
                              NoteFilters(
                                pinned: _pinned,
                                archive: _archive,
                                date: _date,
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

  Future<void> _pickCustomRange({NoteDateFilter? revertDate}) async {
    final now = DateTime.now();
    final defaultFirstDate = DateTime(now.year - 20);
    final defaultLastDate = DateTime(now.year + 20, 12, 31);
    final firstDate =
        _customStartDate != null && _customStartDate!.isBefore(defaultFirstDate)
        ? _customStartDate!
        : defaultFirstDate;
    final lastDate =
        _customEndDate != null && _customEndDate!.isAfter(defaultLastDate)
        ? _customEndDate!
        : defaultLastDate;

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
      if (revertDate != null) {
        setState(() => _date = revertDate);
      }
      return;
    }

    setState(() {
      _date = NoteDateFilter.custom;
      _customStartDate = DateTime(
        selected.start.year,
        selected.start.month,
        selected.start.day,
      );
      _customEndDate = DateTime(
        selected.end.year,
        selected.end.month,
        selected.end.day,
      );
    });
  }

  String _customRangeLabel(BuildContext context) {
    final start = _customStartDate;
    final end = _customEndDate;
    if (start == null || end == null) {
      return AppLocalizations.of(context)!.chooseDateRange;
    }
    final localizations = MaterialLocalizations.of(context);
    return '${localizations.formatMediumDate(start)} – '
        '${localizations.formatMediumDate(end)}';
  }

  void _clearDraft() {
    setState(() {
      _pinned = NotePinnedFilter.all;
      _archive = NoteArchiveFilter.active;
      _date = NoteDateFilter.any;
      _customStartDate = null;
      _customEndDate = null;
    });
  }

  String _pinnedLabel(NotePinnedFilter filter) {
    final strings = AppLocalizations.of(context)!;
    switch (filter) {
      case NotePinnedFilter.all:
        return strings.notesAllLower;
      case NotePinnedFilter.pinned:
        return strings.notesPinnedFilter;
      case NotePinnedFilter.unpinned:
        return strings.notesUnpinnedFilter;
    }
  }

  String _archiveLabel(NoteArchiveFilter filter) {
    final strings = AppLocalizations.of(context)!;
    switch (filter) {
      case NoteArchiveFilter.all:
        return strings.notesAllLower;
      case NoteArchiveFilter.active:
        return strings.notesActiveFilter;
      case NoteArchiveFilter.archived:
        return strings.notesArchived;
    }
  }

  String _dateLabel(NoteDateFilter filter) {
    final strings = AppLocalizations.of(context)!;
    switch (filter) {
      case NoteDateFilter.any:
        return strings.notesAnyDate;
      case NoteDateFilter.today:
        return strings.notesToday;
      case NoteDateFilter.last7Days:
        return strings.notesLast7Days;
      case NoteDateFilter.last30Days:
        return strings.notesLast30Days;
      case NoteDateFilter.thisMonth:
        return strings.notesThisMonth;
      case NoteDateFilter.custom:
        return strings.notesCustomRange;
    }
  }
}
