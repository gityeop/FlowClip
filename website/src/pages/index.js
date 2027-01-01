import React from 'react';
import Head from '@docusaurus/Head';
import {translate} from '@docusaurus/Translate';
import useBaseUrl from '@docusaurus/useBaseUrl';
import useDocusaurusContext from '@docusaurus/useDocusaurusContext';
import Layout from '@theme/Layout';
import HomePage from '../components/home/Home';
import {DOWNLOAD, REPOSITORY} from '../lib/links.mjs';
import {usePages} from '../lib/usePages';

export default function Home() {
  const {siteConfig, i18n} = useDocusaurusContext();
  const title = translate({
    id: 'home.title',
    message: 'FlowClip – Free Mac Clipboard Manager with Paste Queue',
  });
  const description = translate({
    id: 'home.description',
    message:
      'Free, open source clipboard manager for Mac. Copy several items, then paste them in order with ⌘V or all at once with a separator. Based on Maccy.',
  });

  const pageUrl = siteConfig.url + useBaseUrl('/');
  const logoUrl = siteConfig.url + useBaseUrl('/img/logo.png');
  const structuredData = {
    '@context': 'https://schema.org',
    '@type': 'SoftwareApplication',
    name: 'FlowClip',
    description,
    url: pageUrl,
    image: logoUrl,
    inLanguage: i18n.localeConfigs[i18n.currentLocale].htmlLang,
    applicationCategory: 'UtilitiesApplication',
    operatingSystem: 'macOS 14 or later',
    downloadUrl: DOWNLOAD,
    license: `${REPOSITORY}/blob/master/LICENSE`,
    isAccessibleForFree: true,
    offers: {'@type': 'Offer', price: '0', priceCurrency: 'USD'},
    author: {'@type': 'Person', name: 'Sang Yeop Lim'},
    sameAs: REPOSITORY,
  };

  return (
    <Layout description={description}>
      <Head>
        <title>{title}</title>
        <meta property="og:title" content={title} />
        <script type="application/ld+json">{JSON.stringify(structuredData)}</script>
      </Head>
      <HomePage
        video={useBaseUrl('/video/FlowClip-Queue-EN-v2.mp4')}
        poster={useBaseUrl('/img/queue-poster.webp')}
        pages={usePages()}
      />
    </Layout>
  );
}
