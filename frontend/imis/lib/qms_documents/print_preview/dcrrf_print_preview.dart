import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:universal_html/html.dart' as html;

const String _logoAssetUrl = 'assets/assets/CRMC.png';

enum DcrrfRequestType { newDoc, revision, deletion }

class DcrrfPrintData {
  final String initiatorName;
  final DateTime? date;
  final String referenceNo;

  final String manualTitle;
  final String documentTitle;
  final String documentCode;
  final String revisionNumber;
  final DcrrfRequestType? requestType;

  final String details;
  final String justification;

  final bool? approved;
  final String denialReason;
  final String approverName;
  final DateTime? approvalDate;

  final List<({DateTime? date, String signature})> actions;

  final String formCode;

  const DcrrfPrintData({
    this.initiatorName = '',
    this.date,
    this.referenceNo = '',
    this.manualTitle = 'QMS-DOCUMENTS',
    this.documentTitle = '',
    this.documentCode = '',
    this.revisionNumber = '0',
    this.requestType,
    this.details = '',
    this.justification = '',
    this.approved,
    this.denialReason = '',
    this.approverName = '',
    this.approvalDate,
    this.actions = const [],
    this.formCode = 'QP-01-F-01 Rev. 0',
  });
}

class DcrrfPrintPreview {
  DcrrfPrintPreview._();

