// The round gauge: a small roundabout that turns like the real one, the grip around it, the speed in the middle.
(() => {
  const { el } = Kit, dial = el('dial'), wheel = el('wheel');
  const COLOURS = ['#d8402f', '#f2b632', '#1c9a8f'];
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3, b = a + Math.PI / 3, p = document.createElementNS('http://www.w3.org/2000/svg', 'path');
    p.setAttribute('d', `M0 0L${74 * Math.cos(a)} ${74 * Math.sin(a)}A74 74 0 0 1 ${74 * Math.cos(b)} ${74 * Math.sin(b)}Z`);
    p.setAttribute('fill', COLOURS[i % 3]); p.setAttribute('stroke', '#f4ead3'); p.setAttribute('stroke-width', '2.5');
    wheel.append(p);
  }
  let on = false, speed = 0, angle = 0, last = 0;
  const frame = t => {
    if (!on) return;
    angle = (angle - speed * Math.min(0.1, (t - last) / 1000)) % 360; last = t; // seen from above it turns to the left
    wheel.setAttribute('transform', `rotate(${angle.toFixed(1)})`);
    requestAnimationFrame(frame);
  };
  Kit.on('ride', m => {
    dial.classList.toggle('on', m.on); dial.classList.toggle('free', !m.grip); dial.classList.remove('low', 'cling');
    if (m.words) { el('rpmWord').textContent = m.words.rpm; el('pointsWord').textContent = m.words.points; }
    if (m.on && !on) { on = true; speed = 0; el('points').textContent = '0'; el('grip').style.strokeDasharray = '100 100'; last = performance.now(); requestAnimationFrame(frame); }
    on = m.on;
  });
  Kit.on('gauge', m => {
    speed = m.turn;
    el('rpm').textContent = m.rpm; el('points').textContent = m.points;
    el('grip').style.strokeDasharray = `${m.grip} 100`;
    dial.classList.toggle('low', m.grip < 30); dial.classList.toggle('cling', m.cling);
  });
})();
