const el = id => document.getElementById(id);
const source = el('source'), canvas = el('canvas'), inspector = el('inspector');
const example = `# Edit the canvas or change these lines.
app "Scoreboard"

state team = "Home"
state score = 0

heading welcome "Game day"
input teamName "Team name" => team
text total team + " scored " + score
divider rule
button point "Add point" -> addPoint
button clear "Reset score" -> reset

action addPoint
  set score = score + 1
end

action reset
  set score = 0
end
`;
let program, runtime, mode = 'design', selected, dragged;
const storageKey = 'panelscript-studio-source-v1';

function report(message, error = false) {
  el('status').textContent = message;
  el('status').classList.toggle('error', error);
}

function element(tag, text) {
  const node = document.createElement(tag);
  if (text !== undefined) node.textContent = text;
  return node;
}

function renderApp(parent, compiled, engine, decorate) {
  parent.replaceChildren(element('h1', compiled.title));
  const updates = [];
  const refresh = () => updates.forEach(update => update());
  for (const widget of compiled.widgets) {
    const box = element('div');
    box.className = 'widget';
    const {kind, expr, label, target, handler} = widget;
    let control;
    if (kind === 'input') {
      control = element('label', label);
      const field = element('input');
      field.type = 'text';
      field.addEventListener('input', () => {
        engine.state.set(target, field.value);
        refresh();
      });
      updates.push(() => {
        const value = String(engine.state.get(target));
        if (field.value !== value) field.value = value;
      });
      control.append(field);
    } else if (kind === 'divider') control = element('hr');
    else {
      control = element({heading:'h2', text:'p', button:'button'}[kind]);
      updates.push(() => { control.textContent = engine.value(expr); });
      if (kind === 'button') control.onclick = () => { engine.invoke(handler); refresh(); };
    }
    box.append(control);
    if (decorate) {
      if ('tabIndex' in control) control.tabIndex = -1;
      if (kind === 'input') control.lastChild.tabIndex = -1;
      decorate(box, widget);
    }
    parent.append(box);
  }
  refresh();
}

function decorate(box, widget) {
  box.classList.toggle('selected', selected === widget.id);
  box.tabIndex = 0;
  box.draggable = true;
  box.setAttribute('role', 'button');
  box.setAttribute('aria-label', 'Select ' + widget.id);
  const select = () => {
    selected = widget.id;
    for (const sibling of canvas.querySelectorAll('.selected')) sibling.classList.remove('selected');
    box.classList.add('selected');
    showInspector();
  };
  box.onclick = select;
  box.onkeydown = event => {
    if (event.key === 'Enter' || event.key === ' ') { event.preventDefault(); select(); }
  };
  box.ondragstart = event => {
    dragged = widget.id;
    event.dataTransfer.setData('text/plain', widget.id);
    event.dataTransfer.effectAllowed = 'move';
  };
  box.ondragend = () => { dragged = undefined; };
  box.ondragover = event => {
    if (!dragged || dragged === widget.id) return;
    event.preventDefault();
    box.classList.add('drag-target');
  };
  box.ondragleave = () => box.classList.remove('drag-target');
  box.ondrop = event => {
    event.preventDefault();
    box.classList.remove('drag-target');
    const from = program.widgets.findIndex(item => item.id === dragged);
    if (from >= 0) move(from, program.widgets.indexOf(widget));
    dragged = undefined;
  };
}

function sync() {
  if (mode === 'run') mode = 'design';
  try { localStorage.setItem(storageKey, source.value); } catch {}
  update();
}

function update() {
  el('design').setAttribute('aria-pressed', mode === 'design');
  el('run').setAttribute('aria-pressed', mode === 'run');
  try {
    program = PanelScript.compile(source.value);
    runtime = PanelScript.start(program);
    canvas.classList.toggle('design', mode === 'design');
    renderApp(canvas, program, runtime, mode === 'design' ? decorate : undefined);
    report(mode === 'design' ? 'Select a component to edit it. Drag components to reorder them.' : 'App running. Select Design to edit the canvas.');
  } catch (error) {
    program = undefined;
    canvas.replaceChildren(element('p', 'Fix the source error to update the canvas.'));
    report(error.message, true);
  }
  for (const button of el('palette').querySelectorAll('button')) button.disabled = !program || mode === 'run';
  el('export').disabled = !program;
  showInspector();
}

function commit(text, selection = selected) {
  try { PanelScript.compile(text); }
  catch (error) { report(error.message, true); return; }
  source.value = text;
  selected = selection;
  sync();
}

function move(from, to) {
  if (from === to || to < 0 || to >= program.widgets.length) return;
  const lines = source.value.split('\n');
  const reordered = program.widgets.map(widget => lines[widget.line]);
  const [moved] = reordered.splice(from, 1);
  reordered.splice(to, 0, moved);
  program.widgets.forEach((widget, index) => { lines[widget.line] = reordered[index]; });
  commit(lines.join('\n'), program.widgets[from].id);
}

