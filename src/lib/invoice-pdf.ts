import { readFile } from 'node:fs/promises';
import path from 'node:path';
import fontkit from '@pdf-lib/fontkit';
import { PDFDocument, PDFName, PDFString, PageSizes, rgb } from 'pdf-lib';
import sharp from 'sharp';
import type { Invoice, Pelanggan } from './billing-api';
import { invoicePeriodLabel } from './invoice-period.ts';

const color = (hex: number) => rgb((hex >> 16) / 255, ((hex >> 8) & 255) / 255, (hex & 255) / 255);
const ink = color(0x13213d);
const muted = color(0x566782);
const line = color(0xe3e9f2);
const white = color(0xffffff);
const rupiah = (n: number) => 'Rp' + Math.round(n).toLocaleString('id-ID');

function date(value?: string, monthOnly = false) {
  const parsed = new Date(value || '');
  if (Number.isNaN(parsed.getTime())) return '-';
  return parsed.toLocaleDateString('id-ID', {
    timeZone: 'Asia/Jakarta', day: monthOnly ? undefined : 'numeric', month: 'long', year: 'numeric',
  });
}

function checkoutUrl(value?: string) {
  try {
    const url = new URL(value || '');
    return url.protocol === 'https:' ? url.href : null;
  } catch {
    return null;
  }
}

