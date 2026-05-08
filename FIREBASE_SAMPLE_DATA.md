# Firebase Sample Data for ARCU

## Add These to Your Firestore Database

### Collection: `events`

Go to Firebase Console → Firestore Database → Click "+ Start collection" → Collection ID: `events`

**Event 1: Fashion Show**
```
title: "ARCU Fashion Show 2026" (string)
description: "Annual fashion show featuring Fashion Icon members" (string)
date: "2026-04-15" (string)
time: "18:00" (string)
location: "University Auditorium" (string)
clubId: [copy Fashion Icon club document ID] (string)
clubName: "Fashion Icon" (string)
status: "upcoming" (string)
imageUrl: "" (string)
maxParticipants: 50 (number)
registeredCount: 12 (number)
createdAt: [timestamp - now]
```

**Event 2: Dance Competition**
```
title: "LGDC Dance Battle" (string)
description: "Inter-club dance competition" (string)
date: "2026-04-20" (string)
time: "14:00" (string)
location: "Gymnasium" (string)
clubId: [copy LGDC club document ID] (string)
clubName: "LGDC" (string)
status: "upcoming" (string)
imageUrl: "" (string)
maxParticipants: 30 (number)
registeredCount: 8 (number)
createdAt: [timestamp - now]
```

**Event 3: Vocal Concert**
```
title: "G-Cleff Spring Concert" (string)
description: "Vocal performance showcase" (string)
date: "2026-05-01" (string)
time: "19:00" (string)
location: "Music Hall" (string)
clubId: [copy G-Cleff club document ID] (string)
clubName: "G-Cleff" (string)
status: "upcoming" (string)
imageUrl: "" (string)
maxParticipants: 20 (number)
registeredCount: 15 (number)
createdAt: [timestamp - now]
```

**Event 4: Music Festival**
```
title: "Himig Malaya Cultural Night" (string)
description: "Traditional music and cultural performances" (string)
date: "2026-05-10" (string)
time: "17:00" (string)
location: "Open Field" (string)
clubId: [copy Himig Malaya club document ID] (string)
clubName: "Himig Malaya" (string)
status: "upcoming" (string)
imageUrl: "" (string)
maxParticipants: 40 (number)
registeredCount: 20 (number)
createdAt: [timestamp - now]
```

---

### Collection: `announcements`

Go to Firebase Console → Firestore Database → Click "+ Start collection" → Collection ID: `announcements`

**Announcement 1:**
```
title: "Auditions Open!" (string)
content: "Fashion Icon is now accepting new members. Auditions will be held next week." (string)
clubId: [copy Fashion Icon club document ID] (string)
clubName: "Fashion Icon" (string)
priority: "high" (string)
createdAt: [timestamp - now]
```

**Announcement 2:**
```
title: "Workshop This Saturday" (string)
content: "Join us for a dance workshop with professional choreographers. All levels welcome!" (string)
clubId: [copy LGDC club document ID] (string)
clubName: "LGDC" (string)
priority: "normal" (string)
createdAt: [timestamp - now]
```

**Announcement 3:**
```
title: "Vocal Training Sessions" (string)
content: "Weekly vocal training every Wednesday at 4 PM. Improve your singing skills!" (string)
clubId: [copy G-Cleff club document ID] (string)
clubName: "G-Cleff" (string)
priority: "normal" (string)
createdAt: [timestamp - now]
```

**Announcement 4:**
```
title: "Cultural Festival Preparation" (string)
content: "All members please attend the meeting on Friday to discuss our upcoming performance." (string)
clubId: [copy Himig Malaya club document ID] (string)
clubName: "Himig Malaya" (string)
priority: "high" (string)
createdAt: [timestamp - now]
```

---

## Quick Add Instructions:

1. Open Firebase Console
2. Go to Firestore Database
3. For each collection:
   - Click "+ Start collection" (or "+ Add document" if collection exists)
   - Enter Collection ID
   - Add document with fields above
   - Click "Save"

Once you add this data, your ARCU app will show events and announcements!
