import React from 'react';

const REPOSITORY = 'https://github.com/gityeop/FlowClip';

// The names FlowClip 1.0.29 uses in its own windows.
export const app = {
  separators: {comma: 'Comma', space: 'Space', tab: 'Tab', newline: 'New Line', none: 'None'},
  separator: 'Separator',
  autoSplit: 'Auto-split',
  undo: 'Undo',
  order: 'Reverse Order',
  repeats: 'Repeat',
  trash: 'Clear Queue',
  pasteAll: 'Paste All',
  next: 'next',
  pasted: 'pasted',
  search: 'type to search...',
  footer: ['Clear', 'Preferences...', 'About', 'Quit'],
  ago: (minutes) => (minutes ? `${minutes} min. ago` : 'Just now'),
  date: (time) => `Dec 26, ${time}`,
};

export const samples = {
  notes: 'Notes',
  messages: 'Messages',
  title: 'Dinner booking',
  recipient: 'To: Harbor Street Kitchen',
  date: 'Friday, 7:30 PM',
  table: 'Table for 6',
  address: '12 Harbor Street',
  window: 'By the window',
  chairs: '2 high chairs',
  allergy: 'No peanuts',
  guests: ['Maya Chen', 'Leo Park', 'Sofia Rossi', 'Tom Baker'],
  history: {
    latest: 'Cake at 9',
    message: 'Hi! Could we get two high chairs at the table by the window?',
    apps: {memo: 'Memo', browser: 'Browser', palette: 'Palette', maps: 'Maps', mail: 'Mail'},
    query: ['h', 'ha', 'har', 'harb', 'harbo', 'harbor'],
  },
};

export const labels = {
  press: (key) => `Press Command ${key}`,
  didPaste: (text) => `Pasted ${text}`,
  nothingLeft: 'Nothing left to paste',
  queue: 'FlowClip queue',
  history: 'FlowClip clipboard history',
  searchHistory: 'Search the sample history',
  playVideo: 'Play the FlowClip demo, 32 seconds',
  video: 'FlowClip demo: copying items into the queue, reordering them and pasting them in order',
  videoLink: 'Watch the FlowClip queue demo on GitHub',
  skip: 'Skip to main content',
  nav: 'Main',
  copy: 'Copy',
  copied: 'Copied',
};

export const nav = {features: 'Features', install: 'Install', questions: 'Questions', download: 'Download'};

export const footer = {
  order: 'Copy and paste in order',
  maccy: 'Maccy alternative',
  tool: 'Join or split lines',
  releases: 'Release notes',
  issues: 'Report a problem',
  license: 'MIT License',
};

export const notFound = {
  title: 'Page not found',
  heading: ['Nothing to paste here.', 'This page doesn’t exist.'],
  home: 'Go to the home page',
};

export const home = {
  download: 'Download for Mac',
  github: 'View on GitHub',
  hero: {
    words: ['this', 'this', 'this'],
    heading: (a, b, c) => [
      <>
        Copy {a}, {b} and {c}.
      </>,
      'Paste in order.',
    ],
    lead: (
      <>
        FlowClip is a free clipboard manager for Mac. Open its queue with <kbd>⌥⇧V</kbd>, copy everything you need, and each{' '}
        <kbd>⌘V</kbd> pastes the next item.
      </>
    ),
    facts: ['macOS 14 or later', 'Free and open source'],
  },
  video: ['See it work', 'in 32 seconds.'],
  order: {
    heading: ['Copied in the wrong order?', 'Drag it.'],
    text: (pages) => (
      <>
        You can also flip the whole queue, or click an item to start pasting from there.{' '}
        <a href={pages.order}>Read the guide to pasting in order</a>.
      </>
    ),
  },
  pasteAll: {
    words: {comma: 'commas', space: 'spaces', tab: 'tabs', newline: 'line breaks', none: 'no gaps'},
    heading: (word) => ['Paste it all at once,', <>with {word}.</>],
    text: (pages) => (
      <>
        Pick a separator, or add your own in Settings. For a list you only need to fix once, there’s a{' '}
        <a href={pages.tool}>join and split tool</a> that runs in your browser.
      </>
    ),
  },
  split: {
    heading: ['Copy a list.', 'Get its lines.'],
    text: 'Auto-split makes every line its own item. Turn it off and the lines come back together.',
  },
  history: {
    heading: ['And it remembers', 'what you copied.'],
    text: (
      <>
        Press <kbd>⇧⌘C</kbd> and type a few letters to find it again.
      </>
    ),
  },
  install: {
    heading: ['Free, with nothing to unlock.', 'Open source, too.'],
    text: (
      <>
        FlowClip is MIT licensed and built on <a href="https://github.com/p0deje/Maccy">Maccy</a> by Alex Rodionov.{' '}
        <a href={REPOSITORY}>Read the source on GitHub</a>.
      </>
    ),
    title: 'Install it',
    steps: [
      <>
        <a href={`${REPOSITORY}/releases/latest`}>Download the latest release</a>, unzip it and move FlowClip to Applications.
      </>,
      'Allow it in System Settings, under Privacy & Security, Accessibility. Then restart FlowClip.',
      <>
        Press <kbd>⌥⇧V</kbd> and start copying.
      </>,
    ],
    brew: 'Or use Homebrew',
    requirement: 'Either way, you need macOS 14 or later.',
  },
  questions: {
    heading: 'Questions',
    items: (pages) => [
      [
        'Does ⌘V still work normally?',
        'Yes. ⌘V follows the queue only while the queue window is open. Close the window and it pastes the way it always has.',
      ],
      [
        'Can I fill in a form with it?',
        'Yes. Copy the name, the email address and the phone number, then click each field and press ⌘V. Keep the separator set to None, so nothing extra is typed between fields.',
      ],
      [
        'Does the queue take images and files?',
        'Yes, one ⌘V at a time. Paste All joins text, so it leaves out images that contain none.',
      ],
      [
        'Why does it need Accessibility access?',
        'macOS asks for it before an app can paste into other apps. Allow FlowClip under System Settings, Privacy & Security, Accessibility, then restart it.',
      ],
      [
        'How is it different from Maccy?',
        <>
          FlowClip is a fork of Maccy. The history works the same way, and FlowClip adds the queue. Read the{' '}
          <a href={pages.maccy}>comparison with Maccy and other Mac apps</a>.
        </>,
      ],
    ],
  },
  end: ['Copy everything first.', 'Then just paste.'],
};
