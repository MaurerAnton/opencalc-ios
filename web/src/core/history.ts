// SPDX-License-Identifier: GPL-3.0-only
// history.ts - Calculation history model and persistence ported from OpenCalcCore/History.swift

export interface HistoryItem {
  calculation: string;
  result: string;
  time: string;
  id: string;
}

export function makeHistoryItem(
  calculation: string,
  result: string,
  time = '',
  id = generateId(),
): HistoryItem {
  return { calculation, result, time, id };
}

let idCounter = 0;
export function generateId(): string {
  idCounter += 1;
  return `hist-${Date.now()}-${idCounter}-${Math.random().toString(36).slice(2, 8)}`;
}

export function timestampMillis(item: HistoryItem): number | null {
  if (!item.time) return null;
  const n = Number(item.time);
  return Number.isFinite(n) ? n : null;
}

export function relativeSpanString(timestampMs: number, nowMs = Date.now()): string {
  const diff = nowMs - timestampMs;
  if (diff < 0) return 'in the future';
  const dayMs = 86_400_000;
  const sameDay = Math.floor(timestampMs / dayMs) === Math.floor(nowMs / dayMs);
  if (diff < dayMs) return sameDay ? 'Today' : 'Yesterday';
  const days = Math.floor(diff / dayMs);
  if (days <= 1 || sameDay) return 'Yesterday';
  if (days < 7) return `${days} days ago`;
  const weeks = Math.floor(days / 7);
  if (weeks === 1) return '1 week ago';
  if (days < 30) return `${weeks} weeks ago`;
  const months = Math.floor(days / 30);
  if (months === 1) return '1 month ago';
  if (days < 365) return `${months} months ago`;
  const years = Math.floor(days / 365);
  if (years === 1) return '1 year ago';
  return `${years} years ago`;
}

export function historyItemRelativeLabel(item: HistoryItem, nowMs = Date.now()): string {
  const ms = timestampMillis(item);
  if (ms === null) return '';
  return relativeSpanString(ms, nowMs);
}

export function sameDateBucket(lhs: HistoryItem, rhs: HistoryItem, nowMs = Date.now()): boolean {
  const lm = timestampMillis(lhs);
  const rm = timestampMillis(rhs);
  if (lm === null || rm === null) return !lhs.time && !rhs.time;
  return relativeSpanString(lm, nowMs) === relativeSpanString(rm, nowMs);
}

export interface KeyValueStore {
  getItem(key: string): string | null;
  setItem(key: string, value: string): void;
  removeItem(key: string): void;
}

export class HistoryStore {
  private readonly storage: KeyValueStore;
  private readonly key: string;

  constructor(storage: KeyValueStore, key = 'darkempire78.opencalculator.HISTORY_ELEMENTS') {
    this.storage = storage;
    this.key = key;
  }

  load(): HistoryItem[] {
    const raw = this.storage.getItem(this.key);
    if (!raw) return [];
    try {
      const parsed = JSON.parse(raw);
      if (!Array.isArray(parsed)) return [];
      return parsed.filter(
        (x): x is HistoryItem =>
          typeof x === 'object' &&
          x !== null &&
          typeof x.calculation === 'string' &&
          typeof x.result === 'string' &&
          typeof x.time === 'string' &&
          typeof x.id === 'string',
      );
    } catch {
      return [];
    }
  }

  save(items: HistoryItem[], maxSize = 50): HistoryItem[] {
    const list = items.slice();
    if (maxSize >= 0) {
      while (list.length > maxSize) list.shift();
    }
    this.storage.setItem(this.key, JSON.stringify(list));
    return list;
  }

  append(item: HistoryItem, maxSize: number): HistoryItem[] {
    const items = this.load();
    items.push(item);
    return this.save(items, maxSize);
  }

  removeAt(index: number, maxSize: number): HistoryItem[] {
    const items = this.load();
    if (index < 0 || index >= items.length) return items;
    if (items[index].time !== '' && index + 1 < items.length && items[index + 1].time === '') {
      items[index + 1].time = items[index].time;
    }
    items.splice(index, 1);
    return this.save(items, maxSize);
  }

  clear(): void {
    this.storage.removeItem(this.key);
  }

  trim(maxSize: number): HistoryItem[] {
    const items = this.load();
    if (maxSize >= 0) return this.save(items, maxSize);
    return items;
  }
}
