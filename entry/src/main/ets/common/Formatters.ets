import { PhotoRecord } from './Types';

export class Formatters {
  static pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`;
  }

  static pad4(value: number): string {
    return value < 10 ? `000${value}` : value < 100 ? `00${value}` : value < 1000 ? `0${value}` : `${value}`;
  }

  static dateTime(ms: number): string {
    const d = new Date(ms);
    return `${d.getFullYear()}-${Formatters.pad2(d.getMonth() + 1)}-${Formatters.pad2(d.getDate())} ` +
      `${Formatters.pad2(d.getHours())}:${Formatters.pad2(d.getMinutes())}:${Formatters.pad2(d.getSeconds())}`;
  }

  static shortTime(ms: number): string {
    const d = new Date(ms);
    return `${Formatters.pad2(d.getHours())}:${Formatters.pad2(d.getMinutes())}`;
  }

  static dayLabel(ms: number): string {
    const d = new Date(ms);
    const now = new Date();
    const sameYear = d.getFullYear() === now.getFullYear();
    const md = `${Formatters.pad2(d.getMonth() + 1)}-${Formatters.pad2(d.getDate())}`;
    return sameYear ? `${md}` : `${d.getFullYear()}-${md}`;
  }

  static fullDate(ms: number): string {
    const d = new Date(ms);
    return `${d.getFullYear()}年${d.getMonth() + 1}月${d.getDate()}日`;
  }

  static relative(ms: number): string {
    const diff = Date.now() - ms;
    if (diff < 0) return '刚刚';
    const min = Math.floor(diff / 60000);
    if (min < 1) return '刚刚';
    if (min < 60) return `${min} 分钟前`;
    const hour = Math.floor(min / 60);
    if (hour < 24) return `${hour} 小时前`;
    const day = Math.floor(hour / 24);
    if (day < 7) return `${day} 天前`;
    return Formatters.dayLabel(ms);
  }

  static bytes(bytes: number): string {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    if (bytes < 1024 * 1024 * 1024) return `${(bytes / 1024 / 1024).toFixed(1)} MB`;
    return `${(bytes / 1024 / 1024 / 1024).toFixed(2)} GB`;
  }

  static coord(lat: number, lng: number, northPositive: boolean = true): string {
    const latAbs = Math.abs(lat).toFixed(4);
    const lngAbs = Math.abs(lng).toFixed(4);
    const latDir = lat >= 0 ? 'N' : 'S';
    const lngDir = lng >= 0 ? 'E' : 'W';
    return `${latAbs}°${latDir} ${lngAbs}°${lngDir}`;
  }

  static shortClock(ms: number): string {
    const d = new Date(ms);
    return `${Formatters.pad2(d.getHours())}:${Formatters.pad2(d.getMinutes())}:${Formatters.pad2(d.getSeconds())}`;
  }

  static score(score: number): string {
    return `${Math.max(0, Math.min(100, Math.round(score)))}`;
  }

  static fileSizeLabel(photo: PhotoRecord): string {
    return `${photo.width}×${photo.height}`;
  }

  static monthDayKey(ms: number): string {
    const d = new Date(ms);
    return `${d.getFullYear()}-${Formatters.pad2(d.getMonth() + 1)}-${Formatters.pad2(d.getDate())}`;
  }

  static maskCode(code: string): string {
    if (!code) return '—';
    return code.length > 9 ? `${code.substring(0, 9)}…` : code;
  }
}
