import useBaseUrl from '@docusaurus/useBaseUrl';

export function usePages() {
  return {
    home: useBaseUrl('/'),
    order: useBaseUrl('/copy-multiple-items-paste-in-order-mac/'),
    maccy: useBaseUrl('/maccy-alternative-paste-queue/'),
    tool: useBaseUrl('/join-split-lines/'),
  };
}
