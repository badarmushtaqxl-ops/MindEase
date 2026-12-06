-- M6 starter content: short in-app exercises and tips in English, Urdu and
-- Roman Urdu. DRAFT TEXT — both members check the Urdu and Roman Urdu before
-- the demo. No external links (nothing that could break or be wrong); the
-- admin adds videos / audio later in the admin portal.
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