export async function generateInvoicePdf(invoice: Invoice, customer: Pelanggan, sample = false) {
  const jelantik = customer.harga_layanan?.brand?.toUpperCase().includes('JELANTIK') ||
    ['ajn-02', 'ajn-03'].includes(customer.id_brand?.toLowerCase());
  const brand = jelantik ? 'Jelantik' : 'Jakinet';
  const primary = color(jelantik ? 0x124adb : 0xc52132);
  const tint = color(jelantik ? 0xeaf2ff : 0xfff0ed);
  const number = String(invoice.invoice_number || invoice.id);
  const total = Number(invoice.total_harga);
  if (!Number.isFinite(total)) throw new Error('Invalid invoice amount');
  const tax = Number(customer.harga_layanan?.pajak || 0);
  const status = invoice.status_invoice?.trim() || '';
  const paid = /^(lunas|paid)$/i.test(status);
  const cancelled = /batal|cancel/i.test(status);
  const expired = /expired|k[ae]daluw?arsa/i.test(status);
  const payable = !paid && !cancelled && !expired;
  const link = payable ? checkoutUrl(invoice.payment_link) : null;
  const period = invoicePeriodLabel(invoice);
  const customerId = customer.customer_id || customer.id_customer || customer.no_pelanggan ||
    customer.customer_no || customer.id;

  const doc = await PDFDocument.create();
  doc.setTitle('Invoice ' + number);
  doc.setAuthor('Portal Ajnusa');
  doc.registerFontkit(fontkit);
  const font = async (weight: number) => {
    const file = path.join(process.cwd(), 'node_modules/@fontsource/inter/files', `inter-latin-${weight}-normal.woff`);
    return doc.embedFont(await readFile(file), { subset: true });
  };
  const [regular, bold] = await Promise.all([font(400), font(700)]);
  const page = doc.addPage(PageSizes.A4);
  const height = page.getHeight();

  // FigCraft uses A4 points measured from the top left.
  function panel(x: number, top: number, w: number, h: number, fill: ReturnType<typeof rgb>, radius = 0) {
    if (!radius) {
      page.drawRectangle({ x, y: height - top - h, width: w, height: h, color: fill });
      return;
    }
    const r = radius;
    page.drawSvgPath(`M ${r} 0 H ${w-r} Q ${w} 0 ${w} ${r} V ${h-r} Q ${w} ${h} ${w-r} ${h}
      H ${r} Q 0 ${h} 0 ${h-r} V ${r} Q 0 0 ${r} 0 Z`, { x, y: height - top, color: fill });
  }

  function text(value: string, x: number, top: number, size: number, max: number,
    fill = ink, strong = false, align: 'left' | 'right' | 'center' = 'left') {
    const face = strong ? bold : regular;
    let label = value.replace(/\s+/g, ' ').trim() || '-';
    const width = face.widthOfTextAtSize(label, size);
    const scaled = Math.max(Math.min(size, 8), Math.min(size, size * max / width));
    if (face.widthOfTextAtSize(label, scaled) > max) {
      let end = Math.min(label.length, Math.ceil(max / 2));
      while (end > 0 && face.widthOfTextAtSize(label.slice(0, end) + '…', scaled) > max) end--;
      label = label.slice(0, end) + '…';
    }
    const measured = face.widthOfTextAtSize(label, scaled);
    const offset = align === 'right' ? measured : align === 'center' ? measured / 2 : 0;
    page.drawText(label, { x: x - offset, y: height - top - size, size: scaled, font: face, color: fill });
  }

  try {
    const logo = path.join(process.cwd(), 'public/images/icons', jelantik ? 'jelantik.webp' : 'jakinet.png');
    const side = jelantik ? 75 : 150;
    const png = await sharp(logo).resize(side * 3, side * 3, { fit: 'contain', background: '#ffffff' }).png().toBuffer();
    page.drawImage(await doc.embedPng(png), {
      x: jelantik ? 38 : 20, y: height - (jelantik ? 19 : -15) - side, width: side, height: side,
    });
  } catch {
    text(brand, 42, 40, 22, 180, primary, true);
  }
  panel(0, 0, page.getWidth(), 6, primary);
  text('INVOICE', 550, 31, 26, 200, ink, true, 'right');
  text(number, 546, 69, 11, 345, muted, false, 'right');
  for (const y of [108, 445, 755]) panel(42, y, 511, 1, line);
  text('Tagihan internet', 42, 131, 23, 325, ink, true);
  text('Periode ' + period, 42, 166, 12, 325, muted);
  const badge = paid ? 'LUNAS' : /^(belum lunas|unpaid|pending|belum dibayar)$/i.test(status)
    ? 'BELUM DIBAYAR' : status.toUpperCase();
  const badgeWidth = paid ? 90 : 145;
  panel(553 - badgeWidth, 141, badgeWidth, 32, color(paid ? 0xd9f9eb : 0xfff0d1), 16);
  text(badge, 553 - badgeWidth / 2, 149, 11, badgeWidth - 16, color(paid ? 0x087559 : 0x914500), true, 'center');

  function field(x: number, top: number, label: string, value: string) {
    const width = x === 42 ? 284 : 205;
    text(label, x, top, 10, width, muted);
    text(value, x, top + 17, 12, width, ink, true);
  }
  field(42, 215, 'Ditagihkan kepada', customer.nama || '-');
  field(42, 266, 'ID pelanggan', String(customerId));
  field(348, 215, 'Tanggal terbit', date(invoice.tgl_invoice));
  field(348, 266, paid ? 'Tanggal pembayaran' : 'Jatuh tempo', date(paid ? invoice.paid_at : invoice.tgl_jatuh_tempo));

  panel(42, 329, 511, 38, ink, 7);
  text('Layanan', 56, 340, 11, 230, white, true);
  text('Durasi', 307, 340, 11, 86, white, true);
  text('Jumlah', 540, 340, 11, 130, white, true, 'right');
  const plan = customer.layanan?.trim() || 'Internet';
  const speed = plan.match(/\d+(?:[.,]\d+)?\s*[MG]bps/i)?.[0];
  const service = speed ? plan.replace(speed, '').trim() : plan;
  const title = service.toLowerCase().includes(brand.toLowerCase()) ? service : brand + ' ' + service;
  text(title, 56, 385, 13, 239, ink, true);
  text(speed ? 'Internet rumah  •  ' + speed : brand, 56, 407, 11, 239, muted);
  text('1 bulan', 307, 386, 12, 88);
  text(rupiah(total), 536, 386, 12, 135, ink, true, 'right');
  if (tax > 0) {
    const base = Math.round(total / (1 + tax / 100));
    text('Harga sebelum PPN  ' + rupiah(base), 42, 465, 10, 215, muted);
    text(`PPN (${tax}%)  ${rupiah(total - base)}`, 42, 493, 10, 215, muted);
  }
  text('Total tagihan', 273, 465, 11, 110, muted);
  text(rupiah(total), 536, 465, 11, 145, ink, true, 'right');
  text('Sudah dibayar', 273, 493, 11, 110, muted);
  text(rupiah(paid ? total : 0), 536, 493, 11, 145, ink, true, 'right');
  panel(42, 532, 511, 79, tint, 12);
  panel(42, 549, 4, 45, primary, 2);
  text(paid ? 'Sisa tagihan' : payable ? 'Total yang harus dibayar' : 'Status tagihan', 60, 561, 14, 206, primary, true);
  text(paid ? 'Rp0' : payable ? rupiah(total) : badge, 535, 553, 26, 250, primary, true, 'right');

  if (paid) {
    text('Pembayaran diterima', 42, 648, 15, 511, ink, true);
    const method = invoice.metode_pembayaran?.trim();
    text(`Tagihan ${period} sudah lunas${method ? ' melalui ' + method : ''}.`, 42, 678, 11, 511, muted);
    text('Referensi invoice  •  ' + number, 42, 699, 11, 511, muted);
  } else if (payable) {
    text('Cara membayar', 42, 648, 15, 511, ink, true);
    text('Buka Portal Ajnusa, lalu pilih Bayar sekarang di Beranda.', 42, 678, 11, 511, muted);
    text('Pilih metode pembayaran dan ikuti petunjuk hingga selesai.', 42, 699, 11, 511, muted);
    if (link) {
      text('Bayar sekarang di Xendit', 42, 721, 11, 230, primary, true);
      const annotation = doc.context.obj({
        Type: 'Annot', Subtype: 'Link', Rect: [42, height - 738, 209, height - 718], Border: [0, 0, 0],
        A: { Type: 'Action', S: 'URI', URI: PDFString.of(link) },
      });
      page.node.set(PDFName.of('Annots'), doc.context.obj([doc.context.register(annotation)]));
    }
  } else {
    text('Informasi tagihan', 42, 648, 15, 511, ink, true);
    text('Periksa tagihan terbaru di Portal Ajnusa atau hubungi CS melalui menu Pesan.', 42, 678, 11, 511, muted);
  }
  text('Portal Ajnusa', 42, 774, 12, 180, primary, true);
  if (sample) text('CONTOH INVOICE', 546, 775, 10, 150, muted, true, 'right');
  text('Perlu bantuan? Hubungi CS melalui menu Pesan.', 42, 796, 10, 400, muted);
  text('1 / 1', 551, 796, 10, 55, muted, false, 'right');
  return doc.save();
}
