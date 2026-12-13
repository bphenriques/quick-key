import QtQuick
import QtTest
import "places.js" as Places

// An input, a body and a bar on a screen 1000 tall, 35 from its edges, 4 apart.
TestCase {
  name: "places"

  function place(heights, shown, cut) {
    return Places.of(heights, shown, cut, 1000, 35, 4);
  }

  function test_fits() {
    const places = place([30, 200, 40], [true, true, true], 1);
    compare(places[2], { y: 925, height: 40 });
    compare(places[1], { y: 721, height: 200 });
    compare(places[0], { y: 687, height: 30 });
  }

  function test_hidden() {
    const places = place([30, 200, 40], [false, true, true], 1);
    compare(places[1], { y: 721, height: 200 });
    compare(places[0].height, 0);
  }

  // Given which are empty, top to bottom: an empty one shows while one farther from the edge (above it) shows.
  function test_shown() {
    compare(Places.shown([true, false, true]), [false, true, false]);
    compare(Places.shown([true, true, false]), [false, false, true]);
    compare(Places.shown([false, false, true]), [true, true, false]);
    compare(Places.shown([false, true, false]), [true, true, true]);
    compare(Places.shown([true, true, true]), [false, false, false]);
    compare(Places.shown([false, false, false]), [true, true, true]);
    compare(Places.shown([]), []);
  }

  // Too tall, the body gives up what the input above it needs, which stays within the margin.
  function test_cut() {
    const places = place([30, 2000, 40], [true, true, true], 1);
    compare(places[1].height, 852);
    compare(places[0].y, 35);
  }

  // Held taller than its content: the content against the edge, or at the top (a docked list's rows, the blank below them).
  function test_offset() {
    compare(Places.offset(100, 60, false), 20);
    compare(Places.offset(100, 60, true), -20);
    compare(Places.offset(50, 60, true), 0);
  }

  // Beside a body 1120 wide centred on a screen 2560 wide, its right edge at 1840, 35 from the edge: 681 left past a gap of 4.
  function test_beside() {
    compare(Places.beside(1840, 300, 2560, 35, 4), 1844);
    compare(Places.beside(1840, 681, 2560, 35, 4), 1844);
    compare(Places.beside(1840, 682, 2560, 35, 4), -1);
    // On a laptop's 1645, its right edge at 1382: no room for 300.
    compare(Places.beside(1382, 300, 1645, 35, 4), -1);
  }

  // Past chrome 100: a floor of 96 (12 characters 8 wide), a cap of 373.
  function test_fitted() {
    compare(Places.fitted(40, 100, 96, 373), 196);
    compare(Places.fitted(150.2, 100, 96, 373), 251);
    compare(Places.fitted(900, 100, 96, 373), 373);
    compare(Places.fitted(900, 100, 96, 150), 196);
  }

  // A whole logical pixel at 1.75 lands mid-pixel (343 is 600.25): snapped, an edge is on a whole device pixel, the nearest one.
  function test_snap() {
    compare(Places.snap(342.5, 1), 343);
    for (const ratio of [1, 1.25, 1.5, 1.75, 2]) {
      for (const length of [0, 0.3, 129.7, 342.5, 343, 960, 1599.9]) {
        const device = Places.snap(length, ratio) * ratio;
        fuzzyCompare(device, Math.round(device), 1e-9, `${length} at ${ratio}`);
        verify(Math.abs(Places.snap(length, ratio) - length) <= 0.5 / ratio + 1e-9, `${length} at ${ratio}`);
      }
    }
    fuzzyCompare(Places.snap(343, 1.75) * 1.75, 600, 1e-9);
  }
}
