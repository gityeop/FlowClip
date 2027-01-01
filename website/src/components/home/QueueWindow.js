import React, {forwardRef, useEffect, useImperativeHandle, useLayoutEffect, useRef, useState} from 'react';
import clsx from 'clsx';
import {app, labels} from '@copy';
import * as q from '../../lib/queueModel.mjs';

// FlowClip's queue window, drawn with the sizes, colours and symbols of the app in dark mode.
// One app point is `--u` wide.

const useLayout = typeof window === 'undefined' ? useEffect : useLayoutEffect;
export const isCalm = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;

const SETTLE = {duration: 360, easing: 'cubic-bezier(0.22, 0.9, 0.28, 1)'};

const bar = (x, y, width) => `M${x + 1.4} ${y + 1.4}h${width - 2.8}`;
const GLYPHS = {
  autoSplit: {d: 'M2 7.5L4.5 10L2 12.5M8 5H17M8 10H17M8 15H17'},
  trash: {d: 'M3.5 5.5H16.5M7.5 5.5L8 3H12L12.5 5.5M5 5.5L6 17H14L15 5.5M8.3 8.5L8.6 14M11.7 8.5L11.4 14'},
  order: {d: 'M7 15.5V4.5M4 7.4L7 4.4L10 7.4M13 4.5V15.5M10 12.6L13 15.6L16 12.6'},
  repeats: {
    d: 'M4 9.4V8.6A2.6 2.6 0 0 1 6.6 6H16M13.6 3.5L16.1 6L13.6 8.5M16 10.6V11.4A2.6 2.6 0 0 1 13.4 14H4M6.4 16.5L3.9 14L6.4 11.5',
  },
  undo: {d: 'M7.3 4.5L4 7.8L7.3 11.1M4.3 7.8H11.5A4 4 0 0 1 11.5 15.8H8.4'},
  remove: {d: 'M4.5 4.5L15.5 15.5M15.5 4.5L4.5 15.5'},
  comma: {bars: bar(1.8, 8.6, 5.4) + bar(13, 8.6, 5.4), d: 'M10.5 10.3C10.5 12 10.1 13 9.1 13.9', width: 1.9},
  space: {bars: bar(1.6, 7.6, 5.2) + bar(13.2, 7.6, 5.2), d: 'M7.4 11.6V13.8H12.6V11.6', width: 1.35},
  tab: {bars: bar(1, 8.6, 4.2) + bar(15.4, 8.6, 4.2), d: 'M7.4 10H12.8M11.1 8.1L13 10L11.1 11.9', width: 1.35},
  newline: {
    bars: bar(2.4, 4.6, 9.4) + bar(2.4, 12.4, 5.4),
    d: 'M14.6 6H15A2.2 2.2 0 0 1 17.2 8.2V11.6A2.2 2.2 0 0 1 15 13.8H11M12.7 12L10.9 13.8L12.7 15.6',
    width: 1.35,
  },
  none: {bars: bar(2.6, 8.6, 7) + bar(10.4, 8.6, 7)},
  pasteAll: {
    bars: bar(1.6, 3.9, 6.4) + bar(1.6, 8.6, 6.4) + bar(1.6, 13.3, 6.4),
    d: 'M10.4 10H13.6M12 8.1L13.9 10L12 11.9M17.2 4.6V15.4M15.9 3.9L17.2 4.6L18.5 3.9M15.9 16.1L17.2 15.4L18.5 16.1',
  },
};

function Glyph({kind, size = 20, width}) {
  const glyph = GLYPHS[kind];
  return (
    <svg
      viewBox="0 0 20 20"
      style={{width: `calc(var(--u) * ${size})`, height: `calc(var(--u) * ${size})`}}
      fill="none"
      stroke="currentColor"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true">
      {glyph.bars && <path d={glyph.bars} strokeWidth="2.8" />}
      {glyph.d && <path d={glyph.d} strokeWidth={width ?? glyph.width ?? 1.5} />}
    </svg>
  );
}

