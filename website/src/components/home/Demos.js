import React, {useEffect, useRef, useState} from 'react';
import clsx from 'clsx';
import {home, labels, samples} from '@copy';
import * as q from '../../lib/queueModel.mjs';
import QueueWindow, {isCalm} from './QueueWindow';
import HistoryWindow from './HistoryWindow';
import {useScript} from './useScript';

const pause = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

const Cursor = React.forwardRef(function Cursor(_, ref) {
  return (
    <span ref={ref} className="fc-cursor" aria-hidden="true">
      <svg viewBox="0 0 24 34">
        <path d="M2 2V27L8 21.5L12 31L17 29L13 19.5H21Z" fill="#000" stroke="#fff" strokeWidth="2" strokeLinejoin="round" />
      </svg>
    </span>
  );
});

function Note({title, app = samples.notes, queue}) {
  return (
    <div className="note">
      <div className="note-bar">
        <i />
        <i />
        <i />
        <span>{app}</span>
      </div>
      <div className="note-page">
        <strong>{title}</strong>
        <div className="note-text">
          {queue.pasted.map((entry) => (
            <span key={entry.id} className="note-paste">
              {entry.text}
            </span>
          ))}
          <span className="note-caret" aria-hidden="true" />
        </div>
      </div>
    </div>
  );
}

function Keys({letter, isDown, onPress}) {
  return (
    <button type="button" className="keys" data-down={isDown || undefined} onClick={onPress} aria-label={labels.press(letter)}>
      <kbd>⌘</kbd>
      <kbd className="keys-letter" key={letter}>
        {letter}
      </kbd>
    </button>
  );
}

// Fills the queue again a moment after everything has been pasted or cleared.
function useRefill(queue, refill) {
  const isEmpty = !q.nextItem(queue);
  const canUndo = queue.removals.length > 0;
  useEffect(() => {
    if (!isEmpty) return undefined;
    const timer = setTimeout(refill, canUndo ? 9200 : 2800);
    return () => clearTimeout(timer);
  }, [isEmpty, canUndo, queue.refusals]);
}

