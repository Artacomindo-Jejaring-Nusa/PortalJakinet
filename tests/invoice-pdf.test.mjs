// Run with node --experimental-strip-types --test tests/invoice-pdf.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { PDFDocument, PDFName, PageSizes } from 'pdf-lib';
import { generateInvoicePdf } from '../src/lib/invoice-pdf.ts';
import { invoicePeriodLabel } from '../src/lib/invoice-period.ts';

const link = 'https://checkout.xendit.co/example?test=1&method=va';

test('invoice period follows the billing cycle, not its issue date', () => {
  assert.equal(invoicePeriodLabel({
    invoice_number: 'JELANTIK/ftth/FATIMAH/JANUARY-2027/WARINGIN/mah',
    tgl_invoice: '2026-12-27',
    tgl_jatuh_tempo: '2027-01-01',
  }), 'Januari 2027');
  assert.equal(invoicePeriodLabel({
    invoice_number: 'JELANTIK/ftth/FATIMAH/DECEMBER-2026/WARINGIN/mah',
    tgl_invoice: '2026-12-01',
    tgl_jatuh_tempo: '2026-12-10',
  }), 'Desember 2026');
  assert.equal(invoicePeriodLabel({
    invoice_number: 'legacy-invoice',
    tgl_invoice: '2026-12-27',
    tgl_jatuh_tempo: '2027-01-01',
  }), 'Januari 2027');
});

for (const brand of ['Jelantik', 'Jakinet']) {
  for (const status of ['Belum Lunas', 'Lunas', 'Expired', 'Batal']) {
    test(`${brand} / ${status} prints one A4 page with the correct payment action`, async () => {
      const bytes = await generateInvoicePdf({
        id: 42, invoice_number: 'INV-42', status_invoice: status, payment_link: link,
        tgl_invoice: '2026-12-01', total_harga: 248640,
      }, {
        id: 1, nama: 'Pelanggan uji', layanan: 'Fiber Unlimited 30 Mbps',
        harga_layanan: { brand, pajak: 11 },
      });
      const pdf = await PDFDocument.load(bytes);
      assert.equal(pdf.getPageCount(), 1);
      const page = pdf.getPage(0);
      assert.deepEqual([page.getWidth(), page.getHeight()], PageSizes.A4);
      assert.equal(page.node.Resources().lookup(PDFName.of('XObject')).keys().length, 1);
      const annotations = page.node.Annots();
      if (status === 'Belum Lunas') {
        assert.equal(annotations.size(), 1);
        const action = annotations.lookup(0).lookup(PDFName.of('A'));
        assert.equal(action.lookup(PDFName.of('URI')).decodeText(), link);
      } else {
        assert.equal(annotations?.size() ?? 0, 0);
      }
    });
  }
}
