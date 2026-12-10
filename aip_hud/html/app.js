'use strict';

const RESOURCE = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'aip_hud';

const ICONS = {
    heart: '<path d="M19.5 12.6 12 20l-7.5-7.4A4.9 4.9 0 0 1 12 6.1a4.9 4.9 0 0 1 7.5 6.5z"/>',
    shield: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>',
    food: '<path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2"/><path d="M7 2v20"/><path d="M21 15V2a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3zm0 0v7"/>',
    drop: '<path d="M12 22a7 7 0 0 0 7-7c0-2-1-3.9-3-5.5S12.5 5.5 12 2.5c-.5 3-2 4.9-4 6.5S5 13 5 15a7 7 0 0 0 7 7z"/>',
    cash: '<rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="2.5"/><path d="M6 12h.01M18 12h.01"/>',
    fuel: '<path d="M3 22h12"/><path d="M4 9h10"/><path d="M14 22V4a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v18"/><path d="M14 13h2a2 2 0 0 1 2 2v2a2 2 0 0 0 4 0V9.8a2 2 0 0 0-.6-1.4L18 5"/>',
    wrench: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.8-3.8a6 6 0 0 1-7.9 7.9l-6.9 6.9a2.1 2.1 0 0 1-3-3l6.9-6.9a6 6 0 0 1 7.9-7.9l-3.8 3.8z"/>',
    belt: '<circle cx="12" cy="4.5" r="2.2"/><path d="M7 21v-7a5 5 0 0 1 10 0v7"/><path d="M8 10.5 16.5 20"/><rect x="12.2" y="14.6" width="3" height="2.2" rx=".5"/>',
};

const GAUGES = {
    health: { icon: 'heart', color: '#f05252' },
    armor: { icon: 'shield', color: '#3f83f8' },
    hunger: { icon: 'food', color: '#f59e0b' },
    thirst: { icon: 'drop', color: '#22d3ee' },
    fuel: { icon: 'fuel', color: '#facc15' },
    engine: { icon: 'wrench', color: '#a78bfa' },
};

const GROUPS = {
    status: ['health', 'armor', 'hunger', 'thirst'],
    vehicle: ['speed', 'fuel', 'engine', 'seatbelt'],
};

const VEHICLE_ELEMENTS = ['speed', 'fuel', 'engine', 'seatbelt'];

const ELEMENT_ORDER = ['health', 'armor', 'hunger', 'thirst', 'speed', 'fuel', 'engine', 'seatbelt'];

// Valeurs d'exemple affichées pendant l'édition
const SAMPLE = {
    health: 72, armor: 45, hunger: 60, thirst: 35,
    inVehicle: true, speed: 24.6, fuel: 68, engine: 83,
    belt: false, hasBelt: true, hasFuel: true, hasEngine: true,
};

const state = {
    defaults: null,
    settings: null,
    backup: null,
    strings: {},
    lang: 'fr',
    visible: false,
    editing: false,
    data: { health: 100, armor: 0, hunger: 100, thirst: 100, inVehicle: false },
};

const hud = document.getElementById('hud');
const panel = document.getElementById('panel');
const backdrop = document.getElementById('backdrop');

// ---------- Outils ----------

function t(key) {
    return state.strings[key] || key;
}

function clone(value) {
    return JSON.parse(JSON.stringify(value));
}

// Garde seulement les clés connues, avec le bon type (protège contre de vieux réglages)
function merge(defaults, saved) {
    if (saved === null || typeof saved !== 'object' || Array.isArray(saved)) return clone(defaults);
    const out = {};
    for (const key of Object.keys(defaults)) {
        const def = defaults[key];
        const val = saved[key];
        if (def !== null && typeof def === 'object') {
            out[key] = merge(def, val);
        } else if (typeof val === typeof def) {
            out[key] = val;
        } else {
            out[key] = def;
        }
    }
    return out;
}

function clamp(value, min, max) {
    return Math.min(max, Math.max(min, value));
}

function sanitize(s) {
    s.scale = clamp(Number(s.scale) || 1, 0.6, 1.6);
    s.opacity = clamp(Number(s.opacity) || 1, 0.3, 1);
    if (!['circles', 'bars'].includes(s.style)) s.style = 'circles';
    if (!['color', 'mono'].includes(s.colors)) s.colors = 'color';
    if (!['kmh', 'mph'].includes(s.speedUnit)) s.speedUnit = 'kmh';
    if (!['always', 'vehicle'].includes(s.minimap)) s.minimap = 'always';
    for (const g of Object.values(s.groups)) {
        g.x = clamp(Number(g.x) || 0, 0, 99);
        g.y = clamp(Number(g.y) || 0, 0, 99);
        if ('dir' in g && !['row', 'column'].includes(g.dir)) g.dir = 'row';
    }
    return s;
}

