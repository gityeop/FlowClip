import React, {useState} from 'react';
import clsx from 'clsx';
import {app, labels, samples} from '@copy';

// FlowClip's history window with its preview, in dark mode.

const {latest, message, apps} = samples.history;
const ITEMS = [
  {text: latest, kind: 'text', app: apps.memo, color: '#f2ae3d', minutes: 0, copied: '19:07'},
  {text: samples.date, kind: 'text', app: apps.memo, color: '#f2ae3d', minutes: 0, copied: '19:07'},
  {text: 'https://harborstreet.example/menu', kind: 'link', app: apps.browser, color: '#5b9bf0', minutes: 2, copied: '19:05'},
  {text: '#EE4A94', kind: 'color', app: apps.palette, color: '#8d79d6', minutes: 5, copied: '19:02'},
  {text: samples.address, kind: 'text', app: apps.maps, color: '#58ab7f', minutes: 8, copied: '18:59'},
  {text: message, kind: 'text', app: apps.mail, color: '#5b9bf0', minutes: 12, copied: '18:55'},
  {text: samples.table, kind: 'text', app: apps.memo, color: '#f2ae3d', minutes: 14, copied: '18:53'},
];
const SHORTCUTS = ['⌥⌘⌫', '⌘ ,', '', '⌘ Q'];

const KINDS = {
  text: 'M1 2.5H11M1 6H11M1 9.5H7',
  link: 'M5 7.5L7.5 5M4.5 5.5L2.7 7.3A2 2 0 0 0 5.6 10.2L7 8.8M7.5 7L9.3 5.2A2 2 0 0 0 6.4 2.3L5.5 3.2',
  color: 'M6 1.2A4.8 4.8 0 1 0 6 10.8C7.2 10.8 6.6 9.4 7.2 8.6C7.8 7.8 10.8 8.6 10.8 6A4.8 4.8 0 0 0 6 1.2ZM3.8 6H3.81M5 3.8H5.01M7.4 3.8H7.41',
};
const Icon = ({d}) => (
  <svg viewBox="0 0 12 12" fill="none" stroke="currentColor" strokeWidth="1.1" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
    <path d={d} />
  </svg>
);

// Marks the letters that match, as the app does.
function Match({text, query}) {
  const at = query ? text.toLowerCase().indexOf(query.toLowerCase()) : -1;
  if (at < 0) return text;
  return (
    <>
      {text.slice(0, at)}
      <b>{text.slice(at, at + query.length)}</b>
      {text.slice(at + query.length)}
    </>
  );
}

export default function HistoryWindow({query, onQuery, inputRef}) {
  const [selected, setSelected] = useState(0);
  const found = ITEMS.filter((item) => item.text.toLowerCase().includes(query.trim().toLowerCase()));
  const index = Math.min(selected, found.length - 1);
  const item = found[index];

  const onKeyDown = (event) => {
    const step = {ArrowDown: 1, ArrowUp: -1}[event.key];
    if (!step) return;
    event.preventDefault();
    setSelected(Math.max(0, Math.min(found.length - 1, index + step)));
  };

  return (
    <div className="hw" role="group" aria-label={labels.history}>
      <div className="hw-main">
        <div className="hw-search">
          <span>FlowClip</span>
          <label>
            <svg viewBox="0 0 12 12" fill="none" stroke="currentColor" strokeWidth="1.3" strokeLinecap="round" aria-hidden="true">
              <path d="M8 8L11 11M9 5A4 4 0 1 1 1 5A4 4 0 0 1 9 5Z" />
            </svg>
            <input
              ref={inputRef}
              type="text"
              value={query}
              placeholder={app.search}
              aria-label={labels.searchHistory}
              autoComplete="off"
              autoCorrect="off"
              autoCapitalize="off"
              spellCheck="false"
              onKeyDown={onKeyDown}
              onChange={(event) => {
                setSelected(0);
                onQuery(event.target.value);
              }}
            />
          </label>
        </div>
        <ul className="hw-list">
          {found.map((entry, i) => (
            <li
              key={entry.text}
              className={clsx(i === index && 'is-selected')}
              onPointerMove={() => setSelected(i)}
              onClick={() => setSelected(i)}>
              {entry.kind === 'color' && <span className="hw-swatch" style={{background: entry.text}} />}
              <span className="hw-text">
                <span className="hw-title">
                  <Match text={entry.text} query={query.trim()} />
                </span>
                <span className="hw-meta">
                  <Icon d={KINDS[entry.kind]} />
                  <i style={{background: entry.color}} />
                  {entry.app}
                  <span>·</span>
                  {app.ago(entry.minutes)}
                </span>
              </span>
              <kbd>⌘ {i + 1}</kbd>
            </li>
          ))}
        </ul>
        <div className="hw-footer">
          {app.footer.map((name, i) => (
            <div key={name}>
              {name}
              <kbd>{SHORTCUTS[i]}</kbd>
            </div>
          ))}
        </div>
      </div>
      <div className="hw-preview" aria-live="polite">
        <div className={clsx('hw-content', item?.kind !== 'text' && 'is-code')}>
          {item?.kind === 'color' && <span className="hw-color" style={{background: item.text}} />}
          {item?.text}
        </div>
        {item && (
          <div className="hw-info">
            <span>
              <Icon d="M6 1.2A4.8 4.8 0 1 0 6 10.8A4.8 4.8 0 0 0 6 1.2ZM6 3.4V6.2L7.7 7.2" />
              {app.date(item.copied)}
            </span>
            <span>
              <Icon d="M10.5 3V6.5H2M4.2 4.2L1.8 6.5L4.2 8.8" />
              <Icon d="M4 4H10.5V10.5H4ZM2 8H1.5V1.5H8V2" />
              <b>⌘K</b>
            </span>
          </div>
        )}
      </div>
    </div>
  );
}
