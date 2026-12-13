// Free-text checks: contact details (spec F7, same steps as
// lib/core/text/contact_guard.dart and the former public.has_contact_info),
// search folding (lib/core/text/fold.dart) and the C8 short name.

const SEP = "(?:[\\s\\u00a0._/()|*•·–—-]|,(?!\\s))";

const DATE_OR_TIME = new RegExp(
  '(?<![0-9])[0-3]?[0-9]([/.-])[01]?[0-9]\\1(?:20)[0-9][0-9](?![0-9]|[/.-][0-9])' +
    '|(?<![0-9])[0-2]?[0-9]\\s?[:hH]\\s?[0-5][0-9](?![0-9])',
  'gu',
);

const W = '[\\p{L}\\p{N}_]';
const CONTACT = new RegExp(
  [
    `(\\+|00)${SEP}*213(${SEP}*[0-9]){8,9}`,
    `(?<![0-9])0${SEP}{0,3}[5-7](${SEP}{0,3}[0-9]){8}(?![0-9])`,
    `(?<![0-9])0${SEP}{0,3}[2-49](${SEP}{0,3}[0-9]){7}(?![0-9])`,
    `(?<![0-9])[5-7][0-9][0-9](${SEP}{1,3}[0-9][0-9]){3}(?![0-9])`,
    `(?<![0-9])[5-7](${SEP}{1,3}[0-9]){8}(?![0-9])`,
    '[0-9]{9,}',
    '[\\p{L}\\p{N}._%+-]+@[\\p{L}\\p{N}-]+\\.\\p{L}{2,}',
    'https?://|www\\.',
    `(?<!${W})[\\p{L}\\p{N}_-]+\\.(com|dz|net|org|fr|io|me|info|biz|co|app|link|ly)(?!${W})`,
    '@[\\p{L}\\p{N}_.]{2,}',
  ].join('|'),
  'iu',
);

function westernDigits(s: string): string {
  let out = '';
  for (const ch of s) {
    const c = ch.codePointAt(0)!;
    if (c >= 0x0660 && c <= 0x0669) out += String.fromCharCode(0x30 + c - 0x0660);
    else if (c >= 0x06f0 && c <= 0x06f9) out += String.fromCharCode(0x30 + c - 0x06f0);
    else if (c >= 0xff10 && c <= 0xff19) out += String.fromCharCode(0x30 + c - 0xff10);
    else if (
      (c >= 0x200b && c <= 0x200f) ||
      (c >= 0x202a && c <= 0x202e) ||
      (c >= 0x2060 && c <= 0x2069) ||
      c === 0xfeff
    ) {
      // invisible: dropped
    } else out += ch;
  }
  return out;
}

export function hasContactInfo(t: string | null | undefined): boolean {
  if (!t) return false;
  return CONTACT.test(westernDigits(t).replace(DATE_OR_TIME, ' x '));
}

const FROM = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæأإآةى';
const TO = 'aaaaaaceeeeiiiinooooouuuuyyoaاااهي';

/** Search text without case, accents or Arabic letter variants (private.fold). */
export function fold(t: string): string {
  let out = '';
  for (const ch of t.toLowerCase()) {
    const i = FROM.indexOf(ch);
    if (i >= 0) out += TO[i];
    else if (ch === '-' || ch === "'" || ch === '’' || ch === '·') out += ' ';
    else out += ch;
  }
  return out.replace(/\s+/g, ' ').trim();
}

/** « Lina B. »: first name + the last word's initial (C6 shortName, C8). */
export function shortName(fullName: string): string {
  const t = fullName.trim();
  if (!/\s/.test(t)) return t;
  const first = t.split(' ')[0];
  const last = t.replace(/^.*\s+/s, '');
  return `${first} ${last.charAt(0).toUpperCase()}.`;
}