  static void open(DcrrfPrintData data) {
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

  static String _fmt(DateTime? d, [String pattern = 'MMMM dd, y']) {
    if (d == null || d.year < 2000) return '';
    return DateFormat(pattern).format(d.toLocal()).toUpperCase();
  }

  static String _box(bool checked) =>
      '<span class="box">${checked ? '&#10003;' : ''}</span>';

  static const _actionLabels = [
    'Document Amended/Prepared',
    'Revision History Log Updated',
    'Master list Updated',
    'Document Issued',
  ];

  static String buildHtml(DcrrfPrintData d) {
    final logo = Uri.base.resolve(_logoAssetUrl).toString();
    final t = d.requestType;

    final actionRows = StringBuffer();
    for (var i = 0; i < _actionLabels.length; i++) {
      final a = i < d.actions.length ? d.actions[i] : null;
      actionRows.write('''
<tr>
  <td class="al">${_actionLabels[i]}</td>
  <td class="aline">${_e(_fmt(a?.date, 'MMM dd, y'))}</td>
  <td class="aline">${_e(a?.signature)}</td>
</tr>''');
    }

    final approverLine = [
      _e(d.approverName),
      if (d.approvalDate != null) _e(_fmt(d.approvalDate, 'MMM dd, y')),
    ].where((e) => e.isNotEmpty).join(' / ');

    return '''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>DCRRF</title>
<style>@page { size: 210mm 297mm; margin: 0; }</style>
<style>$_css</style>
<script src="https://cdnjs.cloudflare.com/ajax/libs/html2canvas/1.4.1/html2canvas.min.js"></script>
<script src="https://cdnjs.cloudflare.com/ajax/libs/jspdf/2.5.1/jspdf.umd.min.js"></script>
</head>
<body>
  <div class="bar">
    <span>Print Preview - DCRRF</span>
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
        <div style="font-size: 12pt;">Republic of the Philippines</div>
        <div style="font-size: 12pt;">Department of Health</div>
        <div class="center" style="font-size: 12pt;">COTABATO REGIONAL AND MEDICAL CENTER</div>
      </div>
    </div>
    <div class="ttl">DOCUMENT CREATION/REVISION REQUEST FORM</div>

    <div class="form">
      <div class="row" style="min-height:17mm">
        <div class="cell br" style="flex:5; display:flex; flex-direction:column; justify-content:space-between">
          <div class="lbl">Initiator:</div>
          <div class="init">${_e(d.initiatorName)}</div>
          <div class="lbl" style="text-align:center; font-size:8pt">Signature over Printed name</div>
        </div>
        <div class="cell br" style="flex:3">
          <div class="lbl">Date:</div>
          <div style="text-align:center; margin-top:4mm; font-size:10pt">${_e(_fmt(d.date))}</div>
        </div>
        <div class="cell" style="flex:2.5">
          <div class="lbl">Reference No.</div>
          <div style="text-align:center; margin-top:4mm; font-size:10pt">${_e(d.referenceNo)}</div>
        </div>
      </div>

      <div class="row blk" style="min-height:38mm">
        <div class="sec-h">1. DETAILS OF DOCUMENT TO BE PREPARED/REVISED <span class="r">Tick/fill appropriate box</span></div>
              <table class="det">
          <tr>
            <td>
              <div class="fr">Manual Title: <span class="fill w">${_e(d.manualTitle)}</span></div>
              <div class="fr">Document Title: <span class="fill w" style="min-width:380px">${_e(d.documentTitle)}</span></div>
              <div class="fr">Document Code: <span class="fill">${_e(d.documentCode)}</span>
                &nbsp; Revision Number: <span class="fill" style="min-width:50px">${_e(d.revisionNumber)}</span></div>
            </td>
            <td class="cb">
              <div>${_box(t == DcrrfRequestType.newDoc)}New</div>
              <div>${_box(t == DcrrfRequestType.revision)}Revision</div>
              <div>${_box(t == DcrrfRequestType.deletion)}Deletion</div>
            </td>
          </tr>
        </table>
        <div class="note">Note: Please attach copy of the document requested to be changed</div>
      </div>

      <div class="row blk" style="min-height:42mm">
        <div class="sec-h">2. DETAILS OF REQUEST (REVISION/DELETION) <small>(Provide additional sheet if necessary)</small></div>
        <div class="txt">${_e(d.details)}</div>
      </div>

      <div class="row blk" style="min-height:48mm">
        <div class="sec-h">3. JUSTIFICATION</div>
        <div class="txt">${_e(d.justification)}</div>
      </div>

      <div class="row blk" style="min-height:52mm; position:relative">
        <div class="sec-h">4. APPROVAL <small>(Tick/Fill appropriate box)</small></div>
        <div style="display:flex; padding:6px 8px 0 60px; font-size:10pt">
          <div style="flex:1">${_box(d.approved == false)}Request Denied</div>
          <div style="flex:1">${_box(d.approved == true)}Request Approved</div>
        </div>
        <div class="txt" style="padding-left:8px; padding-top:8px">
          If denied, state reason/s or suggestion/s for revision.
          ${d.denialReason.trim().isEmpty ? '' : '<div style="margin-top:4px">${_e(d.denialReason)}</div>'}
        </div>
        <div class="sig">
          <div class="n">$approverLine</div>
          Signature/Date
        </div>
      </div>

      <div class="row blk">
        <div class="sec-h">5. ACTION BY THE DOCUMENTS CONTROL OFFICER</div>
        <table class="act">
          <tr><th></th><th>Date</th><th>Signature</th></tr>
          $actionRows
        </table>
      </div>
    </div>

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
    width: 210mm; height: 296mm;
    margin: 0 auto 16px; padding: 14mm 14mm 0 14mm; background: #fff;
    box-shadow: 0 2px 10px rgba(0,0,0,.4);
    font-family: "Times New Roman", Times, serif;
    font-size: 11pt; line-height: 1.2; color: #000;
  }

  /* ---- header ---- */
  .top { position: relative; min-height: 19mm; }
  .top .lines { text-align: center; line-height: 1.15; padding-top: 2mm; font-size: 10pt; }
  .top .lines .center { font-weight: bold; text-transform: uppercase; }
  .logo-box {
    position: absolute; left: 6mm; top: 0;
    width: 22mm; height: 22mm; overflow: hidden;
  }
  .logo-box img {
    position: absolute; top: 50%; left: 50%;
    width: 56mm; max-width: none; height: auto;
    transform: translate(-50%, -50%);
  }
.ttl {
  text-align: center; font-weight: bold; font-size: 12pt;
  margin: 1mm 0 2mm 0;
}
  /* ---- form ---- */
  .form { border: 1px solid #000; }
  .row { display: flex; border-bottom: 1px solid #000; }
  .row.blk { display: block; }
  .row:last-child { border-bottom: none; }
  .cell { padding: 4px 8px; }
  .br { border-right: 1px solid #000; }
  .lbl { font-size: 9pt; }
  .init {
    text-align: center; font-weight: bold; font-size: 10pt;
    border-bottom: 1px solid #000; margin: 0 4px; padding-bottom: 2px;
    min-height: 16px;
  }
  .sec-h { padding: 4px 8px; font-weight: bold; font-size: 10pt; }
  .sec-h small { font-weight: normal; font-size: 9pt; }
  .sec-h .r { float: right; font-weight: normal; font-size: 9pt; margin-right: 24px; }
  .txt { padding: 4px 8px 8px 20px; font-size: 10.5pt; line-height: 1.35; }
  table.det { width: 100%; border-collapse: collapse; }
   table.det td { padding: 3px 8px; vertical-align: top; font-size: 10pt; }
  table.det td.cb { width: 140px; white-space: nowrap; }
    table.det td.cb div { margin-bottom: 5px; }
  .fr { margin-bottom: 6px; }
  .fill { border-bottom: 1px solid #000; padding: 0 6px; display: inline-block; min-width: 60px; text-align: center; }
  .fill.w { min-width: 260px; text-align: left; }
  .note { font-size: 7.5pt; font-style: italic; padding: 0 8px 6px; }
  .box {
    display: inline-block; width: 15px; height: 15px; border: 1px solid #000;
    text-align: center; line-height: 14px; font-size: 12pt; font-weight: bold;
    vertical-align: middle; margin-right: 8px;
  }
  .sig { position: absolute; right: 8px; bottom: 6px; width: 230px; text-align: center; font-size: 9pt; }
  .sig .n { border-bottom: 1px solid #000; min-height: 18px; font-weight: bold; font-size: 10pt; padding-bottom: 2px; }
  table.act { width: 100%; border-collapse: collapse; margin: 2px 0 8px; }
  table.act th { font-weight: normal; font-size: 10pt; text-align: center; padding: 2px 8px; }
  table.act td { padding: 3px 8px; font-size: 10pt; }
  table.act td.al { width: 40%; }
  table.act td.aline { border-bottom: 1px solid #000; text-align: center; height: 22px; }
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
  }
''';

  static const String _js = r'''
function fit() {
  var wrap = document.querySelector('.wrap');
  var pg = document.querySelector('.pg');
  if (!pg) return;
  wrap.style.zoom = 1;
  var need = pg.offsetWidth + 48;
  wrap.style.zoom = Math.min(1, window.innerWidth / need);
}

async function downloadPdf() {
  var btn = document.getElementById('btnPdf');
  var label = btn.textContent;
  var wrap = document.querySelector('.wrap');
  var oldZoom = wrap.style.zoom;

  if (!window.jspdf || !window.html2canvas) {
    alert('Hindi ma-load ang PDF library. I-check ang internet, o gamitin ang Print.');
    return;
  }

  btn.disabled = true;
  btn.textContent = 'Generating PDF...';
  wrap.style.zoom = 1;

  try {
    var pdf = new window.jspdf.jsPDF({ orientation: 'p', unit: 'mm', format: [210, 297] });
    var pages = document.querySelectorAll('.pg');
    for (var i = 0; i < pages.length; i++) {
      if (i > 0) pdf.addPage([210, 297], 'p');
      var canvas = await html2canvas(pages[i], {
        scale: 2, useCORS: true, backgroundColor: '#ffffff', logging: false
      });
      pdf.addImage(canvas.toDataURL('image/jpeg', 0.95), 'JPEG', 0, 0, 210, 296);
      btn.textContent = 'Generating ' + (i + 1) + '/' + pages.length + '...';
    }
    pdf.save('dcrrf.pdf');
  } catch (e) {
    console.error(e);
    alert('Hindi na-generate ang PDF. Subukan ang Print at piliin ang Save as PDF.');
  } finally {
    wrap.style.zoom = oldZoom;
    btn.disabled = false;
    btn.textContent = label;
  }
}

window.addEventListener('resize', fit);
window.addEventListener('load', fit);
''';
}
