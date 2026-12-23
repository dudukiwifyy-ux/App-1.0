import React from 'react';

const S = { width: 24, height: 24, viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', strokeWidth: 1.7, strokeLinecap: 'round', strokeLinejoin: 'round' };

const icons = {
  dumbbell: (p) => (
    <svg {...S} {...p}><path d="M6.5 7v10M17.5 7v10M4 9v6M20 9v6M6.5 12h11"/><path d="M4 12h2.5M17.5 12H20"/></svg>
  ),
  barbell: (p) => (
    <svg {...S} {...p}><path d="M3 8v8M6 7v10M18 7v10M21 8v8M6 12h12"/></svg>
  ),
  machine: (p) => (
    <svg {...S} {...p}><rect x="5" y="4" width="14" height="16" rx="2"/><path d="M9 8h6M9 12h6M9 16h3"/><circle cx="16" cy="16" r="1.2"/></svg>
  ),
  cable: (p) => (
    <svg {...S} {...p}><rect x="3" y="3" width="4" height="4" rx="1"/><rect x="17" y="3" width="4" height="4" rx="1"/><path d="M5 7v4l4 3 6-6 2 2V7"/><circle cx="12" cy="16.5" r="2.5"/><path d="M12 19v2"/></svg>
  ),
  smith: (p) => (
    <svg {...S} {...p}><path d="M5 3v18M19 3v18M5 7h14M5 17h14"/><path d="M9 10h6v4H9z"/><path d="M12 10V7M12 14v3"/></svg>
  ),
  legpress: (p) => (
    <svg {...S} {...p}><path d="M4 18l6-8 6 2 4-6"/><path d="M7 20h10"/><path d="M14 12l2 6M9 10l-2 5"/><circle cx="17" cy="7" r="1.5"/></svg>
  ),
  treadmill: (p) => (
    <svg {...S} {...p}><path d="M4 17h13l2-7"/><path d="M7 17l-1 3M17 17l1 3"/><path d="M8 8l2 3 3-2 2 1"/><circle cx="10" cy="5" r="1.2"/><path d="M19 10V6"/></svg>
  ),
  bike: (p) => (
    <svg {...S} {...p}><circle cx="6.5" cy="15.5" r="3.5"/><circle cx="17.5" cy="15.5" r="3.5"/><path d="M6.5 15.5 9 9h3l2.5 4H17.5M9 9l-2.5 6.5M14.5 13 12 9"/><path d="M12 6h2"/></svg>
  ),
  elliptical: (p) => (
    <svg {...S} {...p}><path d="M5 18c2 0 3-1 4-3l2-4 3-1 3 2"/><circle cx="7" cy="18" r="2"/><circle cx="18" cy="12" r="2"/><path d="M11 11l1-4M14 7l2-2"/><circle cx="13" cy="5" r="1.1"/></svg>
  ),
  bodyweight: (p) => (
    <svg {...S} {...p}><circle cx="12" cy="5" r="2"/><path d="M12 7v6l-3 5M12 13l3 5M8 10l4 2 4-2"/></svg>
  ),
  kettlebell: (p) => (
    <svg {...S} {...p}><path d="M9 8a3 3 0 1 1 6 0"/><path d="M7 8h10l-1.5 9a2 2 0 0 1-2 1.7h-3A2 2 0 0 1 8.5 17L7 8z"/></svg>
  ),
  bands: (p) => (
    <svg {...S} {...p}><path d="M4 7c4 0 4 10 8 10s4-10 8-10"/><path d="M4 7h2M18 7h2M10 17h4"/></svg>
  ),
  cardio: (p) => (
    <svg {...S} {...p}><path d="M4 13h3l2-5 4 9 2-4h5"/><path d="M5 19h14"/></svg>
  ),
  bench: (p) => (
    <svg {...S} {...p}><path d="M4 10h16M7 10v3M17 10v3M6 18l1-5M18 18l-1-5M9 13h6"/></svg>
  ),
  pullup: (p) => (
    <svg {...S} {...p}><path d="M4 4h16M7 4v4M17 4v4M7 8h10"/><circle cx="12" cy="11" r="1.5"/><path d="M12 12.5V16l-2 3M12 16l2 3"/></svg>
  ),
};

export const EQUIPMENT_ICON_KEY = {
  barbell: 'barbell', dumbbells: 'dumbbell', machines: 'machine', cables: 'cable',
  kettlebell: 'kettlebell', bodyweight: 'bodyweight', pullupBar: 'pullup', bands: 'bands',
  bench: 'bench', smith: 'smith', legPress: 'legpress', treadmill: 'treadmill', bike: 'bike',
  elliptical: 'elliptical', stair: 'cardio', rower: 'cardio', cardio: 'cardio'
};

export function iconKeyForExercise(ex) {
  if (!ex) return 'dumbbell';
  const eq = ex.equipment || [];
  const name = (ex.name || '').toLowerCase();
  if (name.includes('smith')) return 'smith';
  if (name.includes('leg press') || name.includes('legpress')) return 'legpress';
  if (name.includes('esteira') || eq.includes('treadmill')) return 'treadmill';
  if (name.includes('bicicleta') || eq.includes('bike')) return 'bike';
  if (name.includes('el��pt') || name.includes('elipt') || eq.includes('elliptical')) return 'elliptical';
  if (name.includes('escada') || eq.includes('stair')) return 'cardio';
  if (name.includes('remada cardio') || name.includes('erg��metro') || eq.includes('rower')) return 'cardio';
  if (eq.includes('cables')) return 'cable';
  if (eq.includes('barbell')) return 'barbell';
  if (eq.includes('dumbbells')) return 'dumbbell';
  if (eq.includes('kettlebell')) return 'kettlebell';
  if (eq.includes('machines')) return 'machine';
  if (eq.includes('pullupBar')) return 'pullup';
  if (eq.includes('bands')) return 'bands';
  if (eq.includes('bodyweight')) return 'bodyweight';
  return 'dumbbell';
}

export default function EquipmentIcon({ exercise, equipment, size = 22, className = '', style = {} }) {
  const key = equipment ? (EQUIPMENT_ICON_KEY[equipment] || equipment) : iconKeyForExercise(exercise);
  const Icon = icons[key] || icons.dumbbell;
  return <span className={className} style={{display:'inline-flex', alignItems:'center', justifyContent:'center', lineHeight:0, ...style}} aria-hidden="true">{Icon({ width: size, height: size })}</span>;
}

export function EquipmentGlyph({ name, size=22 }) {
  const Icon = icons[name] || icons.dumbbell;
  return Icon({ width: size, height: size });
}
