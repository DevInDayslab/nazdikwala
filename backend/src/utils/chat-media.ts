const PREFIX = "nw-media:";

export function encodeChatMedia(input: {
  assetId: string;
  url: string;
  caption?: string;
}): string {
  const header = `${PREFIX}${input.assetId}|${input.url}`;
  const caption = input.caption?.trim() ?? "";
  return caption ? `${header}\n${caption}` : header;
}

export function decodeChatMedia(body: string): {
  body: string;
  mediaAssetId?: string;
  mediaUrl?: string;
} {
  if (!body.startsWith(PREFIX)) {
    return { body };
  }

  const rest = body.slice(PREFIX.length);
  const newline = rest.indexOf("\n");
  const header = newline === -1 ? rest : rest.slice(0, newline);
  const caption = newline === -1 ? "" : rest.slice(newline + 1);
  const pipe = header.indexOf("|");
  if (pipe <= 0) {
    return { body };
  }

  return {
    body: caption,
    mediaAssetId: header.slice(0, pipe),
    mediaUrl: header.slice(pipe + 1),
  };
}

export function chatMediaPreview(body: string): string {
  const decoded = decodeChatMedia(body);
  if (!decoded.mediaUrl) {
    return body.length > 200 ? `${body.slice(0, 197)}...` : body;
  }
  const caption = decoded.body.trim();
  return caption || "Photo";
}

export function chatMediaLikePattern(assetId: string): string {
  return `${PREFIX}${assetId}|%`;
}
