// ペタカレの紹介・サポート・プライバシーポリシーのページ（https://petacal.seventh-well.com）
import { defineConfig } from 'astro/config';

export default defineConfig({
  site: 'https://petacal.seventh-well.com',
  output: 'static',
  trailingSlash: 'always',
  build: { format: 'directory', inlineStylesheets: 'always' },
  // 紹介ページの動きは HTML の中に入れる（別に読みに行く間、日付のないカレンダーが見えてしまうため）
  vite: { build: { assetsInlineLimit: (file) => file.endsWith('.js') } },
  devToolbar: { enabled: false },
});
