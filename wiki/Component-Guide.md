# Component guide

Command help lists every parameter of a PSU component, but not which component to
pick or how a few of them work together on a real page. The Component Guide shows
that. Each page uses a handful of native components on a small, made-up scenario.
It ends with a card that says why each one was chosen and what surprised us along
the way.

Open it at `/component-guide` on your own instance, or try it on the
[[Public Demo]]. Keep the page source open beside the browser: the code is written
to be read.

## The pages

| Page | What it helps you decide |
| --- | --- |
| Start here | How the guide is organized |
| Layout | Container, Stack or Grid, and why a row Stack never wraps |
| Surfaces | Paper, Card or expansion panel, and what each one leaves to you |
| Feedback | How loudly to tell someone something, from a chip to a modal |
| Inputs | Which input suits which kind of answer, in a form or on its own |
| Guided steps | Walking someone through a task with a stepper, breadcrumbs and a timeline |
| Data | Table or DataGrid for the same records, and a tree for nested data |
| CSS and JavaScript | What styles and browser scripts can fix, and what they cost |
| Theme | How the guide's colors were chosen and checked |

All names, numbers and statuses are filler. Buttons show a preview message and
never save, send or run anything.

## Why it avoids CSS and JavaScript

Every page except one uses only component parameters and the app theme. That code
is easier for an agent to adapt, and it keeps working when PSU upgrades its
components. The **CSS and JavaScript** page puts each fix next to the
parameters-only version, so you can judge whether a fix is worth what it costs.
The project's owner approved that page's styles and scripts, and that approval
covers only that page.

## How the theme was built

The guide ships its own theme: an anthracite gray canvas for dark mode and a copper
accent. Nothing in it was chosen by eye.

1. **Pick the canvas.** Three dark grays were compared. `#2F3437` won because
   light text has plenty of contrast on it, and a slightly lighter card surface
   still stands out.
2. **Turn the hue around.** The main accent is the canvas hue plus 180 degrees,
   its complementary color. The second accent keeps the canvas hue, and the status
   colors keep their usual red, amber, blue and green.
3. **Fit each mode.** Every accent keeps its hue, and only its lightness changes
   until it reaches a 4.5:1 contrast ratio against both the page and the cards.
   That is the minimum for body text. Dark mode gets the lighter version, and
   light mode the darker one.
4. **Swap roles.** The dark canvas becomes the main text color in light mode.

The Theme page runs these calculations live and marks each color as matching the
theme file, or not. A test fails if any text or accent color drops below 4.5:1.

## Adapting it

Ask your agent to copy one page into your own app and replace the scenario. Two
details to keep:

- If you reuse the theme, keep the `MuiStack.useFlexGap` default. Without it,
  spacing a Stack shifts the grid inside it to one side.
- Links between pages include the app's base URL, such as `/component-guide`.
  Change them if you rename the app.

The [repository](https://github.com/ingenite/psu-agent-reference/tree/main/dashboards/ComponentGuide)
holds the source and its tests.
