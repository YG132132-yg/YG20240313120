/** 时间与文本展示工具 */
export function formatTime(timestamp: number): string {
  if (!timestamp || timestamp <= 0) {
    return '尚未保存';
  }
  const d = new Date(timestamp);
  const pad = (n: number): string => (n < 10 ? `0${n}` : `${n}`);
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ` +
    `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
}

/** 道具 id 转中文名称（未配置时回退显示原 id） */
export function itemName(id: string): string {
  switch (id) {
    case 'matches':
      return '防水火柴';
    case 'copperKey':
      return '铜钥匙';
    case 'oldDiary':
      return '旧航海日记';
    case 'gear':
      return '备用齿轮';
    case 'battery':
      return '电台电池';
    default:
      return id;
  }
}
