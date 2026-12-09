.pragma library

// /proc/loadavg's averages over 1, 5 and 15 minutes, as it writes them ("0.42"); {} for text without them.
function load(text) {
  const averages = text.trim().split(/\s+/);
  return averages.length < 3 ? {} : { one: averages[0], five: averages[1], fifteen: averages[2] };
}

// /proc/meminfo's memory in use, MemTotal less MemAvailable, in KiB; total 0 for text without them.
function memory(text) {
  const kib = name => Number(text.match(new RegExp("^" + name + ":\\s+(\\d+) kB$", "m"))?.[1]);
  const total = kib("MemTotal");
  const available = kib("MemAvailable");
  return total > 0 && available >= 0 ? { used: total - available, total } : { used: 0, total: 0 };
}
