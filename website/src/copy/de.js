import React from 'react';

const REPOSITORY = 'https://github.com/gityeop/FlowClip';

// The names FlowClip 1.0.29 uses in its own windows. It has no German for "Clear Queue".
export const app = {
  separators: {comma: 'Komma', space: 'Leerzeichen', tab: 'Tabulator', newline: 'Neue Zeile', none: 'Ohne'},
  separator: 'Trennzeichen',
  autoSplit: 'Automatisch aufteilen',
  undo: 'Widerrufen',
  order: 'Reihenfolge umkehren',
  repeats: 'Wiederholen',
  trash: 'Clear Queue',
  pasteAll: 'Alle einsetzen',
  next: 'Nächstes',
  pasted: 'Eingesetzt',
  search: 'Suchen …',
  footer: ['Löschen', 'Einstellungen…', 'Über', 'Beenden'],
  ago: (minutes) => `vor ${minutes || 1} Min.`,
  date: (time) => `26. Dez., ${time}`,
};

export const samples = {
  notes: 'Notizen',
  messages: 'Nachrichten',
  title: 'Tisch reservieren',
  recipient: 'An: Hafenküche',
  date: 'Freitag, 19:30 Uhr',
  table: 'Tisch für 6',
  address: 'Hafenstraße 12',
  window: 'Am Fenster',
  chairs: '2 Kinderstühle',
  allergy: 'Keine Erdnüsse',
  guests: ['Maja Chen', 'Leo Park', 'Sofia Rossi', 'Tom Becker'],
  history: {
    latest: 'Kuchen um 21 Uhr',
    message: 'Hallo! Hätten Sie zwei Kinderstühle für den Tisch am Fenster?',
    apps: {memo: 'Memo', browser: 'Browser', palette: 'Palette', maps: 'Karten', mail: 'Mail'},
    query: ['h', 'ha', 'haf', 'hafe', 'hafen'],
  },
};

export const labels = {
  press: (key) => `Command ${key} drücken`,
  didPaste: (text) => `${text} eingefügt`,
  nothingLeft: 'Nichts mehr einzufügen',
  queue: 'FlowClip-Warteschlange',
  history: 'FlowClip-Verlauf der Zwischenablage',
  searchHistory: 'Beispielverlauf durchsuchen',
  playVideo: 'FlowClip-Demo abspielen, 32 Sekunden',
  video: 'FlowClip-Demo: Elemente in die Warteschlange kopieren, sortieren und der Reihe nach einfügen',
  videoLink: 'Demo der FlowClip-Warteschlange auf GitHub ansehen',
  skip: 'Zum Inhalt springen',
  nav: 'Hauptmenü',
  copy: 'Kopieren',
  copied: 'Kopiert',
};

export const nav = {features: 'Funktionen', install: 'Installieren', questions: 'Fragen', download: 'Laden'};

export const footer = {
  order: 'Der Reihe nach einfügen',
  maccy: 'Maccy-Alternative',
  tool: 'Zeilen verbinden oder aufteilen',
  releases: 'Versionshinweise',
  issues: 'Problem melden',
  license: 'MIT-Lizenz',
};

export const notFound = {
  title: 'Seite nicht gefunden',
  heading: ['Hier gibt es nichts einzufügen.', 'Diese Seite existiert nicht.'],
  home: 'Zur Startseite',
};

