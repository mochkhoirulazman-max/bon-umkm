import 'package:flutter/material.dart';

import '../core/utils/date_helper.dart';
import '../data/models/business.dart';
import '../data/models/report_models.dart';
import '../data/repositories/report_repo.dart';
import '../services/excel_export_service.dart';
import '../services/pdf_export_service.dart';

class ReportProvider extends ChangeNotifier {
  ReportProvider(this._reportRepo);

  final ReportRepository _reportRepo;

  ReportPeriodMode _mode = ReportPeriodMode.bulanan;
  DateTime _anchorDate = DateTime.now();
  DateTimeRange? _customRange;
  FullReportSnapshot? _snapshot;
  ConsolidatedReport? _consolidated;
  bool _isLoading = false;
  bool _isExporting = false;

  ReportPeriodMode get mode => _mode;
  DateTime get anchorDate => _anchorDate;
  DateTimeRange? get customRange => _customRange;
  FullReportSnapshot? get snapshot => _snapshot;
  ConsolidatedReport? get consolidated => _consolidated;
  bool get isLoading => _isLoading;
  bool get isExporting => _isExporting;

  ({String? startDate, String? endDate}) get activeRange {
    final ref = DateTime(_anchorDate.year, _anchorDate.month, _anchorDate.day);
    switch (_mode) {
      case ReportPeriodMode.harian:
        final key = DateHelper.toLocalDateKey(ref);
        return (startDate: key, endDate: key);
      case ReportPeriodMode.mingguan:
        final start = ref.subtract(Duration(days: ref.weekday - 1));
        final end = start.add(const Duration(days: 6));
        return (
          startDate: DateHelper.toLocalDateKey(start),
          endDate: DateHelper.toLocalDateKey(end),
        );
      case ReportPeriodMode.bulanan:
        final start = DateTime(ref.year, ref.month, 1);
        final end = DateTime(ref.year, ref.month + 1, 0);
        return (
          startDate: DateHelper.toLocalDateKey(start),
          endDate: DateHelper.toLocalDateKey(end),
        );
      case ReportPeriodMode.tahunan:
        return (
          startDate: '${ref.year.toString().padLeft(4, '0')}-01-01',
          endDate: '${ref.year.toString().padLeft(4, '0')}-12-31',
        );
      case ReportPeriodMode.semuaWaktu:
        return (startDate: null, endDate: null);
      case ReportPeriodMode.kustom:
        final r = _customRange;
        if (r == null) {
          final key = DateHelper.toLocalDateKey(ref);
          return (startDate: key, endDate: key);
        }
        return (
          startDate: DateHelper.toLocalDateKey(r.start),
          endDate: DateHelper.toLocalDateKey(r.end),
        );
    }
  }

  String get activePeriodLabel {
    const months = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final range = activeRange;
    switch (_mode) {
      case ReportPeriodMode.harian:
        return DateHelper.formatShortDate(range.startDate!);
      case ReportPeriodMode.mingguan:
        return '${DateHelper.formatShortDate(range.startDate!)} - '
            '${DateHelper.formatShortDate(range.endDate!)}';
      case ReportPeriodMode.bulanan:
        return '${months[_anchorDate.month - 1]} ${_anchorDate.year}';
      case ReportPeriodMode.tahunan:
        return 'Tahun ${_anchorDate.year}';
      case ReportPeriodMode.semuaWaktu:
        return 'Sepanjang Waktu';
      case ReportPeriodMode.kustom:
        return '${DateHelper.formatShortDate(range.startDate!)} - '
            '${DateHelper.formatShortDate(range.endDate!)}';
    }
  }

  Future<void> refreshAll(Business business) async {
    _isLoading = true;
    notifyListeners();

    final range = activeRange;
    _snapshot = await _reportRepo.getFullSnapshot(
      business,
      startDate: range.startDate,
      endDate: range.endDate,
      monthlyBucket: _mode == ReportPeriodMode.tahunan ||
          _mode == ReportPeriodMode.semuaWaktu,
      isDaily: _mode == ReportPeriodMode.harian,
      selectedDayYmd: _mode == ReportPeriodMode.harian ? range.startDate : null,
    );

    _isLoading = false;
    notifyListeners();
  }

