-- M6 content library: short in-app exercises and tips in English, Urdu and
-- Roman Urdu, plus calming videos, Quran recitation and music from official
-- channels and official health pages (NHS, WHO). DRAFT TEXT — both members
-- check the Urdu and Roman Urdu before the demo. All texts are our own words;
-- every link is listed in docs/CONTENT-SOURCES.md ("to be checked by Rehan").
-- Thumbnails are drawn by scripts/content_thumbnails.py (our own pictures).
-- Types follow Umayya's content library (exercise, article, …); the breathing
-- item opens her 4-7-8 breathing screen (app_route).
-- Safe to run again: rows are matched by slug.

insert into app.content_items
  (slug, type, title, description, body, app_route, duration_minutes, tags, target_levels, topics)
values
('breathing-478', 'exercise',
 '{"en": "4-7-8 breathing", "ur": "4-7-8 سانس کی مشق", "ur_latn": "4-7-8 saans ki mashq"}',
 '{"en": "Breathe in for 4, hold for 7, breathe out for 8. Four rounds.",
   "ur": "4 تک سانس اندر، 7 تک روکیں، 8 تک باہر۔ چار بار۔",
   "ur_latn": "4 tak saans andar, 7 tak rokein, 8 tak bahar. Chaar baar."}',
 '{}', 'breathing-478', 3, '{breathing,calm}', '{low,moderate,high}', '{}'),

('box-breathing', 'exercise',
 '{"en": "Box breathing", "ur": "چوکور سانس", "ur_latn": "Box breathing"}',
 '{"en": "Four equal steps to slow down.", "ur": "رفتار کم کرنے کے چار برابر قدم۔",
   "ur_latn": "Raftaar kam karne ke chaar barabar qadam."}',
 '{"en": "1. Breathe in for 4.\n2. Hold for 4.\n3. Breathe out for 4.\n4. Hold for 4. Repeat 4 times.",
   "ur": "1۔ 4 تک سانس اندر لیں۔\n2۔ 4 تک روکیں۔\n3۔ 4 تک باہر نکالیں۔\n4۔ 4 تک روکیں۔ چار بار دہرائیں۔",
   "ur_latn": "1. 4 tak saans andar lein.\n2. 4 tak rokein.\n3. 4 tak bahar nikalein.\n4. 4 tak rokein. Chaar baar dohrayein."}',
 null, 3, '{breathing,calm}', '{moderate,high}', '{}'),

('grounding-54321', 'exercise',
 '{"en": "5-4-3-2-1 grounding", "ur": "5-4-3-2-1 توجہ کی مشق", "ur_latn": "5-4-3-2-1 tawajjo ki mashq"}',
 '{"en": "Bring your mind back to the room you are in.", "ur": "اپنا دھیان اسی کمرے میں واپس لائیں۔",
   "ur_latn": "Apna dhyan isi kamre mein wapas layein."}',
 '{"en": "Name 5 things you see, 4 you can touch, 3 you hear, 2 you smell and 1 you taste.",
   "ur": "5 چیزیں جو نظر آئیں، 4 جنہیں چھو سکیں، 3 آوازیں، 2 خوشبوئیں اور 1 ذائقہ بتائیں۔",
   "ur_latn": "5 cheezein jo nazar aayein, 4 jinhein chhu sakein, 3 awazein, 2 khushbuein aur 1 zaiqa batayein."}',
 null, 4, '{calm,grounding}', '{high}', '{loneliness,health}'),

('pomodoro-study', 'article',
 '{"en": "Study in 25-minute blocks", "ur": "25 منٹ کے حصوں میں پڑھائی", "ur_latn": "25 minute ke hisson mein parhai"}',
 '{"en": "A simple way to start when the syllabus feels too big.",
   "ur": "جب نصاب بہت بڑا لگے تو شروع کرنے کا آسان طریقہ۔",
   "ur_latn": "Jab syllabus bohot bara lage to shuru karne ka aasan tareeqa."}',
 '{"en": "1. Pick ONE topic.\n2. Study for 25 minutes, phone away.\n3. Take a 5-minute break.\n4. After 4 blocks, take 20 minutes off.",
   "ur": "1۔ ایک موضوع چنیں۔\n2۔ 25 منٹ پڑھیں، فون دور رکھیں۔\n3۔ 5 منٹ کا وقفہ لیں۔\n4۔ 4 حصوں کے بعد 20 منٹ آرام کریں۔",
   "ur_latn": "1. Ek topic chunein.\n2. 25 minute parhein, phone door rakhein.\n3. 5 minute ka break lein.\n4. 4 hisson ke baad 20 minute aaram karein."}',
 null, 5, '{study,planning}', '{moderate,high}', '{studies,assignments}'),

