import assert from 'node:assert/strict';
import {test} from 'node:test';
import * as q from '../src/lib/queueModel.mjs';

const order = (queue) => queue.items.map((item) => item.text).join(' ');
const states = (queue) => queue.items.map((item) => (item.pasted ? 'x' : '-')).join('');

test('each paste takes the next item and the separator after it', () => {
  let queue = q.createQueue(['a', 'b', 'c'], 'newline');
  queue = q.pasteNext(q.pasteNext(queue));
  assert.equal(q.pastedText(queue), 'a\nb\n');
  assert.equal(states(queue), 'xx-');
  queue = q.pasteNext(queue);
  assert.equal(q.pastedText(queue), 'a\nb\nc');
  queue = q.pasteNext(queue);
  assert.equal(queue.refusals, 1);
  queue = q.pasteNext(q.add(queue, 'd'));
  assert.equal(q.pastedText(queue), 'a\nb\nc\nd');
});

test('paste all joins what is waiting, in the order shown', () => {
  let queue = q.pasteAll(q.reverse(q.createQueue(['Apple', 'Pear'], 'space')));
  assert.equal(q.pastedText(queue), 'Pear Apple');
  assert.equal(states(queue), 'xx');
  queue = q.pasteAll(q.pasteNext(q.createQueue(['a', 'b', 'c'], 'comma')));
  assert.equal(q.pastedText(queue), 'a, b, c');
});

test('repeating starts over after the last item', () => {
  let queue = {...q.createQueue(['a', 'b'], 'comma'), repeats: true};
  queue = q.pasteNext(q.pasteNext(q.pasteNext(queue)));
  assert.equal(q.pastedText(queue), 'a, b, a, ');
  assert.equal(states(queue), 'x-');
});

test('only waiting items move', () => {
  let queue = q.pasteNext(q.createQueue(['a', 'b', 'c', 'd']));
  assert.equal(order(q.move(queue, '3', '1')), 'a d b c');
  assert.equal(order(q.move(queue, '3', '0')), 'a b c d');
  assert.equal(order(q.move(queue, '1')), 'a c d b');
  assert.equal(order(q.moveBy(queue, '1', 1)), 'a c b d');
});

test('newest first adds in front of what is waiting', () => {
  const queue = q.reverse(q.createQueue(['a', 'b']));
  assert.equal(order(q.add(queue, 'c')), 'c b a');
});

test('split turns lines into items and joins them again', () => {
  const queue = q.createQueue(['x', '1\n2\n3']);
  let split = q.toggleSplit(queue);
  assert.equal(split.items.length, 4);
  assert.deepEqual(q.toggleSplit(split).items, queue.items);
  split = q.toggleSplit(q.pasteNext(q.pasteNext(split)));
  assert.deepEqual(split.items.map((item) => item.text), ['x', '1', '2\n3']);
});

test('undo restores a removed item in its place, and a cleared queue', () => {
  const queue = q.createQueue(['a', 'b', 'c']);
  assert.equal(order(q.undo(q.remove(queue, '1'))), 'a b c');
  assert.equal(order(q.undo(q.clear(queue))), 'a b c');
  assert.equal(order(q.undo(q.undo(q.remove(q.remove(queue, '0'), '1')))), 'a b c');
});