export const home = {
  download: 'Für den Mac laden',
  github: 'Auf GitHub ansehen',
  hero: {
    words: ['Das', 'das', 'das'],
    heading: (a, b, c) => [
      <>
        {a}, {b} und {c} kopieren.
      </>,
      'Der Reihe nach einfügen.',
    ],
    lead: (
      <>
        FlowClip ist ein kostenloser Zwischenablage-Manager für den Mac. Öffne die Warteschlange mit <kbd>⌥⇧V</kbd> und kopiere alles,
        was du brauchst. Jedes <kbd>⌘V</kbd> fügt das nächste Element ein.
      </>
    ),
    facts: ['Ab macOS 14', 'Kostenlos und Open Source'],
  },
  video: ['So funktioniert es,', 'in 32 Sekunden.'],
  order: {
    heading: ['Falsche Reihenfolge?', 'Einfach ziehen.'],
    text: (pages) => (
      <>
        Du kannst auch die ganze Warteschlange umkehren oder auf ein Element klicken, um ab dort einzufügen.{' '}
        <a href={pages.order}>Zur Anleitung für das Einfügen der Reihe nach</a>
      </>
    ),
  },
  pasteAll: {
    words: {comma: 'Komma', space: 'Leerzeichen', tab: 'Tabulator', newline: 'Zeilenumbruch', none: 'Trennzeichen'},
    heading: (word, separator) => [
      'Alles auf einmal einfügen,',
      <>
        {separator === 'none' ? 'ohne' : 'mit'} {word}.
      </>,
    ],
    text: (pages) => (
      <>
        Wähle ein Trennzeichen oder lege in den Einstellungen ein eigenes an. Für eine Liste, die du nur einmal umformen willst, gibt es ein{' '}
        <a href={pages.tool}>Werkzeug zum Verbinden und Aufteilen</a> direkt im Browser.
      </>
    ),
  },
  split: {
    heading: ['Liste kopieren.', 'Zeilen bekommen.'],
    text: 'Beim automatischen Aufteilen wird jede Zeile zu einem eigenen Element. Schaltest du es aus, gehören die Zeilen wieder zusammen.',
  },
  history: {
    heading: ['Vorhin kopiert?', 'Sofort gefunden.'],
    text: (
      <>
        Drücke <kbd>⇧⌘C</kbd> und tippe ein paar Buchstaben.
      </>
    ),
  },
  install: {
    heading: ['Alle Funktionen kostenlos.', 'Und Open Source.'],
    text: (
      <>
        FlowClip steht unter der MIT-Lizenz und basiert auf <a href="https://github.com/p0deje/Maccy">Maccy</a> von Alex Rodionov.{' '}
        <a href={REPOSITORY}>Quellcode auf GitHub ansehen</a>
      </>
    ),
    title: 'Installieren',
    steps: [
      <>
        <a href={`${REPOSITORY}/releases/latest`}>Lade die neueste Version</a>, entpacke sie und bewege FlowClip in den Ordner „Programme“.
      </>,
      'Erlaube FlowClip in den Systemeinstellungen unter „Datenschutz & Sicherheit“ → „Bedienungshilfen“ und starte die App neu.',
      <>
        Drücke <kbd>⌥⇧V</kbd> und fang an zu kopieren.
      </>,
    ],
    brew: 'Oder mit Homebrew',
    requirement: 'In beiden Fällen brauchst du mindestens macOS 14.',
  },
  questions: {
    heading: 'Fragen',
    items: (pages) => [
      [
        'Funktioniert ⌘V weiterhin normal?',
        'Ja. ⌘V folgt der Warteschlange nur, solange ihr Fenster offen ist. Schließt du es, fügst du wieder ganz normal ein.',
      ],
      [
        'Kann ich damit Formulare ausfüllen?',
        'Ja. Kopiere Name, E-Mail-Adresse und Telefonnummer, klicke dann nacheinander in die Felder und drücke jeweils ⌘V. Lass das Trennzeichen auf „Ohne“, damit nichts Zusätzliches in den Feldern landet.',
      ],
      [
        'Nimmt die Warteschlange auch Bilder und Dateien auf?',
        'Ja, du fügst sie einzeln mit ⌘V ein. „Alle einsetzen“ verbindet Text und lässt deshalb Bilder ohne Text aus.',
      ],
      [
        'Warum braucht FlowClip die Bedienungshilfen?',
        'macOS verlangt diese Berechtigung, bevor eine App in andere Apps einfügen darf. Erlaube FlowClip in den Systemeinstellungen unter „Datenschutz & Sicherheit“ → „Bedienungshilfen“ und starte es neu.',
      ],
      [
        'Worin unterscheidet es sich von Maccy?',
        <>
          FlowClip ist ein Fork von Maccy. Der Verlauf funktioniert genauso, dazu kommt die Warteschlange. Lies den{' '}
          <a href={pages.maccy}>Vergleich mit Maccy und anderen Mac-Apps</a>.
        </>,
      ],
    ],
  },
  end: ['Erst alles kopieren.', 'Dann nur noch einfügen.'],
};