('exam-night-plan', 'article',
 '{"en": "The night before an exam", "ur": "امتحان سے پہلے کی رات", "ur_latn": "Imtihan se pehle ki raat"}',
 '{"en": "Revise less, sleep more.", "ur": "کم دہرائیں، زیادہ سوئیں۔", "ur_latn": "Kam dohrayein, zyada soyein."}',
 '{"en": "1. Go over your short notes only.\n2. Pack what you need for tomorrow.\n3. Stop studying 1 hour before bed.\n4. Aim for 7 hours of sleep.",
   "ur": "1۔ صرف مختصر نوٹس دیکھیں۔\n2۔ کل کی ضرورت کی چیزیں رکھ لیں۔\n3۔ سونے سے 1 گھنٹہ پہلے پڑھائی بند کریں۔\n4۔ 7 گھنٹے نیند کی کوشش کریں۔",
   "ur_latn": "1. Sirf short notes dekhein.\n2. Kal ki zaroorat ki cheezein rakh lein.\n3. Sone se 1 ghanta pehle parhai band karein.\n4. 7 ghante neend ki koshish karein."}',
 null, 3, '{exams,sleep}', '{moderate,high}', '{studies,sleep}'),

('sleep-wind-down', 'article',
 '{"en": "A 20-minute wind-down", "ur": "سونے سے پہلے 20 منٹ", "ur_latn": "Sone se pehle 20 minute"}',
 '{"en": "Help your body get ready for sleep.", "ur": "جسم کو نیند کے لیے تیار کریں۔",
   "ur_latn": "Jism ko neend ke liye tayyar karein."}',
 '{"en": "1. Put the phone away.\n2. Dim the lights.\n3. Write tomorrow''s 3 tasks on paper.\n4. Slow breathing in bed.",
   "ur": "1۔ فون رکھ دیں۔\n2۔ روشنی کم کریں۔\n3۔ کل کے 3 کام کاغذ پر لکھیں۔\n4۔ بستر پر آہستہ سانس لیں۔",
   "ur_latn": "1. Phone rakh dein.\n2. Roshni kam karein.\n3. Kal ke 3 kaam kaghaz par likhein.\n4. Bistar par aahista saans lein."}',
 null, 5, '{sleep}', '{low,moderate,high}', '{sleep}'),

('short-walk', 'exercise',
 '{"en": "A 10-minute walk", "ur": "10 منٹ کی چہل قدمی", "ur_latn": "10 minute ki chehal qadmi"}',
 '{"en": "Move a little; it often clears the head.", "ur": "تھوڑا چلیں؛ اکثر ذہن ہلکا ہو جاتا ہے۔",
   "ur_latn": "Thora chalein; aksar zehan halka ho jata hai."}',
 '{"en": "Walk at an easy pace for 10 minutes, outside if you can. Notice 3 things around you.",
   "ur": "10 منٹ آرام سے چلیں، ہو سکے تو باہر۔ اپنے ارد گرد 3 چیزوں پر غور کریں۔",
   "ur_latn": "10 minute aaram se chalein, ho sake to bahar. Apne ird gird 3 cheezon par ghaur karein."}',
 null, 10, '{movement}', '{low,moderate}', '{health,work}'),

