import React from 'react';
import Head from '@docusaurus/Head';
import {useLocation} from '@docusaurus/router';
import useBaseUrl from '@docusaurus/useBaseUrl';
import useDocusaurusContext from '@docusaurus/useDocusaurusContext';
import {PageMetadata} from '@docusaurus/theme-common';
import {useAlternatePageUtils} from '@docusaurus/theme-common/internal';
import LayoutProvider from '@theme/Layout/Provider';
import {footer, labels, nav} from '@copy';
import {DOWNLOAD, REPOSITORY} from '../../lib/links.mjs';
import {usePages} from '../../lib/usePages';

// The header and footer of every page.
export default function Layout({children, title, description, isNotFound}) {
  const {i18n} = useDocusaurusContext();
  const {createUrl} = useAlternatePageUtils();
  const {pathname} = useLocation();
  const pages = usePages();
  const isHome = pathname === pages.home;
  const logo = useBaseUrl('/img/logo.webp');
  const root = pages.home.replace(new RegExp(`/${i18n.currentLocale}/$`), '/');

  const languages = i18n.locales
    .filter((locale) => locale !== i18n.currentLocale)
    .map((locale) => ({
      label: i18n.localeConfigs[locale].label,
      lang: i18n.localeConfigs[locale].htmlLang,
      // A missing page has no translations to go to.
      href: isNotFound
        ? root + (locale === i18n.defaultLocale ? '' : `${locale}/`)
        : createUrl({locale, fullyQualified: false}),
    }))
    .map(({label, lang, href}) => (
      <li key={lang}>
        <a href={href} lang={lang} hrefLang={lang}>
          {label}
        </a>
      </li>
    ));

  return (
    <LayoutProvider>
      <PageMetadata title={title} description={description} image={`img/og-${i18n.currentLocale}.png`} />
      <Head>
        <html className="fc-page" />
        <meta name="theme-color" content="#0b0b0c" />
      </Head>
      <div className="fc">
        <a className="fc-skip" href="#main">
          {labels.skip}
        </a>
        <header className="fc-nav">
          <nav aria-label={labels.nav}>
            <a className="fc-brand" href={isHome ? '#main' : pages.home}>
              <img src={logo} alt="" width="28" height="28" />
              FlowClip
            </a>
            {['features', 'install', 'questions'].map((id) => (
              <a key={id} className="fc-nav-section" href={`${isHome ? '' : pages.home}#${id}`}>
                {nav[id]}
              </a>
            ))}
            <details className="fc-languages">
              <summary>{i18n.localeConfigs[i18n.currentLocale].label}</summary>
              <ul>{languages}</ul>
            </details>
            <a className="fc-button fc-button--main fc-button--small" href={DOWNLOAD}>
              {nav.download}
            </a>
          </nav>
        </header>

        {children}

        <footer className="fc-footer">
          <div>
            <ul>
              {['order', 'maccy', 'tool'].map((page) => (
                <li key={page}>
                  <a href={pages[page]}>{footer[page]}</a>
                </li>
              ))}
            </ul>
            <ul>
              <li>
                <a href={`${REPOSITORY}/releases`}>{footer.releases}</a>
              </li>
              <li>
                <a href={`${REPOSITORY}/issues`}>{footer.issues}</a>
              </li>
              <li>
                <a href={`${REPOSITORY}/blob/master/LICENSE`}>{footer.license}</a>
              </li>
            </ul>
            <ul>{languages}</ul>
            <p>© {new Date().getFullYear()} Sang Yeop Lim</p>
          </div>
        </footer>
      </div>
    </LayoutProvider>
  );
}
