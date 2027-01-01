import React from 'react';

const REPOSITORY = 'https://github.com/gityeop/FlowClip';

// The names FlowClip 1.0.29 uses in its own windows. It has no Japanese for "Clear Queue".
export const app = {
  separators: {comma: 'コンマ', space: 'スペース', tab: 'タブ', newline: '改行', none: 'なし'},
  separator: '区切り',
  autoSplit: '自動分割',
  undo: '取り消す',
  order: '順序を逆にする',
  repeats: '繰り返す',
  trash: 'Clear Queue',
  pasteAll: 'すべてペースト',
  next: '次',
  pasted: 'ペースト済み',
  search: '入力して検索…',
  footer: ['クリア', '設定…', 'Maccyについて', '終了'],
  ago: (minutes) => `${minutes || 1} 分前`,
  date: (time) => `12月26日 ${time}`,
};

export const samples = {
  notes: 'メモ',
  messages: 'メッセージ',
  title: 'ディナーの予約',
  recipient: '宛先：みなと食堂',
  date: '金曜 19時30分',
  table: '6名',
  address: 'みなと通り12',
  window: '窓側の席',
  chairs: '子ども用の椅子2脚',
  allergy: 'ピーナッツ抜き',
  guests: ['佐藤 葵', '鈴木 蓮', '高橋 結衣', '田中 湊'],
  history: {
    latest: 'ケーキは21時に',
    message: 'こんにちは。窓側の席に子ども用の椅子を2脚お願いできますか？',
    apps: {memo: 'メモ', browser: 'ブラウザ', palette: 'パレット', maps: 'マップ', mail: 'メール'},
    query: ['み', 'みな', 'みなと'],
  },
};

export const labels = {
  press: (key) => `Command ${key}を押す`,
  didPaste: (text) => `${text}をペーストしました`,
  nothingLeft: 'ペーストする項目はもうありません',
  queue: 'FlowClipのキュー',
  history: 'FlowClipのクリップボード履歴',
  searchHistory: 'サンプルの履歴を検索',
  playVideo: 'FlowClipの紹介動画を再生（32秒）',
  video: 'FlowClipの紹介動画：項目をキューにコピーし、並べ替えて順番にペーストする',
  videoLink: 'GitHubでFlowClipのキューの動画を見る',
  skip: '本文へスキップ',
  nav: 'メインメニュー',
  copy: 'コピー',
  copied: 'コピーしました',
};

export const nav = {features: '機能', install: 'インストール', questions: '質問', download: 'ダウンロード'};

export const footer = {
  order: '複数コピーして順番にペースト',
  maccy: 'Maccyの代わりに',
  tool: '行の結合・分割',
  releases: 'リリースノート',
  issues: '問題を報告',
  license: 'MITライセンス',
};

export const notFound = {
  title: 'ページが見つかりません',
  heading: ['ペーストするものがありません。', 'このページは存在しません。'],
  home: 'ホームへ',
};

export const home = {
  download: 'Mac版をダウンロード',
  github: 'GitHubで見る',
  hero: {
    words: ['これ', 'これ', 'これ'],
    heading: (a, b, c) => [
      <>
        {a} {b} {c}をコピー。
      </>,
      '順番にペースト。',
    ],
    lead: (
      <>
        FlowClipは無料のMac用クリップボード管理アプリです。<kbd>⌥⇧V</kbd>でキューを開き、必要なものをまとめてコピー。あとは<kbd>⌘V</kbd>
        を押すたびに、次の項目がペーストされます。
      </>
    ),
    facts: ['macOS 14以降', '無料・オープンソース'],
  },
  video: ['動きは', '32秒でわかります。'],
  order: {
    heading: ['順番を間違えても', 'ドラッグで直せます。'],
    text: (pages) => (
      <>
        全体の順序を逆にしたり、項目をクリックしてそこからペーストしたりもできます。
        <a href={pages.order}>順番にペーストする方法を読む</a>
      </>
    ),
  },
  pasteAll: {
    words: {comma: 'コンマ', space: 'スペース', tab: 'タブ', newline: '改行', none: '区切りなし'},
    heading: (word) => [<>{word}でつないで</>, 'まとめてペースト。'],
    text: (pages) => (
      <>
        区切りは選ぶことも、設定で追加することもできます。リストを一度直したいだけなら、ブラウザで使える
        <a href={pages.tool}>行の結合・分割ツール</a>もあります。
      </>
    ),
  },
  split: {
    heading: ['リストをコピーすると', '1行ずつに分かれます。'],
    text: '自動分割をオンにすると、1行が1つの項目になります。オフにすると、元の1つに戻ります。',
  },
  history: {
    heading: ['前にコピーしたものも', 'すぐに見つかります。'],
    text: (
      <>
        <kbd>⇧⌘C</kbd>を押して、数文字入力するだけです。
      </>
    ),
  },
  install: {
    heading: ['すべての機能が無料。', 'しかもオープンソース。'],
    text: (
      <>
        FlowClipは、Alex Rodionovさんの<a href="https://github.com/p0deje/Maccy">Maccy</a>をもとにしたMITライセンスのアプリです。
        <a href={REPOSITORY}>GitHubでソースを見る</a>
      </>
    ),
    title: 'インストール',
    steps: [
      <>
        <a href={`${REPOSITORY}/releases/latest`}>最新版をダウンロード</a>して展開し、FlowClipをアプリケーションフォルダに移動します。
      </>,
      'システム設定の「プライバシーとセキュリティ」→「アクセシビリティ」で許可し、FlowClipを再起動します。',
      <>
        <kbd>⌥⇧V</kbd>を押して、コピーを始めます。
      </>,
    ],
    brew: 'Homebrewを使う',
    requirement: 'どちらの方法でも、macOS 14以降が必要です。',
  },
  questions: {
    heading: 'よくある質問',
    items: (pages) => [
      [
        '⌘Vは今までどおり使えますか？',
        'はい。⌘Vがキューの順に動くのは、キューのウインドウを開いている間だけです。閉じれば、いつものペーストに戻ります。',
      ],
      [
        'フォームの入力にも使えますか？',
        'はい。名前、メールアドレス、電話番号を続けてコピーし、入力欄を1つずつクリックして⌘Vを押します。区切りを「なし」にしておけば、余分な文字は入りません。',
      ],
      [
        '画像やファイルもキューに入りますか？',
        'はい。⌘Vで1つずつペーストできます。「すべてペースト」はテキストをつなぐ機能なので、テキストを含まない画像は対象外です。',
      ],
      [
        'アクセシビリティの許可が必要なのはなぜですか？',
        'アプリがほかのアプリにペーストするには、macOSでこの許可が必要です。システム設定の「プライバシーとセキュリティ」→「アクセシビリティ」でFlowClipを許可し、再起動してください。',
      ],
      [
        'Maccyとは何が違いますか？',
        <>
          FlowClipはMaccyのフォーク（派生版）です。履歴の使い方は同じで、そこにキューを加えました。
          <a href={pages.maccy}>MaccyやほかのMacアプリとの比較</a>もご覧ください。
        </>,
      ],
    ],
  },
  end: ['先にぜんぶコピー。', 'あとはペーストするだけ。'],
};
