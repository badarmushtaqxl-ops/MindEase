/**
 * Module 3: Rule-based Scoring Configuration & Stress Detection Engine
 * 
 * Tunable thresholds and weights for university student stress scoring.
 * Allows easy tuning for Rehan's XAI (Explainable AI) module.
 */

export interface ScoringWeights {
  questionnaire: number; // 40%
  diary: number;         // 25%
  sleep: number;         // 15%
  screenTime: number;    // 10%
  steps: number;         // 10%
}

export const SCORING_CONFIG = {
  // Default component weights (must sum to 1.0)
  weights: {
    questionnaire: 0.40,
    diary: 0.25,
    sleep: 0.15,
    screenTime: 0.10,
    steps: 0.10,
  } as ScoringWeights,

  // Categorical thresholds (Under 35: Low, 35-65: Moderate, Over 65: High)
  thresholds: {
    lowMax: 34,
    moderateMin: 35,
    moderateMax: 65,
    highMin: 66,
  },

  // Interpolation boundaries for daily habits
  habits: {
    sleep: {
      criticalLowHours: 5.0,  // < 5.0h = 90 stress
      optimalHours: 7.5,      // 7.0 - 8.0h = 10 stress
      excessiveHours: 10.0,   // > 10.0h = slight stress increase (fatigue)
    },
    screenTime: {
      healthyHours: 2.5,      // < 2.5h = 10 stress
      excessiveHours: 8.0,    // > 8.0h = 90 stress
    },
    steps: {
      sedentaryCount: 2000,   // < 2000 steps = 90 stress
      activeCount: 10000,     // > 10000 steps = 10 stress
    }
  }
};

/**
 * Turns sleep hours into a 0-100 stress sub-score.
 * Sleep < 5 hours scores ~90.
 * 7 to 8 hours scores ~10.
 * Points in between are linearly interpolated.
 */
export function calculateSleepSubScore(hours: number): number {
  if (hours <= SCORING_CONFIG.habits.sleep.criticalLowHours) {
    return 90;
  }
  if (hours >= 7.0 && hours <= 8.0) {
    return 10;
  }
  if (hours > SCORING_CONFIG.habits.sleep.criticalLowHours && hours < 7.0) {
    // Interpolate between 5h (90) and 7h (10)
    const factor = (hours - 5.0) / (7.0 - 5.0);
    return Math.round(90 - factor * 80);
  }
  if (hours > 8.0 && hours <= 10.0) {
    // Slight fatigue increase: 10 to 30
    const factor = (hours - 8.0) / 2.0;
    return Math.round(10 + factor * 20);
  }
  // > 10 hours
  return 35;
}

/**
 * Turns screen time hours into a 0-100 stress sub-score.
 * < 2.5 hours = ~10 stress.
 * > 8 hours = ~90 stress.
 * Points in between are linearly interpolated.
 */
export function calculateScreenTimeSubScore(hours: number): number {
  if (hours <= SCORING_CONFIG.habits.screenTime.healthyHours) {
    return 10;
  }
  if (hours >= SCORING_CONFIG.habits.screenTime.excessiveHours) {
    return 90;
  }
  const factor = (hours - 2.5) / (8.0 - 2.5);
  return Math.round(10 + factor * 80);
}

/**
 * Turns physical step count into a 0-100 stress sub-score.
 * < 2,000 steps (sedentary) = ~90 stress.
 * > 10,000 steps (active) = ~10 stress.
 * Points in between are linearly interpolated.
 */
export function calculateStepsSubScore(steps: number): number {
  if (steps <= SCORING_CONFIG.habits.steps.sedentaryCount) {
    return 90;
  }
  if (steps >= SCORING_CONFIG.habits.steps.activeCount) {
    return 10;
  }
  const factor = (steps - 2000) / (10000 - 2000);
  return Math.round(90 - factor * 80);
}

export interface FactorSubScore {
  name: string;
  key: keyof ScoringWeights;
  value: number | string;
  subScore: number;
  originalWeight: number;
  effectiveWeight: number; // After dynamic redistribution
  skipped: boolean;
}

export interface CompoundStressResult {
  finalScore: number;
  category: 'Low' | 'Moderate' | 'High';
  subScores: Record<keyof ScoringWeights, FactorSubScore>;
  xaiExplanations: string[];
}

export function categoryFromScore(score: number): 'Low' | 'Moderate' | 'High' {
  if (score >= SCORING_CONFIG.thresholds.highMin) {
    return 'High';
  }
  if (score >= SCORING_CONFIG.thresholds.moderateMin) {
    return 'Moderate';
  }
  return 'Low';
}

/**
 * Dynamic Rule-based Stress Fusion Engine.
 * 
 * Combines only the scores that exist. If any habit or questionnaire is skipped,
 * its weight is dynamically redistributed across the available components so the total weight is always 100%.
 * Saves sub-scores for Rehan's XAI module.
 */