// The visitor's own ⌘V plays the demo in view. The clipboard isn't read and nothing is blocked.
function usePasteKey(stage, paste) {
  const latest = useRef(paste);
  latest.current = paste;
  useEffect(() => {
    const onKeyDown = (event) => {
      if (event.key.toLowerCase() !== 'v' || !(event.metaKey || event.ctrlKey) || event.repeat || event.altKey || event.shiftKey) return;
      if (event.target.closest?.('input, textarea, select, [contenteditable]')) return;
      const box = stage.current.getBoundingClientRect();
      const middle = window.innerHeight / 2;
      const isInView = box.top < window.innerHeight * 0.85 && box.bottom > middle;
      if (isInView) latest.current();
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);
}

// ---- The first screen

const HERO = [samples.date, samples.table, samples.address];

// A note, the queue and a ⌘V key. Each press pastes the next item.
function usePasteDemo() {
  const stage = useRef(null);
  const [queue, setQueue] = useState(() => q.createQueue(HERO, 'newline'));
  const [keys, setKeys] = useState({letter: 'V', isDown: false});
  const [said, setSaid] = useState('');
  const filling = useRef(false);

  const tap = async (letter, action) => {
    setKeys({letter, isDown: true});
    action();
    await pause(150);
    setKeys({letter, isDown: false});
  };
  const paste = () => tap('V', () => setQueue(q.pasteNext));

  // Starts a new note and copies the three things again.
  const refill = async () => {
    if (filling.current) return;
    filling.current = true;
    setQueue((now) => q.createQueue([], now.separator));
    if (isCalm()) {
      setQueue((now) => HERO.reduce(q.add, now));
    } else {
      setKeys({letter: 'C', isDown: false});
      await pause(650);
      for (const text of HERO) {
        await tap('C', () => setQueue((now) => q.add(now, text)));
        await pause(430);
      }
      setKeys({letter: 'V', isDown: false});
    }
    filling.current = false;
  };
  useRefill(queue, refill);

  const pasteByHand = () => {
    if (filling.current) return;
    take();
    const next = q.nextItem(queue);
    setSaid(next ? labels.didPaste(next.text) : labels.nothingLeft);
    paste();
  };
  usePasteKey(stage, pasteByHand);

  const {take} = useScript(stage, async ({wait}) => {
    for (let round = 0; round < 2; round++) {
      await wait(round ? 3600 : 1500);
      for (let i = 0; i < HERO.length; i++) {
        paste();
        await wait(1150);
      }
      await wait(2800 + 650 + 3 * 580);
    }
  });

  const picture = (
    <>
      <Note title={samples.title} queue={queue} />
      <QueueWindow queue={queue} change={setQueue} />
      <Keys {...keys} onPress={pasteByHand} />
      <p className="fc-hidden" role="status">
        {said}
      </p>
    </>
  );
  return {stage, queue, picture};
}

export function PasteDemo({label}) {
  const {stage, picture} = usePasteDemo();
  return (
    <div ref={stage} className="fc-stage fc-stage--guide" role="group" aria-label={label}>
      {picture}
    </div>
  );
}

export function Hero({children}) {
  const {stage, queue, picture} = usePasteDemo();
  const word = (index) => {
    const item = queue.items.find((entry) => entry.id === String(index));
    const state = !item ? 'plain' : item.pasted ? 'pasted' : q.nextItem(queue) === item ? 'next' : 'waiting';
    return <span className={clsx('fc-word', `is-${state}`)}>{home.hero.words[index]}</span>;
  };
  const [first, second] = home.hero.heading(word(0), word(1), word(2));

  return (
    <section className="fc-hero">
      <h1>
        <span>{first}</span> <span>{second}</span>
      </h1>
      {children}
      <div ref={stage} className="fc-stage fc-stage--hero">
        {picture}
      </div>
    </section>
  );
}

// ---- Order

const BOOKING = [samples.table, samples.window, samples.address, samples.chairs, samples.date];

export function OrderDemo() {
  const stage = useRef(null);
  const window = useRef(null);
  const [queue, setQueue] = useState(() => q.createQueue(BOOKING, 'newline'));
  useRefill(queue, () => setQueue((now) => q.createQueue(BOOKING, now.separator)));

  const {cursor} = useScript(stage, async ({wait, to, enter, leave, press}) => {
    const view = window.current;
    const point = ({clientX, clientY}) => {
      const box = view.flow().getBoundingClientRect();
      return {x: clientX - box.left, y: clientY - box.top};
    };
    let place;
    const follow = (event) => {
      place = point(event);
    };
    setQueue((now) => q.createQueue(BOOKING, now.separator));
    await wait(500);
    enter(0.86, 0.92);
    view.setInside(true);
    try {
      await to(view.piece('4'), 900, follow);
      await press(true);
      view.pickUp('4', place);
      // The items move aside during the drag, so aim at the top of the list and not at the first item.
      await to(
        view.flow(),
        1500,
        (event) => {
          follow(event);
          view.dragTo(place);
        },
        [0.15, 0.03],
      );
      await wait(260);
      await press(false);
      view.drop();
      await wait(900);
      await to(view.control('order'), 900);
      view.hover('order');
      await wait(1300);
      view.hover(null);
      leave();
    } finally {
      view.drop();
      view.hover(null);
      view.setInside(false);
    }
  });

  return (
    <div ref={stage} className="fc-stage fc-stage--order">
      <QueueWindow ref={window} queue={queue} change={setQueue} />
      <Cursor ref={cursor} />
    </div>
  );
}

// ---- Everything at once

const EVERYTHING = [samples.table, samples.window, samples.address, samples.chairs, samples.allergy];

export function PasteAllSection({children}) {
  const stage = useRef(null);
  const window = useRef(null);
  const [queue, setQueue] = useState(() => q.createQueue(EVERYTHING, 'comma'));
  const refill = () => setQueue((now) => q.createQueue(EVERYTHING, now.separator));
  useRefill(queue, refill);
  usePasteKey(stage, () => setQueue(q.pasteNext));

  const {cursor} = useScript(stage, async ({wait, to, enter, leave, press}) => {
    const view = window.current;
    const click = async (name) => {
      view.hover(null);
      await to(view.control(name), 850);
      view.hover(name);
      await wait(650);
      await press(true);
      view.press(name);
      await press(false);
    };
    setQueue(q.createQueue(EVERYTHING, 'comma'));
    await wait(500);
    enter(0.5, 0.9);
    view.setInside(true);
    try {
      await click('pasteAll');
      await wait(2300);
      refill();
      await click('newline');
      await wait(500);
      await click('pasteAll');
      await wait(700);
      leave();
    } finally {
      view.hover(null);
      view.setInside(false);
    }
  });

  const [first, second] = home.pasteAll.heading(
    <span className="fc-word is-next" key={queue.separator}>
      {home.pasteAll.words[queue.separator]}
    </span>,
    queue.separator,
  );

  return (
    <section className="fc-section" id="paste-all">
      <h2>
        {first}
        <br />
        {second}
      </h2>
      {children}
      <div ref={stage} className="fc-stage fc-stage--all">
        <QueueWindow ref={window} queue={queue} change={setQueue} />
        <Note app={samples.messages} title={samples.recipient} queue={queue} />
        <Cursor ref={cursor} />
      </div>
    </section>
  );
}

// ---- Splitting

const GUESTS = samples.guests.join('\n');

export function SplitDemo() {
  const stage = useRef(null);
  const window = useRef(null);
  const start = (split) => q.add({...q.createQueue([], 'comma'), split}, GUESTS);
  const [queue, setQueue] = useState(() => start(false));
  useRefill(queue, () => setQueue((now) => start(now.split)));

  const {cursor} = useScript(stage, async ({wait, to, enter, leave, press}) => {
    const view = window.current;
    const click = async () => {
      await press(true);
      view.press('autoSplit');
      await press(false);
    };
    setQueue(start(false));
    await wait(600);
    enter(0.7, 0.85);
    view.setInside(true);
    try {
      await to(view.control('autoSplit'), 1000);
      view.hover('autoSplit');
      await wait(400);
      await click();
      await wait(2200);
      await click();
      await wait(1400);
      await click();
      await wait(500);
      leave();
    } finally {
      view.hover(null);
      view.setInside(false);
    }
  });

  return (
    <div ref={stage} className="fc-stage fc-stage--split">
      <QueueWindow ref={window} queue={queue} change={setQueue} />
      <Cursor ref={cursor} />
    </div>
  );
}

// ---- History

export function HistoryDemo() {
  const stage = useRef(null);
  const [query, setQuery] = useState('');
  useScript(stage, async ({wait}) => {
    setQuery('');
    await wait(1100);
    for (const text of samples.history.query) {
      setQuery(text);
      await wait(150);
    }
    await wait(2600);
    setQuery('');
  });
  return (
    <div ref={stage} className="fc-stage fc-stage--history">
      <HistoryWindow query={query} onQuery={setQuery} />
    </div>
  );
}
