import { PaymentClaimedPanel } from '../../components/PaymentClaimedPanel';

/**
 * Demo / integration surface for Direct UPI payment-claimed review.
 * Wire this to live order fetch once vendor auth session is available.
 */
export default function PaymentClaimsPage() {
  const demoOrder = {
    id: '00000000-0000-4000-8000-000000000001',
    orderNumber: 'NW-DEMO-1',
    vendorId: '00000000-0000-4000-8000-000000000002',
    paymentStatus: 'CUSTOMER_MARKED_PAID',
    totalAmountMinor: 24900,
    paymentConfirmation: {
      status: 'CUSTOMER_MARKED_PAID',
      screenshotAssetId: '00000000-0000-4000-8000-000000000003',
      screenshot: {
        assetId: '00000000-0000-4000-8000-000000000003',
        url: '/v1/media/00000000-0000-4000-8000-000000000003/content',
        mimeType: 'image/jpeg',
        status: 'UPLOADED',
      },
      claimedAt: new Date().toISOString(),
      capturedAt: null,
    },
  };

  return (
    <main style={{ padding: 24, fontFamily: 'system-ui, sans-serif' }}>
      <h1 style={{ marginTop: 0 }}>Nazdikwala — Payment claims</h1>
      <p style={{ color: '#4b5563', maxWidth: 560 }}>
        When a customer marks Direct UPI paid, the vendor order payload includes
        <code> paymentConfirmation.screenshot </code>
        so the shop can review evidence before tapping Payment Received.
      </p>
      <PaymentClaimedPanel
        order={demoOrder}
        apiBaseUrl={process.env.NEXT_PUBLIC_API_BASE_URL ?? 'http://127.0.0.1:8080'}
        accessToken=""
      />
    </main>
  );
}