function showInspector() {
  inspector.replaceChildren();
  if (mode !== 'design' || !program) return;
  const widget = program.widgets.find(item => item.id === selected);
  if (!widget) {
    inspector.append(element('small', 'Select a component on the canvas or add one from the toolbar.'));
    return;
  }
  const form = element('form');
  form.style.display = 'grid';
  form.style.gap = '10px';
  function field(label, value) {
    const row = element('label', label), input = element('input');
    input.value = value;
    row.append(input);
    form.append(row);
    return input;
  }
  const id = field('Component ID', widget.id);
  const label = widget.kind === 'input' ? field('Label', widget.label) : null;
  const expression = widget.expr ? field('Text expression', widget.raw.replace(widget.handler ? /\s*->\s*\w+$/ : /$^/, '')) : null;
  const target = widget.target ? field('State variable', widget.target) : null;
  const handler = widget.handler ? field('Click action', widget.handler) : null;
  const apply = element('button', 'Apply changes');
  apply.type = 'submit';
  form.append(apply);
  form.onsubmit = event => {
    event.preventDefault();
    const newId = id.value.trim();
    if (!/^[A-Za-z_]\w*$/.test(newId)) { report('Enter a valid component ID.', true); return; }
    if ([expression, target, handler].some(input => input && /[\r\n]/.test(input.value))) {
      report('Component properties must fit on one line.', true); return;
    }
    const parts = [widget.kind, newId];
    if (label) parts.push(JSON.stringify(label.value), '=>', target.value.trim());
    if (expression) parts.push(expression.value.trim());
    if (handler) parts.push('->', handler.value.trim());
    const lines = source.value.split('\n');
    lines[widget.line] = parts.join(' ');
    commit(lines.join('\n'), newId);
  };
  const actions = element('div');
  actions.className = 'tools';
  const index = program.widgets.indexOf(widget);
  for (const [caption, direction] of [['Move up', -1], ['Move down', 1]]) {
    const button = element('button', caption);
    button.disabled = !program.widgets[index + direction];
    button.onclick = () => move(index, index + direction);
    actions.append(button);
  }
  const remove = element('button', 'Remove');
  remove.onclick = () => {
    const lines = source.value.split('\n');
    lines.splice(widget.line, 1);
    selected = undefined;
    commit(lines.join('\n'));
  };
  actions.append(remove);
  if (expression) inspector.append(element('small', 'Use double quotes for literal text. State names can be used directly.'));
  inspector.append(form, actions);
}

function nextName(prefix, exists) {
  let number = 1;
  while (exists(prefix + number)) number++;
  return prefix + number;
}

for (const button of el('palette').querySelectorAll('button')) {
  button.onclick = () => {
    const kind = button.dataset.add;
    const id = nextName(kind, candidate => program.widgets.some(widget => widget.id === candidate));
    let addition = kind + ' ' + id;
    if (kind === 'input') {
      const target = nextName('field', candidate => program.state.has(candidate));
      addition = 'state ' + target + ' = ""\n' + addition + ' "New input" => ' + target;
    } else if (kind === 'button') {
      const target = nextName('clicks', candidate => program.state.has(candidate));
      const action = nextName('increment', candidate => program.actions.has(candidate));
      const result = nextName('clickTotal', candidate => program.widgets.some(widget => widget.id === candidate));
      addition = 'state ' + target + ' = 0\n' + addition + ' "Click me" -> ' + action
        + '\ntext ' + result + ' "Clicks: " + ' + target
        + '\n\naction ' + action + '\n  set ' + target + ' = ' + target + ' + 1\nend';
    } else if (kind !== 'divider') addition += ' "New ' + kind + '"';
    commit(source.value.trimEnd() + '\n\n' + addition + '\n', id);
  };
}

function download(filename, content, type) {
  const url = URL.createObjectURL(new Blob([content], {type}));
  const anchor = element('a');
  anchor.href = url;
  anchor.download = filename;
  anchor.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

function slug(title) { return title.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'app'; }

el('save').onclick = () => download(slug(program?.title ?? 'project') + '.panel', source.value, 'text/plain');
el('open').onclick = () => el('file').click();
el('file').onchange = async () => {
  const file = el('file').files[0];
  el('file').value = '';
  if (!file) return;
  try { source.value = await file.text(); selected = undefined; sync(); }
  catch (error) { report(error.message, true); }
};
el('export').onclick = () => {
  const css = document.querySelector('style').textContent;
  const engine = el('language').textContent;
  const serialized = JSON.stringify(source.value).replace(/</g, '\\u003c');
  const html = '<!doctype html><html lang="en"><meta charset="utf-8">'
    + '<meta name="viewport" content="width=device-width, initial-scale=1"><title>PanelScript app</title>'
    + '<style>' + css + '</style><main id="workspace"><article id="canvas"></article></main><script>'
    + engine + '\n' + element.toString() + '\n' + renderApp.toString()
    + '\nconst program = PanelScript.compile(' + serialized + '); document.title = program.title;'
    + '\nrenderApp(document.getElementById("canvas"), program, PanelScript.start(program));<'+ '/script></html>';
  download(slug(program.title) + '.html', html, 'text/html');
};

el('formatExample').onclick = () => {
  if (source.value === example || confirm('Replace the current source with the Scoreboard example?')) {
    source.value = example;
    selected = undefined;
    sync();
  }
};
el('run').onclick = () => { mode = 'run'; update(); };
el('design').onclick = () => { mode = 'design'; update(); };
source.addEventListener('input', sync);
try { source.value = localStorage.getItem(storageKey) ?? example; } catch { source.value = example; }
update();
