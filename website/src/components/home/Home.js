import React, {useState} from 'react';
import {home, labels} from '@copy';
import {HistoryDemo, Hero, OrderDemo, PasteAllSection, SplitDemo} from './Demos';
import CopyBlock from '../CopyBlock';
import {DOWNLOAD, REPOSITORY} from '../../lib/links.mjs';

const BREW = 'brew tap gityeop/flowclip\nbrew install --cask flowclip';

const DownloadIcon = () => (
  <svg viewBox="0 0 16 16" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
    <path d="M8 2.5V10M4.8 7L8 10.2L11.2 7M3 13.5H13" />
  </svg>
);

const Actions = () => (
  <div className="fc-actions">
    <a className="fc-button fc-button--main" href={DOWNLOAD}>
      <DownloadIcon />
      {home.download}
    </a>
    <a className="fc-button" href={REPOSITORY}>
      {home.github}
    </a>
  </div>
);

function Video({src, poster}) {
  const [state, setState] = useState('idle');
  if (state === 'failed') {
    return (
      <a className="fc-video" href={`${REPOSITORY}/blob/master/docs/FlowClip-Queue-EN-v2.mp4`}>
        <img src={poster} alt={labels.videoLink} width="1280" height="720" loading="lazy" />
      </a>
    );
  }
  if (state === 'playing') {
    return (
      <div className="fc-video">
        <video
          src={src}
          poster={poster}
          width="1920"
          height="1080"
          controls
          autoPlay
          playsInline
          onError={() => setState('failed')}
          aria-label={labels.video}
        />
      </div>
    );
  }
  return (
    <button type="button" className="fc-video" onClick={() => setState('playing')} aria-label={labels.playVideo}>
      <img src={poster} alt="" width="1280" height="720" loading="lazy" />
      <span className="fc-play" aria-hidden="true">
        <svg viewBox="0 0 20 20">
          <path d="M6 3.5V16.5L16.5 10Z" fill="currentColor" stroke="currentColor" strokeWidth="1.6" strokeLinejoin="round" />
        </svg>
      </span>
    </button>
  );
}

// A heading in two lines. The second one is quieter.
const Heading = ({lines: [first, second]}) => (
  <h2>
    {first}
    <br />
    <em>{second}</em>
  </h2>
);

export default function Home({video, poster, pages}) {
  return (
    <main id="main">
      <Hero>
        <p className="fc-lead">{home.hero.lead}</p>
        <Actions />
        <p className="fc-facts">
          {home.hero.facts.map((fact) => (
            <span key={fact}>{fact}</span>
          ))}
        </p>
      </Hero>

      <section className="fc-section fc-section--video">
        <Heading lines={home.video} />
        <Video src={video} poster={poster} />
      </section>

      <section className="fc-section fc-split" id="features">
        <div>
          <Heading lines={home.order.heading} />
          <p>{home.order.text(pages)}</p>
        </div>
        <OrderDemo />
      </section>

      <PasteAllSection>
        <p>{home.pasteAll.text(pages)}</p>
      </PasteAllSection>

      <section className="fc-section fc-split fc-split--flipped">
        <div>
          <Heading lines={home.split.heading} />
          <p>{home.split.text}</p>
        </div>
        <SplitDemo />
      </section>

      <section className="fc-section">
        <Heading lines={home.history.heading} />
        <p>{home.history.text}</p>
        <HistoryDemo />
      </section>

      <section className="fc-section" id="install">
        <Heading lines={home.install.heading} />
        <p>{home.install.text}</p>
        <div className="fc-cards">
          <div className="fc-card">
            <h3>{home.install.title}</h3>
            <ol>
              {home.install.steps.map((step, index) => (
                <li key={index}>{step}</li>
              ))}
            </ol>
          </div>
          <div className="fc-card">
            <h3>{home.install.brew}</h3>
            <CopyBlock>{BREW}</CopyBlock>
            <p>{home.install.requirement}</p>
          </div>
        </div>
      </section>

      <section className="fc-section" id="questions">
        <h2>{home.questions.heading}</h2>
        <div className="fc-questions">
          {home.questions.items(pages).map(([question, answer]) => (
            <details key={question}>
              <summary>{question}</summary>
              <p>{answer}</p>
            </details>
          ))}
        </div>
      </section>

      <section className="fc-section fc-end">
        <h2>
          {home.end[0]}
          <br />
          {home.end[1]}
        </h2>
        <Actions />
      </section>
    </main>
  );
}
