import React, {useState} from 'react';
import {labels} from '@copy';

// Commands with a button that copies them.
export default function CopyBlock({children}) {
  const text = String(children).trim();
  const [isCopied, setCopied] = useState(false);
  const copy = () =>
    navigator.clipboard.writeText(text).then(() => {
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    });
  return (
    <div className="fc-brew">
      <pre>
        <code>{text}</code>
      </pre>
      <button type="button" className="fc-button fc-button--small" onClick={copy}>
        <span aria-live="polite">{isCopied ? labels.copied : labels.copy}</span>
      </button>
    </div>
  );
}
