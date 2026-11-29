/* PanelScript interpreter. This file also works as a Node module. */
const PanelScript = (() => {
  const name = '[A-Za-z_][A-Za-z_0-9]*';
  const widgets = ['heading', 'text', 'input', 'button', 'divider'];
  const rank = {'==': 1, '!=': 1, '<': 2, '>': 2, '<=': 2, '>=': 2, '+': 3, '-': 3, '*': 4, '/': 4, '%': 4};

  function expression(source) {
    const tokens = [];
    const lexer = /\s+|"(?:[^"\\]|\\.)*"|\d+(?:\.\d+)?|[A-Za-z_]\w*|==|!=|<=|>=|[+*/%()<>-]/y;
    while (lexer.lastIndex < source.length) {
      const offset = lexer.lastIndex;
      const token = lexer.exec(source);
      if (!token) throw Error('Unexpected character at expression column ' + (offset + 1));
      if (token[0].trim()) tokens.push(token[0]);
    }
    let i = 0;
    function read(min = 1) {
      const token = tokens[i++];
      let node;
      if (token === '(') {
        node = read();
        if (tokens[i++] !== ')') throw Error('Expected )');
      } else if (token === '-') node = {neg: read(5)};
      else if (token?.startsWith('"')) node = {value: JSON.parse(token)};
      else if (/^\d/.test(token ?? '')) node = {value: Number(token)};
      else if (token === 'true' || token === 'false') node = {value: token === 'true'};
      else if (/^[A-Za-z_]/.test(token ?? '')) node = {ref: token};
      else throw Error('Expected a value');
      while (Object.hasOwn(rank, tokens[i]) && rank[tokens[i]] >= min) {
        const op = tokens[i++];
        node = {left: node, op, right: read(rank[op] + 1)};
      }
      return node;
    }
    const result = read();
    if (i !== tokens.length) throw Error('Unexpected token ' + tokens[i]);
    return result;
  }

  function compile(source) {
    const program = {title: 'Untitled app', state: new Map(), actions: new Map(), widgets: []};
    const ids = new Set();
    let action, hasTitle = false;
    const fail = (line, message) => { throw Error('Line ' + (line + 1) + ' · ' + message); };
    source.split(/\r?\n/).forEach((raw, line) => {
      const value = raw.trim();
      if (!value || value.startsWith('#')) return;
      try {
        let m;
        if (action) {
          if (value === 'end') { action = undefined; return; }
          m = value.match(new RegExp('^set (' + name + ')\\s*=\\s*(.+)$'));
          if (!m) throw Error('Expected set or end');
          action.push({target: m[1], expr: expression(m[2]), line});
        } else if ((m = value.match(/^app\s+("(?:[^"\\]|\\.)*")$/))) {
          if (hasTitle) throw Error('App title already declared');
          program.title = JSON.parse(m[1]);
          hasTitle = true;
        } else if ((m = value.match(new RegExp('^state (' + name + ')\\s*=\\s*(.+)$')))) {
          if (program.state.has(m[1])) throw Error('Duplicate state ' + m[1]);
          if (['true','false'].includes(m[1])) throw Error('Reserved state name ' + m[1]);
          program.state.set(m[1], {expr: expression(m[2]), line});
        } else if ((m = value.match(new RegExp('^action (' + name + ')$')))) {
          if (program.actions.has(m[1])) throw Error('Duplicate action ' + m[1]);
          action = [];
          program.actions.set(m[1], action);
        } else if ((m = value.match(new RegExp('^(' + widgets.join('|') + ') (' + name + ')(?:\\s+(.*))?$')))) {
          const [, kind, id, tail = ''] = m;
          if (ids.has(id)) throw Error('Duplicate component ID ' + id);
          ids.add(id);
          const widget = {kind, id, line, raw: tail};
          if (kind === 'input') {
            const binding = tail.match(new RegExp('^("(?:[^"\\\\]|\\\\.)*")\\s*=>\\s*(' + name + ')$'));
            if (!binding) throw Error('Expected "Input label" => stateName');
            widget.label = JSON.parse(binding[1]);
            widget.target = binding[2];
          } else if (kind === 'button') {
            const handler = tail.match(new RegExp('^(.+)\\s*->\\s*(' + name + ')$'));
            if (!handler) throw Error('Expected label expression -> actionName');
            widget.expr = expression(handler[1]);
            widget.handler = handler[2];
          } else if (kind !== 'divider') widget.expr = expression(tail);
          else if (tail) throw Error('Divider only accepts an ID');
          program.widgets.push(widget);
        } else throw Error('Unknown declaration');
      } catch (error) { fail(line, error.message); }
    });
    if (action) throw Error('Expected end to close the last action');
    function validate(node, scope, line) {
      if (!node) return;
      if (node.ref && !scope.has(node.ref)) fail(line, 'Unknown state ' + node.ref);
      for (const child of [node.neg, node.left, node.right]) validate(child, scope, line);
    }
    const prior = new Set();
    for (const [id, {expr, line}] of program.state) {
      validate(expr, prior, line);
      prior.add(id);
    }
    for (const statements of program.actions.values()) {
      for (const {target, expr, line} of statements) {
        if (!prior.has(target)) fail(line, 'Unknown state ' + target);
        validate(expr, prior, line);
      }
    }
    for (const {expr, target, handler, line} of program.widgets) {
      validate(expr, prior, line);
      if (target && !prior.has(target)) fail(line, 'Unknown state ' + target);
      if (handler && !program.actions.has(handler)) fail(line, 'Unknown action ' + handler);
    }
    return program;
  }

  function evaluate(node, state) {
    if (Object.hasOwn(node, 'value')) return node.value;
    if (node.ref) return state.get(node.ref);
    if (node.neg) return -Number(evaluate(node.neg, state));
    const a = evaluate(node.left, state), b = evaluate(node.right, state);
    switch (node.op) {
      case '+': return typeof a === 'string' || typeof b === 'string' ? String(a) + String(b) : Number(a) + Number(b);
      case '-': return Number(a) - Number(b);
      case '*': return Number(a) * Number(b);
      case '/': return Number(a) / Number(b);
      case '%': return Number(a) % Number(b);
      case '==': return a === b;
      case '!=': return a !== b;
      case '<': return a < b;
      case '>': return a > b;
      case '<=': return a <= b;
      case '>=': return a >= b;
    }
  }

  function start(program) {
    const state = new Map();
    for (const [id, {expr}] of program.state) state.set(id, evaluate(expr, state));
    return {
      state,
      value: expr => evaluate(expr, state),
      invoke(action) {
        for (const {target, expr} of program.actions.get(action)) state.set(target, evaluate(expr, state));
      }
    };
  }
  return {compile, start};
})();
if (typeof module !== 'undefined') module.exports = PanelScript;
