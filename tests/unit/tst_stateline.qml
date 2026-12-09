import QtQuick
import QtTest
import "stateline.js" as Line

TestCase {
  name: "stateline"

  // Waybar's class is a word or a list; the first known word wins, unknown ones pass unseen.
  function test_tone() {
    compare(Line.tone({ class: "critical" }), "alert");
    compare(Line.tone({ class: "warning" }), "warning");
    compare(Line.tone({ class: ["charging", "dim", "critical"] }), "dim");
    compare(Line.tone({ class: ["charging", "full"] }), "");
    compare(Line.tone({ class: "toString" }), "");
    compare(Line.tone({ class: "" }), "");
    compare(Line.tone({}), "");
    compare(Line.tone(undefined), "");
  }

  // The old field still draws, class winning over it; a word it never took does not.
  function test_oldTone() {
    compare(Line.tone({ tone: "alert" }), "alert");
    compare(Line.tone({ tone: "warning", class: "primary" }), "primary");
    compare(Line.tone({ tone: "critical" }), "");
  }

  // Waybar's alt stands in for value, which wins when both are there.
  function test_value() {
    compare(Line.value({ value: 45 }), "45");
    compare(Line.value({ alt: "muted" }), "muted");
    compare(Line.value({ value: "on", alt: "muted" }), "on");
    compare(Line.value({ value: false, alt: "muted" }), "false");
    compare(Line.value({ alt: "" }), "");
    compare(Line.value({ text: "x" }), undefined);
  }

  function test_renamed() {
    verify(Line.renamed({ tone: "alert" }, []));
    verify(Line.renamed({}, [{ id: "a", tone: "warning" }]));
    verify(!Line.renamed({ class: "critical" }, [{ id: "a", class: "warning" }]));
    verify(!Line.renamed({}, undefined));
  }
}
