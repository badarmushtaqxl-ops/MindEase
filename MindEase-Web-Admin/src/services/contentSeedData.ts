export interface ContentItem {
  id: string;
  title: string;
  type: 'music' | 'story' | 'video' | 'recitation' | 'exercise';
  language: 'English' | 'Urdu' | 'Roman Urdu' | 'Arabic';
  durationMinutes: number;
  url: string; // YouTube embed or audio streaming link
  thumbnail: string;
  tags: string[];
  targetStressLevel: ('Low' | 'Moderate' | 'High')[];
  description: string;
  isFavourite?: boolean;
  averageRatingDrop?: number; // Aggregate rating is supplied by the database RPC.
  isActive?: boolean;
}