function post(name, body) {
    return fetch(`https://${RESOURCE}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(body || {}),
    }).catch(() => {});
}

function icon(name) {
    return `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${ICONS[name]}</svg>`;
}

function formatMoney(amount) {
    const locale = state.lang === 'fr' ? 'fr-FR' : 'en-US';
    return '$' + new Intl.NumberFormat(locale).format(amount);
}

// ---------- Construction du HUD ----------

function makeElement(id) {
    const el = document.createElement('div');
    el.dataset.id = id;

    if (GAUGES[id]) {
        el.className = 'el gauge';
        el.style.setProperty('--c', GAUGES[id].color);
        if (state.settings.style === 'circles') {
            el.innerHTML =
                '<svg class="ring" viewBox="0 0 36 36">' +
                '<circle class="track" cx="18" cy="18" r="15.9"/>' +
                '<circle class="fill" cx="18" cy="18" r="15.9" pathLength="100" stroke-dasharray="100 100"/>' +
                '</svg>' +
                `<div class="ico">${icon(GAUGES[id].icon)}</div>`;
        } else {
            el.innerHTML = `<div class="ico">${icon(GAUGES[id].icon)}</div><div class="bar"><div class="barfill"></div></div>`;
        }
    } else if (id === 'cash') {
        el.className = 'el cash';
        el.innerHTML = `<div class="ico">${icon('cash')}</div><span class="val"></span>`;
    } else if (id === 'speed') {
        el.className = 'el speed';
        el.innerHTML = '<span class="val">0</span><span class="unit"></span>';
    } else if (id === 'seatbelt') {
        el.className = 'el belt';
        el.innerHTML = `<div class="ico">${icon('belt')}</div>`;
    }
    return el;
}

function build() {
    const s = state.settings;
    if (!s) return;

    hud.innerHTML = '';
    hud.className = `style-${s.style} colors-${s.colors}` + (state.editing ? ' editing' : '');
    hud.style.setProperty('--s', s.scale);
    hud.style.opacity = s.opacity;

    for (const [group, ids] of Object.entries(GROUPS)) {
        const conf = s.groups[group];
        const box = document.createElement('div');
        box.className = 'group' + (conf.dir === 'column' ? ' dir-column' : '');
        box.dataset.group = group;
        box.style.left = conf.x + 'vw';
        box.style.top = conf.y + 'vh';

        const tag = document.createElement('div');
        tag.className = 'tag';
        tag.textContent = t('group_' + group);
        box.appendChild(tag);

        for (const id of ids) box.appendChild(makeElement(id));
        hud.appendChild(box);
    }

    render();
}

// ---------- Affichage des valeurs ----------

function isShown(id, d) {
    const s = state.settings;
    if (!s.show[id]) return false;
    if (VEHICLE_ELEMENTS.includes(id) && !d.inVehicle) return false;
    if (id === 'fuel' && !d.hasFuel) return false;
    if (id === 'engine' && !d.hasEngine) return false;
    if (id === 'seatbelt' && !d.hasBelt) return false;

    if (s.autoHide && !state.editing) {
        if (id === 'health' && d.health >= 99) return false;
        if (id === 'armor' && d.armor <= 0) return false;
        if ((id === 'hunger' || id === 'thirst') && d[id] >= 90) return false;
    }
    return true;
}

function render() {
    const s = state.settings;
    if (!s) return;
    const d = state.editing ? SAMPLE : state.data;

    hud.classList.toggle('hidden', !(state.visible || state.editing));

    for (const box of hud.querySelectorAll('.group')) {
        let anyShown = false;

        for (const el of box.querySelectorAll('.el')) {
            const id = el.dataset.id;
            const shown = isShown(id, d);
            el.classList.toggle('off', !shown);
            if (!shown) continue;
            anyShown = true;

            if (GAUGES[id]) {
                const pct = clamp(Math.round(Number(d[id]) || 0), 0, 100);
                const fill = el.querySelector('.fill');
                const barfill = el.querySelector('.barfill');
                if (fill) fill.setAttribute('stroke-dasharray', `${pct} 100`);
                if (barfill) barfill.style.width = pct + '%';
                el.classList.toggle('low', id !== 'armor' && pct <= 20);
            } else if (id === 'cash') {
                el.querySelector('.val').textContent = formatMoney(Number(d.cash) || 0);
            } else if (id === 'speed') {
                const ms = Number(d.speed) || 0;
                const value = s.speedUnit === 'mph' ? ms * 2.236936 : ms * 3.6;
                el.querySelector('.val').textContent = Math.round(value);
                el.querySelector('.unit').textContent = s.speedUnit === 'mph' ? 'mph' : 'km/h';
            } else if (id === 'seatbelt') {
                el.classList.toggle('on', !!d.belt);
            }
        }

        box.classList.toggle('empty', !anyShown);
    }
}

// ---------- Déplacement des blocs ----------

let drag = null;

hud.addEventListener('pointerdown', (e) => {
    if (!state.editing || e.button !== 0) return;
    const box = e.target.closest('.group');
    if (!box) return;
    const rect = box.getBoundingClientRect();
    drag = { box, group: box.dataset.group, dx: e.clientX - rect.left, dy: e.clientY - rect.top };
    box.classList.add('dragging');
    box.setPointerCapture(e.pointerId);
    e.preventDefault();
});

hud.addEventListener('pointermove', (e) => {
    if (!drag) return;
    const rect = drag.box.getBoundingClientRect();
    const maxX = window.innerWidth - rect.width;
    const maxY = window.innerHeight - rect.height;
    const px = clamp(e.clientX - drag.dx, 0, Math.max(0, maxX));
    const py = clamp(e.clientY - drag.dy, 0, Math.max(0, maxY));
    const x = Math.round((px / window.innerWidth) * 1000) / 10;
    const y = Math.round((py / window.innerHeight) * 1000) / 10;
    drag.box.style.left = x + 'vw';
    drag.box.style.top = y + 'vh';
    state.settings.groups[drag.group].x = x;
    state.settings.groups[drag.group].y = y;
});

function endDrag() {
    if (!drag) return;
    drag.box.classList.remove('dragging');
    drag = null;
}

hud.addEventListener('pointerup', endDrag);
hud.addEventListener('pointercancel', endDrag);

// ---------- Panneau de réglages ----------

function segmented(key, options, getter, setter) {
    const wrap = document.createElement('div');
    wrap.className = 'seg';
    for (const [value, label] of options) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.textContent = label;
        btn.classList.toggle('active', getter() === value);
        btn.addEventListener('click', () => {
            setter(value);
            build();
            buildPanel();
        });
        wrap.appendChild(btn);
    }
    return wrap;
}

function row(label, control) {
    const div = document.createElement('div');
    div.className = 'row';
    const span = document.createElement('span');
    span.textContent = label;
    div.appendChild(span);
    div.appendChild(control);
    return div;
}

function range(min, max, step, getter, setter) {
    const input = document.createElement('input');
    input.type = 'range';
    input.min = min;
    input.max = max;
    input.step = step;
    input.value = getter();
    input.addEventListener('input', () => {
        setter(Number(input.value));
        build();
    });
    return input;
}

function sectionTitle(text) {
    const div = document.createElement('div');
    div.className = 'section-title';
    div.textContent = text;
    return div;
}

function buildPanel() {
    const s = state.settings;
    const scrollTop = panel.querySelector('.body') ? panel.scrollTop : 0;
    panel.innerHTML = '';

    const head = document.createElement('div');
    head.className = 'head';
    head.innerHTML = `<h1></h1><div class="hint"></div>`;
    head.querySelector('h1').textContent = t('ui_title');
    head.querySelector('.hint').textContent = t('ui_hint');
    panel.appendChild(head);
    enablePanelDrag(head);

    const body = document.createElement('div');
    body.className = 'body';

    body.appendChild(sectionTitle(t('ui_elements')));
    const checks = document.createElement('div');
    checks.className = 'checks';
    for (const id of ELEMENT_ORDER) {
        if (!(id in s.show)) continue;
        const label = document.createElement('label');
        label.className = 'check';
        const box = document.createElement('input');
        box.type = 'checkbox';
        box.checked = !!s.show[id];
        box.addEventListener('change', () => {
            s.show[id] = box.checked;
            render();
        });
        const span = document.createElement('span');
        span.textContent = t('el_' + id);
        label.appendChild(box);
        label.appendChild(span);
        checks.appendChild(label);
    }
    body.appendChild(checks);

    body.appendChild(sectionTitle(t('ui_style')));
    body.appendChild(row(t('ui_style'), segmented('style',
        [['circles', t('style_circles')], ['bars', t('style_bars')]],
        () => s.style, (v) => { s.style = v; })));
    body.appendChild(row(t('ui_colors'), segmented('colors',
        [['color', t('colors_color')], ['mono', t('colors_mono')]],
        () => s.colors, (v) => { s.colors = v; })));
    body.appendChild(row(t('ui_scale'), range(0.6, 1.6, 0.05, () => s.scale, (v) => { s.scale = v; })));
    body.appendChild(row(t('ui_opacity'), range(0.3, 1, 0.05, () => s.opacity, (v) => { s.opacity = v; })));
    body.appendChild(row(t('ui_status_dir'), segmented('statusDir',
        [['row', t('dir_row')], ['column', t('dir_column')]],
        () => s.groups.status.dir, (v) => { s.groups.status.dir = v; })));
    body.appendChild(row(t('ui_vehicle_dir'), segmented('vehicleDir',
        [['row', t('dir_row')], ['column', t('dir_column')]],
        () => s.groups.vehicle.dir, (v) => { s.groups.vehicle.dir = v; })));

    body.appendChild(sectionTitle(t('ui_display')));
    body.appendChild(row(t('ui_speed_unit'), segmented('speedUnit',
        [['kmh', 'km/h'], ['mph', 'mph']],
        () => s.speedUnit, (v) => { s.speedUnit = v; })));
    body.appendChild(row(t('ui_minimap'), segmented('minimap',
        [['always', t('minimap_always')], ['vehicle', t('minimap_vehicle')]],
        () => s.minimap, (v) => { s.minimap = v; })));

    const autoLabel = document.createElement('label');
    autoLabel.className = 'check';
    const autoBox = document.createElement('input');
    autoBox.type = 'checkbox';
    autoBox.checked = !!s.autoHide;
    autoBox.addEventListener('change', () => {
        s.autoHide = autoBox.checked;
        render();
    });
    const autoSpan = document.createElement('span');
    autoSpan.textContent = t('ui_autohide');
    autoLabel.appendChild(autoBox);
    autoLabel.appendChild(autoSpan);
    body.appendChild(autoLabel);

    panel.appendChild(body);

    const foot = document.createElement('div');
    foot.className = 'foot';
    const btnReset = document.createElement('button');
    btnReset.textContent = t('ui_reset');
    btnReset.addEventListener('click', resetToDefaults);
    const btnCancel = document.createElement('button');
    btnCancel.textContent = t('ui_cancel');
    btnCancel.addEventListener('click', cancelEdit);
    const btnSave = document.createElement('button');
    btnSave.className = 'primary';
    btnSave.textContent = t('ui_save');
    btnSave.addEventListener('click', saveEdit);
    foot.appendChild(btnReset);
    foot.appendChild(btnCancel);
    foot.appendChild(btnSave);
    panel.appendChild(foot);

    panel.scrollTop = scrollTop;
}

let panelPos = null;

function enablePanelDrag(handle) {
    handle.addEventListener('pointerdown', (e) => {
        if (e.button !== 0) return;
        const rect = panel.getBoundingClientRect();
        const dx = e.clientX - rect.left;
        const dy = e.clientY - rect.top;
        handle.setPointerCapture(e.pointerId);

        const move = (ev) => {
            const x = clamp(ev.clientX - dx, 0, window.innerWidth - rect.width);
            const y = clamp(ev.clientY - dy, 0, window.innerHeight - 40);
            panelPos = { x, y };
            applyPanelPos();
        };
        const up = () => {
            handle.removeEventListener('pointermove', move);
            handle.removeEventListener('pointerup', up);
        };
        handle.addEventListener('pointermove', move);
        handle.addEventListener('pointerup', up);
    });
}

function applyPanelPos() {
    if (!panelPos) {
        panel.style.left = '';
        panel.style.top = '';
        panel.style.transform = '';
        return;
    }
    panel.style.left = panelPos.x + 'px';
    panel.style.top = panelPos.y + 'px';
    panel.style.transform = 'none';
}

// ---------- Mode édition ----------

function startEdit() {
    if (!state.settings) return;
    state.backup = clone(state.settings);
    state.editing = true;
    backdrop.classList.remove('hidden');
    panel.classList.remove('hidden');
    applyPanelPos();
    build();
    buildPanel();
}

function stopEdit() {
    endDrag();
    state.editing = false;
    backdrop.classList.add('hidden');
    panel.classList.add('hidden');
    build();
}

function saveEdit() {
    sanitize(state.settings);
    stopEdit();
    post('save', { settings: state.settings });
}

function cancelEdit() {
    if (state.backup) state.settings = state.backup;
    stopEdit();
    post('close');
}

function resetToDefaults() {
    state.settings = clone(state.defaults);
    build();
    buildPanel();
}

document.addEventListener('keydown', (e) => {
    if (state.editing && e.key === 'Escape') cancelEdit();
});

// ---------- Messages du jeu ----------

window.addEventListener('message', (event) => {
    const msg = event.data;
    if (!msg || !msg.action) return;

    switch (msg.action) {
        case 'init':
            state.defaults = msg.defaults;
            state.strings = msg.strings || {};
            state.lang = msg.lang || 'en';
            document.documentElement.lang = state.lang;
            state.settings = sanitize(merge(state.defaults, msg.saved));
            if (state.editing) stopEdit();
            build();
            break;
        case 'update':
            state.data = msg.data || state.data;
            if (!state.editing) render();
            break;
        case 'visible':
            state.visible = !!msg.value;
            render();
            break;
        case 'edit':
            startEdit();
            break;
    }
});

window.addEventListener('load', () => post('ready'));
