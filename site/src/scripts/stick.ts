// 紹介ページの動き。開いた日の週から始まるカレンダーに、4枚の紙を貼って試せる。
// 貼った紙・選んだマス・収支の合計は、この画面の中だけで持つ。保存も送信もしない。

type Kind = 'event' | 'out' | 'photo' | 'in';
const amounts: Record<Kind, number> = { event: 0, out: -1200, photo: 0, in: 5000 };

const $ = <T extends Element = HTMLElement>(s: string) => document.querySelector<T>(s)!;
const $$ = <T extends Element = HTMLElement>(s: string) => [...document.querySelectorAll<T>(s)];
const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
const yen = (n: number) => Math.abs(n).toLocaleString('ja-JP');

// ---- 日付：1段目が今週。1行下がるごとに次の週になる
const today = new Date();
const dayFrom = (offset: number) => new Date(today.getFullYear(), today.getMonth(), today.getDate() - today.getDay() + offset);
const cells = $$('.w1 .d');
let picked = cells[today.getDay()];

$$('[data-week]').forEach((week, w) => {
  week.querySelectorAll('.d').forEach((cell, d) => {
    const date = dayFrom(w * 7 + d);
    const label = date.getDate() === 1 ? `${date.getMonth() + 1}/1` : `${date.getDate()}`;
    cell.querySelector('b')!.textContent = label;
    cell.classList.toggle('t', date.toDateString() === today.toDateString());
    if (w === 0) cell.setAttribute('aria-label', `${date.getMonth() + 1}月${date.getDate()}日に貼る`);
  });
});
const wednesday = dayFrom(10);
$('[data-wed]').textContent = `${wednesday.getMonth() + 1}月${wednesday.getDate()}日(水) 19:00`;

function pick(cell: HTMLElement) {
  picked.classList.remove('sel');
  picked = cell;
  cell.classList.add('sel');
}
picked.classList.add('sel');
cells.forEach((cell) => cell.addEventListener('click', () => pick(cell)));

// ---- 収支の合計
const total = $('[data-total]');
const format = (n: number) => `${n < 0 ? '−' : n > 0 ? '+' : ''}${yen(n)}円`;
let sum = 0;

function countTo(next: number) {
  const from = sum;
  sum = next;
  if (still) {
    total.textContent = format(next);
    return;
  }
  total.classList.remove('go');
  void total.offsetWidth; // 同じアニメーションを最初から動かし直す
  total.classList.add('go');
  const start = performance.now();
  const step = (now: number) => {
    const p = Math.min(1, Math.max(0, (now - start) / 420));
    const eased = from + (next - from) * (1 - (1 - p) ** 3);
    total.textContent = format(p < 1 ? Math.round(eased / 100) * 100 : next);
    // 途中で次の紙が貼られたら、そちらに任せる
    if (p < 1 && sum === next) requestAnimationFrame(step);
  };
  step(start);
}

// ---- 貼る
const guide = [
  '押すと、今日のマスに貼れます。',
  'そう、それだけ。あと3枚。',
  'ほかの日のマスへも貼れます。',
  'あと1枚です。',
  'これで1日ぶん。つづきはアプリで。',
];
const undo = $<HTMLButtonElement>('[data-undo]');
const kit = $$<HTMLButtonElement>('.kit .k');
const cellSum = new Map<HTMLElement, number>();
let count = 0;

function say() {
  $('[data-guide]').textContent = guide[count];
  undo.hidden = count === 0;
}

function stick(cell: HTMLElement, kind: Kind) {
  const paper = document.createElement('i');
  if (kind === 'event') {
    paper.className = 'band pop';
    paper.textContent = '歯医者';
  } else if (kind === 'photo') {
    paper.className = 'pic pop';
    paper.innerHTML = '<svg><use href="#pud"/></svg>';
  } else {
    const value = (cellSum.get(cell) ?? 0) + amounts[kind];
    cellSum.set(cell, value);
    cell.querySelector('.am')?.remove();
    paper.className = 'am pop';
    paper.textContent = `${value < 0 ? '−' : '+'}${yen(value)}`;
    paper.style.color = value < 0 ? 'var(--red)' : 'var(--grn)';
    countTo(sum + amounts[kind]);
  }
  cell.append(paper);
  count++;
  say();
}

undo.addEventListener('click', () => {
  cells.forEach((cell) => cell.querySelectorAll('i').forEach((paper) => paper.remove()));
  kit.forEach((button) => button.classList.remove('off'));
  cellSum.clear();
  count = 0;
  countTo(0);
  say();
});

/** 紙の複製を、画面に固定した枠に入れて返す（台紙からマスへ動かすため） */
function lift(paper: HTMLElement, at: DOMRect) {
  const box = document.createElement('div');
  box.className = 'fly k';
  box.style.cssText = `left:${at.left}px;top:${at.top}px;width:${at.width}px;height:${at.height}px`;
  box.append(paper.cloneNode(true));
  document.body.append(box);
  return box;
}

