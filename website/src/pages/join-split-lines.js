import React from 'react';
import Layout from '@theme/Layout';
import Translate, {translate} from '@docusaurus/Translate';
import JoinSplitTool from '../components/JoinSplitTool';

export default function JoinSplitLines() {
  return (
    <Layout
      title={translate({id: 'tool.title', message: 'Join Lines with Commas or Split Text Online'})}
      description={translate({
        id: 'tool.description',
        message:
          'Turn a list of lines into comma-separated text, or split it back into lines. Use a comma, semicolon, tab or your own separator. Runs in your browser.',
      })}>
      <main id="main" className="fc-page-body">
        <h1>
          <Translate id="tool.heading">Join lines with commas, or split them again</Translate>
        </h1>
        <p className="fc-page-lead">
          <Translate id="tool.lead">Your text is processed in this browser and never uploaded.</Translate>
        </p>
        <JoinSplitTool />
      </main>
    </Layout>
  );
}