  Future<void> setMode(ReportPeriodMode mode, Business business) async {
    _mode = mode;
    await refreshAll(business);
  }

  Future<void> shiftPeriod(int delta, Business business) async {
    switch (_mode) {
      case ReportPeriodMode.harian:
        _anchorDate = _anchorDate.add(Duration(days: delta));
      case ReportPeriodMode.mingguan:
        _anchorDate = _anchorDate.add(Duration(days: delta * 7));
      case ReportPeriodMode.bulanan:
        _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + delta, 1);
      case ReportPeriodMode.tahunan:
        _anchorDate = DateTime(_anchorDate.year + delta, _anchorDate.month, 1);
      case ReportPeriodMode.semuaWaktu:
      case ReportPeriodMode.kustom:
        return;
    }
    await refreshAll(business);
  }

  Future<void> setDailyDate(DateTime dt, Business business) async {
    _mode = ReportPeriodMode.harian;
    _anchorDate = dt;
    await refreshAll(business);
  }

  Future<void> setCustomRange(DateTimeRange range, Business business) async {
    _mode = ReportPeriodMode.kustom;
    _customRange = range;
    await refreshAll(business);
  }

  Future<void> loadConsolidated() async {
    final range = activeRange;
    _consolidated = await _reportRepo.getConsolidatedReport(
      startDate: range.startDate,
      endDate: range.endDate,
    );
    notifyListeners();
  }

  Future<void> exportPeriodPdf(Business business) async {
    _isExporting = true;
    notifyListeners();
    try {
      final range = activeRange;
      final payload = await _reportRepo.buildExportPayload(
        business: business,
        periodLabel: activePeriodLabel,
        startDate: range.startDate,
        endDate: range.endDate,
      );
      payload['logoBytes'] = await PdfExportService.tryLoadLogoBytes(
        business.logoPath,
      );
      final bytes = await PdfExportService.generatePeriodPdfBytes(payload);
      await PdfExportService.saveAndSharePdf(
        bytes: bytes,
        fileName: 'BON_Laporan_${business.nama}.pdf',
        shareText: 'Laporan Keuangan ${business.nama} ($activePeriodLabel)',
      );
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  Future<void> exportKurPdf(
    Business business, {
    required int months,
  }) async {
    _isExporting = true;
    notifyListeners();
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month - (months - 1), 1);
      final end = DateTime(now.year, now.month + 1, 0);
      final startYmd = DateHelper.toLocalDateKey(start);
      final endYmd = DateHelper.toLocalDateKey(end);
      final label = '$months Bulan Terakhir ($startYmd s.d. $endYmd)';

      final payload = await _reportRepo.buildExportPayload(
        business: business,
        periodLabel: label,
        startDate: startYmd,
        endDate: endYmd,
        kurMonths: months,
      );
      payload['logoBytes'] = await PdfExportService.tryLoadLogoBytes(
        business.logoPath,
      );
      final bytes = await PdfExportService.generateKurPdfBytes(payload);
      await PdfExportService.saveAndSharePdf(
        bytes: bytes,
        fileName: 'BON_Berkas_KUR_${months}Bln_${business.nama}.pdf',
        shareText: 'Berkas Pengajuan KUR ${business.nama} ($months Bulan)',
      );
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  Future<void> exportExcel(Business business) async {
    _isExporting = true;
    notifyListeners();
    try {
      final range = activeRange;
      final payload = await _reportRepo.buildExportPayload(
        business: business,
        periodLabel: activePeriodLabel,
        startDate: range.startDate,
        endDate: range.endDate,
      );
      final bytes = await ExcelExportService.generateBytes(payload);
      await ExcelExportService.saveAndShareExcel(
        bytes: bytes,
        fileName: 'BON_Pembukuan_${business.nama}.xlsx',
        shareText: 'Ekspor Excel ${business.nama} ($activePeriodLabel)',
      );
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }
}
