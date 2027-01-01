import React from 'react';
import {notFound} from '@copy';
import Layout from '@theme/Layout';
import {usePages} from '../../lib/usePages';

export default function NotFound() {
  const pages = usePages();
  return (
    <Layout title={notFound.title} isNotFound>
      <main id="main" className="fc-section fc-end">
        <h1>
          {notFound.heading[0]}
          <br />
          {notFound.heading[1]}
        </h1>
        <div className="fc-actions">
          <a className="fc-button fc-button--main" href={pages.home}>
            {notFound.home}
          </a>
        </div>
      </main>
    </Layout>
  );
}
