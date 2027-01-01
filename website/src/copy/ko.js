import React from 'react';

const REPOSITORY = 'https://github.com/gityeop/FlowClip';

// The names FlowClip 1.0.29 uses in its own windows.
export const app = {
  separators: {comma: '쉼표', space: '공백', tab: '탭', newline: '줄바꿈', none: '없음'},
  separator: '구분자',
  autoSplit: '자동 분할',
  undo: '되돌리기',
  order: '순서 뒤집기',
  repeats: '반복',
  trash: '큐 비우기',
  pasteAll: '모두 붙여넣기',
  next: '다음',
  pasted: '붙여넣음',
  search: '검색어를 입력하세요…',
  footer: ['지우기', '설정…', '관하여', '종료'],
  ago: (minutes) => (minutes ? `${minutes}분 전` : '방금'),
  date: (time) => `12월 26일 오후 ${time.replace(/^\d+/, (hour) => hour - 12)}`,
};

export const samples = {
  notes: '메모',
  messages: '메시지',
  title: '저녁 예약',
  recipient: '받는 사람: 강변식당',
  date: '금요일 저녁 7시 30분',
  table: '6명',
  address: '강변로 12',
  window: '창가 자리',
  chairs: '아기 의자 2개',
  allergy: '땅콩 빼 주세요',
  guests: ['김하늘', '이서준', '박지우', '최유나'],
  history: {
    latest: '케이크는 9시에',
    message: '안녕하세요, 창가 자리에 아기 의자 두 개 부탁드려도 될까요?',
    apps: {memo: '메모', browser: '브라우저', palette: '팔레트', maps: '지도', mail: '메일'},
    query: ['강', '강변'],
  },
};

export const labels = {
  press: (key) => `Command ${key} 누르기`,
  didPaste: (text) => `${text} 붙여넣음`,
  nothingLeft: '더 붙여넣을 것이 없습니다',
  queue: 'FlowClip 대기열',
  history: 'FlowClip 클립보드 기록',
  searchHistory: '예시 기록 검색',
  playVideo: 'FlowClip 소개 영상 재생, 32초',
  video: 'FlowClip 소개 영상: 대기열에 복사하고 순서를 바꿔 차례로 붙여넣기',
  videoLink: 'GitHub에서 FlowClip 대기열 영상 보기',
  skip: '본문으로 건너뛰기',
  nav: '주 메뉴',
  copy: '복사',
  copied: '복사했습니다',
};

export const nav = {features: '기능', install: '설치', questions: '질문', download: '다운로드'};

export const footer = {
  order: '여러 개 복사해 순서대로 붙여넣기',
  maccy: 'Maccy 대안',
  tool: '줄 합치기·나누기',
  releases: '업데이트 내역',
  issues: '문제 알리기',
  license: 'MIT 라이선스',
};

export const notFound = {
  title: '페이지를 찾을 수 없습니다',
  heading: ['붙여넣을 것이 없네요.', '없는 페이지입니다.'],
  home: '홈으로 가기',
};

