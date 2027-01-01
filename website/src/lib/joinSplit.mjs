const NEWLINE = /\r\n|\r|\n/;

// The same escapes FlowClip accepts in its custom separator field.
export function decodeEscapes(value) {
  return value.replace(/\\n/g, '\n').replace(/\\t/g, '\t').replace(/\\r/g, '\r');
}

function clean(values, {trim, skipEmpty}) {
  const result = trim ? values.map((value) => value.trim()) : values;
  return skipEmpty ? result.filter((value) => value.trim() !== '') : result;
}

function quoteIfNeeded(value, separator) {
  const mark = separator.trim() || separator;
  if (!mark || !(value.includes(mark) || value.startsWith('"'))) {
    return value;
  }
  return `"${value.replace(/"/g, '""')}"`;
}

// One value per line in, one line of text out.
export function joinLines(text, separator, {trim = true, skipEmpty = true, quotes = false} = {}) {
  if (text === '') {
    return '';
  }
  const values = clean(text.split(NEWLINE), {trim, skipEmpty});
  return (quotes ? values.map((value) => quoteIfNeeded(value, separator)) : values).join(separator);
}

function escapeRegExp(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

// Separated text in, one value per line out. Line breaks already in the text also end a value.
export function splitText(text, separator, {trim = true, skipEmpty = true, quotes = true} = {}) {
  const source = text.replace(/\r\n|\r/g, '\n');
  if (source === '' || separator === '') {
    return source;
  }

  const mark = separator.replace(/\r\n|\r/g, '\n');
  const end = `(?=${escapeRegExp(mark)}|\\n|$)`;
  const pad = mark.startsWith(' ') ? '' : ' *';
  const quoted = new RegExp(`${pad}"([^"]*(?:""[^"]*)*)"${pad}${end}`, 'y');

  const values = [];
  let start = 0;
  while (start <= source.length) {
    let value;
    let stop;
    quoted.lastIndex = start;
    const match = quotes ? quoted.exec(source) : null;
    if (match) {
      value = match[1].replace(/""/g, '"');
      stop = quoted.lastIndex;
    } else {
      const nextMark = source.indexOf(mark, start);
      const nextLine = source.indexOf('\n', start);
      stop = Math.min(
        nextMark === -1 ? source.length : nextMark,
        nextLine === -1 ? source.length : nextLine,
      );
      value = source.slice(start, stop);
    }
    values.push(value);
    if (stop >= source.length) {
      break;
    }
    start = stop + (source.startsWith(mark, stop) ? mark.length : 1);
  }
  return clean(values, {trim, skipEmpty}).join('\n');
}