('talk-to-someone', 'article',
 '{"en": "Reaching out to someone", "ur": "کسی سے بات کرنا", "ur_latn": "Kisi se baat karna"}',
 '{"en": "You do not have to carry it alone.", "ur": "آپ کو یہ اکیلے نہیں اٹھانا۔",
   "ur_latn": "Aap ko yeh akele nahi uthana."}',
 '{"en": "1. Think of one person you trust.\n2. Send a short message: \"Can we talk for 10 minutes?\"\n3. A university counsellor is also there for you.",
   "ur": "1۔ ایک قابل اعتماد شخص کے بارے میں سوچیں۔\n2۔ مختصر پیغام بھیجیں: \"کیا ہم 10 منٹ بات کر سکتے ہیں؟\"\n3۔ یونیورسٹی کاؤنسلر بھی آپ کے لیے موجود ہے۔",
   "ur_latn": "1. Ek qabil-e-aitmaad shakhs ke baare mein sochein.\n2. Chhota message bhejein: \"Kya hum 10 minute baat kar sakte hain?\"\n3. University counsellor bhi aap ke liye maujood hai."}',
 null, 3, '{support}', '{moderate,high}', '{loneliness,relationships,family}'),

('money-worry-steps', 'article',
 '{"en": "When money is tight", "ur": "جب پیسوں کی تنگی ہو", "ur_latn": "Jab paison ki tangi ho"}',
 '{"en": "Small steps that make money worries smaller.", "ur": "چھوٹے قدم جو پیسوں کی فکر کم کریں۔",
   "ur_latn": "Chhote qadam jo paison ki fikar kam karein."}',
 '{"en": "1. Write down what you must pay and when.\n2. Ask the finance office about instalments or scholarships.\n3. Talk to family early, not at the last day.",
   "ur": "1۔ لکھیں کیا اور کب ادا کرنا ہے۔\n2۔ فنانس آفس سے قسطوں یا اسکالرشپ کا پوچھیں۔\n3۔ گھر والوں سے پہلے بات کریں، آخری دن نہیں۔",
   "ur_latn": "1. Likhein kya aur kab ada karna hai.\n2. Finance office se qiston ya scholarship ka poochein.\n3. Ghar walon se pehle baat karein, aakhri din nahi."}',
 null, 4, '{money,planning}', '{moderate,high}', '{money}'),

('caring-break', 'article',
 '{"en": "Caring for others, and yourself", "ur": "دوسروں کی دیکھ بھال، اور اپنی بھی", "ur_latn": "Doosron ki dekh bhaal, aur apni bhi"}',
 '{"en": "Short breaks when you look after family or work long hours.",
   "ur": "گھر والوں کی دیکھ بھال یا لمبے کام کے دوران مختصر وقفے۔",
   "ur_latn": "Ghar walon ki dekh bhaal ya lambe kaam ke dauran mukhtasar waqfe."}',
 '{"en": "1. Take 5 minutes for yourself every 2 hours.\n2. Share one task with someone else.\n3. Eat and drink water on time.",
   "ur": "1۔ ہر 2 گھنٹے بعد 5 منٹ اپنے لیے نکالیں۔\n2۔ ایک کام کسی اور کے ساتھ بانٹیں۔\n3۔ وقت پر کھانا اور پانی۔",
   "ur_latn": "1. Har 2 ghante baad 5 minute apne liye nikalein.\n2. Ek kaam kisi aur ke saath baantein.\n3. Waqt par khana aur paani."}',
 null, 3, '{rest}', '{moderate,high}', '{caregiving,work,family}'),

('three-good-things', 'exercise',
 '{"en": "Three good things", "ur": "تین اچھی باتیں", "ur_latn": "Teen achi baatein"}',
 '{"en": "End the day by noticing what went well.", "ur": "دن کے آخر میں دیکھیں کیا اچھا ہوا۔",
   "ur_latn": "Din ke aakhir mein dekhein kya acha hua."}',
 '{"en": "Write three small things that went well today and why.",
   "ur": "آج کی تین چھوٹی اچھی باتیں اور ان کی وجہ لکھیں۔",
   "ur_latn": "Aaj ki teen chhoti achi baatein aur un ki wajah likhein."}',
 null, 3, '{positive}', '{low,moderate}', '{}'),