export const home = {
  download: 'Mac용 다운로드',
  github: 'GitHub에서 보기',
  hero: {
    words: ['이거', '이거', '이거'],
    heading: (a, b, c) => [
      <>
        {a} {b} {c} 복사.
      </>,
      '순서대로 붙여넣기.',
    ],
    lead: (
      <>
        FlowClip은 무료 맥 클립보드 앱입니다. <kbd>⌥⇧V</kbd>로 대기열을 열고 필요한 것을 모두 복사하세요. <kbd>⌘V</kbd>를 누를 때마다
        다음 항목이 붙습니다.
      </>
    ),
    facts: ['macOS 14 이상', '무료 오픈소스'],
  },
  video: ['직접 보세요.', '32초면 됩니다.'],
  order: {
    heading: ['순서가 틀렸나요?', '끌어서 바꾸세요.'],
    text: (pages) => (
      <>
        전체 순서를 뒤집거나, 항목을 클릭해 거기서부터 붙여넣을 수도 있습니다.{' '}
        <a href={pages.order}>순서대로 붙여넣는 방법 읽기</a>
      </>
    ),
  },
  pasteAll: {
    words: {comma: '쉼표', space: '공백', tab: '탭', newline: '줄바꿈', none: '구분자 없이'},
    heading: (word, separator) => [
      <>
        {word}
        {{comma: '로 ', space: '으로 ', tab: '으로 ', newline: '으로 ', none: ' '}[separator]}이어서
      </>,
      '한 번에 붙여넣기.',
    ],
    text: (pages) => (
      <>
        구분자는 고르거나 설정에서 직접 추가할 수 있습니다. 목록 하나만 바꾸면 된다면 브라우저에서 바로 쓰는{' '}
        <a href={pages.tool}>줄 합치기·나누기 도구</a>도 있습니다.
      </>
    ),
  },
  split: {
    heading: ['목록을 복사하면', '한 줄씩 나뉩니다.'],
    text: '자동 분할을 켜면 한 줄이 항목 하나가 됩니다. 끄면 다시 하나로 합쳐집니다.',
  },
  history: {
    heading: ['아까 복사한 것도', '바로 찾습니다.'],
    text: (
      <>
        <kbd>⇧⌘C</kbd>를 누르고 몇 글자만 입력하세요.
      </>
    ),
  },
  install: {
    heading: ['모든 기능이 무료입니다.', '코드도 공개합니다.'],
    text: (
      <>
        FlowClip은 Alex Rodionov가 만든 <a href="https://github.com/p0deje/Maccy">Maccy</a>를 바탕으로 만들었고 MIT 라이선스를 따릅니다.{' '}
        <a href={REPOSITORY}>GitHub에서 소스 보기</a>
      </>
    ),
    title: '설치하기',
    steps: [
      <>
        <a href={`${REPOSITORY}/releases/latest`}>최신 버전을 내려받아</a> 압축을 풀고 FlowClip을 응용 프로그램 폴더로 옮깁니다.
      </>,
      '시스템 설정의 개인정보 보호 및 보안 → 손쉬운 사용에서 허용한 뒤 FlowClip을 다시 실행합니다.',
      <>
        <kbd>⌥⇧V</kbd>를 누르고 복사를 시작합니다.
      </>,
    ],
    brew: 'Homebrew로 설치하기',
    requirement: '어느 쪽이든 macOS 14 이상이 필요합니다.',
  },
  questions: {
    heading: '자주 묻는 질문',
    items: (pages) => [
      [
        '평소처럼 ⌘V를 쓸 수 있나요?',
        '네. 대기열 창이 열려 있을 때만 ⌘V가 대기열을 따라갑니다. 창을 닫으면 평소처럼 붙여넣습니다.',
      ],
      [
        '입력란을 채울 때도 쓸 수 있나요?',
        '네. 이름, 이메일, 전화번호를 차례로 복사한 다음 입력란을 하나씩 클릭하고 ⌘V를 누르세요. 구분자를 없음으로 두면 입력란에 다른 글자가 들어가지 않습니다.',
      ],
      [
        '이미지와 파일도 대기열에 들어가나요?',
        '네. ⌘V로 하나씩 붙여넣을 수 있습니다. 모두 붙여넣기는 텍스트를 이어 붙이는 기능이라 텍스트가 없는 이미지는 빠집니다.',
      ],
      [
        '손쉬운 사용 권한은 왜 필요한가요?',
        '앱이 다른 앱에 붙여넣으려면 macOS에서 이 권한을 받아야 합니다. 시스템 설정의 개인정보 보호 및 보안 → 손쉬운 사용에서 FlowClip을 허용하고 다시 실행하세요.',
      ],
      [
        'Maccy와 무엇이 다른가요?',
        <>
          FlowClip은 Maccy의 포크입니다. 기록은 똑같이 쓰고, 여기에 대기열을 더했습니다.{' '}
          <a href={pages.maccy}>Maccy와 다른 맥 앱 비교</a>를 읽어 보세요.
        </>,
      ],
    ],
  },
  end: ['먼저 다 복사하세요.', '그다음엔 붙여넣기만.'],
};
