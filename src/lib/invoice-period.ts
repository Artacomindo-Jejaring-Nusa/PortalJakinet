type InvoicePeriodSource = {
  invoice_number?: string;
  tgl_jatuh_tempo?: string;
  tgl_invoice?: string;
};

const monthNumbers: Record<string, number> = {
  january: 1,
  february: 2,
  march: 3,
  april: 4,
  may: 5,
  june: 6,
  july: 7,
  august: 8,
  september: 9,
  october: 10,
  november: 11,
  december: 12,
  januari: 1,
  februari: 2,
  maret: 3,
  mei: 5,
  juni: 6,
  juli: 7,
  agustus: 8,
  oktober: 10,
  desember: 12,
};

function periodFromInvoiceNumber(invoiceNumber?: string): Date | null {
  if (!invoiceNumber) return null;

  const namedMonth = invoiceNumber.match(
    /(?:^|[^A-Za-z0-9])([A-Za-z]+)[-_ ]((?:19|20)\d{2})(?=$|[^0-9])/,
  );
  if (namedMonth) {
    const month = monthNumbers[namedMonth[1].toLowerCase()];
    const year = Number(namedMonth[2]);
    if (month) return new Date(Date.UTC(year, month - 1, 1));
  }

  const numericMonth = invoiceNumber.match(
    /(?:^|[^0-9])((?:19|20)\d{2})[-_/](0?[1-9]|1[0-2])(?=$|[^0-9])/,
  );
  if (!numericMonth) return null;
  return new Date(Date.UTC(Number(numericMonth[1]), Number(numericMonth[2]) - 1, 1));
}

/** Resolve the billed cycle, which can differ from the invoice issue date. */
export function invoicePeriodLabel(invoice: InvoicePeriodSource): string {
  const cycleDate = periodFromInvoiceNumber(invoice.invoice_number);
  const fallbackValue = invoice.tgl_jatuh_tempo || invoice.tgl_invoice;
  const fallbackDate = fallbackValue ? new Date(fallbackValue) : null;
  const periodDate = cycleDate || (fallbackDate && !Number.isNaN(fallbackDate.getTime()) ? fallbackDate : null);
  if (!periodDate) return '-';

  return new Intl.DateTimeFormat('id-ID', {
    timeZone: 'Asia/Jakarta',
    month: 'long',
    year: 'numeric',
  }).format(periodDate);
}
