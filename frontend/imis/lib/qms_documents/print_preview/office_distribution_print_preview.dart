import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:universal_html/html.dart' as html;

const String _logoAssetUrl = 'assets/assets/CRMC.png';

class DistributionPrintRow {
  final String copyNo;
  final String office;
  final String holderName;
  final DateTime? issuanceDate;
  final String issuanceRevision;
  final DateTime? retrievalDate;
  final String retrievalRevision;

  const DistributionPrintRow({
    this.copyNo = '',
    this.office = '',
    this.holderName = '',
    this.issuanceDate,
    this.issuanceRevision = '',
    this.retrievalDate,
    this.retrievalRevision = '',
  });
}

class DistributionPrintData {
  final String documentCode;
  final String documentTitle;
  final List<DistributionPrintRow> rows;
  final String formCode;

  /// Pads with blank rows up to this count (for handwritten entries).
  final int minRows;

  const DistributionPrintData({
    this.documentCode = '',
    this.documentTitle = '',
    this.rows = const [],
    this.formCode = '',
    this.minRows = 10,
  });
}

class DistributionPrintPreview {
  DistributionPrintPreview._();

  static void open(DistributionPrintData data) {
    final doc = buildHtml(data);
    final blob = html.Blob([doc], 'text/html');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.window.open(url, '_blank');
    Future.delayed(
      const Duration(minutes: 5),
      () => html.Url.revokeObjectUrl(url),
    );
  }

  static const _esc = HtmlEscape(HtmlEscapeMode.element);
  static String _e(String? s) =>
      _esc.convert((s ?? '').trim()).replaceAll('\n', '<br>');

  static String _fmt(DateTime? d) {
    if (d == null || d.year < 2000) return '';
    return DateFormat('MMM dd, y').format(d.toLocal()).toUpperCase();
  }

  static String _row(DistributionPrintRow r) => '''
<tr class="data">
  <td class="c">${_e(r.copyNo)}</td>
  <td>${_e(r.holderName)}</td>
  <td>${_e(r.office)}</td>
  <td class="c">${_e(_fmt(r.issuanceDate))}</td>
  <td class="c">${_e(r.issuanceRevision)}</td>
  <td></td>
  <td class="c">${_e(_fmt(r.retrievalDate))}</td>
  <td class="c">${_e(r.retrievalRevision)}</td>
  <td></td>
</tr>''';

  static String buildHtml(DistributionPrintData d) {
    final logo = Uri.base.resolve(_logoAssetUrl).toString();

    final rows = StringBuffer();
    for (final r in d.rows) {
      rows.write(_row(r));
    }
    for (var i = d.rows.length; i < d.minRows; i++) {
      rows.write(_row(const DistributionPrintRow()));
    }

    return '''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>Document Distribution List</title>
<style>@page { size: landscape; margin: 0; }</style>
<style>$_css</style>
<script src="https://cdnjs.cloudflare.com/ajax/libs/html2canvas/1.4.1/html2canvas.min.js"></script>
<script src="https://cdnjs.cloudflare.com/ajax/libs/jspdf/2.5.1/jspdf.umd.min.js"></script>
</head>
<body>
  <div class="bar">
    <span>Print Preview - Document Distribution List</span>
    <span class="sp"></span>
    <button id="btnPdf" onclick="downloadPdf()">Download PDF</button>
    <button onclick="window.print()">Print</button>
    <button class="alt" onclick="window.close()">Close</button>
  </div>
  <div class="wrap">
  <section class="pg">
    <div class="top">
      <div class="logo-box"><img src="$logo" onerror="this.style.display='none'"></div>
      <div class="lines">
        <div>Republic of the Philippines</div>
        <div>Department of Health</div>
        <div class="center">COTABATO REGIONAL AND MEDICAL CENTER</div>
      </div>
    </div>
    <div class="ttl">DOCUMENT DISTRIBUTION LIST</div>

    <table class="dist">
      <colgroup>
        <col style="width:5.3%"><col style="width:12%"><col style="width:13.1%">
        <col style="width:10%"><col style="width:8.5%"><col style="width:16.3%">
        <col style="width:10%"><col style="width:8.5%"><col style="width:16.3%">
      </colgroup>
      <tbody>
        <tr>
          <td>Code</td>
          <td>${_e(d.documentCode)}</td>
          <td>Document title</td>
          <td colspan="6" class="c">${_e(d.documentTitle)}</td>
        </tr>
        <tr>
          <td>Copy No.</td>
          <td>Copy Holder</td>
          <td></td>
          <td colspan="3" class="c">Issuance</td>
          <td colspan="3" class="c">Retrieval</td>
        </tr>
        <tr>
          <td></td><td></td><td></td>
          <td>Date</td><td>Revision</td><td>Signature</td>
          <td>Date</td><td>Revision</td><td>Signature</td>
        </tr>
        $rows
      </tbody>
    </table>

    <div class="code">${_e(d.formCode)}</div>
  </section>
  </div>
  <script>$_js</script>
</body>
</html>''';
  }

