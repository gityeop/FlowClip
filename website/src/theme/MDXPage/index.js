import React from 'react';
import {PageMetadata} from '@docusaurus/theme-common';
import Layout from '@theme/Layout';
import MDXContent from '@theme/MDXContent';

export default function MDXPage({content: Content}) {
  const {title, description} = Content.metadata;
  return (
    <Layout>
      <PageMetadata title={title} description={description} />
      <main id="main" className="fc-page-body fc-guide">
        <MDXContent>
          <Content />
        </MDXContent>
      </main>
    </Layout>
  );
}
