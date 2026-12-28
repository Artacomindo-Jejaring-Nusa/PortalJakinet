/**
 * Generate Invoice PDF API Route
 * GET /api/invoice/[id]/pdf
 */

import { NextRequest, NextResponse } from 'next/server';
import { getCustomerByEmail, getCustomerByPhone } from '@/lib/billing-api';
import { getSession } from '@/lib/session';
import { generateInvoicePdf } from '@/lib/invoice-pdf';

export async function GET(
  request: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await params;
    const invoiceId = parseInt(id);

    if (isNaN(invoiceId)) {
      return NextResponse.json({ error: 'Invalid invoice ID' }, { status: 400 });
    }

    // Get session to identify customer
    const session = await getSession();
    let customerPhone = session?.customerPhone;
    let customerEmail = session?.customerEmail;

    if (!session) {
      // Fallback: Check query parameters for authentication
      const queryPhone = request.nextUrl.searchParams.get('phone');
      const queryEmail = request.nextUrl.searchParams.get('email');
      if (queryPhone) {
        customerPhone = queryPhone;
      }
      if (queryEmail) {
        customerEmail = queryEmail;
      }
      
      if (!customerPhone && !customerEmail) {
        return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
      }
    }

    // Get customer data
    let customerData = null;
    if (customerEmail) {
      customerData = await getCustomerByEmail(customerEmail);
    }
    if (!customerData && customerPhone) {
      customerData = await getCustomerByPhone(customerPhone);
    }

    if (!customerData) {
      return NextResponse.json({ error: 'Customer not found' }, { status: 404 });
    }

    // Find the invoice
    const invoice = customerData.invoices.find((inv) => inv.id === invoiceId);

    if (!invoice) {
      return NextResponse.json({ error: 'Invoice not found' }, { status: 404 });
    }

    const pdf = await generateInvoicePdf(invoice, customerData.pelanggan);
    const number = String(invoice.invoice_number || invoice.id).replace(/[^a-zA-Z0-9_-]/g, '-');
    return new NextResponse(new Uint8Array(pdf), {
      headers: {
        'Content-Type': 'application/pdf',
        'Content-Disposition': `attachment; filename="invoice-${number}.pdf"`,
        'Cache-Control': 'private, no-store',
      },
    });
  } catch (error) {
    console.error('Error generating invoice PDF:', error);
    return NextResponse.json({ error: 'Failed to generate invoice' }, { status: 500 });
  }
}
