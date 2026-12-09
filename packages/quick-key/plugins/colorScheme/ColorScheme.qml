import qs
import qs.ui
import "scheme.js" as Lib

// Its glyph alone says the scheme, lit while dark.
Plugin {
  id: root

  readonly property string scheme: Lib.of(state.value)
  readonly property bool dark: scheme === "prefer-dark"

  icon: dark ? Glyphs.darkScheme : Glyphs.lightScheme
  text: ""
  active: dark
  fields: ({ scheme })

  // The watch reports the change, so nothing is read again.
  function activate() {
    exec(settings.set, Lib.toggled(scheme));
  }
}
