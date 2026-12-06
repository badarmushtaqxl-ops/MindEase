/**
 * Module 3: Diary Reflection Sentiment Scorer (NLP)
 * 
 * Computes a 0 - 100 stress score based on sentiment lexicon analysis.
 * Higher scores indicate higher perceived academic / personal stress.
 * Note: Only the computed numerical score is saved; diary text remains
 * strictly private on the student's device to uphold privacy promises.
 */

const stressWords = [
  'exhausted', 'anxious', 'overwhelmed', 'deadline', 'fail', 'panic',
  'tired', 'worried', 'pressure', 'stressed', 'struggling', 'nervous',
  'depressed', 'sad', 'scared', 'fatigued', 'hopeless', 'burnout'
];

const calmWords = [
  'happy', 'calm', 'relaxed', 'good', 'proud', 'rested', 'fine',
  'enjoyed', 'peaceful', 'great', 'confident', 'relieved', 'optimistic',
  'hopeful', 'grateful', 'healthy', 'productive', 'content'
];

export function diaryStressScore(text: string): number {
  if (!text || text.trim().length === 0) return 50;
  const words = text.toLowerCase().split(/\W+/);
  const s = words.filter((w) => stressWords.includes(w)).length;
  const c = words.filter((w) => calmWords.includes(w)).length;
  if (s + c === 0) return 50;
  return Math.round((s / (s + c)) * 100);
}
