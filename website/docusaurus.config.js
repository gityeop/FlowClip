// @ts-check

import {readdir, readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const prismLanguages = fileURLToPath(
  new URL('./node_modules/@docusaurus/theme-classic/lib/prism-include-languages.js', import.meta.url),
);

// The main sitemap lists every language, so search engines only need to be given that one.
async function createSitemapItems({defaultCreateSitemapItems, ...params}) {
  const items = await defaultCreateSitemapItems(params);
  const {url, baseUrl, i18n} = params.siteConfig;
  const root = url + baseUrl;
  if (process.env.DOCUSAURUS_CURRENT_LOCALE !== i18n.defaultLocale) {
    return items;
  }
  return i18n.locales.flatMap((locale) =>
    items.map((item) =>
      locale === i18n.defaultLocale ? item : {...item, url: item.url.replace(root, `${root}${locale}/`)},
    ),
  );
}

/** @type {import('@docusaurus/types').Config} */
const config = {
  title: 'FlowClip',
  tagline: 'Clipboard, built for flow.',
  favicon: 'img/favicon.png',

  url: 'https://gityeop.github.io',
  baseUrl: '/FlowClip/',
  // GitHub Pages serves folders with a slash, so canonical links have to end with one too.
  trailingSlash: true,

  organizationName: 'gityeop',
  projectName: 'FlowClip',
  deploymentBranch: 'gh-pages',

  onBrokenLinks: 'throw',
  onBrokenMarkdownLinks: 'warn',

  i18n: {
    defaultLocale: 'en',
    locales: ['en', 'de', 'ja', 'ko'],
    localeConfigs: {
      en: {label: 'English', htmlLang: 'en'},
      de: {label: 'Deutsch', htmlLang: 'de'},
      ja: {label: '日本語', htmlLang: 'ja'},
      ko: {label: '한국어', htmlLang: 'ko'},
    },
  },

  presets: [
    [
      'classic',
      /** @type {import('@docusaurus/preset-classic').Options} */
      ({
        docs: false,
        blog: false,
        theme: {
          customCss: './src/css/site.css',
        },
        sitemap: {
          changefreq: null,
          priority: null,
          createSitemapItems,
        },
      }),
    ],
  ],

  plugins: [
    // `@copy` holds the words of the page's language, so visitors don't download the others.
    ({siteDir, i18n}) => ({
      name: 'page-copy',
      configureWebpack: () => ({
        resolve: {
          alias: {'@copy': `${siteDir}/src/copy/${i18n.currentLocale}.js`},
        },
      }),
    }),
    // The theme loads its syntax highlighter on every page to add extra languages. This site adds none.
    () => ({
      name: 'without-extra-prism-languages',
      configureWebpack: () => ({
        resolve: {
          alias: {[prismLanguages]: false},
        },
      }),
    }),
    // React 18 can leave NUL characters between multi-byte letters, which breaks Korean and Japanese text.
    // https://github.com/facebook/react/issues/24985
    () => ({
      name: 'without-nul-characters',
      async postBuild({outDir}) {
        const files = (await readdir(outDir, {recursive: true})).filter((file) => file.endsWith('.html'));
        await Promise.all(
          files.map(async (file) => {
            const html = await readFile(path.join(outDir, file), 'utf8');
            if (html.includes('\0')) await writeFile(path.join(outDir, file), html.replaceAll('\0', ''));
          }),
        );
      },
    }),
  ],

  themeConfig:
    /** @type {import('@docusaurus/preset-classic').ThemeConfig} */
    ({
      colorMode: {defaultMode: 'dark', disableSwitch: true, respectPrefersColorScheme: false},
    }),
};

export default config;
