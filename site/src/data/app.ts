// ペタカレの情報。値段や対応する OS が変わったら、ここだけ直す（表・ボタン・検索向けの情報に反映される）
export const app = {
  name: 'ペタカレ',
  nameEn: 'Petacal',
  storeId: '6833302360',
  store: 'https://apps.apple.com/jp/app/id6833302360',
  storeEn: 'https://apps.apple.com/app/id6833302360',
  terms: 'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
  mail: 'info@seventh-well.com',
  os: 26,
} as const;

/** 値段（税込・円） */
export const plans = [
  { name: '無料', yen: 0, note: '予定・記録・収支のグラフ・ロック。写真は記録1件に1枚、AIの読み取りは月5回' },
  { name: 'Pro 年額', yen: 4800, note: '最初の1週間は無料' },
  { name: 'Pro 月額', yen: 500, note: '最初の1週間は無料' },
  { name: 'Pro 買い切り', yen: 9800, note: '1回の支払いで、ずっと使えます' },
] as const;

/** 予定の色50色。アプリ（EventColor）と同じ計算で出す */
export const colors = (() => {
  const families = [[355, 1], [25, 1], [46, 1], [135, 0.85], [176, 0.9], [212, 1], [268, 0.85], [328, 0.95], [24, 0.5], [215, 0.1]];
  const tones = [[0.78, 0.48], [0.85, 0.62], [0.7, 0.78], [0.75, 0.33], [0.32, 0.52]];
  return families.flatMap(([hue, sat], f) =>
    tones.map(([s, l], t) => {
      const beige = f === 9 && t === 4;
      const light = f === 8 ? l * 0.85 : l;
      return `hsl(${beige ? 40 : hue} ${(s * (beige ? 0.4 : sat) * 100).toFixed(1)}% ${(light * 100).toFixed(1)}%)`;
    }),
  );
})();
