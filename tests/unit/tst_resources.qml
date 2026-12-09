import QtQuick
import QtTest
import "resources.js" as Resources

TestCase {
  name: "resources"

  function test_load() {
    compare(Resources.load("0.42 1.05 0.70 3/1828 102561\n"), { one: "0.42", five: "1.05", fifteen: "0.70" });
    compare(JSON.stringify(Resources.load("")), "{}");
  }

  function test_memory() {
    const meminfo = "MemTotal:       16000000 kB\nMemFree:          800000 kB\nMemAvailable:   12000000 kB\nBuffers:          100000 kB\n";
    // What the kernel counts as available, cache it can drop included, is not in use.
    compare(Resources.memory(meminfo), { used: 4000000, total: 16000000 });
    // A kernel before 3.14 writes no MemAvailable: nothing rather than a guess.
    compare(Resources.memory("MemTotal:       16000000 kB\nMemFree:          800000 kB\n"), { used: 0, total: 0 });
    compare(Resources.memory(""), { used: 0, total: 0 });
  }
}
