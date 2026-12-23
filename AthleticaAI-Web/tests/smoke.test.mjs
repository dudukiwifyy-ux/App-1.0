import test from 'node:test';
import assert from 'node:assert/strict';
import { formatClock, formatDecimal, todayWeekday } from '../src/utils/format.js';
import { buildSessionSetsFromHistory, getLastPerformance, getPersonalRecord } from '../src/utils/history.js';
import { generatePlan } from '../src/utils/generator.js';

const sampleProfile = {
  name: 'Teste', age: 25, heightCm: 175, weightKg: 75, sex: 'male',
  goal: 'hypertrophy', experience: 'beginner', trainingDaysPerWeek: 4, sessionDurationMin: 60,
  location: 'gym', equipment: ['barbell','dumbbells','machines','cables','bench','legPress','smith','bodyweight'],
  splitPreference: 'aiRecommended', limitations: '', priorityMuscles: ['chest'], avoidExercises: '', recoveryDays: [1]
};

test('formatClock formats mm:ss', () => {
  assert.equal(formatClock(0), '00:00');
  assert.equal(formatClock(65), '01:05');
});

test('formatDecimal uses pt-BR style number', () => {
  const v = formatDecimal(12.5, 1);
  assert.ok(v.includes('12'));
});

test('todayWeekday returns 1-7', () => {
  const d = todayWeekday();
  assert.ok(d >= 1 && d <= 7);
});

test('generatePlan creates weekly days and exercises', () => {
  const plan = generatePlan({ profile: sampleProfile, sessions: [] });
  assert.ok(plan);
  assert.equal(plan.days.length, 7);
  const trainingDays = plan.days.filter(d => !d.isRest);
  assert.equal(trainingDays.length, 4);
  assert.ok(trainingDays.every(d => d.exercises.length > 0));
  // should include chest priority sometimes by having chest exercise
  const all = trainingDays.flatMap(d => d.exercises);
  assert.ok(all.some(e => e.muscleKey === 'chest'));
  // each exercise has id and sets
  assert.ok(all.every(e => e.exerciseId && e.sets >= 2));
});

test('history reuses last used load (no auto increase)', () => {
  const sessions = [{
    id: 's1', date: '2026-04-01T10:00:00.000Z', title: 'Push', totalVolumeKg: 0, entries: [
      { exerciseId: 'supino_reto', name: 'Supino reto com barra', sets: [
        { setIndex: 1, reps: 10, weightKg: 40, completed: true },
        { setIndex: 2, reps: 8, weightKg: 40, completed: true },
      ] }
    ]
  }];
  const last = getLastPerformance(sessions, 'supino_reto');
  assert.ok(last);
  assert.equal(last.bestSet.weightKg, 40);
  const prefilled = buildSessionSetsFromHistory(sessions, 'supino_reto', 3, 10);
  assert.equal(prefilled.length, 3);
  assert.equal(prefilled[0].weightKg, 40); // reused, not increased
  assert.equal(prefilled[0].reps, 10);
  const pr = getPersonalRecord(sessions, 'supino_reto');
  assert.equal(pr.weightKg, 40);
});
