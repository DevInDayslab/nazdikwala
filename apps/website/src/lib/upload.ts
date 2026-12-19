import { api, tokens } from './api';
import { API_URL, mediaUrl } from './format';

/** Phone photos are large; shrink them before sending. */
async function shrink(file: File): Promise<Blob> {
  const image = await createImageBitmap(file);
  const scale = Math.min(1, 1600 / Math.max(image.width, image.height));
  const canvas = document.createElement('canvas');
  canvas.width = Math.round(image.width * scale);
  canvas.height = Math.round(image.height * scale);
  canvas.getContext('2d')!.drawImage(image, 0, 0, canvas.width, canvas.height);
  return new Promise((resolve, reject) =>
    canvas.toBlob((b) => (b ? resolve(b) : reject(new Error('Could not read that photo.'))), 'image/jpeg', 0.85),
  );
}

export async function uploadImage(file: File, purpose: 'payment_screenshot' | 'listing_image' | 'visual_search' | 'profile_image') {
  const body = await shrink(file);
  const intent = await api<{ assetId: string }>('/media/upload-intents', {
    method: 'POST',
    body: { purpose, contentType: body.type, byteSize: body.size },
  });
  const response = await fetch(`${API_URL}/v1/media/${intent.assetId}/content`, {
    method: 'PUT',
    headers: { 'Content-Type': body.type, Authorization: `Bearer ${tokens.get()?.accessToken}` },
    body,
  });
  if (!response.ok) throw new Error('Could not upload the photo. Please try again.');
  const asset = await response.json();
  return { assetId: intent.assetId, url: mediaUrl(asset.url ?? `/v1/media/${intent.assetId}/content`)! };
}
