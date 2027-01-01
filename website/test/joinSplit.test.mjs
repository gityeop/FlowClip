import test from 'node:test';
import assert from 'node:assert/strict';
import {decodeEscapes, joinLines, splitText} from '../src/lib/joinSplit.mjs';

test('empty and blank input', () => {
  assert.equal(joinLines('', ', '), '');
  assert.equal(joinLines('  \n\t\n', ', '), '');
  assert.equal(splitText('', ','), '');
  assert.equal(splitText(' , ,, ', ','), '');
});

test('join trims spaces and skips empty lines', () => {
  assert.equal(joinLines('  a \n\n b\r\n   \rc\n', ', '), 'a, b, c');
});

test('join can keep spaces and empty lines', () => {
  assert.equal(joinLines(' a\n\nb', ',', {trim: false, skipEmpty: false}), ' a,,b');
});

test('values with commas', () => {
  assert.equal(joinLines('Kim, Lee\nPark', ', '), 'Kim, Lee, Park');
  assert.equal(joinLines('Kim, Lee\nPark', ', ', {quotes: true}), '"Kim, Lee", Park');
  assert.equal(joinLines('a,b\nc', ', ', {quotes: true}), '"a,b", c');
  assert.equal(splitText('"Kim, Lee", Park', ','), 'Kim, Lee\nPark');
  assert.equal(splitText('"Kim, Lee", Park', ',', {quotes: false}), '"Kim\nLee"\nPark');
});

test('quotes survive a round trip', () => {
  const lines = '"Hi", she said\n5" pipe\nplain\n"x"';
  assert.equal(splitText(joinLines(lines, ', ', {quotes: true}), ','), lines);
});

test('an unclosed quote is ordinary text', () => {
  assert.equal(splitText('"a, b', ','), '"a\nb');
  assert.equal(splitText('5" pipe, 6" pipe', ','), '5" pipe\n6" pipe');
});

test('split keeps or drops blanks', () => {
  assert.equal(splitText('a,,b,', ','), 'a\nb');
  assert.equal(splitText('a,,b,', ',', {skipEmpty: false}), 'a\n\nb\n');
  assert.equal(splitText('a, b', ',', {trim: false}), 'a\n b');
});

test('line breaks also end a value when splitting', () => {
  assert.equal(splitText('a, b\r\nc, d', ','), 'a\nb\nc\nd');
});

test('space, tab, pipe and longer separators', () => {
  assert.equal(splitText('a  b c', ' '), 'a\nb\nc');
  assert.equal(splitText('"a b" c', ' '), 'a b\nc');
  assert.equal(splitText('a\tb', '\t'), 'a\nb');
  assert.equal(splitText('a|b.*c', '|'), 'a\nb.*c');
  assert.equal(splitText('a.*b', '.*'), 'a\nb');
  assert.equal(joinLines('a\nb', ' and '), 'a and b');
});

test('no separator', () => {
  assert.equal(joinLines('a\nb', ''), 'ab');
  assert.equal(joinLines('a\nb', '', {quotes: true}), 'ab');
  assert.equal(splitText('a,b', ''), 'a,b');
});

test('escapes', () => {
  assert.equal(decodeEscapes('\\n-\\t'), '\n-\t');
  assert.equal(joinLines('a\nb', decodeEscapes(';\\n')), 'a;\nb');
});

test('large input stays fast', () => {
  const lines = Array.from({length: 100000}, (_, i) => `value ${i}`).join('\n');
  assert.equal(splitText(joinLines(lines, ', '), ','), lines);
});