('future-one-step', 'article',
 '{"en": "Worried about the future?", "ur": "مستقبل کی فکر؟", "ur_latn": "Mustaqbil ki fikar?"}',
 '{"en": "Turn a big worry into one small step.", "ur": "بڑی فکر کو ایک چھوٹے قدم میں بدلیں۔",
   "ur_latn": "Bari fikar ko ek chhote qadam mein badlein."}',
 '{"en": "1. Write the worry in one line.\n2. Write one thing you can do this week (update CV, ask a teacher, look at one internship).\n3. Put it in your calendar.",
   "ur": "1۔ فکر کو ایک سطر میں لکھیں۔\n2۔ اس ہفتے کا ایک کام لکھیں (سی وی، استاد سے مشورہ، ایک انٹرن شپ دیکھنا)۔\n3۔ اسے کیلنڈر میں لکھ لیں۔",
   "ur_latn": "1. Fikar ko ek line mein likhein.\n2. Is hafte ka ek kaam likhein (CV, teacher se mashwara, ek internship dekhna).\n3. Usay calendar mein likh lein."}',
 null, 4, '{career,planning}', '{moderate,high}', '{future}')
on conflict (slug) do update set
  type = excluded.type, title = excluded.title, description = excluded.description,
  body = excluded.body, app_route = excluded.app_route,
  duration_minutes = excluded.duration_minutes, tags = excluded.tags,
  target_levels = excluded.target_levels, topics = excluded.topics;

-- ---------------------------------------------------------------------------
-- Library additions (2026-12-07): links checked on 2026-12-07 — see
-- docs/CONTENT-SOURCES.md. Videos open on YouTube (free to watch).
-- ---------------------------------------------------------------------------
insert into app.content_items
  (slug, type, title, description, body, url, app_route, duration_minutes, tags, target_levels, topics)
values
('muscle-relaxation', 'exercise',
 '{"en": "Relax your muscles, step by step", "ur": "پٹھوں کو قدم بہ قدم ڈھیلا کریں", "ur_latn": "Pathon ko qadam ba qadam dheela karein"}',
 '{"en": "Tense and relax one part of the body at a time. Good before sleep.",
   "ur": "جسم کے ایک حصے کو باری باری سخت اور ڈھیلا کریں۔ سونے سے پہلے مفید۔",
   "ur_latn": "Jism ke ek hissay ko baari baari sakht aur dheela karein. Sone se pehle mufeed."}',
 '{"en": "1. Sit or lie down and breathe slowly.\n2. Make tight fists for 5 seconds, then let go and feel the difference for 10 seconds.\n3. Do the same with your shoulders (lift them to your ears), your face, your stomach and your feet.\n4. End with three slow breaths. Stop if anything hurts.",
   "ur": "1۔ بیٹھ جائیں یا لیٹ جائیں اور آہستہ سانس لیں۔\n2۔ 5 سیکنڈ مٹھیاں زور سے بند کریں، پھر چھوڑ دیں اور 10 سیکنڈ فرق محسوس کریں۔\n3۔ یہی کندھوں (کانوں تک اٹھائیں)، چہرے، پیٹ اور پاؤں کے ساتھ کریں۔\n4۔ آخر میں تین آہستہ سانس لیں۔ درد ہو تو رک جائیں۔",
   "ur_latn": "1. Baith jayein ya lait jayein aur aahista saans lein.\n2. 5 second muthiyan zor se band karein, phir chhor dein aur 10 second farq mehsoos karein.\n3. Yehi kandhon (kaanon tak uthayein), chehre, pait aur paon ke saath karein.\n4. Aakhir mein teen aahista saans lein. Dard ho to ruk jayein."}',
 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/mental-wellbeing-audio-guides/',
 null, 6, '{relaxation,sleep,calm}', '{moderate,high}', '{sleep,health}'),

('meditation-let-go-of-stress', 'video',
 '{"en": "One-minute meditation: let go of stress", "ur": "ایک منٹ کا مراقبہ: دباؤ کو جانے دیں", "ur_latn": "Ek minute ka muraqba: dabao ko jaane dein"}',
 '{"en": "A very short guided pause from Headspace. Close your eyes and follow the voice.",
   "ur": "ہیڈ اسپیس کا ایک بہت مختصر رہنمائی والا وقفہ۔ آنکھیں بند کریں اور آواز کے ساتھ چلیں۔",
   "ur_latn": "Headspace ka ek bohat mukhtasar rehnumai wala waqfa. Aankhein band karein aur awaz ke saath chalein."}',
 '{}', 'https://www.youtube.com/watch?v=c1Ndym-IsQg', null, 1, '{meditation,calm}', '{low,moderate,high}', '{}'),

