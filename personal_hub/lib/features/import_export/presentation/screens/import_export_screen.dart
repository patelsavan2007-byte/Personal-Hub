import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/csv_codec.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/import_export/data/backup_repository.dart';
import 'package:personal_hub/features/import_export/domain/backup_codec.dart';
import 'package:personal_hub/features/import_export/domain/csv_import_export.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';
import 'package:share_plus/share_plus.dart';

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => BackupRepository(ref.watch(firestoreProvider)),
);

enum _TxRangePreset { thisMonth, last3Months, all, custom }

class ImportExportScreen extends ConsumerStatefulWidget {
  const ImportExportScreen({super.key});

  @override
  ConsumerState<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends ConsumerState<ImportExportScreen> {
  int _tab = 0; // 0 = Export, 1 = Import
  bool _busy = false;
  bool _cancelRequested = false;
  ImportProgress? _progress;

  // Export state
  final Set<String> _selectedCsvCols = {
    'transactions',
    'accounts',
    'categories',
    'habits',
    'habitLogs',
    'friends',
    'friendEntries',
    'notes',
    'todos',
    'reminders',
  };
  _TxRangePreset _txRange = _TxRangePreset.all;
  DateTimeRange? _customRange;

  // Import CSV state
  CsvImportDataset _csvDataset = CsvImportDataset.transactions;
  CsvDateFormat _dateFormat = CsvDateFormat.iso;
  List<List<String>>? _parsedCsvRows;
  Map<String, int?> _columnMap = {};
  CsvDryRunResult? _dryRun;
  bool _createMissingEntities = true;

  // Import JSON state
  ParsedBackup? _parsedJson;
  bool _replaceMode = false;

  String _dateStamp() {
    final now = DateTime.now();
    final d = DateHelpers.toCompactDay(now);
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    return '$d-$h$m';
  }

  ({DateTime? start, DateTime? end}) _resolveTxRange() {
    final now = DateTime.now();
    switch (_txRange) {
      case _TxRangePreset.thisMonth:
        return (
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        );
      case _TxRangePreset.last3Months:
        return (
          start: DateTime(now.year, now.month - 2, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        );
      case _TxRangePreset.custom:
        return (
          start: _customRange?.start,
          end: _customRange != null
              ? DateTime(
                  _customRange!.end.year,
                  _customRange!.end.month,
                  _customRange!.end.day,
                  23,
                  59,
                  59,
                )
              : null,
        );
      case _TxRangePreset.all:
        return (start: null, end: null);
    }
  }

  Future<void> _deliverBytes(
    String fileName,
    Uint8List bytes, {
    required bool saveToDevice,
    required String mimeType,
  }) async {
    if (saveToDevice) {
      final uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: mimeType,
      );
      if (mounted && uri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved $fileName')),
        );
      }
    } else {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(text: fileName, files: [XFile(file.path)]),
      );
    }
  }

  Future<void> _exportJson({required bool saveToDevice}) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    setState(() => _busy = true);
    try {
      final profile = ref.read(userProfileProvider).asData?.value;
      final cols = await ref.read(backupRepositoryProvider).fetchAllCollections(uid);
      final jsonText = BackupCodec.encodeBackup(
        userMeta: {
          'displayName': profile?.displayName ?? 'Guest',
          'email': profile?.email ?? '',
          'monthlyBudgetPaise': profile?.monthlyBudgetPaise,
        },
        collections: cols,
      );
      final fileName = 'personal-hub-backup-${_dateStamp()}.json';
      await _deliverBytes(
        fileName,
        Uint8List.fromList(utf8.encode(jsonText)),
        saveToDevice: saveToDevice,
        mimeType: 'application/json',
      );
    } catch (e) {
      _showMsg(FailureMapper.fromException(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv({required bool saveToDevice}) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null || _selectedCsvCols.isEmpty) return;
    setState(() => _busy = true);
    try {
      final range = _resolveTxRange();
      final out = await ref.read(backupRepositoryProvider).buildCsvExport(
            uid: uid,
            selectedCollections: _selectedCsvCols,
            dateStamp: _dateStamp(),
            txStart: range.start,
            txEnd: range.end,
          );
      final mime = out.fileName.endsWith('.zip') ? 'application/zip' : 'text/csv';
      await _deliverBytes(
        out.fileName,
        out.bytes,
        saveToDevice: saveToDevice,
        mimeType: mime,
      );
    } catch (e) {
      _showMsg(FailureMapper.fromException(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickJsonImport() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      final text = utf8.decode(bytes);
      final parsed = BackupCodec.decodeAndValidate(text);
      setState(() {
        _parsedJson = parsed;
        _replaceMode = false;
      });
    } catch (e) {
      _showMsg('Invalid backup file: $e');
    }
  }

  Future<void> _runJsonImport() async {
    final uid = ref.read(currentUserIdProvider);
    final backup = _parsedJson;
    if (uid == null || backup == null) return;

    if (_replaceMode) {
      final typed = await _askReplaceConfirmation();
      if (typed != 'REPLACE') return;
    }

    setState(() {
      _busy = true;
      _cancelRequested = false;
      _progress = ImportProgress(written: 0, total: backup.summary.totalDocs);
    });
    try {
      final result = await ref.read(backupRepositoryProvider).importJsonBackup(
            uid: uid,
            backup: backup,
            replaceExisting: _replaceMode,
            isCancelled: () => _cancelRequested,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          );
      _showMsg(
        result.cancelled
            ? 'Import cancelled (${result.written} written).'
            : 'Imported ${result.written} records, skipped ${result.skipped}.',
      );
      if (mounted) setState(() => _parsedJson = null);
    } catch (e) {
      _showMsg(FailureMapper.fromException(e).message);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  Future<String?> _askReplaceConfirmation() async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Replace all data?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This deletes your current cloud data before restoring the backup. Type REPLACE to confirm.',
            ),
            const SizedBox(height: AppConstants.space12),
            TextField(controller: ctrl, autofocus: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.expense(ctx),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return res;
  }

  Future<void> _pickCsvImport() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
    );
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      final text = utf8.decode(bytes);
      final rows = CsvCodec.decode(text);
      if (rows.length <= 1) {
        _showMsg('CSV file has no data rows.');
        return;
      }
      final mapping = CsvImportExport.autoMapColumns(_csvDataset, rows.first);
      setState(() {
        _parsedCsvRows = rows;
        _columnMap = mapping;
        _dryRun = null;
      });
      _runDryRun();
    } catch (e) {
      _showMsg('Could not read CSV file: $e');
    }
  }

  void _runDryRun() {
    final rows = _parsedCsvRows;
    if (rows == null) return;
    final accounts = ref.read(accountsStreamProvider).asData?.value ?? const [];
    final categories = ref.read(categoriesStreamProvider).asData?.value ?? const [];
    final friends = ref.read(friendsStreamProvider).asData?.value ?? const [];
    final habits = ref.read(habitsStreamProvider).asData?.value ?? const [];

    final res = CsvImportExport.validateImport(
      dataset: _csvDataset,
      rows: rows,
      columnMap: _columnMap,
      dateFormat: _dateFormat,
      existingAccountIdByName: {
        for (final a in accounts) a.name.toLowerCase(): a.id,
      },
      existingCategoryIdByKey: {
        for (final c in categories)
          SchemaV2Defaults.normalizeCategoryKey(c.type.name, c.name): c.id,
      },
      existingFriendIdByName: {
        for (final f in friends) f.name.toLowerCase(): f.id,
      },
      existingHabitIdByName: {
        for (final h in habits) h.name.toLowerCase(): h.id,
      },
    );
    setState(() => _dryRun = res);
  }

  Future<void> _commitCsvImport() async {
    final uid = ref.read(currentUserIdProvider);
    final dryRun = _dryRun;
    if (uid == null || dryRun == null || dryRun.validRecords.isEmpty) return;

    setState(() {
      _busy = true;
      _cancelRequested = false;
      _progress = ImportProgress(written: 0, total: dryRun.validRecords.length);
    });
    try {
      final result = await ref.read(backupRepositoryProvider).writeCsvImport(
            uid: uid,
            dryRun: dryRun,
            createMissingEntities: _createMissingEntities,
            isCancelled: () => _cancelRequested,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          );
      _showMsg(
        result.cancelled
            ? 'Import cancelled (${result.written} written).'
            : 'Imported ${result.written} rows.',
      );
      if (mounted) {
        setState(() {
          _parsedCsvRows = null;
          _dryRun = null;
        });
      }
    } catch (e) {
      _showMsg(FailureMapper.fromException(e).message);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import and export')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          SegmentedTabs<int>(
            options: const [
              (value: 0, label: 'Export'),
              (value: 1, label: 'Import'),
            ],
            selected: _tab,
            onChanged: (v) => setState(() => _tab = v),
          ),
          if (_progress != null) ...[
            const SizedBox(height: AppConstants.space12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Progress: ${_progress!.written} / ${_progress!.total}'),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: _progress!.total == 0
                        ? null
                        : _progress!.written / _progress!.total,
                  ),
                  TextButton(
                    onPressed: () => setState(() => _cancelRequested = true),
                    child: const Text('Cancel after current batch'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppConstants.space16),
          if (_tab == 0) _buildExportTab() else _buildImportTab(),
        ],
      ),
    );
  }

  Widget _buildExportTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle(title: 'Full JSON backup'),
        const SizedBox(height: AppConstants.space8),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Exports all 9 collections with integer paise amounts and ISO 8601 UTC dates.',
              ),
              const SizedBox(height: AppConstants.space12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => _exportJson(saveToDevice: false),
                      child: const Text('Share JSON'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : () => _exportJson(saveToDevice: true),
                      child: const Text('Save to device'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.space24),
        const SectionTitle(title: 'CSV export'),
        const SizedBox(height: AppConstants.space8),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<_TxRangePreset>(
                initialValue: _txRange,
                decoration:
                    const InputDecoration(labelText: 'Transactions date range'),
                items: const [
                  DropdownMenuItem(
                      value: _TxRangePreset.all, child: Text('All dates')),
                  DropdownMenuItem(
                      value: _TxRangePreset.thisMonth, child: Text('This month')),
                  DropdownMenuItem(
                      value: _TxRangePreset.last3Months,
                      child: Text('Last 3 months')),
                  DropdownMenuItem(
                      value: _TxRangePreset.custom, child: Text('Custom range')),
                ],
                onChanged: (v) async {
                  if (v == null) return;
                  if (v == _TxRangePreset.custom) {
                    final picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        _txRange = v;
                        _customRange = picked;
                      });
                    }
                  } else {
                    setState(() => _txRange = v);
                  }
                },
              ),
              const SizedBox(height: AppConstants.space8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [...BackupCodec.collectionNames, 'todos'].map((name) {
                  final sel = _selectedCsvCols.contains(name);
                  return FilterChip(
                    label: Text(name),
                    selected: sel,
                    onSelected: (on) {
                      setState(() {
                        if (on) {
                          _selectedCsvCols.add(name);
                        } else {
                          _selectedCsvCols.remove(name);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppConstants.space12),
              Text(
                _selectedCsvCols.length == 1
                    ? 'Exports a single .csv file.'
                    : 'Exports ${_selectedCsvCols.length} CSV files inside one .zip.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppConstants.space12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: (_busy || _selectedCsvCols.isEmpty)
                          ? null
                          : () => _exportCsv(saveToDevice: false),
                      child: const Text('Share CSV'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: (_busy || _selectedCsvCols.isEmpty)
                          ? null
                          : () => _exportCsv(saveToDevice: true),
                      child: const Text('Save to device'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImportTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle(title: 'Restore JSON backup'),
        const SizedBox(height: AppConstants.space8),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickJsonImport,
                icon: const Icon(Icons.upload_file_outlined),
                label: const Text('Pick JSON backup'),
              ),
              if (_parsedJson != null) ...[
                const SizedBox(height: AppConstants.space12),
                Text(
                  'Schema v${_parsedJson!.summary.schemaVersion}, ${_parsedJson!.summary.totalDocs} total documents',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                for (final e in _parsedJson!.summary.counts.entries)
                  if (e.value > 0)
                    Text('${e.key}: ${e.value}',
                        style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: AppConstants.space8),
                SegmentedTabs<bool>(
                  options: const [
                    (value: false, label: 'Merge (skip existing)'),
                    (value: true, label: 'Replace all'),
                  ],
                  selected: _replaceMode,
                  onChanged: (v) => setState(() => _replaceMode = v),
                ),
                const SizedBox(height: AppConstants.space12),
                FilledButton(
                  onPressed: _busy ? null : _runJsonImport,
                  child: Text(_replaceMode ? 'Replace and restore' : 'Merge backup'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppConstants.space24),
        const SectionTitle(title: 'Import CSV'),
        const SizedBox(height: AppConstants.space8),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<CsvImportDataset>(
                initialValue: _csvDataset,
                decoration: const InputDecoration(labelText: 'Dataset'),
                items: CsvImportDataset.values
                    .map((d) => DropdownMenuItem(value: d, child: Text(d.label)))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _csvDataset = v;
                    _parsedCsvRows = null;
                    _dryRun = null;
                  });
                },
              ),
              const SizedBox(height: AppConstants.space8),
              Text(
                _csvDataset.templateReadme,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppConstants.space8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _deliverBytes(
                                '${_csvDataset.name}_template.csv',
                                Uint8List.fromList(
                                  utf8.encode(_csvDataset.templateCsv),
                                ),
                                saveToDevice: true,
                                mimeType: 'text/csv',
                              ),
                      child: const Text('Download template'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : _pickCsvImport,
                      child: const Text('Pick CSV file'),
                    ),
                  ),
                ],
              ),
              if (_parsedCsvRows != null) ...[
                const SizedBox(height: AppConstants.space12),
                DropdownButtonFormField<CsvDateFormat>(
                  initialValue: _dateFormat,
                  decoration: const InputDecoration(labelText: 'Date format'),
                  items: CsvDateFormat.values
                      .map((f) => DropdownMenuItem(value: f, child: Text(f.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _dateFormat = v);
                    _runDryRun();
                  },
                ),
                const SizedBox(height: AppConstants.space12),
                const Text('Column mapping'),
                for (final field in _csvDataset.targetFields)
                  DropdownButtonFormField<int?>(
                    initialValue: _columnMap[field],
                    decoration: InputDecoration(labelText: field, isDense: true),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('(Skip)')),
                      for (var i = 0; i < _parsedCsvRows!.first.length; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(_parsedCsvRows!.first[i]),
                        ),
                    ],
                    onChanged: (col) {
                      setState(() => _columnMap[field] = col);
                      _runDryRun();
                    },
                  ),
                const SizedBox(height: AppConstants.space12),
                const Text('Preview (first 5 rows)'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final r in _parsedCsvRows!.skip(1).take(5))
                        Text(
                          r.join(' | '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
              if (_dryRun != null) ...[
                const Divider(height: 24),
                if (_dryRun!.tooManyRows)
                  Text(
                    'Maximum ${AppConstants.maxCsvImportRows} rows allowed per import.',
                    style: TextStyle(color: AppColors.expense(context)),
                  )
                else ...[
                  Text(
                    'Dry run: ${_dryRun!.validRecords.length} valid, ${_dryRun!.rejected.length} rejected',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (_dryRun!.unknownAccounts.isNotEmpty ||
                      _dryRun!.unknownCategories.isNotEmpty ||
                      _dryRun!.unknownFriends.isNotEmpty)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto-create unknown accounts, categories, or friends'),
                      value: _createMissingEntities,
                      onChanged: (v) =>
                          setState(() => _createMissingEntities = v),
                    ),
                  for (final err in _dryRun!.rejected.take(10))
                    Text(
                      'Row ${err.rowNumber}: ${err.reason}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.expense(context),
                          ),
                    ),
                  const SizedBox(height: AppConstants.space12),
                  FilledButton(
                    onPressed: (_busy || _dryRun!.validRecords.isEmpty)
                        ? null
                        : _commitCsvImport,
                    child: Text('Import ${_dryRun!.validRecords.length} rows'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
