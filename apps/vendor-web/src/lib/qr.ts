/** Compact QR (byte mode, ECC M) for shop deep links. */
const ECC_TABLE = [
  [1, 0, 19, 7],
  [1, 0, 34, 10],
  [1, 0, 55, 15],
  [1, 0, 80, 20],
  [1, 0, 108, 26],
  [2, 0, 68, 18],
  [2, 0, 78, 20],
  [2, 0, 97, 24],
  [2, 0, 116, 30],
  [4, 0, 68, 18],
];

function gfMul(a: number, b: number) {
  let p = 0;
  for (let i = 0; i < 8; i++) {
    if (b & 1) p ^= a;
    const hi = a & 0x80;
    a = (a << 1) & 0xff;
    if (hi) a ^= 0x1d;
    b >>= 1;
  }
  return p;
}

function rsRemainder(data: number[], ecCount: number) {
  const gen = [1];
  let root = 1;
  for (let i = 0; i < ecCount; i++) {
    const next = new Array(gen.length + 1).fill(0);
    for (let j = 0; j < gen.length; j++) {
      next[j] ^= gen[j];
      next[j + 1] ^= gfMul(gen[j], root);
    }
    gen.splice(0, gen.length, ...next);
    root = gfMul(root, 2);
  }
  const rest = data.concat(new Array(ecCount).fill(0));
  for (let i = 0; i < data.length; i++) {
    const factor = rest[i];
    if (!factor) continue;
    for (let j = 0; j < gen.length; j++) {
      rest[i + j] ^= gfMul(gen[j], factor);
    }
  }
  return rest.slice(data.length);
}

function chooseVersion(length: number) {
  for (let v = 1; v <= 10; v++) {
    const [, , dataCw] = ECC_TABLE[v - 1];
    if (length + 2 <= dataCw) return v;
  }
  return 10;
}

function bitsToBytes(bits: number[]) {
  const bytes: number[] = [];
  for (let i = 0; i < bits.length; i += 8) {
    let value = 0;
    for (let j = 0; j < 8; j++) value = (value << 1) | (bits[i + j] ?? 0);
    bytes.push(value);
  }
  return bytes;
}

export function qrMatrix(text: string) {
  const bytes = Array.from(new TextEncoder().encode(text));
  const version = chooseVersion(bytes.length);
  const size = version * 4 + 17;
  const [, , dataCw, ecCount] = ECC_TABLE[version - 1];
  const bits: number[] = [];
  const push = (value: number, len: number) => {
    for (let i = len - 1; i >= 0; i--) bits.push((value >> i) & 1);
  };
  push(0b0100, 4);
  push(bytes.length, version < 10 ? 8 : 16);
  for (const b of bytes) push(b, 8);
  const capacity = dataCw * 8;
  bits.push(0, 0, 0, 0);
  while (bits.length % 8 !== 0) bits.push(0);
  const data = bitsToBytes(bits.slice(0, capacity));
  const pad = [0xec, 0x11];
  let p = 0;
  while (data.length < dataCw) data.push(pad[p++ % 2]);
  const codewords = data.concat(rsRemainder(data, ecCount));

  const matrix = Array.from({ length: size }, () =>
    new Array<number | null>(size).fill(null),
  );

  function placeFinder(r: number, c: number) {
    for (let y = -1; y <= 7; y++) {
      for (let x = -1; x <= 7; x++) {
        const rr = r + y;
        const cc = c + x;
        if (rr < 0 || cc < 0 || rr >= size || cc >= size) continue;
        const dark =
          x === -1 ||
          y === -1 ||
          x === 7 ||
          y === 7 ||
          (x >= 0 && x <= 6 && y >= 0 && y <= 6 && (x === 0 || x === 6 || y === 0 || y === 6)) ||
          (x >= 2 && x <= 4 && y >= 2 && y <= 4);
        matrix[rr][cc] = dark ? 1 : 0;
      }
    }
  }
  placeFinder(0, 0);
  placeFinder(0, size - 7);
  placeFinder(size - 7, 0);

  for (let i = 8; i < size - 8; i++) {
    matrix[6][i] ??= i % 2 === 0 ? 1 : 0;
    matrix[i][6] ??= i % 2 === 0 ? 1 : 0;
  }

  let bit = 0;
  const totalBits = codewords.length * 8;
  for (let col = size - 1; col > 0; col -= 2) {
    if (col === 6) col--;
    for (let i = 0; i < size; i++) {
      const row = Math.floor(col / 2) % 2 === 0 ? size - 1 - i : i;
      for (let dc = 0; dc < 2; dc++) {
        const c = col - dc;
        if (matrix[row][c] !== null) continue;
        const value =
          bit < totalBits ? (codewords[bit >> 3] >> (7 - (bit & 7))) & 1 : 0;
        const mask = (row + c) % 2 === 0;
        matrix[row][c] = value ^ Number(mask);
        bit++;
      }
    }
  }
  return matrix.map((row) => row.map((cell) => cell ?? 0));
}

export function qrSvg(text: string, moduleSize = 6) {
  const matrix = qrMatrix(text);
  const dim = matrix.length * moduleSize;
  const rects = matrix
    .flatMap((row, y) =>
      row.map((cell, x) =>
        cell
          ? `<rect x="${x * moduleSize}" y="${y * moduleSize}" width="${moduleSize}" height="${moduleSize}" />`
          : "",
      ),
    )
    .join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${dim} ${dim}" shape-rendering="crispEdges">${rects}</svg>`;
}
