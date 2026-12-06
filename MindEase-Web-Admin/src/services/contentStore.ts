import { ContentItem } from './contentSeedData';
import { fetchLiveContentItems } from './realDb';

const LISTENERS: Array<() => void> = [];
let memoryCache: ContentItem[] = [];
let loadState: 'loading' | 'loaded' | 'error' = 'loading';

const notify = () => LISTENERS.forEach((cb) => cb());

export const reloadContent = async (): Promise<void> => {
  loadState = 'loading';
  notify();
  try {
    memoryCache = await fetchLiveContentItems();
    loadState = 'loaded';
  } catch (error) {
    console.error('Unable to sync the wellness library from Supabase:', error);
    memoryCache = [];
    loadState = 'error';
  }
  notify();
};

void reloadContent();

export const loadContent = (): ContentItem[] => memoryCache;
export const getContentLoadState = () => loadState;

export const saveContent = (items: ContentItem[]) => {
  memoryCache = items;
  loadState = 'loaded';
  notify();
};

export const subscribeToContent = (listener: () => void) => {
  LISTENERS.push(listener);
  return () => {
    const idx = LISTENERS.indexOf(listener);
    if (idx >= 0) LISTENERS.splice(idx, 1);
  };
};
