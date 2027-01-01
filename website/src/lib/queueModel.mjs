// The rules of FlowClip's queue, as in Maccy/Queue/QueueClipboard.swift, for the demos on the home page.
// `pasted` collects what has been pasted, one entry per paste.

export const SEPARATORS = {comma: ', ', space: ' ', tab: '\t', newline: '\n', none: ''};

export function createQueue(texts = [], separator = 'none') {
  const queue = {
    items: [],
    separator,
    newestFirst: false,
    repeats: false,
    split: false,
    pasted: [],
    owed: false,
    refusals: 0,
    removals: [],
    count: 0,
  };
  return texts.reduce(add, queue);
}

export const nextItem = (queue) => queue.items.find((item) => !item.pasted);
export const waiting = (queue) => queue.items.filter((item) => !item.pasted);
export const pastedText = (queue) => queue.pasted.map((entry) => entry.text).join('');

export function add(queue, text) {
  const id = String(queue.count);
  const lines = text
    .split('\n')
    .map((line) => line.trim())
    .filter(Boolean);
  const item = {id, text, pasted: false, source: {id, text, lines}, indices: lines.map((_, index) => index)};
  const added = queue.split ? expand(item, queue.newestFirst) : [item];
  const first = queue.items.findIndex((other) => !other.pasted);
  const at = queue.newestFirst && first >= 0 ? first : queue.items.length;
  return {
    ...queue,
    count: queue.count + 1,
    items: [...queue.items.slice(0, at), ...added, ...queue.items.slice(at)],
  };
}

function line(item, indices) {
  const {source} = item;
  const whole = indices.length === source.lines.length;
  return {
    ...item,
    indices,
    id: whole ? source.id : `${source.id}.${indices[0]}`,
    text: whole ? source.text : indices.map((index) => source.lines[index]).join('\n'),
  };
}

function expand(item, newestFirst) {
  if (item.indices.length < 2) return [item];
  const indices = newestFirst ? [...item.indices].reverse() : item.indices;
  return indices.map((index) => line(item, [index]));
}

// Pasted and waiting lines stay apart, so nothing is pasted twice.
function join(items) {
  const groups = new Map();
  const key = (item) => `${item.source.id}/${item.pasted}`;
  for (const item of items) groups.set(key(item), [...(groups.get(key(item)) ?? []), ...item.indices]);
  return items.flatMap((item) => {
    const indices = groups.get(key(item));
    groups.delete(key(item));
    return indices ? [line(item, indices.sort((a, b) => a - b))] : [];
  });
}

export function toggleSplit(queue) {
  const split = !queue.split;
  const items = split ? queue.items.flatMap((item) => expand(item, queue.newestFirst)) : join(queue.items);
  return {...queue, split, items};
}

const refuse = (queue) => ({...queue, refusals: queue.refusals + 1});
const markAll = (items, pasted) => items.map((item) => ({...item, pasted}));

function write(queue, text) {
  return [...queue.pasted, {id: (queue.pasted.at(-1)?.id ?? 0) + 1, text}];
}

// One ⌘V. The last item gets no separator, but owes one if more is pasted after it.
export function pasteNext(queue) {
  const index = queue.items.findIndex((item) => !item.pasted);
  if (index < 0) return refuse(queue);
  const separator = SEPARATORS[queue.separator];
  const followed = index < queue.items.length - 1 || queue.repeats;
  const text = (queue.owed ? separator : '') + queue.items[index].text + (followed ? separator : '');
  let items = queue.items.map((item, i) => (i === index ? {...item, pasted: true} : item));
  if (queue.repeats && items.every((item) => item.pasted)) items = markAll(items, false);
  return {...queue, items, pasted: write(queue, text), owed: !followed};
}

export function pasteAll(queue) {
  const bulk = waiting(queue);
  if (!bulk.length) return refuse(queue);
  const separator = SEPARATORS[queue.separator];
  const text = (queue.owed ? separator : '') + bulk.map((item) => item.text).join(separator);
  if (queue.repeats) {
    return {...queue, items: markAll(queue.items, false), pasted: write(queue, text + separator), owed: false};
  }
  return {...queue, items: markAll(queue.items, true), pasted: write(queue, text), owed: true};
}

export function startFrom(queue, id) {
  const start = queue.items.findIndex((item) => item.id === id);
  return start < 0 ? queue : {...queue, items: queue.items.map((item, i) => ({...item, pasted: i < start}))};
}

export function reverse(queue) {
  return {
    ...queue,
    newestFirst: !queue.newestFirst,
    items: [...queue.items.filter((item) => item.pasted), ...waiting(queue).reverse()],
  };
}

// Puts a waiting item where another waiting one is, or at the end.
export function move(queue, id, targetId) {
  const from = queue.items.findIndex((item) => item.id === id);
  const to = targetId === undefined ? queue.items.length - 1 : queue.items.findIndex((item) => item.id === targetId);
  if (from < 0 || to < 0 || from === to || queue.items[from].pasted || queue.items[to].pasted) return queue;
  const items = [...queue.items];
  items.splice(to, 0, ...items.splice(from, 1));
  return {...queue, items};
}

export function moveBy(queue, id, step) {
  const target = queue.items[queue.items.findIndex((item) => item.id === id) + step];
  return target ? move(queue, id, target.id) : queue;
}

export function remove(queue, id) {
  const index = queue.items.findIndex((item) => item.id === id);
  if (index < 0) return queue;
  return {
    ...queue,
    items: queue.items.filter((item) => item.id !== id),
    removals: [...queue.removals, queue.items],
  };
}

export function clear(queue) {
  if (!queue.items.length) return queue;
  return {...queue, items: [], owed: false, removals: [...queue.removals, queue.items]};
}

// Brings back what was last removed, next to the neighbours it had.
export function undo(queue) {
  const before = queue.removals.at(-1);
  if (!before) return queue;
  const present = new Set(queue.items.map((item) => item.id));
  let items = [...queue.items];
  before.forEach((item, index) => {
    if (present.has(item.id)) return;
    const left = before.slice(0, index).reverse().find((other) => items.some((kept) => kept.id === other.id));
    items.splice(left ? items.findIndex((kept) => kept.id === left.id) + 1 : 0, 0, item);
  });
  items = [...items.filter((item) => item.pasted), ...items.filter((item) => !item.pasted)];
  return {...queue, items, removals: queue.removals.slice(0, -1)};
}