export function calculateCompoundStress(inputs: {
  sleepHours?: number | null;
  screenTimeHours?: number | null;
  stepCount?: number | null;
  questionnaireScore?: number | null;
  diarySentimentScore?: number | null;
}): CompoundStressResult {
  const activeItems: { key: keyof ScoringWeights; name: string; value: number | string; subScore: number; weight: number }[] = [];
  const allSubScores: Partial<Record<keyof ScoringWeights, FactorSubScore>> = {};

  // 1. Questionnaire Component (40%)
  if (inputs.questionnaireScore !== undefined && inputs.questionnaireScore !== null) {
    activeItems.push({
      key: 'questionnaire',
      name: 'Questionnaire (PSS)',
      value: `${inputs.questionnaireScore}/100`,
      subScore: Math.max(0, Math.min(100, inputs.questionnaireScore)),
      weight: SCORING_CONFIG.weights.questionnaire,
    });
  }

  // 2. Diary Sentiment Component (25%)
  if (inputs.diarySentimentScore !== undefined && inputs.diarySentimentScore !== null) {
    activeItems.push({
      key: 'diary',
      name: 'Journal Reflection',
      value: `${inputs.diarySentimentScore}/100`,
      subScore: Math.max(0, Math.min(100, inputs.diarySentimentScore)),
      weight: SCORING_CONFIG.weights.diary,
    });
  }

  // 3. Sleep Habit (15%)
  if (inputs.sleepHours !== undefined && inputs.sleepHours !== null) {
    const sleepScore = calculateSleepSubScore(inputs.sleepHours);
    activeItems.push({
      key: 'sleep',
      name: 'Sleep Regularity',
      value: `${inputs.sleepHours} hrs`,
      subScore: sleepScore,
      weight: SCORING_CONFIG.weights.sleep,
    });
  }

  // 4. Screen Time Habit (10%)
  if (inputs.screenTimeHours !== undefined && inputs.screenTimeHours !== null) {
    const screenScore = calculateScreenTimeSubScore(inputs.screenTimeHours);
    activeItems.push({
      key: 'screenTime',
      name: 'Digital Screen Time',
      value: `${inputs.screenTimeHours} hrs`,
      subScore: screenScore,
      weight: SCORING_CONFIG.weights.screenTime,
    });
  }

  // 5. Physical Steps Habit (10%)
  if (inputs.stepCount !== undefined && inputs.stepCount !== null) {
    const stepsScore = calculateStepsSubScore(inputs.stepCount);
    activeItems.push({
      key: 'steps',
      name: 'Physical Steps',
      value: `${inputs.stepCount.toLocaleString()} steps`,
      subScore: stepsScore,
      weight: SCORING_CONFIG.weights.steps,
    });
  }

  // If no items were entered at all, default to baseline
  if (activeItems.length === 0) {
    return {
      finalScore: 30,
      category: 'Low',
      subScores: {} as any,
      xaiExplanations: ['No active data points provided; baseline resting score assigned.'],
    };
  }

  // Calculate sum of active weights for dynamic redistribution
  const totalActiveWeight = activeItems.reduce((acc, item) => acc + item.weight, 0);

  let finalScoreSum = 0;
  const xaiExplanations: string[] = [];

  activeItems.forEach((item) => {
    // Re-normalize weight so total active weights equal 1.0 (100%)
    const effectiveWeight = item.weight / totalActiveWeight;
    const contribution = item.subScore * effectiveWeight;
    finalScoreSum += contribution;

    allSubScores[item.key] = {
      name: item.name,
      key: item.key,
      value: item.value,
      subScore: item.subScore,
      originalWeight: item.weight,
      effectiveWeight: Number((effectiveWeight * 100).toFixed(1)),
      skipped: false,
    };

    // XAI Explanation generation
    if (item.subScore >= 70) {
      xaiExplanations.push(`High stress detected in ${item.name} (${item.value}), contributing ${(effectiveWeight * 100).toFixed(0)}% to overall score.`);
    } else if (item.subScore <= 30) {
      xaiExplanations.push(`${item.name} (${item.value}) is in a healthy range, actively stabilizing your score.`);
    }
  });

  // Mark skipped items
  const allKeys: (keyof ScoringWeights)[] = ['questionnaire', 'diary', 'sleep', 'screenTime', 'steps'];
  allKeys.forEach((k) => {
    if (!allSubScores[k]) {
      allSubScores[k] = {
        name: k,
        key: k,
        value: 'Skipped',
        subScore: 0,
        originalWeight: SCORING_CONFIG.weights[k],
        effectiveWeight: 0,
        skipped: true,
      };
    }
  });

  const finalScore = Math.round(finalScoreSum);
  const category = categoryFromScore(finalScore);

  return {
    finalScore,
    category,
    subScores: allSubScores as Record<keyof ScoringWeights, FactorSubScore>,
    xaiExplanations: xaiExplanations.length > 0 ? xaiExplanations : ['Lifestyle indicators are evenly balanced.'],
  };
}