  static const String _css = r'''
  html { background: #9aa0a6; }
  body { margin: 0; }

  .bar {
    position: sticky; top: 0; z-index: 10;
    display: flex; align-items: center; gap: 8px; flex-wrap: wrap;
    padding: 8px 16px; background: #323639; color: #fff;
    font: 14px Arial, sans-serif;
  }
  .bar .sp { flex: 1; }
  .bar button {
    border: 0; border-radius: 4px; padding: 7px 14px; cursor: pointer;
    font: 13px Arial, sans-serif; background: #8c3a55; color: #fff;
  }
  .bar button.alt { background: #5f6368; }
  .bar button:disabled { opacity: .6; cursor: wait; }

  .wrap { padding: 24px 0; transform-origin: top center; }

  .pg {
    box-sizing: border-box; position: relative; overflow: hidden;
    width: 297mm; height: 209mm;
    margin: 0 auto 16px; padding: 14mm 14mm 0 14mm; background: #fff;
    box-shadow: 0 2px 10px rgba(0,0,0,.4);
    font-family: "Times New Roman", Times, serif;
    font-size: 11pt; line-height: 1.2; color: #000;
  }

  /* ---- header (same as DCRRF) ---- */
  .top { position: relative; min-height: 19mm; }
  .top .lines { text-align: center; line-height: 1.15; padding-top: 2mm; font-size: 12pt; }
  .top .lines .center { font-weight: bold; text-transform: uppercase; }
  .logo-box {
    position: absolute; left: calc(50% - 85mm); top: 0;
    width: 22mm; height: 22mm; overflow: hidden;
  }
  .logo-box img {
    position: absolute; top: 50%; left: 50%;
    width: 56mm; max-width: none; height: auto;
    transform: translate(-50%, -50%);
  }
  .ttl { text-align: center; font-weight: bold; font-size: 12pt; margin: 3mm 0; }

  /* ---- table ---- */
  table.dist {
    width: 100%; border-collapse: collapse; table-layout: fixed;
    font-family: "Times New Roman", Times, serif; font-size: 10.5pt;
  }
  table.dist td {
    border: 1px solid #000; padding: 2px 6px; height: 5mm;
    vertical-align: top; overflow-wrap: break-word;
  }
  table.dist tr.data td { height: 9mm; vertical-align: middle; }
  table.dist td.c { text-align: center; }
  .code { text-align: right; font-size: 7pt; margin-top: 4px; }

  @media print {
    html { background: #fff; }
    .bar { display: none; }
    .wrap { padding: 0; zoom: 1 !important; }
    .pg {
      margin: 0; box-shadow: none;
      break-after: page; page-break-after: always;
    }
    .pg:last-child { break-after: auto; page-break-after: auto; }
    /* follow whatever paper size is selected in the print dialog */
    .pg { width: 100%; height: auto; overflow: visible; padding: 12mm 12mm 0; }
    table.dist tr { break-inside: avoid; page-break-inside: avoid; }
  }
''';

  static const String _js = r'''
function paginate() {
  var wrap = document.querySelector('.wrap');
  var page = document.querySelector('.pg');
  var rows = Array.prototype.slice.call(page.querySelectorAll('tr.data'));
  rows.forEach(function (r) { r.remove(); });
  var template = page.cloneNode(true);

  rows.forEach(function (r) {
    var body = page.querySelector('tbody');
    body.appendChild(r);
    var table = page.querySelector('table').getBoundingClientRect();
    var box = page.getBoundingClientRect();
    var overflow = table.bottom > box.bottom - box.height * 0.07;
    if (overflow && body.querySelectorAll('tr.data').length > 1) {
      page = template.cloneNode(true);
      wrap.appendChild(page);
      page.querySelector('tbody').appendChild(r);
    }
  });
}

function fit() {
  var wrap = document.querySelector('.wrap');
  var pg = document.querySelector('.pg');
  if (!pg) return;
  wrap.style.zoom = 1;
  var need = pg.offsetWidth + 48;
  wrap.style.zoom = Math.min(1, window.innerWidth / need);
}

function downloadPdf() {
  return makePdf('btnPdf', function (pdf) {
    pdf.save('document-distribution-list.pdf');
  });
}

async function makePdf(buttonId, done) {
  var btn = document.getElementById(buttonId);
  var label = btn.textContent;
  var wrap = document.querySelector('.wrap');
  var oldZoom = wrap.style.zoom;

  if (!window.jspdf || !window.html2canvas) {
    alert('Unable to load the PDF library. Check your internet connection.');
    return;
  }

  btn.disabled = true;
  btn.textContent = 'Generating PDF...';
  wrap.style.zoom = 1;

  try {
    var pdf = new window.jspdf.jsPDF({ orientation: 'l', unit: 'mm', format: [297, 210] });
    var pages = document.querySelectorAll('.pg');
    for (var i = 0; i < pages.length; i++) {
      if (i > 0) pdf.addPage([297, 210], 'l');
      var canvas = await html2canvas(pages[i], {
        scale: 2, useCORS: true, backgroundColor: '#ffffff', logging: false
      });
      pdf.addImage(canvas.toDataURL('image/jpeg', 0.95), 'JPEG', 0, 0, 297, 209);
    }
    done(pdf);
  } catch (e) {
    console.error(e);
    alert('Failed to generate the PDF. Please try again.');
  } finally {
    wrap.style.zoom = oldZoom;
    btn.disabled = false;
    btn.textContent = label;
  }
}

window.addEventListener('resize', fit);
window.addEventListener('load', function () { paginate(); fit(); });
''';
}
