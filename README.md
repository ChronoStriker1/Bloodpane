![Bloodpane — Scrolling windows for macOS](docs/bloodpane.svg)

**Bloodpane** is a standalone scrolling window manager for macOS written in Blood.

The first milestone is the column model. A display owns its strip of columns. Each column holds one or two windows and remembers the last row you focused. Scroll to an edge and the strip stops there. Switch on Carousel to wrap around.

Run `blood test` with Blood 0.0.25 to check the model. The native app is under development on the `native-app` branch.