('meditation-de-stress-5', 'video',
 '{"en": "Five-minute mind and body meditation", "ur": "پانچ منٹ کا ذہن اور جسم کا مراقبہ", "ur_latn": "Paanch minute ka zehan aur jism ka muraqba"}',
 '{"en": "A free guided meditation from Headspace to calm the body and slow the mind.",
   "ur": "ہیڈ اسپیس کا مفت رہنمائی والا مراقبہ، جسم کو پرسکون اور ذہن کو آہستہ کرنے کے لیے۔",
   "ur_latn": "Headspace ka muft rehnumai wala muraqba, jism ko pursukoon aur zehan ko aahista karne ke liye."}',
 '{}', 'https://www.youtube.com/watch?v=wE292vsJcBY', null, 5, '{meditation,calm}', '{moderate,high}', '{health}'),

('meditation-focus-reset', 'video',
 '{"en": "Two-minute focus reset before studying", "ur": "پڑھائی سے پہلے دو منٹ میں توجہ واپس", "ur_latn": "Parhai se pehle do minute mein tawajjo wapas"}',
 '{"en": "A quick guided reset from Headspace when your mind keeps jumping.",
   "ur": "جب ذہن بار بار بھٹکے تو ہیڈ اسپیس کا ایک تیز رہنمائی والا وقفہ۔",
   "ur_latn": "Jab zehan baar baar bhatke to Headspace ka ek tez rehnumai wala waqfa."}',
 '{}', 'https://www.youtube.com/watch?v=QtE00VP4W3Y', null, 2, '{meditation,focus,study}', '{low,moderate}', '{studies,assignments}'),

('who-doing-what-matters', 'video',
 '{"en": "Doing what matters in times of stress (WHO)", "ur": "دباؤ کے وقت اہم کام کرنا (عالمی ادارۂ صحت)", "ur_latn": "Dabao ke waqt aham kaam karna (WHO)"}',
 '{"en": "A short illustrated video from the World Health Organization about handling stress.",
   "ur": "دباؤ سنبھالنے کے بارے میں عالمی ادارۂ صحت کی ایک مختصر تصویری ویڈیو۔",
   "ur_latn": "Dabao sambhalne ke baare mein WHO ki ek mukhtasar tasveeri video."}',
 '{}', 'https://www.youtube.com/watch?v=E3Cts45FNrk', null, 2, '{stress,skills}', '{moderate,high}', '{}'),

('nature-sounds-20', 'video',
 '{"en": "20 minutes of nature sounds", "ur": "قدرت کی آوازیں، 20 منٹ", "ur_latn": "Qudrat ki awazein, 20 minute"}',
 '{"en": "Birds, water and wind from BBC Earth. Play it softly while you rest or study.",
   "ur": "بی بی سی ارتھ سے پرندوں، پانی اور ہوا کی آوازیں۔ آرام یا پڑھائی کے دوران دھیمی آواز میں چلائیں۔",
   "ur_latn": "BBC Earth se parindon, paani aur hawa ki awazein. Aaram ya parhai ke dauran dheemi awaz mein chalayein."}',
 '{}', 'https://www.youtube.com/watch?v=dEmVeTsQEqQ', null, 20, '{nature,sounds,calm}', '{low,moderate,high}', '{sleep}'),

('recitation-ar-rahman', 'recitation',
 '{"en": "Surah Ar-Rahman (Mishary Alafasy)", "ur": "سورۃ الرحمٰن (مشاری العفاسی)", "ur_latn": "Surah Ar-Rahman (Mishary Alafasy)"}',
 '{"en": "Tilawat of Surah Ar-Rahman by Sheikh Mishary Rashid Alafasy, from his official channel.",
   "ur": "شیخ مشاری راشد العفاسی کی سورۃ الرحمٰن کی تلاوت، ان کے سرکاری چینل سے۔",
   "ur_latn": "Sheikh Mishary Rashid Alafasy ki Surah Ar-Rahman ki tilawat, un ke official channel se."}',
 '{}', 'https://www.youtube.com/watch?v=dZTfXiPSZyE', null, 13, '{quran,recitation,calm}', '{low,moderate,high}', '{}'),