// Resting over a control shows the queue as it would be after pressing it.
function preview(queue, control) {
  if (control === 'order') return q.reverse(queue);
  if (control === 'repeats') return {...queue, repeats: !queue.repeats};
  if (control in q.SEPARATORS) return {...queue, separator: control};
  return queue;
}

const QueueWindow = forwardRef(function QueueWindow({queue, change, className, label = labels.queue}, ref) {
  const root = useRef(null);
  const flow = useRef(null);
  const pieces = useRef(new Map());
  const places = useRef(null);
  const drag = useRef(null);
  const [hovered, setHovered] = useState(null);
  const [pressed, setPressed] = useState(null);
  const [inside, setInside] = useState(false);
  const [lifted, setLifted] = useState(null);

  const previewed = hovered !== pressed ? hovered : null;
  const shown = lifted ? queue : preview(queue, previewed ?? '');
  const isPreview = shown !== queue && previewed !== queue.separator;
  const next = q.nextItem(shown);
  const bulk = previewed === 'pasteAll' && next;

  const press = (control) => {
    setPressed(control);
    if (control === 'order') change(q.reverse);
    if (control === 'repeats') change((now) => ({...now, repeats: !now.repeats}));
    if (control === 'autoSplit') change(q.toggleSplit);
    if (control === 'trash') change(q.clear);
    if (control === 'undo') change(q.undo);
    if (control === 'pasteAll') change(q.pasteAll);
    if (control in q.SEPARATORS) change((now) => ({...now, separator: control}));
  };
  const hover = (control) => {
    setHovered(control);
    setPressed(null);
  };

  // Undo stays for nine seconds, as in the app.
  useEffect(() => {
    if (!queue.removals.length) return undefined;
    const expiry = setTimeout(() => change((now) => ({...now, removals: []})), 9000);
    return () => clearTimeout(expiry);
  }, [queue.removals]);

  // With nothing left to paste, the window shakes its head.
  useEffect(() => {
    if (!queue.refusals || isCalm()) return;
    const u = root.current.offsetWidth / 344;
    flow.current.animate(
      [0, -5, 4, -2, 0].map((x) => ({transform: `translateX(${x * u}px)`})),
      {duration: 260},
    );
  }, [queue.refusals]);

  // Pieces glide from where they were, and the window follows its content from a fixed top edge.
  useLayout(() => {
    const u = root.current.offsetWidth / 344;
    const units = [...flow.current.children];
    const end = units.at(-1);
    const isBlocked = end && end.offsetTop + end.offsetHeight > 0 && end.offsetLeft + end.offsetWidth > (344 - 50) * u;
    flow.current.style.paddingBottom = `calc(var(--u) * ${isBlocked ? 48 : 16})`;

    const before = places.current;
    const now = new Map();
    for (const [id, element] of pieces.current) {
      now.set(id, {x: element.offsetLeft + element.parentNode.offsetLeft, y: element.offsetTop + element.parentNode.offsetTop});
    }
    const height = root.current.scrollHeight;
    places.current = {pieces: now, height, u};
    if (!before || before.u !== u || isCalm()) return;

    for (const [id, place] of now) {
      const element = pieces.current.get(id);
      const old = before.pieces.get(id);
      if (!old) {
        element.animate(
          [{opacity: 0, transform: `translateY(${7 * u}px) scale(0.96)`, filter: 'blur(3px)'}, {}],
          {duration: 300, delay: 40, easing: SETTLE.easing, fill: 'backwards'},
        );
      } else if (old.x !== place.x || old.y !== place.y) {
        const moving = new DOMMatrixReadOnly(getComputedStyle(element).transform);
        const x = old.x + moving.e - place.x;
        const y = old.y + moving.f - place.y;
        element.getAnimations().forEach((animation) => animation instanceof CSSTransition || animation.cancel());
        element.animate([{transform: `translate(${x}px, ${y}px)`}, {transform: 'none'}], SETTLE);
      }
    }
    if (before.height !== height) {
      root.current.animate([{height: `${before.height}px`}, {height: `${height}px`}], {...SETTLE, duration: 340});
    }
  });

  // --- Dragging

  const pointIn = (event) => {
    const box = flow.current.getBoundingClientRect();
    return {x: event.clientX - box.left, y: event.clientY - box.top};
  };

  const pickUp = (id, point) => {
    const place = places.current.pieces.get(id);
    drag.current = {id, start: point, grip: {x: point.x - place.x, y: point.y - place.y}, moved: false};
  };

  const dragTo = (point) => {
    const held = drag.current;
    if (!held || held.done) return;
    if (!held.moved && Math.hypot(point.x - held.start.x, point.y - held.start.y) < 5) return;
    held.moved = true;
    setLifted({id: held.id, x: point.x - held.grip.x, y: point.y - held.grip.y});

    const swap = (target, id) => {
      if (held.last === target && performance.now() - held.at < 260) return;
      held.last = target;
      held.at = performance.now();
      change((now) => q.move(now, held.id, id));
    };
    const rects = [...places.current.pieces].map(([id, place]) => {
      const element = pieces.current.get(id);
      return {id, ...place, right: place.x + element.offsetWidth, bottom: place.y + element.offsetHeight};
    });
    const last = rects.filter((rect) => rect.id !== held.id).at(-1);
    if (last && point.y > last.bottom + 8) {
      swap(last.id);
      return;
    }
    const target = rects.find(
      (rect) => rect.id !== held.id && point.x >= rect.x && point.x <= rect.right && point.y >= rect.y && point.y <= rect.bottom,
    );
    if (target) swap(target.id, target.id);
  };

  const drop = () => {
    const held = drag.current;
    if (!held) return;
    held.done = true;
    if (!held.moved) {
      drag.current = null;
      return;
    }
    const place = places.current.pieces.get(held.id);
    if (place) setLifted({id: held.id, x: place.x, y: place.y, settling: true});
    setTimeout(() => {
      drag.current = null;
      setLifted(null);
    }, isCalm() ? 0 : 360);
  };

  useImperativeHandle(ref, () => ({
    root: () => root.current,
    flow: () => flow.current,
    piece: (id) => pieces.current.get(id),
    control: (name) => root.current.querySelector(`[data-control="${name}"]`),
    setInside,
    hover,
    press,
    pickUp,
    dragTo,
    drop,
  }));

  const control = (name, title, children, props = {}) => (
    <button
      type="button"
      data-control={name}
      className="qw-button"
      title={title}
      aria-label={title}
      data-hover={hovered === name || undefined}
      onPointerEnter={(event) => event.pointerType === 'mouse' && hover(name)}
      onPointerLeave={() => hover(null)}
      onClick={() => press(name)}
      {...props}>
      {children}
    </button>
  );

  const pieceClass = (item) =>
    clsx(
      'qw-piece',
      item.pasted ? 'is-pasted' : (bulk || item.id === next?.id) && 'is-next',
      item.text.includes('\n') && 'is-tall',
    );

  const held = lifted && queue.items.find((item) => item.id === lifted.id);

  return (
    <div
      ref={root}
      className={clsx('qw', className)}
      role="group"
      aria-label={label}
      data-inside={inside || undefined}
      onPointerEnter={() => setInside(true)}
      onPointerLeave={() => setInside(false)}>
      <div className="qw-header">
        <div className="qw-side">
          <span className="qw-close" aria-hidden="true" />
          {control('autoSplit', app.autoSplit, <Glyph kind="autoSplit" />, {'aria-pressed': queue.split})}
          {queue.removals.length > 0 && control('undo', app.undo, <Glyph kind="undo" />, {'data-prominent': true})}
        </div>
        <div className="qw-separators" role="group" aria-label={app.separator}>
          <span className="qw-thumb" style={{'--at': Object.keys(q.SEPARATORS).indexOf(queue.separator)}} />
          {Object.keys(q.SEPARATORS).map((name) => (
            <React.Fragment key={name}>
              {control(name, app.separators[name], <Glyph kind={name} />, {
                className: 'qw-segment',
                'aria-pressed': queue.separator === name,
              })}
            </React.Fragment>
          ))}
        </div>
        <div className="qw-side qw-side--end">
          {control('order', app.order, <Glyph kind="order" />)}
          {control('repeats', app.repeats, <Glyph kind="repeats" />, {'aria-pressed': queue.repeats})}
          {queue.items.length ? control('trash', app.trash, <Glyph kind="trash" />) : <span className="qw-gap" />}
        </div>
      </div>

      <div
        ref={flow}
        className="qw-flow"
        data-separator={shown.separator}
        data-preview={isPreview || undefined}>
        {shown.items.map((item, index) => {
          const followed = index < shown.items.length - 1 || shown.repeats;
          return (
            <span key={item.id} className="qw-unit">
              <span
                ref={(element) => (element ? pieces.current.set(item.id, element) : pieces.current.delete(item.id))}
                className={pieceClass(item)}
                data-lifted={lifted?.id === item.id || undefined}
                role="button"
                tabIndex={0}
                aria-label={`${item.text.replaceAll('\n', ', ')}${item.pasted ? `, ${app.pasted}` : item.id === next?.id ? `, ${app.next}` : ''}`}
                aria-keyshortcuts="Alt+ArrowUp Alt+ArrowDown Delete"
                onPointerDown={(event) => {
                  if (event.button || item.pasted || lifted) return;
                  event.currentTarget.setPointerCapture(event.pointerId);
                  pickUp(item.id, pointIn(event));
                }}
                onPointerMove={(event) => dragTo(pointIn(event))}
                onPointerUp={() => {
                  const moved = drag.current?.moved;
                  drop();
                  if (!moved) change((now) => q.startFrom(now, item.id));
                }}
                onPointerCancel={drop}
                onKeyDown={(event) => {
                  const step = {ArrowUp: -1, ArrowLeft: -1, ArrowDown: 1, ArrowRight: 1}[event.key];
                  if (event.altKey && step) change((now) => q.moveBy(now, item.id, step));
                  else if (event.key === 'Enter' || event.key === ' ') change((now) => q.startFrom(now, item.id));
                  else if (event.key === 'Delete' || event.key === 'Backspace') change((now) => q.remove(now, item.id));
                  else return;
                  event.preventDefault();
                }}>
                {item.text}
              </span>
              <button
                type="button"
                className="qw-remove"
                tabIndex={-1}
                aria-hidden="true"
                onClick={() => change((now) => q.remove(now, item.id))}>
                <Glyph kind="remove" size={8} width={2.4} />
              </button>
              {shown.separator === 'comma' && followed && (
                <span className={clsx('qw-comma', bulk && !item.pasted && index < shown.items.length - 1 && 'is-next')} aria-hidden="true">
                  ,
                </span>
              )}
            </span>
          );
        })}
        {shown.repeats && next && (
          <span className="qw-unit" aria-hidden="true">
            <span className="qw-ghost">
              <Glyph kind="repeats" size={13} width={1.7} />
              {shown.items[0].text.split('\n')[0]}
            </span>
          </span>
        )}
        {!shown.items.length && (
          <span className="qw-unit">
            <span className="qw-ghost">⌘C</span>
          </span>
        )}
      </div>

      {held && (
        <div className="qw-lift" aria-hidden="true">
          <span
            className={clsx(pieceClass(held), 'is-lifted', lifted.settling && 'is-settling')}
            data-compact={queue.separator === 'newline' || undefined}
            style={{transform: `translate(${lifted.x}px, ${lifted.y}px)`}}>
            {held.text}
          </span>
        </div>
      )}

      {control('pasteAll', app.pasteAll, <Glyph kind="pasteAll" />, {className: 'qw-all', disabled: !q.nextItem(queue)})}
    </div>
  );
});

export default QueueWindow;