function fly(button: HTMLButtonElement, cell: HTMLElement, dropped?: DOMRect) {
  const paper = button.querySelector('span')!;
  const kind = button.dataset.kind as Kind;
  const from = dropped ?? paper.getBoundingClientRect();
  button.classList.add('off');
  if (still) {
    stick(cell, kind);
    return;
  }
  const to = cell.getBoundingClientRect();
  const x = to.left + to.width / 2 - (from.left + from.width / 2);
  const y = to.top + to.height * 0.55 - (from.top + from.height / 2);
  const box = lift(paper, from);
  box.animate(
    [
      { transform: 'none' },
      { transform: `translate(${x * 0.5}px,${y * 0.66 - 30}px) scale(1.14) rotate(-7deg)`, offset: 0.5 },
      { transform: `translate(${x}px,${y}px) scale(${Math.min(1, (to.width / from.width) * 0.8)})` },
    ],
    { duration: dropped ? 160 : 430, easing: 'cubic-bezier(.4,0,.5,1)' },
  ).onfinish = () => {
    box.remove();
    stick(cell, kind);
  };
}

kit.forEach((button) => {
  let drag: { x: number; y: number; id: number; from: DOMRect; box?: HTMLElement; over?: HTMLElement } | null = null;
  let moved = false;

  button.addEventListener('pointerdown', (e) => {
    if (e.button) return;
    drag = { x: e.clientX, y: e.clientY, id: e.pointerId, from: button.querySelector('span')!.getBoundingClientRect() };
    button.setPointerCapture(e.pointerId);
  });
  button.addEventListener('pointermove', (e) => {
    if (!drag || e.pointerId !== drag.id) return;
    const x = e.clientX - drag.x;
    const y = e.clientY - drag.y;
    if (!drag.box) {
      if (Math.hypot(x, y) < 7) return; // 指のぶれは「押した」として扱う
      drag.box = lift(button.querySelector('span')!, drag.from);
      button.classList.add('off');
    }
    drag.box.style.transform = `translate(${x}px,${y}px) scale(1.06)`;
    const over = document.elementsFromPoint(e.clientX, e.clientY).find((el) => cells.includes(el as HTMLElement)) as HTMLElement | undefined;
    if (over === drag.over) return;
    drag.over?.classList.remove('hot');
    drag.over = over;
    if (over) {
      pick(over);
      over.classList.add('hot');
    }
  });
  const drop = () => {
    const d = drag;
    drag = null;
    if (!d?.box) return;
    moved = true; // このあとに来る click では貼らない
    setTimeout(() => (moved = false), 60);
    d.over?.classList.remove('hot');
    const at = d.box.getBoundingClientRect();
    d.box.remove();
    if (d.over) fly(button, d.over, at);
    else button.classList.remove('off');
  };
  button.addEventListener('pointerup', drop);
  button.addEventListener('pointercancel', drop);
  button.addEventListener('click', () => {
    if (!moved && !button.classList.contains('off')) fly(button, picked);
  });
});

// ---- 2段目：メッセージから作った予定が、来週の水曜のマスへ動く
const result = $('.res');
const band = document.createElement('span');
band.className = 'ev';
band.textContent = '19:00 ごはん会';
band.setAttribute('aria-hidden', 'true');
(innerWidth < 900 ? $('.w2') : $('[data-msg]')).append(band);
if (!still) {
  band.style.visibility = 'hidden';
  new IntersectionObserver(([entry], observer) => {
    if (!entry.isIntersecting) return;
    observer.disconnect();
    setTimeout(() => {
      const a = result.getBoundingClientRect();
      const b = band.getBoundingClientRect();
      const x = a.left + a.width * 0.3 - b.left;
      band.style.visibility = '';
      band.animate(
        [
          { transform: `translate(${x}px,${a.top + a.height * 0.4 - b.top}px)`, opacity: 0 },
          { transform: `translate(${x * 0.5}px,${(a.top - b.top) * 0.42 - 20}px) scale(1.25) rotate(-4deg)`, opacity: 1, offset: 0.55 },
          { transform: 'scale(1.08)', offset: 0.86 },
          { transform: 'none' },
        ],
        { duration: 760, easing: 'cubic-bezier(.35,0,.3,1)' },
      );
    }, 900);
  }, { threshold: 0.6 }).observe(result);
}

// ---- 画面写真や紙は、見える所まで来たら貼る
const shown = new IntersectionObserver((entries) => {
  for (const entry of entries) {
    if (!entry.isIntersecting) continue;
    entry.target.classList.add('on');
    shown.unobserve(entry.target);
  }
}, { threshold: 0.25 });
$$('.pt').forEach((el) => shown.observe(el));