('recitation-al-mulk', 'recitation',
 '{"en": "Surah Al-Mulk (Mishary Alafasy)", "ur": "سورۃ الملک (مشاری العفاسی)", "ur_latn": "Surah Al-Mulk (Mishary Alafasy)"}',
 '{"en": "Tilawat of Surah Al-Mulk by Sheikh Mishary Rashid Alafasy, from his official channel. Many listen to it before sleep.",
   "ur": "شیخ مشاری راشد العفاسی کی سورۃ الملک کی تلاوت، ان کے سرکاری چینل سے۔ بہت سے لوگ اسے سونے سے پہلے سنتے ہیں۔",
   "ur_latn": "Sheikh Mishary Rashid Alafasy ki Surah Al-Mulk ki tilawat, un ke official channel se. Bohat se log isay sone se pehle sunte hain."}',
 '{}', 'https://www.youtube.com/watch?v=IDvV7Tvt8gM', null, 9, '{quran,recitation,sleep}', '{low,moderate,high}', '{sleep}'),

('music-weightless', 'music',
 '{"en": "Weightless (Marconi Union)", "ur": "ویٹ لیس (مارکونی یونین)", "ur_latn": "Weightless (Marconi Union)"}',
 '{"en": "A slow, calm instrumental piece. Official video from the band''s label.",
   "ur": "ایک آہستہ اور پرسکون ساز کی دھن۔ بینڈ کے لیبل کی سرکاری ویڈیو۔",
   "ur_latn": "Ek aahista aur pursukoon saaz ki dhun. Band ke label ki official video."}',
 '{}', 'https://www.youtube.com/watch?v=UfcAVejslrU', null, 8, '{music,calm,sleep}', '{moderate,high}', '{sleep}'),

('music-nuvole-bianche', 'music',
 '{"en": "Nuvole Bianche (Ludovico Einaudi)", "ur": "نوولے بیانکے (لوڈوویکو اینودی)", "ur_latn": "Nuvole Bianche (Ludovico Einaudi)"}',
 '{"en": "Soft piano music from the composer''s official channel. Good for a study break.",
   "ur": "موسیقار کے سرکاری چینل سے نرم پیانو کی دھن۔ پڑھائی کے وقفے کے لیے اچھی۔",
   "ur_latn": "Mausiqar ke official channel se narm piano ki dhun. Parhai ke waqfe ke liye achhi."}',
 '{}', 'https://www.youtube.com/watch?v=sR2W2scFS4Y', null, 6, '{music,piano,calm}', '{low,moderate}', '{studies}')
on conflict (slug) do update set
  type = excluded.type, title = excluded.title, description = excluded.description,
  body = excluded.body, url = excluded.url, app_route = excluded.app_route,
  duration_minutes = excluded.duration_minutes, tags = excluded.tags,
  target_levels = excluded.target_levels, topics = excluded.topics;

-- Links ("read more") for the starter items above: official health pages.
update app.content_items c set url = v.url
from (values
  ('breathing-478', 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/'),
  ('box-breathing', 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/'),
  ('grounding-54321', 'https://www.who.int/publications/i/item/9789240003927'),
  ('pomodoro-study', 'https://www.nhs.uk/mental-health/children-and-young-adults/help-for-teenagers-young-adults-and-students/tips-on-preparing-for-exams/'),
  ('exam-night-plan', 'https://www.nhs.uk/mental-health/children-and-young-adults/help-for-teenagers-young-adults-and-students/tips-on-preparing-for-exams/'),
  ('sleep-wind-down', 'https://www.nhs.uk/live-well/sleep-and-tiredness/how-to-get-to-sleep/'),
  ('short-walk', 'https://www.nhs.uk/live-well/exercise/running-and-aerobic-exercises/walking-for-health/'),
  ('talk-to-someone', 'https://www.nhs.uk/every-mind-matters/lifes-challenges/loneliness/'),
  ('money-worry-steps', 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/tips-to-reduce-stress/'),
  ('caring-break', 'https://www.nhs.uk/every-mind-matters/mental-health-issues/stress/'),
  ('three-good-things', 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/five-steps-to-mental-wellbeing/'),
  ('future-one-step', 'https://www.nhs.uk/every-mind-matters/mental-wellbeing-tips/self-help-cbt-techniques/')
) as v(slug, url)
where c.slug = v.slug;
