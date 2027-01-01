import React, {useId, useState} from 'react';
import Link from '@docusaurus/Link';
import Translate, {translate} from '@docusaurus/Translate';
import clsx from 'clsx';
import {decodeEscapes, joinLines, splitText} from '../lib/joinSplit.mjs';

const SEPARATORS = {
  commaSpace: ', ',
  comma: ',',
  semicolon: ';',
  space: ' ',
  tab: '\t',
  pipe: '|',
};

export default function JoinSplitTool() {
  const id = useId();
  const [mode, setMode] = useState('join');
  const [input, setInput] = useState('');
  const [choice, setChoice] = useState('commaSpace');
  const [custom, setCustom] = useState('');
  const [trim, setTrim] = useState(true);
  const [skipEmpty, setSkipEmpty] = useState(true);
  const [quotes, setQuotes] = useState({join: false, split: true});
  const [copied, setCopied] = useState(false);

  const isJoin = mode === 'join';
  // Splitting on a comma already covers a comma and a space.
  const selected = !isJoin && choice === 'commaSpace' ? 'comma' : choice;
  const separator = selected === 'custom' ? decodeEscapes(custom) : SEPARATORS[selected];
  const output = (isJoin ? joinLines : splitText)(input, separator, {
    trim,
    skipEmpty,
    quotes: quotes[mode],
  });

  const labels = {
    commaSpace: translate({id: 'tool.separator.commaSpace', message: 'Comma and space'}),
    comma: translate({id: 'tool.separator.comma', message: 'Comma'}),
    semicolon: translate({id: 'tool.separator.semicolon', message: 'Semicolon'}),
    space: translate({id: 'tool.separator.space', message: 'Space'}),
    tab: translate({id: 'tool.separator.tab', message: 'Tab'}),
    pipe: translate({id: 'tool.separator.pipe', message: 'Vertical bar |'}),
    custom: translate({id: 'tool.separator.custom', message: 'Custom'}),
  };
  const modes = {
    join: translate({id: 'tool.mode.join', message: 'Join lines'}),
    split: translate({id: 'tool.mode.split', message: 'Split text'}),
  };

  const copy = () => {
    navigator.clipboard.writeText(output).then(() => {
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    });
  };

  return (
    <div className="tool">
      <div className="tool__controls">
        <div className="tool__modes">
          {Object.entries(modes).map(([key, label]) => (
            <button
              key={key}
              type="button"
              className={clsx('tool__mode', mode === key && 'tool__mode--active')}
              aria-pressed={mode === key}
              onClick={() => setMode(key)}>
              {label}
            </button>
          ))}
        </div>
        <label className="tool__separator">
          <Translate id="tool.separator">Separator</Translate>
          <select value={selected} onChange={(event) => setChoice(event.target.value)}>
            {Object.keys(labels)
              .filter((key) => isJoin || key !== 'commaSpace')
              .map((key) => (
                <option key={key} value={key}>
                  {labels[key]}
                </option>
              ))}
          </select>
        </label>
        {selected === 'custom' && (
          <input
            className="tool__custom"
            type="text"
            value={custom}
            onChange={(event) => setCustom(event.target.value)}
            aria-label={translate({id: 'tool.custom.label', message: 'Custom separator'})}
            autoCapitalize="off"
            autoComplete="off"
            spellCheck="false"
          />
        )}
      </div>

      <div className="tool__fields">
        <div className="tool__field">
          <label htmlFor={`${id}-input`}>
            <Translate id="tool.input">Your text</Translate>
          </label>
          <textarea
            id={`${id}-input`}
            value={input}
            onChange={(event) => setInput(event.target.value)}
            placeholder={isJoin ? 'Seoul\nBusan\nJeju' : 'Seoul, Busan, Jeju'}
            rows="9"
            spellCheck="false"
          />
        </div>
        <div className="tool__field">
          <label htmlFor={`${id}-output`}>
            <Translate id="tool.output">Result</Translate>
          </label>
          <textarea id={`${id}-output`} value={output} rows="9" readOnly spellCheck="false" />
        </div>
      </div>

      <div className="tool__footer">
        <div className="tool__options">
          <label>
            <input type="checkbox" checked={trim} onChange={(event) => setTrim(event.target.checked)} />
            <Translate id="tool.option.trim">Trim spaces</Translate>
          </label>
          <label>
            <input
              type="checkbox"
              checked={skipEmpty}
              onChange={(event) => setSkipEmpty(event.target.checked)}
            />
            <Translate id="tool.option.skipEmpty">Skip blanks</Translate>
          </label>
          <label>
            <input
              type="checkbox"
              checked={quotes[mode]}
              onChange={(event) => setQuotes({...quotes, [mode]: event.target.checked})}
            />
            {isJoin
              ? translate({id: 'tool.option.quote', message: 'Quote values that contain the separator'})
              : translate({id: 'tool.option.keepQuoted', message: 'Keep quoted text together'})}
          </label>
        </div>
        <button type="button" className="fc-button fc-button--main tool__copy" onClick={copy} disabled={output === ''}>
          <span aria-live="polite">
            {copied
              ? translate({id: 'tool.copied', message: 'Copied'})
              : translate({id: 'tool.copy', message: 'Copy result'})}
          </span>
        </button>
      </div>

      <p className="tool__flowclip">
        <Link to="/">
          <Translate id="tool.flowclip">
            On a Mac, FlowClip can join the items you copy with a separator as it pastes them.
          </Translate>
        </Link>
      </p>
    </div>
  );
}
