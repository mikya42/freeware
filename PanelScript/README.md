# PanelScript Studio 0.1

![PanelScript Studio screenshot](./screenshot.png)

PanelScript is a small, event-driven language for building interactive browser apps. Its Studio combines editable source with a WYSIWYG canvas.

[Download the standalone editor](./PanelScript-Studio.html?raw=true) or open the [Scoreboard example source](./Scoreboard.panel).

## Open on your Mac

1. Download **PanelScript-Studio.html** and open it in Firefox, Safari, or Chrome. The editor works offline with no installation or local server.
2. Choose **Run app** to try the Scoreboard. Enter a team name, then click **Add point** and **Reset score**.
3. Choose **Design**, select a component, and edit it in **Properties**. Drag it to another component to reorder it, or use **Move up** and **Move down**. Use the canvas toolbar to add components.
4. Edit the source to change logic or layout. The canvas updates when the source is valid. Use **Save .panel** to keep an editable project and **Open .panel** to reopen it. **Export app** downloads an interactive HTML file you can run independently.

The Studio attempts to remember the last source in browser storage. Browser settings for local HTML files vary, so use **Save .panel** to keep a copy. Switching between Design and Run recreates the app's state from the source.

## Language reference

Write one declaration per line. Blank lines and lines starting with `#` are ignored. IDs are case-sensitive and contain ASCII letters, digits, and underscores, starting with a letter or underscore. The app title is optional.

| Declaration | Purpose |
| --- | --- |
| `app "Scoreboard"` | Sets the app title |
| `state score = 0` | Defines mutable state, initialized once in declaration order |
| `heading intro "Game day"` | Adds a heading using an expression |
| `text total "Score: " + score` | Adds text that updates when state changes |
| `input nickname "Name" => player` | Binds a text field to declared state; typing stores a string |
| `button point "Add point" -> addPoint` | Runs an action on click |
| `divider rule` | Adds a separator |
| `action addPoint` … `end` | Defines a named action |
| `set score = score + 1` | Updates a declared state variable inside an action |

Use double-quoted strings with JSON escapes, decimal numbers, booleans, state names, and parentheses in expressions. Operators in order of precedence are unary `-`, then `* / %`, then `+ -`, then `< <= > >=`, then `== !=`. Addition concatenates if either operand is a string. Other arithmetic uses numeric conversion. Equality compares type and value. Actions run their assignments in order. The app lays out components vertically in declaration order.

```panelscript
app "Counter"
state count = 0
text total "Count: " + count
button bump "Add one" -> increment

action increment
  set count = count + 1
end
```

This release supports a single screen, five component types, reactive text, text inputs, and assignment-based actions.

## Files

- **PanelScript-Studio.html** is the complete offline editor.
- **Scoreboard.panel** is an example project.
- **language.js** implements the parser, validation, and interpreter. It also exports `compile` and `start` for Node.
- **studio.js** and **editor.html** are the editor sources. To rebuild the portable HTML, replace the `<!-- EMBED_SCRIPTS -->` comment with the contents of both JS files in separate script tags, in order, with IDs `language` and `studio`.
