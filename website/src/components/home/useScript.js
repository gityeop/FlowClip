import {useEffect, useRef, useState} from 'react';
import {isCalm} from './QueueWindow';

const ease = (t) => (t < 0.5 ? 4 * t ** 3 : 1 - (2 - 2 * t) ** 3 / 2);

// Plays a demo by itself while it is on screen, until the visitor takes over.
export function useScript(stage, script) {
  const cursor = useRef(null);
  const latest = useRef(script);
  latest.current = script;
  const [isTaken, setTaken] = useState(false);

  useEffect(() => {
    if (isTaken || isCalm()) return undefined;
    let stop = () => {};
    let isDone = false;

    const play = () => {
      let isStopped = false;
      const place = {x: 0, y: 0};
      stop = () => {
        isStopped = true;
        cursor.current?.removeAttribute('data-visible');
      };
      const check = () => {
        if (isStopped) throw stop;
      };
      const wait = async (ms) => {
        await new Promise((resolve) => setTimeout(resolve, ms));
        check();
      };
      const show = (x, y) => {
        Object.assign(place, {x, y});
        cursor.current.style.transform = `translate(${x}px, ${y}px)`;
      };
      // Moves the pointer to an element, and tells `onMove` where it is in the browser window.
      const to = async (element, ms, onMove, [right, down] = [0.5, 0.55]) => {
        const origin = {...place};
        const start = performance.now();
        for (let t = 0; t < 1; ) {
          await new Promise(requestAnimationFrame);
          check();
          t = Math.min(1, (performance.now() - start) / ms);
          const box = stage.current.getBoundingClientRect();
          const target = element.getBoundingClientRect();
          const x = target.left - box.left + target.width * right;
          const y = target.top - box.top + target.height * down;
          show(origin.x + (x - origin.x) * ease(t), origin.y + (y - origin.y) * ease(t));
          onMove?.({clientX: box.left + place.x, clientY: box.top + place.y});
        }
      };
      const enter = (x, y) => {
        const box = stage.current;
        show(box.offsetWidth * x, box.offsetHeight * y);
        cursor.current.dataset.visible = '';
      };
      const leave = () => cursor.current.removeAttribute('data-visible');
      const press = async (isDown) => {
        cursor.current.toggleAttribute('data-down', isDown);
        await wait(110);
      };

      latest.current({wait, to, enter, leave, press}).then(
        () => {
          isDone = true;
        },
        (error) => {
          if (error !== stop) throw error;
        },
      );
    };

    const observer = new IntersectionObserver(
      ([entry]) => {
        stop();
        if (entry.isIntersecting && !isDone) play();
      },
      {threshold: 0.45},
    );
    observer.observe(stage.current);

    const take = (event) => {
      if (event.type === 'pointerenter' && event.pointerType !== 'mouse') return;
      setTaken(true);
    };
    const element = stage.current;
    const events = ['pointerenter', 'pointerdown', 'keydown', 'focusin'];
    events.forEach((name) => element.addEventListener(name, take));
    return () => {
      stop();
      observer.disconnect();
      events.forEach((name) => element.removeEventListener(name, take));
    };
  }, [isTaken]);

  return {cursor, isTaken, take: () => setTaken(true)};
}
